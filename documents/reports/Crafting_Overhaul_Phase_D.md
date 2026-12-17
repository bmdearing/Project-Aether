# Crafting Overhaul — Phase D report (Styles, stations, crafting, failure)

Commit **51186e4** on master (pushed). This covers brief sections D.1 to D.9.

## What's in

- **Styles.** `StyleDef` resources live in `data/styles/<id>.tres`, with names in `style_text.tres`. Each has these fields:
  - id, equipment_slot
  - item_kind: the base line it makes
  - slots, as `{role, allowed_categories, share, count_rule}`
  - socket_count, min_level, station, profession

  There are **nine placeholder styles**:

  | Style | Base line | Main slot | Made at |
  |---|---|---|---|
  | Plate | body_armour_line1, armour | metal | Forge |
  | Gambeson | body_armour_line6, armour + evasion | metal, with a leather secondary | Forge |
  | Cloth Robe | body_armour_line5, ward | fabric | Loom |
  | One weapon per family (the step-0 default) | Blade: shortsword_line1<br>Hafted: mace_line1<br>Bow: shortbow_line1<br>Firearm: service_pistol_line1<br>Fist: pressure_fist_line1<br>Caster: staff_line1 | metal; wood for Bow and Caster | Forge |

  A craft uses the best tier of the style's base line at or under the craft level. Weapon styles have no liner slot.
- **Plate's slots** follow the brief:
  - main: Metal or Alloy, share 0.8, `1 + ceil(level/9)` ingots
  - secondary: any fitting material, 0.4
  - liner: Fabric, 0.2
  - trim: any fitting material, 0.2
  - fuel: +0.4 to compatible materials
  - gem sockets follow the base's socket rules
- **Item output.**
  - Stats are the sum of `role_benefits × share × rarity multiplier`. They show on the item as plain lines; nothing is rolled.
  - The item records its tier, rarity score, style and the materials used (for salvage).
  - Gems add benefits and steering but don't count toward rarity.
  - A crafted weapon takes its dominant damage type's range. Materials can push the type; if none do, the base's own type is used.
  - The Orb of Tempering (quality) already scaled base defences and damage, so it's unchanged.
- **Damascus.** The main slot takes a second metal.
  - The ingots are split between the two metals, and each keeps 0.6 of the slot's share and its own lean.
  - Folds (0–5) raise the main layers' benefits (+5% each), cost one more fuel each and raise failure (×1.1 each).
  - Folding needs fuel.
- **Failure.**
  - The chance is the base for the result's tier, × expertise (down to ×0.5 at max), × station (1.0 in the hub), × Master's (×0.7), × folds, then + the soft gate (+15% per expertise level short). It's capped at 95%.
  - Celestial and Divine crafts are refused without the station's Master's upgrade.
  - A failure loses part of the inputs: half of each stack (rounded up) up to Rare, everything from Heroic up. Any input item is destroyed.
  - Rolls are seeded from the plan and a per-character craft counter. Reopening the screen or retrying the same plan gives the same result until something else is crafted.
- **Processing recipes.**

  | Station | Recipes |
  |---|---|
  | Smelter | Steel = Iron + Coal Coke<br>Bronze = Copper + Tin<br>Darksteel = Steel + Abyssium<br>Adamantium (placeholder) = Mithril + Titanium + Fluxed Coal + Orichalcum |
  | Tannery | Rugged = Hide + Salt<br>Fine = Hide + Salt + any Herb<br>Pristine = the same inputs, needs the Tannery's Master's upgrade |
  | Refinery | Crude Oil → Refined Naphtha, plus Rime Tar only with the Condenser |

  Processing never fails. Inputs are taken cheapest first; for example, any grade of Hide counts.
- **Professions and expertise.**
  - There are 8 professions, and expertise runs 0–10.
  - XP comes from crafting: full XP on a success, half on a failure. Tannery work gives Tanner XP.
  - Known styles, XP, upgrades and the craft counter save with the character (`GameState.crafting`).
- **Style recipes.**
  - `StyleRecipe` items drop rarely (0.4% per drop roll) and are picked up on touch.
  - Right-click one in the inventory to learn it.
  - Drop weight is `1 / (1 + min_level/20)`. Every style is min level 1 for now, so the weights are all equal.
- **Salvage.**
  - Each material unit in a crafted item returns on its own roll: 40% + 10% for the station + 2% per expertise level, capped at 70%.
  - Gear that wasn't crafted returns nothing. Uniques can't be salvaged.
  - An item with a Monster Infrequent perk asks for confirmation first, because salvaging destroys the perk.
