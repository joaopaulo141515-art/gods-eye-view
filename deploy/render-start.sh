#!/usr/bin/env bash
# Serves the prebuilt site (dist/, from the deploy branch) on Render.
set -e
export GEV_ALLOWED_HOSTS="${GEV_ALLOWED_HOSTS:-$RENDER_EXTERNAL_HOSTNAME}"
exec node node_modules/vite/bin/vite.js preview --host 0.0.0.0 --port "${PORT:-10000}" --strictPort
