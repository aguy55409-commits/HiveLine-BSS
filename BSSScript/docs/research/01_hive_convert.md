# Hive / convert

## How convert works (player-facing)

1. Claim a hive pad in the honeycomb row (`Workspace.Honeycombs`).
2. Fill bag (`CoreStats.Pollen` / capacity).
3. Stand on your hive **stand / spawn platform**.
4. Press **E once** to start converting pollen → honey.
5. Stay on the pad; **do not remash E** (cancels / interrupts convert).
6. Wait until `Pollen <= 0`; honey increases via `CoreStats.Honey` / cache.

## Ownership resolution (client)

Folder: `Workspace.Honeycombs` (or `Hives`).

Each hive child has an owner marker among:

- `Owner` / `HiveOwner` / `Player` / `OwnerName`

Match against `LocalPlayer` (Instance, Name, or UserId). HiveLine: `BeeSwarm:getOwnedHiveModel`.

## Stand part (convert destination)

Prefer real BaseParts under the owned hive, searched by name (first hit wins):

`Spawn`, `HoneySpawn`, `Platform`, `Pad`, `Convert`, `Stand`, then `PrimaryPart`, then any BasePart.

**Teleport rule:** place HRP on stand using **stand CFrame orientation**, not a naked `Vector3(x, y+lift, z)`:

```lua
-- stand top + HRP half-height along stand up-vector
local top = stand.CFrame * CFrame.new(0, stand.Size.Y * 0.5 + hrp.Size.Y * 0.5, 0)
hrp.CFrame = CFrame.lookAt(top.Position, top.Position + stand.CFrame.LookVector)
```

Optional override: `HiveLine/convert_spot.json` (manual) — **secondary only**; claimed hive is primary.

## Interaction

| Method | Status |
|--------|--------|
| VirtualInputManager **E once** | Confirmed usable; remashing hurts convert |
| `firetouchinterest` on stand | Speculative nudge only — not required if E works |
| Guessed `Events.ClientCall("ConvertPollen"|…)` | Speculative; do not rely on without live proof |
| ProximityPrompt / ClickDetector | Dump via `probe_hive_convert.py` when inject allowed |

## Stats while converting

Poll `BeeSwarm:readHiveSnapshot()` → `pollen`, `honey`, `capacity`. Done when `pollen <= 0`.

## After convert

Return to saved **home** (`HiveLine/home.json`) via HRP CFrame so route farm resumes at field.

## Probe

`tools/probe_hive_convert.py` → `args_probe_hive_convert.json` (run when inject allowed).
