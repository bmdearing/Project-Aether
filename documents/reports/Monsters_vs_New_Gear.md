# Monsters against the new gear

2026-12-23. Do monsters need changing after item level started driving power and the bases were merged?

**Recommendation: leave monsters as they are.** The new gear is stronger, but it mostly evens out the early and middle levels. Past Area Level 60, gear alone still falls behind monsters.

## How it was measured

The same kits were built with the game from just before both changes and with today's, then worn by a live character with no Fate Board, skills or spells. The opponent is a plain standard monster of the same Area Level: Normal rarity, no armour, no Figment Tier. Each number averages four builds: plate with greatsword, leathers with sword, plate with revolver, leathers with bow.

- **Loot kit:** full sets as monsters carry them, 8-10 random sets per build.
- **Matched kit:** crafted from materials of the usual tier for that level.

## Basic attacks: seconds to kill it

| Area Level | Loot, before | Loot, now | Matched, before | Matched, now |
|---|---|---|---|---|
| 1 | 2.2 | 2.2 | 1.6 | 1.7 |
| 10 | 4.3 | 2.3 | 3.3 | 1.7 |
| 13 | 2.6 | 2.4 | 2.1 | 1.8 |
| 20 | 4.5 | 3.0 | 3.1 | 2.1 |
| 30 | 5.8 | 4.3 | 3.7 | 2.7 |
| 40 | 8.3 | 6.4 | 5.5 | 4.1 |
| 50 | 12.9 | 10.4 | 7.0 | 5.7 |
| 60 | 21.0 | 17.2 | 9.3 | 8.1 |
| 70 | 39 | 30 | 20 | 16 |
| 80 | 68 | 53 | 35 | 28 |
| 89 | 125 | 91 | 34 | 29 |

## Its hits to kill you

| Area Level | Loot, before | Loot, now | Matched, before | Matched, now |
|---|---|---|---|---|
| 10 | 14 | 16 | 20 | 22 |
| 30 | 6.7 | 7.7 | 10 | 11 |
| 50 | 3.9 | 4.7 | 6.1 | 6.7 |
| 70 | 2.0 | 2.5 | 3.3 | 3.6 |
| 89 | 1.0 | 1.3 | 2.5 | 2.7 |

## What it says

- **Damage is up about 10-50% at most levels**, usually 20-35%. The biggest gains (level 10, +90%) are where the old weapon steps left you furthest behind. Right after an old step the gain is about 10%.
- **You survive about 10-20% more hits**, up to 24% in late loot.
- **The bumps are gone.** Before, a monster took longer to kill at level 10 than at level 13. Now the time rises steadily.
- **Gear alone falls behind from about Area Level 60.** That was true before too, and slightly worse.
- **Area Levels 70-80 have a dip.** A matched kit gains only 15% damage and no Life between 60 and 70, because there is no Arcana metal, so the best main metal is still Mithril (Epic). One Arcana metal would close it.

## After adding Tungsten (same day)

Tungsten is an Arcana metal, so matched kits no longer stop at Mithril. The tables above are from before it.

| Area Level | Damage | Seconds to kill | Its hits to kill you |
|---|---|---|---|
| 60 (Mithril, unchanged) | 1,074 | 8.1 | 5.9 |
| 70 | 1,234 -> 1,676 | 16.1 -> 12.0 | 3.6 -> 4.6 |
| 80 | 1,624 -> 2,224 | 27.8 -> 20.5 | 2.5 -> 3.2 |
| 89 (Abyssium, unchanged) | 3,380 | 28.9 | 2.7 |

It stays scarce: Arcana is about 1% of the materials in enemy gear at Area Level 70-90 (up from 0.2-0.4%), still below Epic at 2.5-4%.

## What the Fate Board adds

The same new kits on copies of four of your older saves, next to a character with no board. These boards predate the crafting overhaul, so read them as rough sizes.

| Save | Kit level | Damage | Life and Ward |
|---|---|---|---|
| Artorias, level 29 | 30 | x1.9-2.5 | x1.25-1.36 |
| Ariamis, level 68 (few chains) | 70 | x1.1 | x1.0 |
| Zeo, level 79 | 80 | x13-69 | x3.0-3.8 |
| Ariamis, level 100 | 89 | x2.3-3.4 | x1.7-2.0 |

**The Fate Board decides late-game balance, not gear.** Zeo kills in 1-2 seconds at level 80 what a boardless character needs 28-51 for. Ariamis at 100 is nowhere near that. The spread between boards is worth its own look before touching monster numbers.

## Not covered

- Spells and skills, ailments, combos and head hits.
- Armoured, Elite, Champion and Ascendant monsters, bosses, and the Figment Tier ramp (x7.4 Life at Tier 21).
- Nothing was tried in play. These are calculated from the live character's stats.

Rerun after a balance change with `tests/balance/probe_kit_combat`.
