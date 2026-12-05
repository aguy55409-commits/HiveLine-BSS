# Potassium MCP + HiveLine workflow

## Prerequisites

| Step | Check |
|------|--------|
| Potassium installed | Windows client running |
| MCP broker | `http://127.0.0.1:8225/mcp` responds (Setup → **Check connection**) |
| Cursor MCP | `potassium` entry in `%USERPROFILE%\.cursor\mcp.json` |
| Roblox | BSS open, Potassium **attached** |

**Two different “connected” states:** Cursor can talk to the MCP broker while Potassium is not injected into Roblox. Live tools need **both**.

## Cursor configuration (project)

This repo includes [`.cursor/mcp.json.example`](../.cursor/mcp.json.example). Copy the `potassium` block into your user `mcp.json` if it is not already there (do **not** commit bearer tokens).

After editing MCP config: **fully restart Cursor**.

## Typical dev loop

1. **Inspect live game** (agent or you):
   - `potassium_diagnostic_snapshot` — character, UI, nearby instances
   - `potassium_observe_action` — before/after when testing a toggle
2. **Edit Lua** in `BSSScript/` in this repo.
3. **Run** via MCP:
   - `potassium_execute_luau_async` with contents of `dev/potassium_bootstrap.lua` (or inline bootstrap)
   - Poll `potassium_async_job_status` / `potassium_async_job_result`
4. **Reload** after changes (unload Linoria menu first, or rejoin).

## Bootstrap snippet

`dev/potassium_bootstrap.lua` sets `getgenv().BSS_ROOT` to the workspace folder. Adjust `BSS_ROOT` if your files live elsewhere on disk (Potassium maps your workspace path).

## Permissions

Advanced Potassium MCP can execute arbitrary Luau with client permissions. Only enable execute grants for trusted agents. Revoke with `potassium-mcp repair --no-unsafe-execute` when not developing.

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| No Potassium tools in Cursor | Restart Cursor; confirm broker port 8225 |
| Tools list works, live inspect empty | Attach Potassium in BSS |
| `readfile` errors | Set `BSS_ROOT`; ensure files are in executor workspace |
| Linoria HTTP fail | Executor needs `game:HttpGet` to GitHub raw |