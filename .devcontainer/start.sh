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
# If this script itself changed, restart it so the new version runs.
BEFORE=$(git rev-parse HEAD)
git pull --ff-only -q >/dev/null 2>&1 || true
if [ "$(git rev-parse HEAD)" != "$BEFORE" ] && [ -z "$GEV_RESTARTED" ]; then
  exec 9>&-
  GEV_RESTARTED=1 exec bash "$0" "$@"
fi
[ -d node_modules ] || npm ci

# Rebuild when the code or the browser keys (Codespaces secrets) change.
HEAD_SHA="$(git rev-parse HEAD)-$(printf %s "${CESIUM_ION_TOKEN:-}|${GOOGLE_MAPS_API_KEY:-}" | sha256sum | cut -c1-12)"
NEED_BUILD=1
[ -f "$STAMP" ] && [ "$(cat "$STAMP")" = "$HEAD_SHA" ] && NEED_BUILD=0

# Stop the old slow dev server, or a preview of an outdated build.
if [ "$NEED_BUILD" = 1 ] || ! pgrep -f "vite preview" >/dev/null; then
  pkill -f "vite" 2>/dev/null && sleep 1
fi

MODE=preview
if [ "$NEED_BUILD" = 1 ]; then
  echo "Preparando a versao rapida (1 a 3 minutos)..."
  if NODE_OPTIONS=--max-old-space-size=3072 npm run build > /tmp/gev-build.log 2>&1 \
    || { echo "Tentando de novo..."; npm ci > /tmp/gev-ci.log 2>&1; \
         NODE_OPTIONS=--max-old-space-size=3072 npm run build > /tmp/gev-build.log 2>&1; }; then
    echo "$HEAD_SHA" > "$STAMP"
  elif [ -f dist/index.html ]; then
    echo "Build novo falhou; usando a versao rapida anterior. Erro:"
    tail -n 15 /tmp/gev-build.log
  else
    echo "Build falhou; ligando no modo antigo (mais lento). Erro:"
    tail -n 15 /tmp/gev-build.log
    MODE=dev
  fi
fi

export GEV_ALLOWED_HOSTS="${CODESPACE_NAME}-${PORT}.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN}"
if ! curl -s -o /dev/null "http://localhost:$PORT/"; then
  if [ "$MODE" = dev ]; then
    nohup npm run dev -- --port "$PORT" > "$LOG" 2>&1 &
  else
    nohup npx vite preview --port "$PORT" --strictPort > "$LOG" 2>&1 &
  fi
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
