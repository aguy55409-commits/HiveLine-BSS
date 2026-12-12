# HiveLine (v105)

Multi-game loader for **Bee Swarm Simulator** and **DROPZONE**.

## Loadstring

```lua
```lua
-- Always latest (GitHub commit SHA + manifest); bust executor cache on this small file:
loadstring(game:HttpGet("https://raw.githubusercontent.com/aguy55409-commits/HiveLine-BSS/main/BSSScript/entry.lua?nocache=" .. tostring(os.time()) .. "_" .. tostring(math.random(1, 1e9))))()
```

Static loader (can lag on raw GitHub CDN):

```lua
loadstring(game:HttpGet("https://cdn.jsdelivr.net/gh/aguy55409-commits/HiveLine-BSS@main/BSSScript/loader.lua"))()
```
```

## Packs

| Game | Notes |
|------|--------|
| **DROPZONE** | Chams, loot ESP, aimlock w/ lead + bullet drop, viewmodel; config auto-saves |
| **BSS** | Route farming, auto convert, home return |

Menu toggle: **Delete**

## Deploy (dev)

```bash
python BSSScript/tools/bundle_for_potassium.py
```

Then Potassium `execute_script` with `args_deploy_hiveline.json`, or use the loadstring above after push.

Docs: [docs/MULTI_GAME.md](docs/MULTI_GAME.md) · [docs/BSS_FARMING.md](docs/BSS_FARMING.md)
