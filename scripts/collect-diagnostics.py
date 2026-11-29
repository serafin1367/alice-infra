#!/usr/bin/env python3
"""Collect bounded, redacted Compose logs on the host; never expose Docker API."""
import argparse
import datetime as dt
import json
import os
import pathlib
import re
import subprocess
import tempfile

KEY = r'(?:password|passwd|pwd|secret|token|api[_-]?key|authorization|cookie|credential|private[_-]?key|access[_-]?key|client[_-]?secret)'
ASSIGN = re.compile(r'(?i)(["\w.-]*' + KEY + r'["\w.-]*\s*[:=]\s*)(?:"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'|[^\s,;}\]]+)')
AUTH = re.compile(r'(?i)\b(Bearer|Basic)\s+[A-Za-z0-9._~+/=-]+')
URL = re.compile(r'(?i)([a-z][a-z0-9+.-]*://)[^/\s@]+@')
JWT = re.compile(r'\beyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\b')
SENSITIVE = re.compile(r'(?i)' + KEY)
MAX_LINES = 300
MAX_LINE = 2000

def redact(line, secrets):
    for secret in secrets:
        line = line.replace(secret, '[REDACTED]')
    line = AUTH.sub(r'\1 [REDACTED]', line)
    line = URL.sub(r'\1[REDACTED]@', line)
    line = JWT.sub('[REDACTED]', line)
    # Fail closed on any remaining sensitive marker, including multiline key headers.
    if SENSITIVE.search(line) or '-----BEGIN' in line or '-----END' in line:
        return '[REDACTED SENSITIVE LINE]'
    return line[:MAX_LINE]

def run(args, cwd, timeout=20):
    try:
        p = subprocess.run(args, cwd=cwd, capture_output=True, text=True,
                           encoding='utf-8', errors='replace', timeout=timeout)
        return p.returncode, p.stdout, p.stderr
    except (OSError, subprocess.TimeoutExpired):
        return 1, '', ''

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--environment', choices=['develop','production'], default='production')
    args = parser.parse_args()
    infra = pathlib.Path(__file__).resolve().parents[1]
    cwd = infra / 'environments' / args.environment
    output = cwd / 'diagnostics-report'
    output.mkdir(exist_ok=True)
    # Values from resolved Compose configuration are used solely for redaction.
    rc, config, _ = run(['docker','compose','config','--format','json'], cwd)
    if rc:
        raise SystemExit('Compose configuration unavailable; refusing to export logs')
    model = json.loads(config)
    secrets = set()
    for service in model.get('services', {}).values():
        for key, value in (service.get('environment') or {}).items():
            if SENSITIVE.search(key) and value is not None and str(value):
                secrets.add(str(value))
    secrets = sorted(secrets, key=len, reverse=True)
    now = dt.datetime.now(dt.timezone.utc)
    since = (now-dt.timedelta(minutes=15)).isoformat()
    entries = []
    for name, service in sorted(model.get('services', {}).items()):
        # Infrastructure logs can contain SQL, message contents or credentials.
        # Apply the same redaction to all services, with no inspect/env dumps.
        code, stdout, stderr = run(['docker','compose','logs','--no-color','--timestamps','--since',since,'--tail',str(MAX_LINES),name], cwd)
        lines = (stdout+'\n'+stderr).splitlines() if code == 0 else []
        # Suppress PEM/multiline blocks rather than attempting to preserve them.
        safe = []
        in_key = False
        for line in lines:
            if '-----BEGIN' in line:
                in_key = True
            if in_key:
                if '-----END' in line:
                    in_key = False
                continue
            safe.append(redact(line, secrets))
        build = service.get('build') or {}
        context = build.get('context') if isinstance(build,dict) else build
        commit = None
        if context:
            path = (cwd / context).resolve()
            if path.is_dir():
                status, sha, _ = run(['git','rev-parse','HEAD'], path)
                if status == 0 and re.fullmatch(r'[0-9a-f]{40,64}',sha.strip()):
                    commit = sha.strip()
        status, ids, _ = run(['docker','compose','ps','-a','-q',name],cwd)
        containers = []
        for cid in ids.splitlines() if status == 0 else []:
            if not re.fullmatch(r'[a-f0-9]{12,64}',cid):
                continue
            result, metadata, _ = run(['docker','inspect','--format','{{json .Image}} {{json .State.Status}}',cid],cwd)
            if result == 0:
                try:
                    image,state = metadata.strip().split(' ',1)
                    containers.append({'imageId':json.loads(image),'state':json.loads(state)})
                except ValueError:
                    pass
        entries.append({'service':name,'checkoutCommit':commit,'containers':containers,
                        'logsAvailable':code==0,'possiblyTruncated':len(lines)>=MAX_LINES,
                        'logs':safe[-MAX_LINES:]})
    report = {'schemaVersion':2,'environment':args.environment,'collectedAt':now.isoformat(),
              'windowMinutes':15,'since':since,'redaction':'best-effort; review before sharing',
              'commitMeaning':'host checkout, not proof of running image revision','services':entries}
    # Atomic replacement; directory is mounted read-only in Diagnostics.
    fd, temp = tempfile.mkstemp(dir=output, prefix='.report-', suffix='.tmp')
    try:
        with os.fdopen(fd,'w',encoding='utf-8') as f:
            json.dump(report,f,ensure_ascii=False)
        os.chmod(temp,0o644)
        os.replace(temp,output/'report.json')
    finally:
        if os.path.exists(temp):
            os.unlink(temp)
    print('Diagnostic report collected; logs redacted.')

if __name__ == '__main__':
    main()
