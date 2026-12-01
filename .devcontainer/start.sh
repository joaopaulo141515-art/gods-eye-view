#!/usr/bin/env bash
# Starts the dev server (if not already running), waits for it, then makes
# the forwarded port public so it opens on phone browsers without a 401.
cd "$(dirname "$0")/.." || exit 1
PORT=4173
LOG=/tmp/gev-dev.log

# Pick up the latest fixes pushed to this fork (safe no-op if offline/diverged).
git pull --ff-only -q >/dev/null 2>&1 || true

if ! curl -s -o /dev/null "http://localhost:$PORT/"; then
  export GEV_ALLOWED_HOSTS="${CODESPACE_NAME}-${PORT}.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN}"
  nohup npm run dev -- --port "$PORT" > "$LOG" 2>&1 &
  echo "Ligando o God's Eye View..."
  for _ in $(seq 1 90); do
    curl -s -o /dev/null "http://localhost:$PORT/" && break
    sleep 2
  done
fi

if ! curl -s -o /dev/null "http://localhost:$PORT/"; then
  echo "O site nao ligou. Veja o log: cat $LOG"
  exit 0
fi

if [ -n "$CODESPACE_NAME" ]; then
  for _ in $(seq 1 15); do
    gh codespace ports visibility "$PORT:public" -c "$CODESPACE_NAME" >/dev/null 2>&1 && break
    sleep 4
  done
  echo ""
  echo "PRONTO! Abra no navegador:"
  echo "https://${CODESPACE_NAME}-${PORT}.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN}"
fi
