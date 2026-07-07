#!/bin/sh
set -eu

workspace_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
bridge_log="$workspace_dir/open-url-bridge.log"

if ! curl -fsS "http://127.0.0.1:8765/health" >/dev/null 2>&1; then
  /usr/bin/python3 "$workspace_dir/open-url-bridge.py" >>"$bridge_log" 2>&1 &
fi

if ! curl -fsS "http://127.0.0.1:1234/health" >/dev/null 2>&1; then
  /usr/bin/python3 "$workspace_dir/callback-bridge.py" >>"$workspace_dir/callback-bridge.log" 2>&1 &
fi

docker build -t canvas-authoring-mcp "$workspace_dir" >/dev/null

docker rm -f canvas-authoring-mcp-active >/dev/null 2>&1 || true

exec docker run --rm -i \
  --name canvas-authoring-mcp-active \
  --platform linux/amd64 \
  -e CANVAS_OPEN_BRIDGE_URL=http://host.docker.internal:8765/ \
  -v "$workspace_dir:/workspace" \
  -w /workspace \
  canvas-authoring-mcp
