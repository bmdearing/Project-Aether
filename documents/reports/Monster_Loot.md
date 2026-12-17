# Monster Loot

2026-12-17. Monsters now drop loot from their own faction that you can sell for coin or break down into materials. Salvage is the worst way to get materials, as you ruled.

## How it works

- **Drops:**
  - Any enemy has a 30% chance per kill of one loot drop. The Figment Tree's currency reward bonus raises it.
  - Bosses always drop 3.
  - This is its own roll, alongside Trophies and carried gear.
- **What drops:** each faction has its own items. A faction with none of its own drops a generic Tarnished Trinket.
- **Tier:** loot has a tier on the eight-tier ladder, shown in its name, for example "Rare Notched Blade".
  - The tier is centred on the band for Area Level x 0.9: about Basic at level 10, Rare at 35, Epic at 60, Celestial at 90 and Divine at 100.
  - A quarter of drops are one tier lower. About 12% are one or two tiers higher, and Item Rarity raises that share.
- **Stacking:** loot stacks like a material and goes in the stash's Materials tab, not the Currency tab.
- **Selling:** right-click a stack at the Gear Shop to sell the whole stack. Each unit is worth its base value x the tier multiplier: 1, 3, 8, 18, 35, 60, 100 or 160.
  - A Rare Notched Blade sells for 32c.
  - An Epic Cutpurse's Pouch sells for 2s 10c.
  - A Divine Cutpurse's Pouch sells for 9s 60c.
- **Salvage Station:** monster loot is listed first and breaks down a whole stack at a time. Each unit of each yield comes back at 35%. Crafted gear's 50-70% is better.
  - A yield names a material category, which picks one material of that category at the loot's tier. If the category has nothing that low, it picks the category's lowest tier.
  - Example: a Rare Notched Blade yields Palladium.
  - The screen shows what each stack can give before you commit.
- **Tooltip:** loot shows its flavour text, its sell price and what it salvages into.

## The loot list

All the names and flavour text are mine. Base price is in copper.

| Loot | Factions | Base | Salvages into |
|---|---|---|---|
| Cutpurse's Pouch | Unchartered, Aether-touched | 6 | metal, leather |
| Tarred Rope Coil | Unchartered | 3 | 2 fabric |
| Notched Blade | Unchartered, Orcs, Freeholds | 4 | 2 metal |
| Spent Cartridge Brass | Directorate | 4 | alloy, metal |
| Directorate Insignia | Directorate | 9 | metal |
| Inscribed Vellum | Synod | 7 | fabric, herb |
| Cracked Golem Plating | Synod, Directorate | 6 | 2 alloy |
| Tusk Charm | Orcs | 5 | stone, leather |
| Patched Tabard | Freeholds | 3 | 2 fabric |
| Brimstone Shard | Karvis Legion | 5 | 2 Sulfur |
| Blackened Chain Links | Karvis Legion | 5 | 2 metal |
| Grave Trinket | Hollowed | 6 | metal, gem |
| Mouldering Shroud | Hollowed | 2 | fabric |
| Bile-Etched Buckle | Maw | 4 | metal, leather |
| Aether Shard Cluster | Refined Aetherial, Aether-touched | 8 | gem, mineral |
| Gizzard Stones | Beasts | 2 | 2 stone |
| Burr-Matted Tuft | Beasts | 2 | fabric, herb |
| Tarnished Trinket | any other | 3 | metal |

## Judgment calls to check

- **Tied to factions, not monsters:** the loot belongs to factions so it survives your planned monster redesign. You can give a new monster its own loot later.
- **Coin earned:** 30% per kill at a few copper early, rising to 1-4s per drop from level 75 up. This adds to the coin drops you set, so check it against your silver and gold bands.
- **Salvaging:** salvage takes loot from the inventory only, not the stash, the same as gear. Sales get no buyback.
- **Data format:** the loot list is a table in code (`systems/loot/MonsterLoot.gd`), not one file per item. It's quick to extend, but it doesn't use the `.tres` text files the materials use.

## Tests

- drops 37/0, with 6 new loot checks
- styles 85/0
- inventory 34/0

The screenshots were taken in the game: the Salvage Station before and after breaking down 6 Rare Notched Blades (5 of 12 Palladium came back), and the Gear Shop after selling 5 Epic Cutpurse's Pouches for 10s 50c.
