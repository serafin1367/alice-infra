import importlib.util
import pathlib
import unittest
from unittest.mock import patch

ROOT = pathlib.Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("collector", ROOT / "scripts/collect-diagnostics.py")
collector = importlib.util.module_from_spec(spec)
spec.loader.exec_module(collector)


class CollectorTests(unittest.TestCase):
    def test_secret_values_are_redacted_in_plain_and_encoded_forms(self):
        secrets = sorted(collector.secret_values({"DB_PASSWORD": "fake-secret/123"}), key=len, reverse=True)
        for value in secrets:
            self.assertNotIn(value, collector.redact("request " + value, secrets))

    def test_sensitive_headers_and_json_fields_are_removed(self):
        for line in ['Authorization: Bearer abc123', '{"password":"abc123"}', 'Cookie: abc123', 'API_KEY=abc123']:
            self.assertNotIn("abc123", collector.redact(line, []))

    def test_url_credentials_jwt_and_opaque_tokens(self):
        for value in ["https://alice:abc123@example.invalid/a", "eyJabc.def.ghi", "ghp_abc123", "A"*60]:
            masked = collector.redact("request " + value, [])
            self.assertNotIn(value, masked)

    def test_pem_payload_is_not_exported(self):
        lines = collector.redact_stream("-----BEGIN PRIVATE KEY-----\nabc123\n-----END PRIVATE KEY-----\nhealth OK", [])
        self.assertNotIn("abc123", "\n".join(lines))
        self.assertIn("health OK", lines)

    def test_running_image_metadata_and_log_limits(self):
        cid = "a"*64
        image = "sha256:" + "b"*64
        container = {"Id":cid,"Image":image,"Config":{"Image":"alice:test"},"State":{"Status":"running"}}
        labels = {image:{"org.opencontainers.image.revision":"c"*40,"org.opencontainers.image.version":"1.0.0"}}
        with patch.object(collector,"run",return_value=(0,"\n".join("health OK %03d"%n for n in range(500)),"")):
            result = collector.collect_container(container,labels,ROOT,"start","end",[])
        self.assertEqual(result["imageRevision"],"c"*40)
        self.assertEqual(result["imageVersion"],"1.0.0")
        self.assertLessEqual(len(result["logs"]),300)
        self.assertTrue(result["possiblyTruncated"])

    def test_failed_logs_do_not_publish_docker_error_output(self):
        cid = "a"*64
        container = {"Id":cid,"Config":{},"State":{}}
        with patch.object(collector,"run",return_value=(1,"","private failure")):
            result = collector.collect_container(container,{},ROOT,"start","end",[])
        self.assertFalse(result["logsAvailable"])
        self.assertEqual(result["logs"],[])


if __name__ == "__main__":
    unittest.main()
