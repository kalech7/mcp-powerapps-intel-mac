# Power Apps Canvas MCP Workflow

This repo is set up to run the Microsoft Power Apps Canvas Authoring MCP server
inside Docker, with browser authentication bridged back to macOS.

Use this workflow when editing any Canvas App from Codex.

## Requirements

- Docker Desktop installed. The wrapper starts it automatically on macOS only
  when the Canvas Authoring MCP server is intentionally loaded.
- .NET 10 available in the Docker image.
- Power Apps Studio open for the target app.
- Coauthoring enabled in Power Apps Studio: Settings > Updates > Coauthoring.
- The Power Apps Studio tab must stay open while using `sync_canvas` or
  `compile_canvas`.

## On-Demand Codex MCP Setup

This repo intentionally avoids workspace-level MCP auto-registration. An active
`.mcp.json` or a persistent user-level `canvas-authoring` entry makes Codex run
the Docker wrapper when the workspace opens, which starts Docker before you ask
to use Power Apps.

For Codex, install or refresh the user-level MCP entry only when starting a
Canvas Apps editing session:

```sh
scripts/install-codex-mcp-config.sh
```

That writes this block to `~/.codex/config.toml`:

```toml
[mcp_servers.canvas-authoring]
command = "/Users/alech/IdeaProjects/powerapps-codex/run-canvas-authoring-mcp.sh"
args = []
```

The wrapper script:

- Starts Docker Desktop on macOS when needed and waits for the daemon.
- Runs the existing Docker image `canvas-authoring-mcp:latest` by default.
  Override it with `CANVAS_AUTHORING_MCP_IMAGE` when needed.
- Starts the URL opener bridge on port `8765`.
- Starts the OAuth callback bridge on `127.0.0.1:1234`.
- Runs the MCP container as `canvas-authoring-mcp-active`.
- Mounts this repo as `/workspace` inside the container.

Do not run `run-canvas-authoring-mcp.sh` as a background service for normal use.
It is a stdio MCP entrypoint, so Codex should start it when the
`canvas-authoring` MCP server is loaded. Running it manually is only useful for
debugging startup logs.

After the Canvas Apps session is done, remove the user-level MCP entry:

```sh
scripts/remove-codex-mcp-config.sh
```

Important path rule: MCP tools run inside the container, so use `/workspace/...`
paths, not `/Users/alech/...` paths.

## New App Or Project

1. Open the target app in Power Apps Studio.
2. Confirm coauthoring is enabled.
3. Copy the full Designer URL from the browser.
4. Extract the MCP connection payload:

```sh
scripts/parse-designer-url.py 'https://make.powerapps.com/e/<environment-id>/canvas/?action=edit&app-id=%2Fproviders%2FMicrosoft.PowerApps%2Fapps%2F<app-id>'
```

5. Connect the MCP using the returned values:

```text
mcp__canvas_authoring.connect
environment_id = "<environment-id>"
app_id = "<app-id>"
cluster_category = "prod"
auth_flow = "browser"
```

6. Verify the session:

```text
mcp__canvas_authoring.list_controls
mcp__canvas_authoring.list_data_sources
```

7. Sync the current app into a clean working folder:

```text
mcp__canvas_authoring.sync_canvas
directoryPath = "/workspace/<work-folder>"
```

This overwrites files with the same names in the target folder. Start with a
fresh folder when connecting to a different app.

## Editing And Uploading

1. Edit the `.pa.yaml` files locally.
2. Validate and push the app state to the live coauthoring session:

```text
mcp__canvas_authoring.compile_canvas
directoryPath = "/workspace/<work-folder>"
```

3. If validation fails, fix the reported file and line, then run
   `compile_canvas` again.
4. Confirm Studio received the update by syncing into a separate verification
   folder:

```text
mcp__canvas_authoring.sync_canvas
directoryPath = "/workspace/canvas-sync-verify"
```

5. Validate the synchronized result:

```text
mcp__canvas_authoring.compile_canvas
directoryPath = "/workspace/canvas-sync-verify"
```

6. In Power Apps Studio, save and publish when the app looks correct.

## Current App

The current app used in this repo is:

```text
environment_id = "f6a297ca-1508-e6f3-b131-debfd7ac2b16"
app_id = "cda07513-f019-454e-95bc-7f03ae37df8b"
```

Current local source:

```text
/workspace/canvas-sync-readonly
```

Last verified state from Studio came back as:

```text
App.pa.yaml
scrRegistroIncidente.pa.yaml
scrDetalleTecnico.pa.yaml
scrRevisionIncidente.pa.yaml
```

## YAML Fixes To Remember

Power Apps `.pa.yaml` treats `: ` inside unquoted plain scalar values as YAML
syntax. If a formula string contains labels like `"Titulo: "`, use a block
scalar:

```yaml
Text: |-
  ="Titulo: " & Coalesce(txtTituloIncidente.Value, "-") & Char(10) &
  "Reportado por: " & Coalesce(txtReportadoPor.Value, "-")
```

Do the same for any formula that includes literal text containing `: ` or for
long formulas that are easier to read across multiple lines.

## Troubleshooting

- `Directory not found: /Users/...`: use `/workspace/...` because the MCP server
  runs inside Docker.
- `No CANVAS_ENVIRONMENT_ID or CANVAS_APP_ID set`: call `connect` first.
- `Transport closed`: restart the Codex session or reload the MCP server, then
  call `connect` again with the same Designer URL values.
- `No active coauthoring canvas designer session detected`: reopen the app in
  Power Apps Studio, confirm coauthoring is enabled, and run `connect` again.
- Authentication opens in browser but callback fails: confirm the callback
  bridge is listening on `127.0.0.1:1234`.
- App does not visually update: keep the Studio tab open, run `compile_canvas`
  again, then refresh Studio only if the coauthoring session is stuck.

Useful checks:

```sh
docker ps --format '{{.ID}} {{.Image}} {{.Names}} {{.Ports}}'
lsof -nP -iTCP:1234 -sTCP:LISTEN
lsof -nP -iTCP:8765 -sTCP:LISTEN
docker logs --tail 200 canvas-authoring-mcp-active
```
