# Fields / flowers

## FlowerZones

`Workspace.FlowerZones` children are typically **BaseParts** named by field (`Sunflower Field`, …). Size/CFrame define the field platform.

Optional: `ZoneGroup` StringValue under a zone → groups flowers.

Also check `Workspace.Map.FlowerZones`.

HiveLine: `Game/FieldZones.lua` — centers, radii, grid routes, `getPlatform(fieldName)`.

## Flowers

`Workspace.Flowers` — many BaseParts. Attributes often include `ZoneGroup` (matches zone’s ZoneGroup value). CollectionService tag `Flower` also exists.

HiveLine: `Game/FieldFlowers.lua` — flowers whose XZ lie inside field platform AABB; builds zigzag visit routes.

## Gathering pollen

1. Stand on flowers in a field (HRP over flower / zone).
2. Equipped collector tool swings.
3. Client module `RS.Collectors.LocalCollect` — `StartCollection` / `StopCollection` (ToolHooks).
4. Pollen accumulates in `CoreStats.Pollen` up to capacity.

## Pathing on fields

- **Custom routes:** recorded HRP CFrames (height = HRP Y).
- **Flower routes:** visit real flower part positions (stand above flower via HRP).
- **Grid routes:** zigzag / spiral over `FlowerZones` platform.

Prefer PathWalk WASD (VirtualInputManager) unless CFrame steps enabled.
