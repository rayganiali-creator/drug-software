#!/bin/bash
# Dedicated, fresh Ubuntu 24.04 VM, direct DNS only.
set -euo pipefail
cd "$(dirname "$0")"
host=${1:-}
[[ "$host" =~ ^[A-Za-z0-9.-]+\.[A-Za-z]{2,}$ && $EUID == 0 ]] || { echo "sudo bash install.sh api.your-domain.tld"; exit 2; }
[[ ! -e /etc/caddy/Caddyfile || -f /etc/medpilot.env ]] || { echo "Caddy already configured. Use a fresh VM."; exit 1; }
apt-get update
apt-get install -y python3 gunicorn caddy ca-certificates
id medpilot >/dev/null 2>&1 || useradd -r -d /var/lib/medpilot -s /usr/sbin/nologin medpilot
install -d -m 755 /opt/medpilot
install -m 644 server.py /opt/medpilot/server.py
install -m 644 knowledge.py editor.py /opt/medpilot/
install -m 644 medpilot.service /etc/systemd/system/medpilot.service
if [[ ! -f /etc/medpilot.env ]]; then
  install -m 600 /dev/null /etc/medpilot.env
  echo AI_MONTHLY_CALLS=100 > /etc/medpilot.env
fi
cat >/etc/cron.d/medpilot <<'END'
17 2 * * * medpilot /usr/bin/python3 /opt/medpilot/server.py purge
END
cat >/etc/caddy/Caddyfile <<END
$host {
    header {
        Strict-Transport-Security "max-age=31536000"
        X-Content-Type-Options nosniff
        -Server
    }
    @api {
        method POST
        path /v1/login /v1/logout /v1/search /v1/send /v1/history /v1/ask /v1/care /v1/consent /v1/share /v1/sync /v1/subscribe /v1/pulse
    }
    handle @api {
        request_body {
            max_size 66KB
        }
        reverse_proxy 127.0.0.1:8765 {
            header_up X-Real-IP {remote_host}
        }
    }
    handle {
        respond 404
    }
}
END
chmod 644 /etc/caddy/Caddyfile
caddy validate --config /etc/caddy/Caddyfile
systemctl daemon-reload
systemctl enable medpilot caddy
systemctl restart medpilot caddy
systemctl is-active medpilot caddy
