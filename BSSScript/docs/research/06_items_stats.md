# Items / economy / stats

## Live sources (machine-extract)

1. `LocalPlayer.CoreStats` — Honey, Pollen, Capacity, Tickets, …
2. `require(RS.ClientStatCache):Get()` — nested tables: Quests, Treasures, inventory-like maps, buffs, eggs, etc.
3. Module folders under RS for bees/eggs/items when present (names from catalog dump).

## How items are obtained (game systems)

| Source | Mechanism |
|--------|-----------|
| Convert | Pollen → Honey at claimed hive (E once) |
| Field gather | Collector + flowers → Pollen |
| Tokens | Proximity pickup from `Collectibles` |
| Quests | NPC turn-ins |
| Shop / NPCs | Spend honey / tickets / materials |
| Dispensers / codes | Promo / free item pads (`PromoCodeEvent`) |

## HiveLine extraction policy

Do not hand-author every sticker. On live dump, serialize CSC keys + CoreStats into a table appendix. `probe_catalog.py` already walks CSC depth-2.

## Capacity / bag

Convert trigger uses `pollen / capacity >= minFillRatio` (default ~0.93).
