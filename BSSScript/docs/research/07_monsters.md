# Monsters / combat

## World

`Workspace.Monsters` — live mob models. Roots often `PrimaryPart` or `HumanoidRootPart` or any BasePart.

`RS.MonsterTypes.<Name>` — per-type modules (e.g. Ladybug) with stats / behavior data.

## Threat

HiveLine `BeeSwarm:nearestThreat` / `mobHitboxRadius` / `mobOrbitCFrame` exist for kite features (not required for core route+convert).

## How kills / quests work

Monster quests use TaskTypes + cache progress; physical combat is tool / bee damage in range of mob hitbox.

Prefer avoiding mobs while farming unless intentionally questing.
