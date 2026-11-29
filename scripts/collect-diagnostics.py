#!/usr/bin/env python3
"""Host-only collector: redacted, bounded, project-scoped diagnostics."""
import argparse
import base64
import concurrent.futures
import datetime as dt
import json
import os
import pathlib
import re
import subprocess
import tempfile
import urllib.parse

ENV_SENSITIVE = re.compile(r'(?i)pass|secret|token|key|auth|cookie|credential|session|connection[_-]?string|dsn')
SENSITIVE = re.compile(r'(?i)password|passwd|passphrase|\bpwd\b|secret|token|api[_-]?key|authorization|cookie|credential|private[_-]?key|access[_-]?key|client[_-]?secret|connection[_-]?string|session[_-]?id|ssh[_-]?key')
AUTH = re.compile(r'(?i)\b(Bearer|Basic)\s+[A-Za-z0-9._~+/=-]+')
URL = re.compile(r'(?i)([a-z][a-z0-9+.-]*://)[^/\s@]+@')
JWT = re.compile(r'\beyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\b')
OPAQUE = re.compile(r'\b(?:[A-Za-z0-9_+/=-]{40,}|gh[pousr]_[A-Za-z0-9_]+|github_pat_[A-Za-z0-9_]+|sk-[A-Za-z0-9_-]+|AKIA[A-Z0-9]{16})\b')
SHA = re.compile(r'[0-9a-f]{40,64}')
CID = re.compile(r'[0-9a-f]{12,64}')
MAX_LINES = 300
MAX_LINE = 2000
MAX_CONTAINER_BYTES = 96 * 1024
MAX_REPORT_BYTES = 8 * 1024 * 1024

def secret_variants(value):
    value = str(value)
    if not value:
        return set()
    variants = {value, urllib.parse.quote(value, safe=''), urllib.parse.quote_plus(value)}
    if len(value) >= 6:
        variants.add(base64.b64encode(value.encode()).decode())
    return variants

def secret_values(env):
    return {variant for key, value in env.items() if ENV_SENSITIVE.search(key) and value is not None
            for variant in secret_variants(value)}

def redact(line, secrets):
    # Drop entire suspicious lines rather than guessing where a secret ends.
    if SENSITIVE.search(line) or '-----BEGIN' in line or '-----END' in line:
        return '[REDACTED SENSITIVE LINE]'
    for secret in secrets:
        line = line.replace(secret, '[REDACTED]')
    line = AUTH.sub(r'\1 [REDACTED]', line)
    line = URL.sub(r'\1[REDACTED]@', line)
    line = JWT.sub('[REDACTED]', line)
    line = OPAQUE.sub('[REDACTED OPAQUE VALUE]', line)
    return line[:MAX_LINE]

def redact_stream(text, secrets):
    lines, in_key = [], False
    for line in text.splitlines():
        if '-----BEGIN' in line:
            in_key = True
            lines.append('[REDACTED KEY BLOCK]')
        if in_key:
            if '-----END' in line:
                in_key = False
            continue
        lines.append(redact(line, secrets))
    return lines

def run(args, cwd, timeout=20):
    try:
        p = subprocess.run(args, cwd=cwd, capture_output=True, text=True,
                           encoding='utf-8', errors='replace', timeout=timeout)
        return p.returncode, p.stdout, p.stderr
    except (OSError, subprocess.TimeoutExpired):
        return 1, '', ''

def inspect_json(command, cwd):
    code, stdout, _ = run(command, cwd)
    if code:
        raise RuntimeError('Docker metadata unavailable')
    result = json.loads(stdout)
    if not isinstance(result, list):
        raise RuntimeError('Invalid Docker metadata')
    return result

def safe_revision(value):
    return value if isinstance(value, str) and SHA.fullmatch(value) else None

def safe_version(value, secrets):
    if not isinstance(value, str) or not re.fullmatch(r'[A-Za-z0-9][A-Za-z0-9._+:-]{0,79}',value):
        return None
    masked = redact(value,secrets)
    return masked if masked == value else None

def safe_image(value, secrets):
    if not isinstance(value,str):
        return None
    # Image references may contain a registry hostname, but must never contain userinfo.
    if not re.fullmatch(r'[A-Za-z0-9][A-Za-z0-9._:/-]*(?:@sha256:[a-f0-9]{64})?',value):
        return None
    if any(secret in value for secret in secrets):
        return None
    return value[:250]

def checkout_metadata(context, cwd):
    if not context:
        return {'commit':None,'dirty':None}
    path = (cwd / context).resolve()
    if not path.is_dir():
        return {'commit':None,'dirty':None}
    code, sha, _ = run(['git','rev-parse','HEAD'],path)
    status, dirty, _ = run(['git','status','--porcelain','--untracked-files=no'],path)
    return {'commit':safe_revision(sha.strip()) if code == 0 else None,
            'dirty':bool(dirty.strip()) if status == 0 else None}

