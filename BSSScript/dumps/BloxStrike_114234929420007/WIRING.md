# BloxStrike combat wiring (from dump + live probes)

## Fire path (ragebot)

1. `InventoryController.getCurrentEquipped()` → weapon item
2. `weapon:shoot()` — same path as `InputController.Actions.Fire` (see `reference/Fire.Action.lua`)
3. Fallback: `Fire.Callback(Begin/End, fake mouse)`

No `GameClient.WishFire` on this place.

## Movement / desync

- **MovementV2** client runtime (GC table with `_channels.Control`, `_mapping`)
- Uplink: `MovementV2Remotes.Control` + `MovementV2.ControlCodec` (`encodeDiscontinuity`, etc.)
- HiveLine `CombatHooks` throttles GC scan (~2s) and sends discontinuity OR local HRP strafe fallback

## Reference modules in repo (`reference/`)

| File | Role |
|------|------|
| `Controllers.InventoryController.lua` | Equipped weapon, VFX, loadout |
| `Controllers.MobileAutoShootController.lua` | Uses `Fire.Callback` + auto-aim |
| `Controllers.InputController.Actions.Fire.lua` (workspace) | `equipped:shoot()` |
| `MovementV2.Client.Runtime.lua` | Control `FireServer`, commands |
| `MovementV2.ShotBallistics.lua` | Combat rays / eyes |
| `MovementV2.CombatAudit.lua` | Shot prediction audit |

## Remotes (server)

- `NetworkRemotes.Inventory.ShootWeapon` / `ReloadWeapon`
- `NetworkRemotes.Behavior.ClientBatch`
- `MovementV2Remotes.Control`

Re-run dump: `python BSSScript/tools/_dump_game.py`  
Pull refs: `python BSSScript/tools/_pull_combat_refs.lua`