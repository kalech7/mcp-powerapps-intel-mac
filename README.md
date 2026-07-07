# Canvas Authoring MCP Docker Setup

This workspace contains the Docker wrapper used by Codex for the Power Apps
Canvas Authoring MCP.

For the repeatable edit/upload workflow, see
[`docs/powerapps-canvas-mcp-workflow.md`](docs/powerapps-canvas-mcp-workflow.md).

Codex is configured in `~/.codex/config.toml` to start:

```sh
/Users/alech/powerapps-codex/run-canvas-authoring-mcp.sh
```

The wrapper:

- Builds the local `canvas-authoring-mcp` image using Docker cache.
- Starts a host URL opener on port `8765` so auth URLs opened inside Docker
  appear in the macOS browser.
- Starts a host callback bridge on `127.0.0.1:1234` for Microsoft OAuth.
- Runs the MCP container as `canvas-authoring-mcp-active`.
- Forwards OAuth callbacks to the MCP listener inside Docker, trying IPv6
  `::1:1234` first and then IPv4 `127.0.0.1:1234`.

Useful checks:

```sh
docker ps --format '{{.ID}} {{.Image}} {{.Names}} {{.Ports}}'
lsof -nP -iTCP:1234 -sTCP:LISTEN
lsof -nP -iTCP:8765 -sTCP:LISTEN
```

To rebuild manually:

```sh
docker build -t canvas-authoring-mcp /Users/alech/powerapps-codex
```

To extract the MCP connection values from a new Power Apps Studio Designer URL:

```sh
scripts/parse-designer-url.py '<Power Apps Studio Designer URL>'
```

Remember that MCP tool paths are container paths. Use `/workspace/...` instead
of `/Users/alech/powerapps-codex/...` when calling `sync_canvas` or
`compile_canvas`.
