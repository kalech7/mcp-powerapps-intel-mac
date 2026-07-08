#!/bin/sh
set -eu

config_file="${CODEX_HOME:-$HOME/.codex}/config.toml"
server_block='[mcp_servers.canvas-authoring]'

if [ ! -f "$config_file" ]; then
  echo "No Codex config found at $config_file"
  exit 0
fi

tmp_file="$(mktemp)"

awk -v block="$server_block" '
  $0 == block { skip = 1; next }
  /^\[mcp_servers\./ && skip == 1 { skip = 0 }
  skip != 1 { print }
' "$config_file" >"$tmp_file"

cat "$tmp_file" >"$config_file"
rm -f "$tmp_file"

echo "Removed canvas-authoring MCP from $config_file"
