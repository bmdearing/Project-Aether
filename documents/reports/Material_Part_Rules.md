# Material Part Rules

2026-12-17. Each material now says which parts of an item it can go in and what it gives in each one. Before this, every material had empty benefits and could go in any slot its category allowed, so crafted items had no stats from their materials.

## The three kinds, as you ruled

- **Same benefit in every part:** Leather, Stone.
- **One part only:**
  - Minerals go in the trim only: Salt gives Life, Sulfur gives Ignite chance, Orichalcum gives Item Rarity.
  - Gems go in the sockets only.
- **Different benefit per part:** Metals, Alloys, Wood, Fabric.

Alloys also skip the trim, so Steel can't be wasted as trim.

## How it works

- **Where the rules live:** `MaterialDef.role_benefits` sets them. A material goes only in the parts it lists. With `all`, it goes in any part.
- **Enforcement:** the crafting picker, the craft check and enemy gear (`EnemyLoadout`) all follow these rules.
- **Weapon and armour lines:** a line can be marked `on: weapon` or `on: armour`. A metal's main part gives Armour on armour and weapon damage on a weapon, so one material works for both.
- **Tier growth:**
  - Values grow 10% per tier: Divine materials state 1.7x what Basic ones do. The item's rarity multiplier (1x to 3x) then applies on top.
  - Epic and higher materials add an extra line on their main part. Examples: increased Life or crit on metals, Move Speed or crit on leathers, Mana or Cast Speed on cloth.
- **Elemental resistances:** these materials add an elemental resistance line on armour:
  - Fire: Salamander Skin, Fyrweave, Firecloth, Red Dragonhide.
  - Cold: Frostmaw Hide, Glaciersilk, Blue Dragonhide.
  - Lightning: Stormhide, Stormlinen, Gold Dragonhide.
  - Esoteric: the void, wraith, pale and dragon exotics.
- **Material tooltips:** a "Benefits by part" section, plus "Only goes in: ..." when the material is limited.

## Basic values per category

The material's tier multiplies these.

| Category | Main | Secondary | Liner | Trim |
|---|---|---|---|---|
| Metal | Armour 30 / Weapon damage 12% | Armour 12 / Crit 8% | n/a | Strength 10 |
| Alloy | Armour 36 / Weapon damage 15% | Resilience 8 / Weapon damage 6% | n/a | not allowed |
| Wood | Weapon damage 10%, Spell damage 10% | Evasion 12 / Attack speed 4% | n/a | Agility 10 |
| Leather | Evasion 20 / Attack speed 3% in **any part** | | | |
| Fabric | Ward 30 / Spell damage 8% | Ward 10 / Cast speed 3% | Life 30 | Intellect 10 |
| Stone | Armour 10 / Crit 5% in **any part** | | | |
| Mineral | not allowed | not allowed | not allowed | Salt Life 25; Sulfur Ignite 10%; Orichalcum Item Rarity 20% |
| Gem | sockets only: Ruby, Sapphire and Topaz give resistances; Onyx, Opal and Amphyere give Esoteric resistance; Jasper, Zircon and Bloodstone give Armour or damage; Diamond and Godseye give all attributes; Emerald and Tourmaline give Life; Iolite gives Mana; Moss Agate gives Life Regen | | | |

In the table, "X / Y" means X on armour and Y on weapons. Each line is multiplied by its part's share: main 0.8, secondary 0.4, liner 0.2, trim 0.2.

## What items come out as

These come from the real craft code:

| Craft | Tier | Material lines |
|---|---|---|
| Plate: Iron, Rugged Leather, Burlap, Granite (L10) | Basic | +27 Armour; +8 Evasion; +6 Life |
| Plate: Steel, Hardened Leather, Silk, Palladium (L30) | Rare | +46 Armour; +13 Evasion; +10 Life; +3 Strength |
| Plate: Adamantium, Gold Dragonhide, Temporal Silk, Starlite + Godseye (L80) | Divine | +138 Armour; +38 Evasion; +29 Life; +19% Life; +13 Str; +4 Agi/Int; +15% Lightning Res; +4% Move Speed |
| Blade: Iron, Copper, Granite (L10) | Basic | +10% Weapon Damage; +4% Crit |
| Blade: Adamantium, Darksteel, Starlite + Bloodstone (L80) | Divine | +65% Weapon Damage; +34% Crit; +9 Strength |
| Robe: Fyrweave, Glaciersilk, Stormlinen, Salt (L50) | Heroic | +64 Ward; +22 Life; +11% Mana; +15% Fire Res |
| Staff: Rosewood, Silk, Oak (L30) | Rare | +13% Spell Damage; +13% Weapon Damage; +2% Cast Speed; +3 Agi |

## Left open

- **Trophies, Herbs, Crops and Fuel:** these still have no benefits, so they go in any part their category allows. Trophy benefits are set when monsters are designed, as the brief says. Herbs and crops aren't allowed in any current gear style.
- **Jewellery:** it isn't a weapon, so it gets the armour lines for now. Your band, setting and enhancement design will add its own parts. Gems currently only go in sockets, so a "setting" part will need gems allowed in it.
- **The Gem Bench screenshot stand-in:** it now uses Copper in place of Ruby in its secondary part, since gems can't go there.
- **Generator:** all numbers come from `tools/crafting/material_parts.py`, one script with these templates. Changing a template and rerunning it is quicker than editing 90 files. A one-off change can still go directly in a material's `.tres` file.

## Tests

- styles 85/0, including 4 new checks for part rules and weapon/armour lines
- drops 31/0
- materials 77/0