- **Hub workshop.**
  - A new south-west platform with its own bridge holds 10 stations: Smelter, Refinery, Forge and Anvil, Tannery, Loom, Gem Bench, Engineering Bench, Laboratory, Salvage Station and Extractor.
  - Each station is a placeholder bench with a glowing top. They form a ring, with the bridge side left open.
  - The Recombinator stays where it was; it already has its Gear tab.
- **WorkshopScreen** (functional placeholder; Phase G is the real crafting screen).
  - **Gear stations:** pick a known style, the item level, a material per slot, a Damascus metal and folds, fuel and gems. A live summary shows the score, tier, multiplier, failure chance, what a failure destroys, the materials used, the stats and any error.
  - **Processing stations:** Make 1 / Make 10 buttons.
  - **Salvage:** lists your inventory gear.
  - **Upgrades:** buy buttons for the Master's upgrade and the Condenser.
  - **Dev mode only:** a button that adds 50 of every material to the stash's Materials tab and teaches every style.
- **Extractor:** the station exists but does nothing yet ("isn't working yet"). It's Phase E work.

## Placeholders set (Constants)

| Constant | Value |
|---|---|
| `STYLE_INGOT_LEVEL_STEP` | 9 |
| `FUEL_SHARE_BONUS` | 0.4 (also each style's fuel slot share) |
| `GEM_ENHANCEMENT_SHARE` | 0.2 per gem |
| `DAMASCUS_LAYER_SHARE` | 0.6 |
| `DAMASCUS_MAX_FOLDS` | 5 |
| `DAMASCUS_FOLD_CEILING` | 0.05 |
| `DAMASCUS_FOLD_FUEL` | 1 |
| `DAMASCUS_FOLD_FAILURE` | 0.1 |
| `CRAFT_FAILURE_BASE` | 0 / 5 / 10 / 20 / 30 / 45 / 60 / 75% (from the brief) |
| `CRAFT_FAILURE_CAP` | 0.95 |
| `FAILURE_LOSS_SCOPE` | 0.5 for Basic to Rare, 1.0 from Heroic up (open question 3 default) |
| `STATION_FAILURE_MULT` | 1.0 |
| `MASTER_FAILURE_MULT` | 0.7 (brief) |
| `MASTER_UPGRADE_COST` | 5,000 Gold |
| `CONDENSER_UPGRADE_COST` | 2,000 Gold |
| `EXPERTISE_MAX_LEVEL` | 10 |
| XP to reach level n | 100 × n^1.5 |
| `EXPERTISE_MAX_FAILURE_MULT` | 0.5 (brief) |
| `CRAFT_EXPERTISE_REQUIRED` by tier | 0 / 0 / 1 / 2 / 4 / 6 / 8 / 9 |
| `EXPERTISE_SOFT_GATE` | 0.15 (brief) |
| `CRAFT_XP_BY_TIER` | 10 / 15 / 22 / 32 / 45 / 60 / 80 / 100 |
| `SALVAGE_CHANCE` | 0.4 |
| `SALVAGE_EXPERTISE_BONUS` | 0.02 per level |
| `SALVAGE_STATION_BONUS` | 0.1 |
| `SALVAGE_CAP` | 0.7 (brief) |
| `STYLE_RECIPE_DROP_CHANCE` | 0.004 |
| `STYLE_RECIPE_WEIGHT_FALLOFF` | 20 |

## Judgment calls (please rule)

1. **Materials can't be obtained in normal play yet.** Trophies are the only materials that drop. Nothing drops Salt, ores, fabric or fuel, and the brief gives no recipe for **Coal Coke**, which Steel needs. Until Phase E (enemy gear to salvage) or gathering exists, crafting only works through the Dev button.
2. **New characters know no styles.** That follows "styles are found", but at 0.4% per drop roll, a player could go a long time before they can craft at all. A starter style or two (say Plate and Cloth Robe) would fix that. Your call.
3. **Required expertise comes from the result's tier.** The brief has no per-recipe expertise level, so the soft gate uses the table above.
4. **Master's upgrade and Condenser are bought with Gold** at the station. The brief doesn't say how they're obtained.
5. **Pristine leather.** The brief gives Fine and Pristine the same inputs. I made Pristine need the Tannery's Master's upgrade so the two differ.
6. **Adamantium's recipe is invented** as a placeholder: two metals, a magical fuel and the Orichalcum catalyst.
7. **"Any fitting" material** (secondary and trim): metal, alloy, mineral, stone, wood, leather, fabric or Trophy. Fuel, gems, herbs and crops don't fit.
8. **Crafted weapons change their damage range.** A crafted weapon's min and max come from its damage type's profile around the base's average. A Kinetic shortsword ends up ±10% instead of the base's own spread. That follows the brief, and it changes how crafted weapons roll compared with dropped ones.
9. **How the Damascus ingots are split.** The first metal takes the larger half (rounded up). Each layer keeps its own benefits and lean.
10. **Gems** count at 0.2 share each, and their benefits are scaled by the rarity multiplier too.
11. **Processing recipes never fail** and have no rarity tier.
12. **The workshop is a new hub platform** at the south-west, with its own bridge. To keep the bridge clear, I moved one decorative ruin from the centre platform's west edge to its south edge.

## Conflicts found

- **No conflict that changes behaviour beyond the weapon damage range** (call 8), which the brief asks for.
- **Fuel for magical materials** still points at a "magical" tag that no material has. Fluxed Coal and Rime Tar currently boost nothing.

## Files

**Created**

- `data/styles/`:
  - `style_def.gd`, `style_recipe.gd`, `style_text.gd`
  - `style_text.tres`
  - nine style `.tres` files
- `systems/crafting/`:
  - `StyleCatalog.gd`, `CraftPlan.gd`, `CraftResolver.gd`, `CraftingProgress.gd`
  - `MaterialSource.gd`, `ProcessingRecipes.gd`, `Salvage.gd`
- `entities/interactables/workshop/CraftingStation.gd`
- `ui/workshop/WorkshopScreen.gd`
- `tests/crafting/test_styles.gd` and `test_styles.tscn`
- a `.uid` file for each new script

**Modified**

- `autoloads/Constants.gd`: the Phase D block
- `autoloads/GameState.gd`: `crafting`
- `autoloads/SaveManager.gd`: saves and loads `crafting`
- `data/items/item.gd`: `crafted_style` and `craft_materials`; a StyleRecipe isn't equipment
- `data/items/item_serializer.gd`: the crafted fields and the StyleRecipe class
- `data/items/item_roller.gd`: `base_for_line`
- `entities/enemies/base/Enemy.gd`: the StyleRecipe drop roll
- `entities/pickups/loot_pickup/LootPickup.gd`: recipes are picked up on touch
- `levels/hub/MemoryNexus.gd`: the workshop platform, bridge and stations
- `ui/icons/IconArt.gd`: the recipe icon
- `ui/inventory/InventoryScreen.gd`: right-click to learn a recipe
- `ui/item_card/ItemCard.gd`: the "Style Recipe" subtitle
- `DEVELOPMENT.md`

**Removed:** nothing.

## Tests

- **New `test_styles`: 68 checks, 0 failures.**
  - Plate at level 50 asks for 7 main ingots, and Coal raises the main share to 1.2 but leaves the fabric liner alone.
  - Item stats match a hand-worked example: Armour = 100 × multiplier, Life = 6 × multiplier at score 50. The item becomes Epic and records its materials. Gems don't move the score but do steer.
  - A Damascus main keeps both leans and splits the ingots 4/3. Folds raise the ceiling, the failure chance and the fuel cost. Folds without Damascus are refused.
  - Every tier's failure chance matches the table with max expertise and Master's applied. Rare at expertise 0 is 10% plus a 15% soft gate. A seeded batch of 4,000 rolls lands within 4% of the chance. The same plan and counter roll the same result.
  - Loss scope: a Rare failure loses half (rounded up), and a Heroic failure loses the whole stack. An input item is reported destroyed.
  - Celestial and Divine are refused without the Master's upgrade and allowed with it. Arcana needs no upgrade.
  - Salvage stays at or under the 70% cap.
  - Smelter, Refinery (with and without the Condenser) and Tannery recipes work, including the Pristine refusal.
  - StyleRecipe roll, learn, and save round trips; crafting progress and crafted items survive saves.
  - A crafted weapon's range matches its type's profile, and sockets follow the base's rules.
  - The workshop screen opens at every station, the Dev button works, and a Plate is crafted through the Forge screen.
- **Existing suites, all passing:**
  - test_rarity, test_materials, test_shard, test_items
  - test_inventory, test_inventory_game, test_loot, test_v476, test_v460, test_portal, test_perks
  - test_enemy_rarity failed once on an enemy-AI timing check ("casts a spell"), then passed on two re-runs. It's unrelated to crafting.
- **Hub:** loaded headless, all 10 stations spawn in the planned ring.
- **Not checked on screen:** the workshop platform, the stations and the WorkshopScreen. I haven't looked at them in the game yet. That's planned for Phase G, or I can take a screenshot sooner.
