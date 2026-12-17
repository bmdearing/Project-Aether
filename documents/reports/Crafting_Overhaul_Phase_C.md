# Crafting Overhaul — Phase C report (Materials)

Commit **93437cb** on master (pushed). This covers brief sections C.1 to C.6.

## What's in

- **All 125 appendix materials** are `MaterialDef` resources in `data/materials/<id>.tres`, with names in `data/materials/material_text.tres`. Each has the brief's fields:
  - id, category, group, line, rarity_value, broad_lean, affinity
  - `role_benefits`, which takes `main`/`secondary`/`liner`/`trim` lists or one `all` list
  - damage_type, fuel_compatible, is_catalyst
  - a placeholder `icon_color` for the inventory art
- **Stacking.** Materials stack by id like currency.
  - A **Trophy** stack key also carries its grade and source enemy (`teeth#3@orc_grunt`). Trophies stack only with the same type, grade and source.
  - A Trophy's rarity value comes from its grade.
- **Materials tab.** The stash has a new unlimited Materials tab, and materials have their own tab affinity. The Currency tab no longer accepts materials.
- **Display.**
  - Names and descriptions show everywhere currency names already show (tooltips, cards, loot labels).
  - The description gives the category, the steered family and, for Trophies, "Taken from Orc Grunt."
  - Cards get a MATERIAL or TROPHY badge.
  - Trophies use their grade's colour on the card, the slot border and the loot label.
  - Inventory icons are a placeholder shape per category, in the material's tint: ingot, gem, lump, leaf, log or swatch.
- **Affinity blending.** `MaterialAffinity.blend(slots)` mixes affinities by slot share, the same way the rarity score does.
  - A material's own family counts at full weight (`AFFINITY_STRONG` 1.0).
  - Its broad lean counts toward a lean group at `AFFINITY_BROAD` 0.35.
  - The result is normalised to sum to 1. Nothing uses it until Phase D.
- **Damage ranges.** `DamageRangeProfile.bounds(type, base)` and `Constants.DAMAGE_RANGE_PROFILES` define each damage type's range. They aren't wired into combat yet; crafting (Phase D) will use them. DamageCalculator is unchanged.
- **Trophy drops.**
  - Every `EnemyDefinition` now has `trophies`.
  - On death, an enemy with trophies drops one at `TROPHY_DROP_CHANCE` 8%, separately from the normal drop rolls. Bosses always drop one.
  - The grade is rolled by `Trophies.roll_grade` with a slight lift from monster level.
- **Factions.** The new faction list is in `data/world/faction_text.tres` (open question 1).

## Placeholders set (all in Constants or data)

### Material rarity values

- Every non-Trophy material has **rarity_value 6.0**. That's a flat value in the Basic band.
  - I didn't build a ladder, because C.2 says "don't invent an order", and that overrides open question 2's "placeholder ladder".
  - With this value, crafted gear will come out Basic until you set real values. Trophies are the only source of higher rarity for now.

### Material fields

- **Group and line:** NONE on every material. **role_benefits:** empty. **damage_type:** -1 (none).
- **Affinity:** exactly the C.3 table. Emerald, Tourmaline, Iolite, Moss Agate, Blood, Hair and the Stones are unassigned (empty `&""`). Hide isn't in the table either, so it's unassigned too.
- **Broad lean.** I set it only on materials with a C.3 affinity, derived from the family:
  - kinetic, piercing, explosive → PHYSICAL
  - fire, cold, lightning → ELEMENTAL
  - aetheric, entropic, pale → ESOTERIC
  - armour, evasion, ward, life → DEFENCE
  - everything else → UTILITY

  Everything else is NONE. The brief says main-line materials carry a lean, but no line is set yet, so the metals have no lean.
