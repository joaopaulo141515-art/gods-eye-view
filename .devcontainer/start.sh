#!/usr/bin/env bash
# Codespace launcher: updates the fork, builds the fast production bundle when
# the code changed, serves it on 4173 and makes the port public so it opens
# on a phone without a 401.
cd "$(dirname "$0")/.." || exit 1
# One run at a time (postStart and postAttach can overlap); a second waits.
exec 9>/tmp/gev-start.lock
flock 9
PORT=4173
LOG=/tmp/gev-server.log
STAMP=dist/.built-from

# Pick up the latest fixes pushed to this fork (no-op if offline/diverged).
git pull --ff-only -q >/dev/null 2>&1 || true
[ -d node_modules ] || npm ci

# Rebuild when the code or the browser keys (Codespaces secrets) change.
HEAD_SHA="$(git rev-parse HEAD)-$(printf %s "${CESIUM_ION_TOKEN:-}|${GOOGLE_MAPS_API_KEY:-}" | sha256sum | cut -c1-12)"
NEED_BUILD=1
[ -f "$STAMP" ] && [ "$(cat "$STAMP")" = "$HEAD_SHA" ] && NEED_BUILD=0

# Stop the old slow dev server, or a preview of an outdated build.
if [ "$NEED_BUILD" = 1 ] || ! pgrep -f "vite preview" >/dev/null; then
  pkill -f "vite" 2>/dev/null && sleep 1
fi

if [ "$NEED_BUILD" = 1 ]; then
  echo "Preparando a versao rapida (1 a 2 minutos)..."
  if npm run build > /tmp/gev-build.log 2>&1; then
    echo "$HEAD_SHA" > "$STAMP"
  else
    echo "Falha no build, veja: cat /tmp/gev-build.log"
    exit 0
  fi
fi

export GEV_ALLOWED_HOSTS="${CODESPACE_NAME}-${PORT}.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN}"
if ! curl -s -o /dev/null "http://localhost:$PORT/"; then
  nohup npx vite preview --port "$PORT" --strictPort > "$LOG" 2>&1 &
  echo "Ligando o God's Eye View..."
  for _ in $(seq 1 60); do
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
