# Quests / NPCs

## Modules

| Path | Role |
|------|------|
| `RS.Quests.Quests` | Quest definition ModuleScripts (e.g. `Honey Bee's Honey Hunt`) |
| `RS.Quests.Requirements` | Requirement helpers |
| `RS.Quests.TaskTypes.*` | Task evaluators (e.g. `Collect Pollen`) |
| `RS.NPCs` | NPC name → data map |
| `ClientStatCache.Quests` | Live quest progress slots |

## How quests work

1. Talk to NPC / accept quest (game UI).
2. Tasks track pollen, kills, delivers, etc. via TaskTypes + cache.
3. Complete → turn in at NPC for rewards (items, eggs, honey, access).

HiveLine currently focuses on farm/convert; quest assist modules exist in tree but are not the active Kontra UI path.

## Probe references

`tools/probe_quest_progress.py`, `probe_quest_zone.py`, `probe_monster_quest.py`, `probe_game_api.py`.
