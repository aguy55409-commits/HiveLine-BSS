# HiveLine (custom BSS)

Custom Bee Swarm Simulator script using **LinoriaLib** UI and developed alongside **Potassium MCP** in Cursor.

## Layout

```
BSSScript/
  init.lua              # entry
  Core/                 # services, player helpers
  Config/               # defaults
  Game/                 # place-specific APIs (fields, tokens)
  Features/             # movement, collection, …
  UI/Linoria.lua        # menu (Linoria + Save/Theme managers)
  dev/                  # Potassium smoke / bootstrap snippets
```

## Run in Potassium

1. Copy this `BSSScript` folder into your executor workspace (or open this repo as workspace).
2. Attach Potassium to Roblox (BSS place `1537690962`).
3. Execute `dev/potassium_bootstrap.lua` (sets `BSS_ROOT` and loads `init.lua`).

## Run elsewhere

**Loadstring (recommended)** — small `entry.lua` re-downloads the full bundle so you do not get stuck on a cached `loader.lua`:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/aguy55409-commits/HiveLine-BSS/main/BSSScript/entry.lua?nocache=" .. tostring(os.time())))()
```

`entry.lua` resolves the **latest GitHub commit** every run (cache-busted), writes fresh files to `HiveLine/`, then loads. Console shows **`[HiveLine] auto-update → v32 @(commit)`**.

Direct bundle URL (only if entry fails):

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/aguy55409-commits/HiveLine-BSS/main/BSSScript/loader.lua?v=v26"))()
```

**Local files** — never run `init.lua` alone after an update; it uses whatever is already on disk.

```lua
-- After running entry.lua once, or Potassium deploy:
getgenv().BSS_ROOT = "HiveLine"
loadstring(readfile("HiveLine/init.lua"))()
```

Redeploy workspace from repo: `python BSSScript/tools/bundle_for_potassium.py` then execute `tools/args_deploy_hiveline.json` in Potassium (writes all modules + `HiveLine/VERSION.txt`).

## UI

Linoria is loaded at runtime from [violin-suzutsuki/LinoriaLib](https://github.com/violin-suzutsuki/LinoriaLib) (Library + ThemeManager + SaveManager). Configs save under `HiveLine/bss`.

## Potassium MCP in Cursor

See [docs/POTASSIUM.md](docs/POTASSIUM.md). Your user-level `~/.cursor/mcp.json` already defines the `potassium` server; restart Cursor after broker changes.

## Next features

Use Potassium `potassium_diagnostic_snapshot` to confirm token/collectible paths, then extend `Game/BeeSwarm.lua` and add tabs in `UI/Linoria.lua`.