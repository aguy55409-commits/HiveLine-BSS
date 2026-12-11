# Bee Swarm Simulator — HiveLine game map

Index of live-client research for place `1537690962`. Prefer these docs over inventing pads/hitboxes.

## Research pages

| # | Doc | Topic |
|---|-----|--------|
| 0 | [research/00_catalog.md](research/00_catalog.md) | RS/WS/Events/stats catalog |
| 1 | [research/01_hive_convert.md](research/01_hive_convert.md) | Claimed hive, E convert, HRP stand |
| 2 | [research/02_fields_flowers.md](research/02_fields_flowers.md) | FlowerZones, Flowers, gather |
| 3 | [research/03_collectibles.md](research/03_collectibles.md) | Tokens / CollectibleEvent |
| 4 | [research/04_tools_gather.md](research/04_tools_gather.md) | LocalCollect / tools |
| 5 | [research/05_quests_npcs.md](research/05_quests_npcs.md) | Quests / NPCs |
| 6 | [research/06_items_stats.md](research/06_items_stats.md) | Items / economy / CSC |
| 7 | [research/07_monsters.md](research/07_monsters.md) | Monsters |
| 8 | [research/08_pathfinding.md](research/08_pathfinding.md) | Pathfind + HRP teleport |

## Core loops

### Pollen

Stand on `Workspace.Flowers` inside a `FlowerZones` field → LocalCollect swings → `CoreStats.Pollen` rises.

### Convert

Bag full → HRP teleport to **owned** `Honeycombs` stand → press **E once** → wait `Pollen <= 0` → HRP teleport to **home**.

### Tokens

Stay on route; pulse touch real `Collectibles` near HRP. No fake hitbox expand.

### Pathing

PathfindingService + WASD, or HRP CFrame steps. Destinations = real parts or recorded HRP poses.

## Remotes vs client-only

| Surface | Direction | Use |
|---------|-----------|-----|
| `CollectibleEvent` | Mostly S→C | Spawn/Collect/Destroy visuals |
| `PromoCodeEvent` | C→S | Redeem codes |
| `Events.ClientListen` | API | Subscribe |
| `Events.ClientCall` | API | Speculative named calls — verify before depending |
| LocalCollect | Client | Gather loop |

## Probe scripts (inject later)

- `tools/probe_catalog.py`
- `tools/probe_hive_convert.py`
- Existing: `probe_game_api.py`, `probe_flowers.py`, quest/token probes

## Farming UI note

See also [BSS_FARMING.md](BSS_FARMING.md) for session UX; this map is the systems truth.
