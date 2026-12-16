# Fisch wiring (dump `16732694052_20261216_022040`)

## Client controllers (live require)

| Module | Use |
|--------|-----|
| `client.legacyControllers.FishingRodController` | `GetRod()`, `Start()` |
| `client.legacyControllers.FishingRodController.FishingRodClient` | `Cast()`, `Bite()`, `Tick()` |
| `client.legacyControllers.ReelController` | `EndMinigame`, `AddProgress` (instances via GC while reeling) |
| `shared.modules.fishing` | `CastBobber`, `Bite`, `SellFish` |
| `packages.Net` | `Invoke`, `Fire` → RF/RE under `packages.Net/` |

## HiveLine features

- **AutoFish** — instant cast / shake / reel + optional auto loop
- **AutoSell** — `events.SellAll` + interval
- **Travel** — `RF/RequestTeleportCFrame` + local HRP nudge; spot table in `Games/Fisch/Data/Teleports.lua`
- **Quests** — `RE/Quests/RequestNavigate` (manual + auto spam toggle)
- **Economy** — `RF/Rod/Favorite` button

## Remotes spotted (grep live)

- `packages.Net.RF/FishingRod/Cast`, `RF/Reel/Start`, `RE/Reel/Finish`
- `events.SellAll`, `events.Sell`
- `packages.Net.RE/FastTravel/Teleport`
- `packages.Net.RF/RequestTeleportCFrame`

Workspace scripts: `HiveLine/dumps/scripts/16732694052_20261216_022040/`