#!/usr/bin/env bash
# Starts the dev server in the background so the forwarded port opens on its own.
cd "$(dirname "$0")/.." || exit 1
if pgrep -f "vite" >/dev/null; then exit 0; fi
export GEV_ALLOWED_HOSTS="${CODESPACE_NAME}-4173.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN}"
nohup npm run dev -- --port 4173 > /tmp/gev-dev.log 2>&1 &
echo "God's Eye View is starting on port 4173 (log: /tmp/gev-dev.log)"
