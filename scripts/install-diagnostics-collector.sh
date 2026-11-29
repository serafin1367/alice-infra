#!/usr/bin/env bash
# Explicit administrator opt-in. Installs only a local host collector, no network listener.
set -Eeuo pipefail
umask 077
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
[[ "$(id -u)" == 0 ]] || { echo "Run as root"; exit 1; }
command -v systemctl >/dev/null
command -v python3 >/dev/null
[[ -f "$ROOT/environments/production/.env" ]] || { echo "Missing production .env"; exit 1; }
[[ "$ROOT" =~ ^/[a-zA-Z0-9_./-]+$ ]] || { echo "Unsupported installation path"; exit 1; }
PYTHON="$(command -v python3)"
[[ "$PYTHON" =~ ^/[a-zA-Z0-9_./-]+$ ]] || exit 1
cat > /etc/systemd/system/alice-diagnostics-collector.service <<EOF
[Unit]
Description=AliceAI redacted diagnostics collector
After=docker.service
Requires=docker.service
[Service]
Type=oneshot
WorkingDirectory=$ROOT/environments/production
ExecStart=$PYTHON $ROOT/scripts/collect-diagnostics.py --environment production
TimeoutStartSec=180
UMask=0077
NoNewPrivileges=true
EOF
cat > /etc/systemd/system/alice-diagnostics-collector.timer <<'EOF'
[Unit]
Description=Refresh AliceAI diagnostic package
[Timer]
OnBootSec=60s
OnUnitInactiveSec=60s
AccuracySec=10s
[Install]
WantedBy=timers.target
EOF
systemctl daemon-reload
systemctl enable --now alice-diagnostics-collector.timer
systemctl start alice-diagnostics-collector.service
echo "Collector installed. Logs are refreshed after each completed collection."
