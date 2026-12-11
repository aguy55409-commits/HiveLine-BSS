# HiveLine — route farming & convert

Focused build: **walk a route**, **harvest on stops**, **auto convert** at the **claimed hive stand** (HRP), return to saved **home**.

Systems truth: [BSS_GAME_MAP.md](BSS_GAME_MAP.md).

## What was removed

Token snap, ESP, mob tools, quests, promos, travel clutter, and other exploit-adjacent automation. The script only does what a disciplined field session needs: path + pollen + hive trip.

## How BSS pollen works here

1. Stand on **flowers** (`Workspace.Flowers`) in a field zone.
2. Your **collector** swings via the game’s LocalCollect (ToolHooks keeps gather responsive).
3. **Route farm** teleports you along a path with a **dwell** on each stop so pollen ticks in.
4. Bag fills → script **TPs to hive**, waits for convert, then **TPs to Home** (you must set this once).

## Routes

| Type | Use |
|------|-----|
| **Flowers** | Visits real flower parts in the field (best alignment with game mesh). |
| **Grid** | ZigZag / Spiral / BreakBurst over the field platform. |
| **Custom** | Record while walking → save → run. |

**Circles:** Green = start, yellow = current stop, red = end, blue = middle. Toggled in Routes tab.

## Home & convert

1. Claim a hive in-world (`Workspace.Honeycombs`). Hive tab shows resolved hive + stand.
2. Stand where you want to resume farming → **Set home (current HRP)** → `HiveLine/home.json`.
3. Enable **Auto convert when bag full**. Convert teleports HRP onto the **claimed stand**, presses **E once**, waits pollen → 0.
4. Optional **Override convert** is secondary only; clear it to use the real hive.
5. Route farm pauses during convert; resumes at **Home**.

## Recommended session

1. Pick field → **Grid** or record **Custom** once.
2. Set **home** at route start.
3. **Run route farm** + **Show route circles** + **Auto harvest**.
4. Enable **Auto convert** at ~93% bag.

Walk speed 45–55 helps when **recording** custom paths.