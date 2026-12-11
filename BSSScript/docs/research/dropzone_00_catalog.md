# DROPZONE live probe (read-only)

**Probed:** 2026-12-11 · Potassium PID `16160` · player `ashenphoenix29`  
**Universe / GameId:** `10769850944`  
**Hub PlaceId (registry):** `97410220632721`  
**In-match PlaceId (live):** `116409709288055` (`game.Name` = `Ugc`)

HiveLine must match **GameId** or both place IDs — match instances are not the hub place.

## Workspace

| Path | Role |
|------|------|
| `Workspace.Live` | Player/bot character models (named by username). LP char = `Workspace.Live.<Name>` |
| `Workspace.Loot` | Client **Highlight** pool (`LootHighlight`, `LootGlow`) — not the item models |
| `Workspace.Map` | Map geometry; `Map.Wrecks.WreckPickup` exists |
| `Workspace.Crates` | Crates (loot containers) |
| `Workspace.Vehicles` | Vehicles |
| `Workspace.Projectiles` | Projectiles |
| `Workspace.StagingIsland` | Pre-deploy |

## Characters / ESP targets

Live models include: `Humanoid`, `HumanoidRootPart`, `Head`, `Torso`, limbs, `CombatGear`, gear models.

Useful attributes on Live models: `UserId`, `TeamId`, `TeamSlot`, `IsBot`, `Equipped`, `EquippedSlot`, `Kills`, `VestLevel`, `BackpackLevel`, `Aiming`, `ADS`, `Reloading`, `Breath`, …

~60 other players observed in one match.

## Loot (ground items)

**Authoritative client API:**  
`RS.RELOCATED_MODULES.Systems.Gameplay.LootSystem.SystemPackage.LootClientService`

| API | Notes |
|-----|--------|
| `getNearby()` | Table of nearby loot entries (empty when far / none streamed) |
| `NearbyChanged` | Signal when nearby list updates |
| `getTarget()` / `hasTarget()` | Aimed/interact target |
| `getEntry()` | Current entry |
| `pickUp` / `interact` | Pickup (do not call in research) |

**Entry shape (from decompile):** requires `uid` (number), `itemId` (string), `pos` (Vector3); optional `weapon`, `count`, `dur`.  
World models set attribute **`LootUid`**. Sync event: **`LootSync`** (via game net helper). Pickup notify: **`LootPicked`**.

Display helpers:

- `ItemConfig.displayName(itemId)`
- `ItemConfig.categoryOf` / `isWeapon` / `isGear`
- `ItemInfo.name` / `lootArt` / `artImage` / `lootIconRect` / `LootColors`
- `ItemIcon.create` / `set` / glyphs
- Assets: `RS.Assets.LootModels`, `Items`, `Weapons`, `Gear`, …

At probe time `getNearby()` returned **0** (no loot near camera focus). Re-probe when standing on drops to dump real entry fields.

## Inventory / combat remotes (sample)

Under `RELOCATED_MODULES.Utilities.Net.Remotes`:  
`InventoryState`, `InventoryAction`, `LootPicked`, `DamageTaken`, `HitConfirm`, `KillFeed`, `MoveState`, `LookUpdate`, `DeployAction`, `UseState`, `Arena`, … (~120 remotes total).

## Item categories (ItemInfo.CategoryTitle)

Other, Fuel, Vest, Helmet, Ammo, Throwable, Heal, Attachment, Boost, Backpack, (+ weapons via slots Primary1/2, Pistol, Melee).

## Planned feature mapping (not built yet)

| Feature | Source |
|---------|--------|
| Loot name + icon ESP (distance slider) | `LootClientService` entries / `LootUid` models + `ItemConfig`/`ItemInfo`/`ItemIcon` |
| Player ESP (distance + options tab) | `Workspace.Live` models + HRP/Head + attrs (`IsBot`, team, equipped) |
| Combat tab | Remotes/attrs above — design after more read-only combat probes |

## Registry note

Pack loader should accept `game.GameId == 10769850944` **or** PlaceIds `97410220632721` / `116409709288055`.
