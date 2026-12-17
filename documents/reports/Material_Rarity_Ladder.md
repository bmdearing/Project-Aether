# Material Rarity Ladder

2026-12-17. Every material now sits on the same eight-tier ladder as crafted items (Basic to Divine). Before this, all 125 materials had the placeholder value 6.

## How it works

- A material's **tier** is the rarity band its value falls in (`MaterialCatalog.tier_of`, using `RARITY_BANDS`). It is not a separate field, so tier and value can't disagree.
- Values sit inside their band. Materials of one category in the same tier are spread across the middle of the band in the order listed, so there is still a better and a worse choice within a tier.
- Trophies are unchanged. Their grade already sets their value (`TROPHY_GRADE_VALUE`), and those are the same band midpoints used here.
- Every Master's material (marked * below) is Arcana or higher. Three non-master materials are Arcana too: Diamond, Manticore Hide and Pale Cloth.
- Processed materials rank above their inputs. Steel (Rare) is made from Iron (Basic) and Coal Coke (Grand). Darksteel and Adamantium follow their exotic inputs.
- **Shown in:**
  - the material tooltip: a "Rarity" line in the tier colour;
  - the crafting picker: tier and value, tinted;
  - the Crafting wiki.
- Master's materials show dimmed in the picker until that station has its Master's workbench.

## The ladder

| Tier | Materials (value; * = Master's) |
|---|---|
| **Basic** (0+) | Metal: Copper 3, Tin 6, Iron 9; Mineral: Salt 6; Fuel: Coal 3, Crude Oil 9; Stone: Limestone 3, Granite 9; Gem: Jasper 3, Moss Agate 9; Herb: Sour Grass 3, Muddy Rue 9; Crop: Corn 3, Spelt Wheat 5, Flax 7, Cotton 9; Wood: Birch 3, Aspen 9; Leather: Rugged Leather 3, Soft Leather 9; Fabric: Burlap 3, Jute 5, Hemp 7, Canvas 9 |
| **Grand** (12+) | Metal: Silver 15.2, Soranite 21.8; Alloy: Bronze 18.5; Mineral: Sulfur 18.5; Fuel: Coal Coke 18.5; Stone: Marble 18.5; Gem: Onyx 15.2, Zircon 21.8; Herb: Dewbloom 15.2, Bitter Lovage 21.8; Crop: Oranges 15.2, Lemons 21.8; Wood: Oak 15.2, Acacia 21.8; Leather: Hardy Leather 15.2, Fine Leather 21.8; Fabric: Linen 15.2, Wool 18.5, Muslin 21.8 |
| **Rare** (25+) | Metal: Palladium 31.5; Alloy: Steel 31.5; Fuel: Refined Naphtha 31.5; Stone: Alabaster 31.5; Gem: Bloodstone 28.2, Iolite 31.5, Tourmaline 34.8; Herb: Cucorel 28.2, Thornsorrel 34.8; Wood: Mahogany 28.2, Rosewood 34.8; Leather: Nubuck Leather 28.2, Hardened Leather 34.8; Fabric: Velvet 28.2, Silk 34.8 |
| **Heroic** (38+) | Metal: Titanium 41, Pharamsite 47; Fuel: Fluxed Coal 44; Gem: Topaz 41, Ruby 44, Sapphire 47; Herb: Baveolote 44; Wood: Ebony 44; Leather: Salamander Skin 41, Frostmaw Hide 44, Stormhide 47; Fabric: Brocade 41, Spidersilk 44, Firecloth 47 |
| **Epic** (50+) | Metal: Mithril 56; Fuel: Rime Tar 56; Gem: Emerald 53, Opal 59; Herb: Arcane Sage 56; Wood: Snakewood 56; Leather: Basilisk Leather 53, Drakeshide 56, Farradine 59; Fabric: Fyrweave 53, Glaciersilk 56, Stormlinen 59 |
| **Arcana** (62+) | Mineral: Orichalcum* 68; Gem: Diamond 68; Herb: Kilaxes* 68; Wood: Ivorywood* 68; Leather: Manticore Hide 65, Pristine Leather* 68, Wraithskin* 71; Fabric: Pale Cloth 65, Demonhair* 71 |
| **Celestial** (74+) | Metal: Abyssium* 80.5; Alloy: Darksteel* 80.5; Gem: Amphyere* 80.5; Herb: Bloody Heart* 80.5; Wood: Entwood* 80.5; Leather: Krakenskin* 77.2, Red Dragonhide* 78.5, Blue Dragonhide* 79.8, Green Dragonhide* 81.2, Orange Dragonhide* 82.5, Purple Dragonhide* 83.8; Fabric: Aetherweave* 77.2, Voided Silk* 83.8 |
| **Divine** (87+) | Metal: Starlite* 93.5; Alloy: Adamantium* 93.5; Gem: Godseye* 93.5; Leather: Black Dragonhide* 90.2, Gold Dragonhide* 96.8; Fabric: Temporal Silk* 93.5 |
## What enemies carry now

Enemies carry materials at item level of at least value x 0.8 (`MATERIAL_LEVEL_PER_VALUE`, unchanged). With the new values:

| Tier | Earliest item level |
|---|---|
| Basic | 2-7 |
| Grand | 12-17 |
| Rare | 22-28 |
| Heroic | 33-38 |
| Epic | 43-48 |
| Arcana | 53-58 |
| Celestial | 63-69 |
| Divine | 72-78 |

I ran a simulation of 150 carried items at each level for normal enemies (quality 0) and the best enemies (quality 5). It counts the tier of each crafted item:

| Level | Normal enemy | Best enemy |
|---|---|---|
| 5 | ~90% Basic | ~80% Basic, some Grand |
| 15 | half Basic, half Grand | mostly Grand |
| 30 | mostly Grand, some Rare | Grand/Rare, a few Heroic |
| 45 | Grand-Heroic | Rare/Heroic, some Epic |
| 60 | Grand-Rare, a few Epic | Rare-Epic, a few Arcana |
| 75 | Rare/Heroic, ~10% Arcana, a few Celestial | Epic/Arcana, ~17% Celestial, rare Divine |
| 90-100 | similar to 75 | ~5% Divine at best |

Divine items stay rare even at the top. Item Rarity and enemy quality push gear up the ladder, as you ruled.

## Judgment calls to check

- **The ladder order is my own.** The made-up names have no lore yet, so I placed them by feel:
  - Soranite: Grand.
  - Pharamsite: Heroic.
  - Baveolote: Heroic.
  - Cucorel and Thornsorrel: Rare.
  - Farradine: Epic.
- The elemental gems Ruby, Sapphire and Topaz share a tier (Heroic) so that no element is favoured.
- The tier is worked out from the value, not set separately. To move a material, change its `rarity_value` in `data/materials/<id>.tres`.
- Gems and fuel still don't count toward an item's rarity score (`RARITY_EXCLUDED_CATEGORIES`). Their tier decides when enemies carry them and how they sort.
- Crops are all Basic or Grand. They're food and fibre inputs, and the Laboratory will use them later.

## Tests

- styles 81/0
- materials 77/0
- rarity 35/0
- drops 31/0