def collect_container(container, image_labels, cwd, since, until, secrets):
    cid = container['Id']
    config = container.get('Config') or {}
    state = container.get('State') or {}
    image_id = container.get('Image')
    labels = image_labels.get(image_id,{})
    code, stdout, stderr = run(['docker','logs','--timestamps','--since',since,'--until',until,
                                 '--tail',str(MAX_LINES),cid],cwd)
    lines = redact_stream(stdout,secrets)+redact_stream(stderr,secrets) if code == 0 else []
    # Keep the latest bounded output; stdout/stderr can be separate.
    # Timestamped log lines sort chronologically; redacted placeholders carry no payload.
    lines.sort()
    size, selected = 0, []
    for line in reversed(lines[-MAX_LINES:]):
        length = len(json.dumps(line,ensure_ascii=False).encode('utf-8'))+1
        if size+length > MAX_CONTAINER_BYTES:
            break
        size += length
        selected.append(line)
    return {'containerId':cid[:12],'imageId':image_id if isinstance(image_id,str) and re.fullmatch(r'sha256:[a-f0-9]{64}',image_id) else None,
            'imageReference':safe_image(config.get('Image'),secrets),
            'imageRevision':safe_revision(labels.get('org.opencontainers.image.revision')),
            'imageVersion':safe_version(labels.get('org.opencontainers.image.version'),secrets),
            'state':state.get('Status') if state.get('Status') in ('created','running','paused','restarting','removing','exited','dead') else None,
            'logsAvailable':code==0,'possiblyTruncated':len(lines)>=MAX_LINES or len(selected)<len(lines),
            'logs':list(reversed(selected))}

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--environment', choices=['develop','production'], default='production')
    args = parser.parse_args()
    infra = pathlib.Path(__file__).resolve().parents[1]
    cwd = infra / 'environments' / args.environment
    output = cwd / 'diagnostics-report'
    if output.is_symlink():
        raise SystemExit('Refusing symlinked report directory')
    output.mkdir(mode=0o750,exist_ok=True)
    # Linux production uses root to query Docker. The non-root Node container uses GID 1000.
    if os.name == 'posix' and os.geteuid() == 0:
        os.chown(output,0,1000)
        os.chmod(output,0o750)
    # Config and inspect contain secrets. Never serialize or print either raw response.
    rc, config, _ = run(['docker','compose','config','--format','json'],cwd)
    if rc:
        raise SystemExit('Compose configuration unavailable; refusing to export logs')
    model = json.loads(config)
    services = model.get('services') or {}
    secrets = set()
    for service in services.values():
        secrets.update(secret_values(service.get('environment') or {}))
    status, ids, _ = run(['docker','compose','ps','-a','-q'],cwd)
    if status:
        raise SystemExit('Compose container list unavailable; refusing to export logs')
    ids = list(dict.fromkeys(x for x in ids.splitlines() if CID.fullmatch(x)))
    containers = inspect_json(['docker','inspect',*ids],cwd) if ids else []
    project = model.get('name')
    if not isinstance(project,str) or not project:
        raise RuntimeError('Compose project identity unavailable')
    containers = [c for c in containers if ((c.get('Config') or {}).get('Labels') or {}).get('com.docker.compose.project') == project
                  and (c.get('Config') or {}).get('Labels',{}).get('com.docker.compose.service') in services]
    for c in containers:
        env = dict(item.split('=',1) for item in ((c.get('Config') or {}).get('Env') or []) if '=' in item)
        secrets.update(secret_values(env))
    secrets = sorted(secrets,key=len,reverse=True)
    image_ids = list(dict.fromkeys(c.get('Image') for c in containers if re.fullmatch(r'sha256:[a-f0-9]{64}',c.get('Image') or '')))
    image_labels = {}
    if image_ids:
        try:
            for image in inspect_json(['docker','image','inspect',*image_ids],cwd):
                image_labels[image['Id']] = (image.get('Config') or {}).get('Labels') or {}
        except (RuntimeError, ValueError, KeyError):
            pass
    now = dt.datetime.now(dt.timezone.utc)
    since = (now-dt.timedelta(minutes=15)).isoformat()
    until = now.isoformat()
    entries = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        futures = {c['Id']:pool.submit(collect_container,c,image_labels,cwd,since,until,secrets) for c in containers}
        for name, service in sorted(services.items()):
            build = service.get('build') or {}
            context = build.get('context') if isinstance(build,dict) else build
            items = [futures[c['Id']].result() for c in containers if c['Config']['Labels']['com.docker.compose.service']==name]
            entries.append({'service':name,'checkout':checkout_metadata(context,cwd),
                            'containers':items,'logsAvailable':bool(items) and all(c['logsAvailable'] for c in items)})
    report = {'schemaVersion':2,'environment':args.environment,
              'collectedAt':dt.datetime.now(dt.timezone.utc).isoformat(),
              'windowMinutes':15,'since':since,'until':until,
              'redaction':'mandatory best-effort; review before sharing',
              'commitMeaning':'checkout.commit is host source; imageRevision is running OCI image label if present',
              'services':entries,'complete':all(e['logsAvailable'] for e in entries),
              'limits':{'linesPerContainer':MAX_LINES,'charactersPerLine':MAX_LINE,'bytesPerContainer':MAX_CONTAINER_BYTES}}
    encoded = json.dumps(report,ensure_ascii=False).encode('utf-8')
    if len(encoded)>MAX_REPORT_BYTES:
        raise SystemExit('Report exceeds configured size; refusing to publish')
    fd,temp=tempfile.mkstemp(dir=output,prefix='.report-',suffix='.tmp')
    try:
        with os.fdopen(fd,'wb') as f:
            f.write(encoded)
        if os.name == 'posix':
            if os.geteuid() == 0:
                os.chown(temp,0,1000)
                os.chmod(temp,0o640)
            else:
                os.chmod(temp,0o644)
        os.replace(temp,output/'report.json')
    finally:
        if os.path.exists(temp):
            os.unlink(temp)
    print('Diagnostic report collected; review before sharing.')

if __name__ == '__main__':
    try:
        main()
    except (ValueError, KeyError, RuntimeError, OSError):
        # Do not leak raw config/inspect payloads via tracebacks.
        raise SystemExit('Diagnostic collection failed; no new report published')
