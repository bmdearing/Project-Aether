# Crafting Overhaul — Phase E report (Drops, enemy gear, infrequents, Slates)

Commit **86b5f1f** on master (pushed). This covers brief sections E.1 to E.4.

## What's in

- **Enemy loadouts** (`EnemyLoadout`).
  - Each enemy carries 1 item, and a second at a chance set by its rarity: Normal 25%, Elite 60%, Champion and Ascendant always. Bosses always carry two.
  - Each item is crafted through the normal Phase D path (`CraftResolver.build_item`) from a random style and materials picked per slot. Its crafted tier comes from those materials, like a player-made item.
  - **Which materials an enemy can use:** a material is "carried" from item level `rarity_value × 0.8`. A level-1 enemy gets the cheapest materials; higher levels open up more valuable ones. If nothing fits a slot, the cheapest material of that category is used.
  - **Better enemies carry better materials.** Enemy rarity adds quality steps (Normal 0, Elite 1, Champion 2, Ascendant 3, Boss +2). Each step tilts material picks toward higher-value materials and lifts Trophy grades.
  - **Trophies in gear:** a slot that takes Trophies uses one of the enemy's own at 35%, graded like a Trophy drop. Gem sockets get a gem at 10% each.
  - The loadout is generated the first time it's needed, normally at death, so it uses the killer's Item Rarity.
- **Drops.** A gear drop roll now gives:
  - a Unique or Mythic when the rarity roll reaches one (unchanged odds), otherwise
  - the next item the enemy carried, with Item Rarity's quality roll on top.

  Once an enemy has dropped everything it carried, further gear rolls give nothing. The number of drop rolls per kill is unchanged.
