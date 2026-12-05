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

**Loadstring** (writes `HiveLine/` in the executor workspace, then starts the script):

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/aguy55409-commits/HiveLine-BSS/main/BSSScript/loader.lua"))()
```

**Local files** (Potassium / readfile workspace):

```lua
getgenv().BSS_ROOT = "HiveLine" -- or path to BSSScript
loadstring(readfile("HiveLine/init.lua"))()
```

## UI

Linoria is loaded at runtime from [violin-suzutsuki/LinoriaLib](https://github.com/violin-suzutsuki/LinoriaLib) (Library + ThemeManager + SaveManager). Configs save under `HiveLine/bss`.

## Potassium MCP in Cursor

See [docs/POTASSIUM.md](docs/POTASSIUM.md). Your user-level `~/.cursor/mcp.json` already defines the `potassium` server; restart Cursor after broker changes.

## Next features

Use Potassium `potassium_diagnostic_snapshot` to confirm token/collectible paths, then extend `Game/BeeSwarm.lua` and add tabs in `UI/Linoria.lua`.