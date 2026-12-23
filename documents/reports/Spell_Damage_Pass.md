# Spell base damage pass (2026-12-22)

Every damaging spell was cast for real at stationary dummies: level 20, baseline character, no gear, no web points, no ailments, unlimited Mana. The old probe divided one hit by cast time plus recovery. That was wrong for anything that ticks, channels or throws several bolts, and recovery actually runs during the cast. `tests/balance/probe_spell_dps` now measures casts.

**Yardstick:** the best bases without gear do 280-376 DPS (melee) and 222-325 (guns and bows). Spells you cast full time should land around 300-500 on one enemy. They sit above weapons because Mana limits them: a level 90 character has 378 base Mana and regains about 19 a second, and most of these spells burn 30-70 a second.

## Changed

| Spell | Base damage, level 1 | Per level | Single-target DPS, level 20 |
|---|---|---|---|
| Thunder Javelin | 25-38 -> 17-25 | 6.7-10.1 -> 4.5-6.7 | 729 -> 543 measured, about 465 over a long fight |
| Blizzard | 9-14 -> 6-9 | 2.4-3.7 -> 1.6-2.4 | 706 -> 470 |

- **Thunder Javelin** is instant, cheap, long range and piercing, and it did about twice a gun's DPS. It was last tuned to 492. A later change to spell growth (x4.5 to x6.1 at level 20) pushed it up.
- **Blizzard** puts every icicle on one enemy when that enemy is alone. Three storms did about 700 DPS and took only 42% of your casting time. The cost: its total damage on a pack drops by a third too, from about 700 to 470.

## Left alone: cast full time

DPS at level 20 on one enemy, then the total on a pack of five.

| Spell | One enemy | Pack of 5 |
|---|---|---|
| Earth's Answer (fully charged) | ~480* | single target |
| Stormcall | 512 | 2,411 |
| Inferno | 475 | 2,304 |
| Shatter (breaking one Chill) | 456 | single target |
| Winter's Eye | 449 | 1,680 |
| Nova | 414 | 2,058 |
| Entropic Decay | 411 | 1,919 |
| Comet | 402 | 1,908 |
| Spark | 364 | 1,186 |
| Reap | 345 | 1,776 |
| Thunder Sweep | 319 | 330 (bolts go in 8 directions) |
| Flame Jets | 277 | 876 |
| Cinder Lance | 271 | pierces a line |
| Corpse Explosion | 204, plus 10% of the corpse's Life | 1,068 |
| Frost Nova | 134 (it's there to Freeze) | 674 |

*Worked out from its hit. The short measuring window read 547-643.

## Left alone: runs while you do something else

| Spell | One enemy | Pack of 5 |
|---|---|---|
| Booming Blade (one swing a second) | 241 on top of the swing | 937 |
| Tornado (3) | 186 | 848 |
| Flame Wall (2) | 163 | 519 |
| Wraith (no Ward consumed) | 124 | 114 |
| Pale Thread | 108 | 106 |
| Invocation of Arach, per spider | 101 | 95 |
| Frost Armor (hit once a second) | 95 | 91 |
| Caltrops | 79 | 370 |
| Thunderstorm | 61 | 318 |
| Linger | 58 | 57 (spreads on death) |
| Black Hole | 38 (its text promises low damage) | 192 |
| Seismic Cry | 24 | 105 |

## Not covered

- Skills (Puncture, Rake, Aether Rebuke) deal the weapon's hit, so spell base damage doesn't apply.
- Reanimate and Restless Dead scale with the monster, not a base damage.
- Arkanus' spells run on their own 10 Mana pool.
- Geared characters weren't measured. Nor were web twists or ailments.
- Single readings vary by roughly 10-15% from crits and the short window.