- **Item Rarity** now:
  - tilts the carried gear's materials toward higher values, so dropped gear lands on higher crafted tiers;
  - lifts Trophy grades (both Trophy drops and Trophies built into gear);
  - still raises the quality roll (the brief's "well-rolled" chance) and the Unique/Mythic odds.
  - It doesn't affect gathered materials yet, because gathering doesn't exist.
- **Monster Infrequents.**
  - An infrequent is now one of the dying enemy's carried items that fits one of its perks; that item gets the perk and leaves the loadout. If no carried item fits, a fresh enemy-style item from a style that fits the perk is made instead. If no style fits (for example rings or amulets), it falls back to a bare base, as before.
  - Its tier comes from its materials. The old Uncommon/Rare roll is gone.
  - Every rate in `MonsterInfrequent.DROP_CHANCE` is multiplied by `MI_RARITY_SCALE` (0.5).
- **Extractor** (workshop station, now working).
  - Pick an infrequent and a target from your inventory. All the infrequent's perks move onto the target as one package, and the infrequent is destroyed. Costs 200 Gold.
  - **Refused before anything happens** if the target would go past 2 perks, a perk doesn't fit the target's slot, or the target is Unique, Mythic or corrupted. A perk both items carry keeps the better roll and counts once.
  - This reverses the addendum's "no extraction" rule, as the brief says.
- **Recombinator** takes two infrequents only. A plain item is refused. The 0.65 keep rule is unchanged.
- **Slates and Lenses share one rarity system.**

  | Rarity | Modifiers | Value luck | Pairing weight |
  |---|---|---|---|
  | Common | 2 | ×1.0 | ×1 |
  | Uncommon | 3 | ×1.75 | ×2 |
  | Rare | 4 | ×2.5 | ×4 |

  - **Value luck** tilts the roll toward better tiers. It stacks with Item Rarity.
  - **Pairing:** a modifier that pairs with one already rolled gets that weight. Two modifiers pair when they share a damage type or a family (life, mana, defence, resistance, crit, speed, ailment, attribute, accuracy, area, minion, and each damage type). The family list is a placeholder in `ModRoller.FAMILIES`.
  - The fixed Main Stat and Random Stat lines on 5+ tile Slates are unchanged and don't count toward the 2–4.
  - Lens Polish and Regrind at the Lenscrafter use the new counts.
- **Common cull.** The Common-drop cull from Area Level 20 now spares gear with a perk or a crafted tier above Basic.

## Placeholders set (Constants)

| Constant | Value |
|---|---|
| `ENEMY_GEAR_SECOND_CHANCE` | Normal 0.25, Elite 0.6, Champion 1, Ascendant 1 (Boss always 1) |
| `ENEMY_GEAR_QUALITY` | 0 / 1 / 2 / 3 steps; `ENEMY_GEAR_BOSS_QUALITY` +2 |
| `ENEMY_GEAR_QUALITY_BIAS` | 0.5 per step (material lean and Trophy Item Rarity) |
| `ENEMY_GEAR_RARITY_BIAS` | 1.0 × (Item Rarity multiplier − 1) |
| `ENEMY_GEAR_VALUE_LEAN` | 4.0 (pick weight = 1 + lean × 4 × value / 100) |
| `ENEMY_GEAR_TROPHY_CHANCE` | 0.35 |
| `ENEMY_GEAR_GEM_CHANCE` | 0.1 per socket |
| `MATERIAL_LEVEL_PER_VALUE` | 0.8 |
| `TROPHY_RARITY_BIAS` | 0.3 |
| `MI_RARITY_SCALE` | 0.5 (brief) |
| `EXTRACT_COST` | 200 Gold |
| `RARITY_MOD_COUNT` | 2 / 3 / 4 |
| `RARITY_VALUE_LUCK` | 1.0 / 1.75 / 2.5 |
| `SLATE_PAIRING` | 1 / 2 / 4 |
| `AFFIX_LIMITS_SLATE`, `AFFIX_LIMITS_LENS` | Common 1+1, Uncommon 2+2, Rare 2+2 (prefix + suffix) |

## Judgment calls (please rule)

1. **Gear drops can run out.** An enemy drops only what it carried, so an enemy with 1–2 items drops at most 1–2 non-unique gear pieces, however many drop rolls it gets. A Boss (5+ rolls) used to drop up to 5 bare bases and now drops 2 crafted ones; the extra rolls only help the Unique/Mythic chance. This matches "drops the gear it carried". If you want more gear from bosses, the fix is a bigger boss loadout.
2. **Item Rarity raises gear rarity indirectly,** through the materials picked, not by bumping the tier after the fact. That way a rarer drop is still honestly made of better materials, and salvaging it returns them.
3. **Infrequents on slots with no style** (rings, amulets, belts, gloves and so on) still come out as bare bases at Basic tier, because only 9 styles exist so far. They'll follow automatically as styles are added.
4. **Extractor price:** 200 Gold, paid at the station. The brief doesn't give a cost.
5. **The Extractor checks slot fit.** A gloves-only perk can't be moved onto body armour. The brief only names the 2-perk cap, but moving a perk onto a slot it can't roll on would let players break the perk table.
6. **Pairing families** are matched on keywords in the stat key (`ModRoller.FAMILIES`). It's quick and covers both pools, but it's coarse; for example "fire_rate" and "fire damage" don't collide because the fire family matches `fire_` only.
7. **Common Slates and Lenses now carry 2 modifiers.** Before this phase they had none. That makes small Slates noticeably stronger than before.
8. **Enemy gear is generated at death,** not at spawn. It isn't visible on the enemy, so this saves building items for enemies nobody kills, and it lets the killer's Item Rarity apply.

## Conflicts found

- **No behaviour conflicts beyond call 1** (gear drops are capped by the loadout), which follows the brief's wording.
- **Leftover in the Lenscrafter:** Polish raises a Lens one rarity and adds the missing modifiers. That still works, but it's now a smaller step (2 → 3 → 4) than before (0 → 1 → 2).

## Files

**Created**

- `systems/loot/EnemyLoadout.gd`
- `systems/crafting/Extractor.gd`
- `tests/crafting/test_drops.gd` and `test_drops.tscn`
- a `.uid` file for each new script

**Modified**

- `autoloads/Constants.gd`: the Phase E block; Slate and Lens affix limits
- `entities/enemies/base/Enemy.gd`: `carried_gear`, `take_carried_gear`, `_gear_drop`; Trophy rolls take Item Rarity; infrequents come from the loadout
- `data/perks/monster_infrequent.gd`: `roll_from`, style-built infrequents, `MI_RARITY_SCALE`
- `systems/crafting/GearRecombinator.gd`: infrequents only
- `systems/crafting/Trophies.gd`: Item Rarity lift on grades
- `systems/loot/Loot.gd`: the cull spares perk and non-Basic gear
- `systems/crafting/ModRoller.gd`: pairing weight, families and pairing rate
- `data/slates/slate_roller.gd`: 2–4 modifiers, value luck, pairing
- `data/items/lens_roller.gd`: the same rarity system; `mod_count`
- `entities/interactables/lenscrafter/Lenscrafter.gd`, `ui/wiki/LensWiki.gd`: the new counts
- `ui/workshop/WorkshopScreen.gd`: the Extractor panel
- `data/styles/style_text.tres`: Extractor description
- `tests/lens/test_lens.gd`, `tests/gear/test_gear_stats.gd`: expectations for the new modifier counts
- `DEVELOPMENT.md`

**Removed:** nothing. (`LensRoller.MODS_BY_RARITY` and `MonsterInfrequent`'s Uncommon/Rare weights were removed in code.)

## Tests

- **New `test_drops`: 31 checks, 0 failures.**
  - **Drop matches carried gear:** every non-unique gear drop is one of the enemy's carried items, each drops once, and the loadout then empties.
  - **Loadouts:** enemies carry 1–2 crafted items with recorded materials; low-level enemies use low-level materials; quality steps raise the average rarity score over a seeded batch.
  - **Item Rarity:** over seeded batches, Item Rarity ×3 raises both the carried gear's average rarity score and the average Trophy grade.
  - **Infrequents:** carry a perk and are built from a style when one fits; rates are scaled by `MI_RARITY_SCALE`; the Recombinator refuses a non-infrequent.
  - **Extraction:**
    - a single perk moves and leaves the source empty;
    - a 2-perk package moves whole;
    - an overflow is refused, and a refused extraction changes nothing;
    - through the screen, the source item leaves the inventory and the Gold is charged.
  - **Slates:** Common, Uncommon and Rare roll exactly 2, 3 and 4 modifiers. Over 400 rolls each, Rare pairs more often and rolls better tiers than Common. Dropped Slates always have 2–4.
  - **Lenses:** each rarity rolls 2, 3 and 4 modifiers.
- **Existing suites, all passing:**
  - test_styles, test_materials, test_rarity, test_shard, test_items
  - test_perks, test_lens, test_gear_stats, test_loot, test_stars
  - test_v1206, test_v460, test_v476, test_inventory_game, test_portal, test_enemy_rarity
- test_lens and test_gear_stats first failed on the old "Common Slates have no modifiers / Lenses have at most 2" expectations; I updated both.
- **Not checked on screen:** the Extractor panel, and real drops in a live game.
