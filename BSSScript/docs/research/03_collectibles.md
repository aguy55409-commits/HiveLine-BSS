# Collectibles / tokens

## World

`Workspace.Collectibles` holds token BaseParts (client visuals).  
Animator decompile (`tools/_ca_decompile.lua`): listens to `Events.ClientListen("CollectibleEvent", …)` with actions:

- `Spawn` — clone body into Collectibles
- `Collect` — tween + destroy visual
- `Destroy` — remove

`CollectibleEvent` is **not** a client “vacuum remote”; server decides pickup.

## How you get tokens

1. Be near the token (HRP / character touch range).
2. Server validates proximity → fires Collect to clients.
3. Reward applied server-side (pollen, buffs, tickets, etc. depending on token type).

HiveLine passive vacuum: `BeeSwarm:pulseTouchTokensInRadius(origin, radius, hrp, max)` using `firetouchinterest` between **HRP and real token parts** — no size-expand / `HiveLine_HitboxVis` in the active farm path.

## Token identity

Textures / FrontDecal used for display names (`tokenDisplayName`). Filter via farm config keywords when needed.

## Rules for HiveLine

- Do **not** leave the route to chase tokens when TokenFarm is passive vacuum.
- Do **not** create fake hitbox parts.
- Origin for vacuum = **HRP.Position**.
