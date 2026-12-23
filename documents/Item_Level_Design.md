# Item level and tier

2026-12-23. **Ruled** is something you decided. **Default** is my pick, used unless you change it. Both steps are built (see the end). All numbers are provisional.

- **Ruled:** bases are only styles. There is no separate base concept.
- **Ruled:** Grand means a weaker version of gear in general, not early gear. Item level and tier share the power.

This replaces the 2026-12-18 pick that material tier alone decides how big an item's lines are.

## How it worked before

- **Material tier sets the lines.** A Divine flat line (Life, Armour) is about 17 times a Basic one, at any item level.
- **Hidden base tiers set the weapon damage.** A greatsword style is really nine bases, from Crude Greatsword (level 1, 10-15 damage) to Apocalypse Blade (level 91, 147-199). Item level picks one, so damage jumps every 11 levels or so.
- **So Grand reads as early gear.** Its lines are the same size at level 5 and level 95.

## The change

**Item level says how strong gear is for where you are. Tier says how good a make it is.**

1. **A style is the whole item.** The nine steps of a greatsword become one style, on one smooth curve. The names that only mean "stronger" (Crude, Apocalypse) go; the ones that describe a real kind of weapon can stay as styles (below).
2. **Weapon damage and base defence follow item level smoothly.** Default: a line drawn through today's numbers, so level 91 stays at 147-199 and the jumps disappear.
3. **Material lines gain an item level factor, and tier counts for less.** Default: level and tier each carry about half of today's growth. A level 100 Divine item stays as strong as it is now.
4. **Basic and Grand materials keep dropping at every level.** Today monster loot stops giving them around Area Level 40.
5. **Tiers still open up with level.** An Area Level 5 enemy still can't carry Epic.

Flat lines, compared with a level 1 Basic item:

| | Level 1 | Level 30 | Level 60 | Level 100 |
|---|---|---|---|---|
| Grand | 1.2 | 2.4 | 3.5 | 5.1 |
| Rare | 1.5 | 2.9 | 4.4 | 6.3 |
| Epic | - | - | 6.6 | 9.5 |
| Divine | - | - | - | 17.5 |

Today those are 1.5, 2.2, 5.1 and 17.5 at every level.

- **How it plays:** a level 100 Grand sword beats a level 30 Rare one. At the same level, the better make always wins.
- **Why it suits scarcer materials:** you keep up by crafting at your level from common materials, so Epic and above can be a real prize instead of something you need to keep pace.

## Base names that live on as styles

**Ruled:** some of the base names survive as style names, and the list below is approved (2026-12-23).

**The test:** a name stays if it tells you the shape or how it fights. It goes if it only means "stronger" (Crude, War, Titan's, Devastator's, Apocalypse), because item level and tier say that now. Material names (Iron, Leather) go too, since the materials you pick say it.

| Kind | Keepers |
|---|---|
| Daggers | Shiv, Dirk, Stiletto, Poignard, Gut Hook |
| Short blades | Arming Sword, Guard Blade |
| Rapiers | Court Rapier, Parrying Foil, Riposte Foil |
| Sabers and cutlasses | Cavalry Saber, Dueling Saber, Corsair's Cutlass, Serrated Cutlass |
| Katanas | Uchigatana, Tachi |
| Greatswords | Greatsword, Duelist's Greatsword, Charging Blade |
| Axes and mauls | Splitting Axe, Headsman's Axe, Maul |
| Maces | Cudgel, Flanged Mace, Spiked Club, Warhammer |
| Polearms | Barbed Spear, Long Halberd, Reaping Halberd |
| Bows | Volley Longbow, Marksman's Longbow, Skirmisher's Shortbow |
| Rifles and pistols | Service, Marksman's and Suppressor versions |
| Body armour | Padded Coat, Brigandine, Ranger's Coat, Warplate |
| Head, hands, feet | Greathelm, Cowl, Vambraces, Sabatons, Greaves |
| Shields | Parrying Buckler, Pavise, Spiked Shield |

- **Each keeper needs its own reason to exist:** a shape, a moveset or a trait. Two names that play the same become one style.
- **Leftover grand names** (Worldcleaver, Voidfang, Reaper's Toll, Bloodreaper, Moonlit Katana) suit Uniques better than styles.
- **"Grand" is also a base name** (Grand Staff, Grand Wand). Those go, so Grand only ever means the tier.

## What it touches

- About 1,100 generated base files, which every style, enemy kit, drop, 3D model link and saved item points at.
- Gear you already own. **Default:** it keeps its current numbers, and only new items use the new rules.
- Monster balance, which was fitted to today's gear. It needs measuring again afterwards.

## Order of work

1. The level factor, the weaker tier growth and low tiers at every level. This is small, and you can feel it in play.
2. Merging the base tiers into styles. This is the big one, and it's easier once the numbers feel right.

## Step 1, built 2026-12-23

Plate body armour, Armour from its lines, with the same materials before and after:

| | Level 10 | Level 50 | Level 90 | Level 100 |
|---|---|---|---|---|
| Grand, before | 56 | 56 | 56 | 56 |
| Grand, now | 58 | 116 | 174 | 189 |
| On-level material, before | 39 | 129 | 431 | 653 |
| On-level material, now | 49 | 172 | 478 | 647 |

- **On-level flat lines are up about 25-45% in the middle levels.** Weapon damage lines are up about 6-17%. Monsters weren't changed to match.
- **Basic and Grand** are now about a fifth of monster loot at Area Level 90, up from none.
- Alt on an item shows the level multiplier beside part and rarity.
- **To shift the balance:** `LEVEL_MULT_MAX` in Constants for level, `GROWTH` in `tools/crafting/material_parts.py` and `RARITY_MULT_CURVE` for tier.

## Step 2, built 2026-12-23

The 1,126 generated base files are now 149, one per kind of weapon, armour, shield, quiver and pouch. Each has one smooth curve over item level.

Greatsword damage:

| Item level | 1 | 11 | 12 | 40 | 90 | 91 and up |
|---|---|---|---|---|---|---|
| Before | 10-15 | 10-15 | 21-29 | 48-66 | 123-167 | 147-199 |
| Now | 10-15 | 20-28 | 21-29 | 57-78 | 145-196 | 147-199 |

- **No item level got weaker.** The numbers match exactly at each level where an old step began. Between steps, gear is now stronger: about 20% on average over all lines and levels.
- **The Breaker Hatchet had a hole:** it stayed at 11-18 damage from level 14 to 65, then jumped to 59-74. It now climbs evenly.
- **Crafted names** come from the make, the main material and the kind: "Grand Iron Stiletto".
- **The kinds use the approved names** where one fits (Stiletto, Gut Hook, Uchigatana, Warplate, Greathelm). Kinds with no approved name got a plain one (Volt Lance, Resonant Wand). **Default**, yours to rename.
- **Approved names with no kind of their own yet** (Shiv, Poignard, Tachi, Cudgel, Court Rapier, Splitting Axe and others) wait for a style that plays differently.
- **Some armour still gains its bonus line only at level 91**, as before (+11% increased Armor on Warplate).
- **Gear you own** keeps its name and numbers.
- **To tune a kind:** edit the `level_curve` points in its file.
