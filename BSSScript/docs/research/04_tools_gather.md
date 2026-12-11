# Tools / gather

## LocalCollect

`require(ReplicatedStorage.Collectors.LocalCollect)` exposes collection lifecycle used by HiveLine ToolHooks:

- `StartCollection`
- `StopCollection`

ToolHooks also patches gather timing / auto-harvest while `config.harvest.enabled`.

## Stats related to gather / convert rates

ClientStatCache / collector tables may expose keys such as (from ToolHooks probes):

`ConvertRate`, `ConvertRateAtHive`, cooldown fields (`Cooldown`, `CollectTime`, `SwingCooldown`, …), bee timing (`ConvertTime`, `HiveTime`, …).

## How pollen is obtained

Equip collector → stand on flowers → LocalCollect swings → pollen into bag. Capacity gates convert trips.

## HiveLine behavior

- ZoneFarm dwell + harvest burst at route stops.
- ToolHooks Heartbeat autoHarvest gated by `isAlive` and field checks.
