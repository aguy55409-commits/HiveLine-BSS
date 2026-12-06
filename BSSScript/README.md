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

**Loadstring (recommended)** — always use `entry.lua` with a **cache-busting query** so your executor does not keep an old copy of the entry script:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/aguy55409-commits/HiveLine-BSS/main/BSSScript/entry.lua?nocache=" .. tostring(os.time()) .. "_" .. tostring(math.random(1, 1e9))))()
```

Each run:

1. Resolves the **latest `main` commit** on GitHub (API).
2. Downloads **`deploy_manifest.json`** and every listed source file at that commit (cache-busted).
3. Writes into `HiveLine/`, then runs `init.lua`.

If the manifest is missing, it falls back to the bundled `loader.lua`. Console prints the deployed version (e.g. `deployed v35 from manifest`).

Do **not** load `loader.lua` directly in a loadstring unless entry fails — a stale CDN/cache can leave you on an old bundle.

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