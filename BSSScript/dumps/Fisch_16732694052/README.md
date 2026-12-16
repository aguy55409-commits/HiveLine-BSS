# Fisch dump (private repo snapshot)

| Field | Value |
|--------|--------|
| **Game** | [Fisch](https://www.roblox.com/games/16732694052/Fisch) |
| **PlaceId** | `16732694052` |
| **Universe / GameId** | `5750914919` |

## Full decompile (executor workspace)

Join **Fisch**, attach Potassium, then from repo:

```powershell
cd BSSScript/tools
python _dump_game.py --pack Fisch --expect-place 16732694052
```

Output on the client:

- Tree: `HiveLine/dumps/16732694052_<utc>_tree.txt`
- Scripts: `HiveLine/dumps/scripts/16732694052_<utc>/`

This folder receives a **repo copy** of the tree + `_manifest.txt` + `_meta.json` (not the full 1500+ script tree — that stays in the executor workspace unless you sync it).

## After dump

1. Grep decompiled sources for `RemoteEvent`, reel, fish, minigame modules.
2. Wire `Games/Fisch/Game/FischApi.lua` and `Features/FishingAssist.lua`.
3. Add notes in `WIRING.md` (create when first refs are pulled).

## HiveLine pack

- Entry: `Games/Fisch/init.lua`
- UI: Kontra (`Delete` menu) — same shell as BloxStrike
- Registry: `16732694052` / `5750914919` → pack `Fisch`