#!/bin/bash
# Serves the browser version locally at http://127.0.0.1:8123 (the same layout the Pages workflow publishes).
cd "$(dirname "$0")/../.." || exit 1
exec node tools/web/serve.mjs
