# AGENTS.md

## Purpose

This repo is a ready-to-use Codex workspace for editing Microsoft Power Apps
Canvas Apps through the Canvas Authoring MCP server on macOS.

When the user gives a Power Apps Studio Designer URL and a natural-language
request, do the connection, sync, edit, validation, and upload workflow for
them. Do not ask the user to manually extract IDs or run setup steps that can be
done from this repo.

## Expected User Prompt

The user should be able to say something like:

```text
En este PowerApps <Designer URL>, crea 3 pantallas para registrar incidentes.
```

or:

```text
Actualiza este canvas <Designer URL> para agregar filtros y un resumen.
```

Treat that as authorization to:

- Parse the Designer URL.
- Load and connect the `canvas-authoring` MCP server only when the user asks to
  edit a Power Apps Canvas App. Do not keep it registered globally just to open
  this workspace, because the MCP wrapper starts Docker when the server is
  loaded.
- Sync the current Canvas App state.
- Modify `.pa.yaml` files.
- Validate and push changes with `compile_canvas`.
- Verify by syncing back from Studio when useful.

## Mandatory Workflow

1. Confirm local context:

```sh
pwd
git status -sb
```

2. Extract MCP connection values from the Designer URL:

```sh
scripts/parse-designer-url.py --json '<Power Apps Studio Designer URL>'
```

Use the returned `environment_id`, `app_id`, `cluster_category`, and
`auth_flow`.

3. Connect the MCP:

```text
mcp__canvas_authoring.connect
```

Use `auth_flow = "browser"` unless the user explicitly asks for another flow.

4. Verify the live session:

```text
mcp__canvas_authoring.list_controls
mcp__canvas_authoring.list_data_sources
```

If this fails because there is no active coauthoring session, tell the user to
open the app in Power Apps Studio and enable coauthoring. Otherwise keep going.

5. Sync from Studio before editing:

```text
mcp__canvas_authoring.sync_canvas
directoryPath = "/workspace/canvas-sync-current"
```

Use `/workspace/...` paths for MCP calls. The MCP runs in Docker and cannot see
`/Users/alech/...` paths.

6. Edit the synced `.pa.yaml` files. Prefer the existing app structure and
available controls from `list_controls`. Keep changes scoped to the user
request.

7. Validate and upload to the live coauthoring session:

```text
mcp__canvas_authoring.compile_canvas
directoryPath = "/workspace/canvas-sync-current"
```

Fix all diagnostics and repeat until validation passes.

8. Verify the uploaded app by syncing back to a separate folder:

```text
mcp__canvas_authoring.sync_canvas
directoryPath = "/workspace/canvas-sync-verify"
```

Then validate the verification folder:

```text
mcp__canvas_authoring.compile_canvas
directoryPath = "/workspace/canvas-sync-verify"
```

9. Tell the user what changed and remind them to Save/Publish in Power Apps
Studio if they want the changes published to users.

## Important YAML Rules

- Power Apps formulas must keep the leading `=`.
- Multi-line formulas must use YAML block scalars:

```yaml
OnSelect: |-
  =Set(varStatus, "Ready");
  Notify("Done", NotificationType.Success)
```

- If formula text contains `: `, use a block scalar. Plain YAML scalars break on
  strings like `"Titulo: "`.

```yaml
Text: |-
  ="Titulo: " & Coalesce(txtTitulo.Value, "-")
```

- For inline Power Fx record literals, quote the whole formula:

```yaml
Default: '={Value: "Tab1"}'
```

## Troubleshooting

- `Directory not found: /Users/...`: retry with `/workspace/...`.
- `No CANVAS_ENVIRONMENT_ID or CANVAS_APP_ID set`: call `connect`.
- `Transport closed`: restart/reload the MCP server, then call `connect` again.
- `No active coauthoring canvas designer session detected`: the app must be open
  in Power Apps Studio with coauthoring enabled.
- Authentication opens a Microsoft login page: let the browser flow complete,
  then retry the MCP tool.

## Reference

Detailed human-facing workflow:

```text
docs/powerapps-canvas-mcp-workflow.md
```
