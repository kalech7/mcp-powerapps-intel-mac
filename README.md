# Canvas Authoring MCP Docker Setup

This workspace contains the Docker wrapper used by Codex for the Power Apps
Canvas Authoring MCP.

For the repeatable edit/upload workflow, see
[`docs/powerapps-canvas-mcp-workflow.md`](docs/powerapps-canvas-mcp-workflow.md).

This repo intentionally does not include an active `.mcp.json`. Registering the
`canvas-authoring` MCP server at workspace startup causes Codex to execute the
Docker wrapper as soon as the workspace opens. Keep the server unregistered by
default and load it only when you are about to edit a Canvas App.

For a temporary Canvas Apps session, install or refresh the user-level MCP entry
only when needed with:

```sh
scripts/install-codex-mcp-config.sh
```

That configures `~/.codex/config.toml` to start:

```sh
/Users/alech/IdeaProjects/powerapps-codex/run-canvas-authoring-mcp.sh
```

The wrapper:

- Starts Docker Desktop on macOS when the MCP server is loaded and the Docker
  daemon is not ready, then waits for it.
- Runs the existing Docker image `canvas-authoring-mcp:latest` by default.
  Override it with `CANVAS_AUTHORING_MCP_IMAGE` when needed.
- Starts a host URL opener on port `8765` so auth URLs opened inside Docker
  appear in the macOS browser.
- Starts a host callback bridge on `127.0.0.1:1234` for Microsoft OAuth.
- Runs the MCP container as `canvas-authoring-mcp-active`.
- Forwards OAuth callbacks to the MCP listener inside Docker, trying IPv6
  `::1:1234` first and then IPv4 `127.0.0.1:1234`.

After finishing a Canvas Apps session, remove the persistent Codex MCP entry so
Docker does not start on the next Codex launch:

```sh
scripts/remove-codex-mcp-config.sh
```

Useful checks:

```sh
docker ps --format '{{.ID}} {{.Image}} {{.Names}} {{.Ports}}'
lsof -nP -iTCP:1234 -sTCP:LISTEN
lsof -nP -iTCP:8765 -sTCP:LISTEN
```

To build or refresh the image manually:

```sh
docker build -t canvas-authoring-mcp:latest /Users/alech/IdeaProjects/powerapps-codex
```

To extract the MCP connection values from a new Power Apps Studio Designer URL:

```sh
scripts/parse-designer-url.py '<Power Apps Studio Designer URL>'
```

Remember that MCP tool paths are container paths. Use `/workspace/...` instead
of `/Users/alech/IdeaProjects/powerapps-codex/...` when calling `sync_canvas` or
`compile_canvas`.