- **Fuel compatibility** (open question 5 default):

  | Fuel | Boosts |
  |---|---|
  | Coal, Coal Coke | metal |
  | Refined Naphtha | alloy |
  | Fluxed Coal, Rime Tar | `magical` |
  | Crude Oil | nothing (it's only processed) |

  No material is tagged `magical` yet. It needs a definition in Phase D.
- **Catalyst:** only Orichalcum is marked `is_catalyst`.

### Material ids

Ids are the snake_case name. The bare-adjective leathers get a `_leather` suffix (`rugged_leather`, `fine_leather`, `pristine_leather`, `hardy_leather`, `nubuck_leather`, `hardened_leather`, `soft_leather`) so the Trophy `hide` stays distinct.

### Trophy grades

Grades use the eight crafted rarity tiers, so a Trophy can be called "Heroic Teeth".

- **Weights at level 0** (`TROPHY_GRADE_WEIGHTS`): 500 / 250 / 120 / 60 / 30 / 12 / 5 / 1.
- **Level lift:** each grade's weight is multiplied by (1 + `TROPHY_LEVEL_BIAS` × level) ^ grade, with a bias of 0.004.

| Monster level | Mean grade | Basic | Grand | Rare | Heroic | Epic | Arcana | Celestial | Divine |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 0.91 | 50.9% | 25.6% | 12.3% | 6.2% | 3.1% | 1.2% | 0.5% | 0.1% |
| 40 | 1.17 | 43.9% | 25.4% | 14.2% | 8.2% | 4.8% | 2.2% | 1.1% | 0.2% |
| 90 | 1.54 | 35.4% | 24.1% | 15.7% | 10.7% | 7.3% | 4.0% | 2.2% | 0.6% |

- **Rarity value by grade** (`TROPHY_GRADE_VALUE`): the middle of each rarity band, 6 / 18.5 / 31.5 / 44 / 56 / 68 / 80.5 / 93.5.

### Damage range profiles

min = avg × (1 − spread × (1 − floor_bias)) and max = avg × (1 + spread × (1 + floor_bias)), where avg = base × avg_mult. The table below is ordered from tightest to widest, and a wider spread always gives a lower average.

| Type | avg_mult | spread | floor_bias | Average | Range at base 100 |
|---|---|---|---|---|---|
| Pale (very tight) | 1.02 | 0.05 | 0 | 102 | 97–107 |
| Kinetic (tight, steady) | 1.00 | 0.10 | 0 | 100 | 90–110 |
| Cold (tight, slightly lower) | 0.97 | 0.12 | 0 | 97 | 85–109 |
| Fire (medium) | 0.95 | 0.25 | 0 | 95 | 71–119 |
| Piercing (medium, high ceiling) | 0.96 | 0.30 | −0.2 | 90 | 61–119 |
| Aetheric (medium-wide) | 0.89 | 0.35 | 0 | 89 | 58–120 |
| Entropic (low floor) | 1.05 | 0.40 | −0.5 | 84 | 42–126 |
| Explosive (wide, high floor) | 0.73 | 0.45 | +0.3 | 83 | 50–116 |
| Lightning (widest, lowest average) | 0.80 | 0.70 | 0 | 80 | 24–136 |

"Entropic grows" isn't modelled; that needs a mechanic over time, not a range.

### Trophy assignments (by enemy kind)

| Kind | Enemies | Trophies |
|---|---|---|
| Humans (Directorate, Unchartered, Freehold, Aether-touched bandit, Synod Vindicator) | 22 | Blood, Hair, Bone |
| Casters (Synod Arcanist, Frost Adept, Exarch; Directorate Adjudicator) | 4 | Blood, Hair, Brain |
| Constructs (golems, Gilded Sentinel, Clockwork Tripod, Element Orb, Sand Globe, Shardling, Fire Golem) | 9 | Core |
| Hollowed (Lurcher, Hush, Remnant, Shambler, Unmade) | 5 | Bone, Ichor, Organ |
| Hollowed others | Ghoul; Crypt Fiend; Abomination | Bone, Teeth, Claws; Ichor, Claws, Bone; Organ, Ichor, Bone |
| Legion | Doom Guard, Dreadknight, Threshold Knight; Dread Matron; Infernal | Horn, Blood, Bone; Horn, Blood, Brain; Horn, Ichor, Scales |
| Orcs | Archer, Blade Dancer, Runt; Grunt | Blood, Hair, Teeth; plus Bone |
| Beasts | Dire Wolf; Crystal Wolf; Boar; Maw Hound | Hide, Teeth, Claws, Blood; Core instead of Blood; Hide, Teeth, Horn, Blood; Hide, Teeth, Organ |
| Maw | Maw-touched Soldier; Maw Gape | Blood, Organ, Teeth; Teeth, Organ, Ichor |
| Bosses | Darkness Dragon; Aurelia; Almighty, Ataras, Xalatath; Lord of the Elements | Scales, Wingspan, Teeth, Claws, Horn, Organ; Wingspan, Core, Brain; Core, Brain, Ichor; Core, Brain |

Enemies built in code without an `EnemyDefinition` drop no Trophies.

## Open questions (defaults used)

1. **Factions.** The new list is in text data (`faction_text.tres`). **No enemy was remapped.** Everything that references an old faction id:
   - **Enemy definitions:**

     | Old faction | Enemies |
     |---|---|
     | `unchartered` | 11 |
     | `refined_aetherial` | 10 |
     | `directorate` | 9 |
     | `hollowed` | 8 |
     | `synod` | 8 |
     | `karvis_legion` | 5 |
     | `orcs` | 4 |
     | `maw` | 3 |
     | `aether_touched` | 2 |
     | `beasts` | 2 |
     | `freeholds` | 1 |

     Only `karvis_legion` and `freeholds` match a new name directly. `directorate` and `synod` are probably The Sovereign Directorate and The Aetheric Synod. I couldn't match the others.
   - **Figment Tree faction forks:** `unchartered`, `hollowed`, `synod` and `directorate` (pack weight and faction Item Rarity).
   - **Code that reads faction ids:** `EnemyTactics`, `creature_type.gd`, `WorldNodes` (world map faction nodes) and `Loot` (`faction_rarity:`).
   - **Perks.** Perks reference enemies, not factions. Their source enemies span every old faction except orcs, beasts, maw and aether_touched. The full list is in `PerkCatalog`'s `sources`.
2. **Material rarity values.** All flat 6.0; see above.
3. **Loss scope.** Phase D.
4. **Stations.** Phase D.
5. **Fuel compatibility.** Default used; see above.

## Conflicts found

- **No conflict that changes behaviour.**
- **Open question 2 versus C.2:** they disagree on whether to set a rarity ladder. I followed C.2: a flat value, no invented order.
- **Old saves.** A save made with Phase A or B (save version 3) has a stash without a Materials tab. I didn't bump the save version or add migration, as the brief asks. Materials in such a stash fall into the first general tab. A fresh stash is correct.
- **Vendors** treat materials like currency and won't buy them. That's fine until the economy pass.

## Files

**Created**

- `data/materials/`:
  - `material_def.gd`, `material_catalog.gd` and `material_text.gd`, each with its `.uid`
  - `material_text.tres`
  - 125 `<id>.tres` material files
- `data/world/faction_text.gd`, its `.uid`, and `faction_text.tres`
- `systems/crafting/Trophies.gd`, `MaterialAffinity.gd` and `DamageRangeProfile.gd`, each with its `.uid`
- `tests/crafting/test_materials.gd`, its `.uid`, and `test_materials.tscn`

**Modified**

- `autoloads/Constants.gd`: affinity weights, Trophy constants and `DAMAGE_RANGE_PROFILES`
- `data/enemies/EnemyDefinition.gd`: `trophies`
- All 63 `data/enemies/definitions/*.tres`: Trophy lists
- `entities/enemies/base/Enemy.gd`: `_maybe_drop_trophy`
- `systems/inventory/SlotInventory.gd`: `Accepts.MATERIAL`
- `systems/inventory/Stash.gd`: the Materials tab and its affinity
- `data/crafting/currency_text.gd`: material names and descriptions
- `entities/pickups/loot_pickup/LootPickup.gd`: Trophy colour
- `ui/icons/IconArt.gd`: material art
- `ui/inventory/InventoryGridView.gd`: slot colour
- `ui/item_card/ItemCard.gd`: badge and colour
- `ui/stash/StashScreen.gd`: tab name
- `tests/inventory/test_inventory.gd`, `tests/v476/test_v476.gd`: the stash now has 4 special tabs
- `DEVELOPMENT.md`: a Materials bullet

**Removed:** nothing.

## Tests

- **New `test_materials`: 77 checks, 0 failures.**
  - All 125 materials load, with the right count per category, names, and file names matching ids.
  - The C.3 affinities, the catalyst and the fuel defaults are set.
  - Trophy keys round-trip, material keys are told apart from currency, and a Trophy's value comes from its grade.
  - Trophies drop only from the enemy's list (400 seeded rolls). An enemy with no list drops none. Every listed Trophy is a real Trophy.
  - The mean grade rises with level (seeded batch of 5,000), and the lift is slight.
  - Every damage type's average and spread match its profile, and a wider spread gives a lower average.
  - Affinities blend correctly.
  - The Materials tab exists, routes correctly, stacks correctly (Trophy grades stay apart) and survives a save round trip.
- **Existing suites, all passing:**
  - test_inventory and test_v476 (each needed the tab count updated)
  - test_inventory_game, test_v460, test_loot, test_currency_shop, test_portal, test_rarity and test_enemy_rarity
- **Not checked on screen:** the material icons, Trophy colours and the Materials tab. That's planned for Phase G, or I can take a screenshot sooner.
