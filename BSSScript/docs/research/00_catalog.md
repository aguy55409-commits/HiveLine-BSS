# BSS client catalog (HiveLine research)

**Place:** `1537690962` (Bee Swarm Simulator)  
**Status:** Offline synthesis from prior Potassium probes + decompiles + live wrappers. Live re-dump scripts ready at `tools/probe_catalog.py` / `args_probe_catalog.json` (do not inject until allowed).

## Character / teleport root

| Instance | Role |
|----------|------|
| `Players.LocalPlayer.Character.HumanoidRootPart` | Sole teleport / position root for HiveLine |
| `Humanoid` | WalkSpeed / JumpPower / MoveTo |

All teleports must set **HRP.CFrame** and zero assembly velocities. Do not invent pad hitbox parts.

## Workspace roots (confirmed in probes / code)

| Path | Role |
|------|------|
| `Workspace.Honeycombs` (fallback `Hives`) | Claimed hive models; Owner value |
| `Workspace.FlowerZones` | Field platform BaseParts (e.g. `Sunflower Field`) |
| `Workspace.Flowers` | Flower BaseParts; often `ZoneGroup` attribute |
| `Workspace.Collectibles` | Field token / loot bodies (client rendered) |
| `Workspace.TreasureCollectibles` | Referenced by collectibles animator |
| `Workspace.Monsters` | Active mob models |
| `Workspace.Spawn` | World spawn BasePart |
| `Workspace.Map` | Optional nested `FlowerZones` |
| `Workspace.ServerTick` | NumberValue used by collectible lifetime |

## ReplicatedStorage surfaces (confirmed)

| Path | Role |
|------|------|
| `RS.ClientStatCache` | `:Get()` → player economy / quests / treasures cache |
| `RS.Events` | Module with `ClientListen` / `ClientCall`; hosts remotes like `CollectibleEvent`, `PromoCodeEvent` |
| `RS.Collectors.LocalCollect` | Client gather loop (`StartCollection` / `StopCollection`) |
| `RS.Quests.*` | Quest defs, Requirements, TaskTypes |
| `RS.NPCs` | NPC registry module |
| `RS.MonsterTypes.*` | Per-monster modules (e.g. Ladybug) |
| `RS.ClientScripts.Listeners.LocalPartListener` | Local part / touch listeners (decompile target) |
| `RS.SoundTools` | Positional SFX helper |

## CollectionService tags (probed)

| Tag | Use |
|-----|-----|
| `Flower` | Tagged flower parts |
| `Collectible` | Tagged collectibles |

## Player stats

**`LocalPlayer.CoreStats`** children commonly include: `Honey`, `Pollen`, `Capacity` / `PollenCapacity`, `Tickets`, …

**`ClientStatCache:Get()`** supplements capacity / honey / pollen and holds tables such as `Quests`, `Treasures`, inventory-related keys (exact key set from live dump when inject allowed).

## Events note

`CollectibleEvent` is primarily **server → client** (`Spawn` / `Collect` / `Destroy`) for animations — not a “give token” fire-and-forget remote. Pickup is proximity / touch validated server-side.

## Live dump

When inject is allowed:

```text
python tools/probe_catalog.py
python tools/potassium_call.py execute_script tools/args_probe_catalog.json
python tools/potassium_call.py read_console ...
```

Paste console under this file’s “Live dump” appendix.
