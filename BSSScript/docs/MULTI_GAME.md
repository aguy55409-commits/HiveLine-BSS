# HiveLine multi-game packs

Root `init.lua` is a **router**. It kills any prior session, looks up `game.PlaceId` in `Games/Registry.lua`, then runs that pack’s `init.lua`.

| PlaceId / GameId | Pack | Entry |
|---------|------|--------|
| `1537690962` | BSS (Bee Swarm Simulator) | `Games/BSS/init.lua` |
| `97410220632721` (hub) · `116409709288055` (match) · GameId `10769850944` | DROPZONE | `Games/Dropzone/init.lua` |

DROPZONE match places differ from the hub — `Registry.resolve(PlaceId, GameId)` handles both.

## Layout

```text
HiveLine/
  init.lua                 -- PlaceId router
  Shared/KillPrevious.lua  -- cross-pack unload
  Games/Registry.lua
  Games/BSS/init.lua       -- farm / convert / routes
  Games/Dropzone/…         -- BR scaffold (Anti-AFK + UI)
  Core/ Features/ UI/ …    -- shared + BSS modules
```

## Adding a game

1. Add PlaceId → pack in `Games/Registry.lua`.
2. Create `Games/<Name>/init.lua` that `return function(ctx)` and boots features via `ctx.import`.
3. List new files in `tools/bundle_for_potassium.py`.

## Version

Multi-game shell ships as **v88** (bundle when inject is allowed).
