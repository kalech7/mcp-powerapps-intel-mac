#!/bin/sh
set -eu

workspace_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
bridge_log="$workspace_dir/open-url-bridge.log"
image_name="${CANVAS_AUTHORING_MCP_IMAGE:-canvas-authoring-mcp:latest}"

find_docker() {
  if command -v docker >/dev/null 2>&1; then
    command -v docker
    return 0
  fi

  for candidate in \
    /usr/local/bin/docker \
    /opt/homebrew/bin/docker \
    /Applications/Docker.app/Contents/Resources/bin/docker
  do
    if [ -x "$candidate" ]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done

  echo "Docker CLI was not found. Install Docker Desktop or add docker to PATH." >&2
  exit 1
}

docker_bin="$(find_docker)"

ensure_docker_ready() {
  if "$docker_bin" info >/dev/null 2>&1; then
    return 0
  fi

  if [ "$(uname -s)" = "Darwin" ] && [ -d "/Applications/Docker.app" ]; then
    open -ga Docker >/dev/null 2>&1 || true
  fi

  i=0
  while [ "$i" -lt 60 ]; do
    if "$docker_bin" info >/dev/null 2>&1; then
      return 0
    fi
    i=$((i + 1))
    sleep 2
  done

  echo "Docker is not running. Start Docker Desktop and retry." >&2
  exit 1
}

ensure_docker_ready

if ! "$docker_bin" image inspect "$image_name" >/dev/null 2>&1; then
  echo "Docker image '$image_name' was not found. Build or pull it first, then retry." >&2
  echo "Example: $docker_bin build -t canvas-authoring-mcp:latest \"$workspace_dir\"" >&2
  exit 1
fi

if ! curl -fsS "http://127.0.0.1:8765/health" >/dev/null 2>&1; then
  /usr/bin/python3 "$workspace_dir/open-url-bridge.py" >>"$bridge_log" 2>&1 &
fi

if ! curl -fsS "http://127.0.0.1:1234/health" >/dev/null 2>&1; then
  /usr/bin/python3 "$workspace_dir/callback-bridge.py" >>"$workspace_dir/callback-bridge.log" 2>&1 &
fi

"$docker_bin" rm -f canvas-authoring-mcp-active >/dev/null 2>&1 || true

exec "$docker_bin" run --rm -i \
  --name canvas-authoring-mcp-active \
  --platform linux/amd64 \
  -e CANVAS_OPEN_BRIDGE_URL=http://host.docker.internal:8765/ \
  -v "$workspace_dir:/workspace" \
  -w /workspace \
  "$image_name"
