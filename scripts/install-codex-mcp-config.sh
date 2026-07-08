#!/bin/sh
set -eu

workspace_dir="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
config_file="${CODEX_HOME:-$HOME/.codex}/config.toml"
server_block='[mcp_servers.canvas-authoring]'
command_line="command = \"$workspace_dir/run-canvas-authoring-mcp.sh\""

mkdir -p "$(dirname "$config_file")"
touch "$config_file"

tmp_file="$(mktemp)"

awk -v block="$server_block" '
  $0 == block { skip = 1; next }
  /^\[mcp_servers\./ && skip == 1 { skip = 0 }
  skip != 1 { print }
' "$config_file" >"$tmp_file"

{
  cat "$tmp_file"
  printf "\n%s\n%s\nargs = []\n" "$server_block" "$command_line"
} >"$config_file"

rm -f "$tmp_file"

echo "Configured canvas-authoring MCP in $config_file"
echo "Note: this is a persistent Codex MCP entry. Remove it after the session with:"
echo "  $workspace_dir/scripts/remove-codex-mcp-config.sh"
