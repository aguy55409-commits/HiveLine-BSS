# Navigation / pathfinding / teleport

## Rules

1. **Always move the HumanoidRootPart** (`Player:root()`).
2. Never create fake “spot hitbox” parts for destinations.
3. Destinations must be real instances (hive stand, flower, field platform) or recorded HRP CFrames.

## Teleport (HRP)

```lua
hrp.CFrame = targetCFrame
hrp.AssemblyLinearVelocity = Vector3.zero
hrp.AssemblyAngularVelocity = Vector3.zero
```

Helpers (HiveLine): `BeeSwarm:teleportHrp`, `teleportHrpToPart`, `getHiveStandCFrame` (oriented to stand).

## Walk (simulated)

`Features/PathWalk.lua`:

- PathfindingService waypoints (`AgentRadius=2`, `AgentHeight=5`, jump on, spacing ~6)
- VirtualInputManager WASD toward next waypoint
- Optional CFrame steps via `movement.useCframeSteps`

## Destinations

| Goal | Source |
|------|--------|
| Hive convert | Owned honeycomb stand part CFrame |
| Home / resume | `home.json` HRP CFrame |
| Field | `FlowerZones[name]` platform |
| Flower stop | Flower BasePart position (HRP above) |
| Route | Recorded HRP CFrames |

## Ground snap

`raycastStandCFrame` / `groundYAt` for safe Y when needed — still applied to HRP, not a new part.
