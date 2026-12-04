"""Exercise selective production updates against local Git repositories and a fake Docker CLI."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

PRODUCTION = Path(__file__).resolve().parents[1]
REPOS = (
    "infra", "alice-web", "microservices/llm", "microservices/mail",
    "microservices/time_coordinator", "microservices/weather", "microservices/work",
    "microservices/shopping", "microservices/knowledge", "microservices/dashboard",
    "microservices/health", "microservices/budget", "microservices/smarthome",
    "microservices/media", "microservices/news", "microservices/diagnostics",
    "microservices/node-manager",
)


@unittest.skipUnless(os.name == "posix" and shutil.which("flock") and shutil.which("bash"),
                     "production updater requires Bash and flock")
class ProductionUpdateTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="alice-update-test-")
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.workspace = self.root / "workspace"
        self.seed = self.root / "seed"
        self.workspace.mkdir()
        self.seed.mkdir()
        self.env = os.environ.copy()
        for key in ("COMPOSE_PROJECT_NAME", "COMPOSE_PROFILES", "DEPLOY_BRANCH"):
            self.env.pop(key, None)
        self.env.update(GIT_AUTHOR_NAME="Test", GIT_AUTHOR_EMAIL="test@example.invalid",
                        GIT_COMMITTER_NAME="Test", GIT_COMMITTER_EMAIL="test@example.invalid")
        self.git("init", "-b", "main", str(self.seed))
        production = self.seed / "environments/production"
        production.mkdir(parents=True)
        for name in ("update.sh", "repository-functions.sh"):
            shutil.copyfile(PRODUCTION / name, production / name)
        (production / "docker-compose.yml").write_text("services: {}\n")
        (production / ".gitignore").write_text(".env\n")
        (self.seed / "fixture.txt").write_text("old\n")
        self.git("-C", str(self.seed), "add", ".")
        self.git("-C", str(self.seed), "commit", "-m", "fixture")
        for rel in REPOS:
            dest = self.workspace / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            self.git("clone", "--quiet", str(self.seed), str(dest))
        self.production = self.workspace / "infra/environments/production"
        (self.production / ".env").write_text("")
        self.state = self.workspace / ".alice-production-update/production"
        self.log = self.root / "docker.log"
        self.env["DOCKER_LOG"] = str(self.log)
        fake_bin = self.root / "bin"
        fake_bin.mkdir()
        docker = fake_bin / "docker"
        docker.write_text("""#!/usr/bin/env bash
set -eu
printf '%s\\n' "$*" >> "$DOCKER_LOG"
case " $* " in
  *" config --services "*) printf '%s\\n' postgres rabbitmq media-service alice-web ;;
  *" ps --status running --services "*) printf '%s\\n' postgres rabbitmq ;;
  *" build "*) [[ "${FAIL_BUILD:-0}" != 1 ]] ;;
  *) exit 0 ;;
esac
""")
        docker.chmod(0o755)
        self.env["PATH"] = str(fake_bin) + os.pathsep + self.env["PATH"]

    def git(self, *args):
        return subprocess.run(["git", *args], env=self.env, check=True,
                              capture_output=True, text=True).stdout.strip()

    def change(self, rel, path="fixture.txt"):
        remote = self.root / ("remote-" + rel.replace("/", "-"))
        self.git("clone", "--quiet", str(self.seed), str(remote))
        (remote / path).write_text("changed\n")
        self.git("-C", str(remote), "add", ".")
        self.git("-C", str(remote), "commit", "-m", "update")
        self.git("-C", str(self.workspace / rel), "remote", "set-url", "origin", str(remote))

    def run_update(self, *args, fail_build=False):
        env = dict(self.env, FAIL_BUILD="1" if fail_build else "0")
        return subprocess.run(["bash", str(self.production / "update.sh"), *args],
                              env=env, capture_output=True, text=True, timeout=90)

    def commands(self):
        return self.log.read_text().splitlines() if self.log.exists() else []

    def test_no_changes_does_not_invoke_docker(self):
        result = self.run_update()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(self.commands(), [])

    def test_changed_media_only_is_rebuilt_and_recreated(self):
        self.change("microservices/media")
        result = self.run_update()
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        builds = [line for line in self.commands() if " build " in line]
        ups = [line for line in self.commands() if " up " in line]
        self.assertEqual(len(builds), 1)
        self.assertTrue(builds[0].endswith(" build media-service"))
        self.assertEqual(len(ups), 1)
        self.assertIn("--no-deps", ups[0])
        self.assertTrue(ups[0].endswith(" media-service"))
        self.assertFalse((self.state / "media-service.pending").exists())

    def test_build_failure_is_retried_on_next_run(self):
        self.change("microservices/media")
        first = self.run_update(fail_build=True)
        self.assertNotEqual(first.returncode, 0)
        self.assertTrue((self.state / "media-service.pending").exists())
        self.assertFalse(any(" up " in line for line in self.commands()))
        second = self.run_update()
        self.assertEqual(second.returncode, 0, second.stdout + second.stderr)
        self.assertFalse((self.state / "media-service.pending").exists())
        self.assertEqual(sum(" build " in line for line in self.commands()), 2)

    def test_pull_only_retains_pending_work(self):
        self.change("alice-web")
        first = self.run_update("--pull-only")
        self.assertEqual(first.returncode, 0, first.stdout + first.stderr)
        self.assertEqual(self.commands(), [])
        self.assertTrue((self.state / "alice-web.pending").exists())
        second = self.run_update()
        self.assertEqual(second.returncode, 0, second.stdout + second.stderr)
        self.assertTrue(any(line.endswith(" build alice-web") for line in self.commands()))

    def test_dirty_checkout_blocks_deployment_without_overwriting_data(self):
        self.change("alice-web")
        file = self.workspace / "microservices/media/fixture.txt"
        file.write_text("local\n")
        result = self.run_update()
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(file.read_text(), "local\n")
        self.assertEqual(self.commands(), [])
        self.assertTrue((self.state / "alice-web.pending").exists())

    def test_infrastructure_changes_require_manual_review(self):
        self.change("infra", "environments/production/docker-compose.yml")
        result = self.run_update()
        self.assertNotEqual(result.returncode, 0)
        self.assertTrue((self.state / "infra-manual.pending").exists())
        self.assertEqual(self.commands(), [])


if __name__ == "__main__":
    unittest.main()
