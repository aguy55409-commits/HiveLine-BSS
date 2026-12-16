# BloxStrike dump (live)

| Field | Value |
|--------|--------|
| **PlaceId** | `114234929420007` |
| **GameId** | `7633926880` |
| **UTC stamp** | `20261212_041900` |
| **Scripts decompiled** | 1534 ok, 0 fail (RS 1494 + PlayerScripts 40) |

## Workspace (executor)

Full sources live on the client:

- Tree: `HiveLine/dumps/114234929420007_20261212_041900_tree.txt`
- Scripts: `HiveLine/dumps/scripts/114234929420007_20261212_041900/`

## Repo snapshot (this folder)

- `114234929420007_20261212_041900_tree.txt` — RS remotes/modules tree + player attributes
- `_manifest.txt` — script dump summary
- `_meta.json` — workspace paths

Re-run dump: `python BSSScript/tools/_dump_game.py`

## Wiring notes (from tree)

- Combat networking under `ReplicatedStorage.NetworkRemotes` (inventory shoot/reload, behavior batch, etc.)
- UI/modules under `ReplicatedStorage.Interface` and `ReplicatedStorage.Database`
- Team via player attribute `Team` (same pattern as KontraAudit probes)
- Ragebot WishFire path may differ from older Kontra `GameClient` — check decompiled `PlayerScripts` + inventory remotes after this dump