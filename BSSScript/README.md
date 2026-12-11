# HiveLine (v102)

Multi-game loader for **Bee Swarm Simulator** and **DROPZONE**.

## Loadstring

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/aguy55409-commits/HiveLine-BSS/main/BSSScript/loader.lua"))()
```

## Packs

| Game | Notes |
|------|--------|
| **DROPZONE** | Chams, loot ESP, aimlock (smooth 0 = hard lock), viewmodel (skin/outfit/mats/see-through); config auto-saves |
| **BSS** | Route farming, auto convert, home return |

Menu toggle: **Delete**

## Deploy (dev)

```bash
python BSSScript/tools/bundle_for_potassium.py
```

Then Potassium `execute_script` with `args_deploy_hiveline.json`, or use the loadstring above after push.

Docs: [docs/MULTI_GAME.md](docs/MULTI_GAME.md) · [docs/BSS_FARMING.md](docs/BSS_FARMING.md)
