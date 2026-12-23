# How much Fate Boards add, and why boards differ so much

2026-12-23. The monster report found that Fate Boards, not gear, close most of the late gap, and that saved boards ranged from almost nothing to x69 damage. This breaks that down.

**Recommendation: make the Aetheric Conduit amulet's Aether grow with item level, and leave the rest of the board alone for now.** Its flat +42 Aether roughly doubles a careful board's damage at levels 10 to 50. **Ruling, 2026-12-23: the Conduit was removed from the game instead, so the rows without the amulet are the ones that apply.**

## What a board is worth

Damage and Life + Ward, as a multiple of the same crafted kit with no board. Average of three builds (plate with greatsword, leathers with bow, robe casting Inferno), three simulated boards each. All boards fit the level's own Aether.

| Level | Typical: damage | Typical: life | Picked: damage | Picked: life | Ideal: damage | Ideal: life |
|---|---|---|---|---|---|---|
| 10 | x1.2 | x1.06 | x2.0 | x1.35 | x3.0 | x1.6 |
| 30 | x1.7 | x1.12 | x3.4 | x1.52 | x6.6 | x1.8 |
| 50 | x2.1 | x1.14 | x5.1 | x1.55 | x11 | x2.1 |
| 70 | x2.2 | x1.12 | x7.5 | x1.50 | x21 | x2.0 |
| 89 | x2.0 | x1.10 | x10 | x1.53 | x31 (13 to 75) | x1.9 |

- **Typical:** the matching Slates out of 100 drops, placed in the order they fell, no Lenses.
- **Picked:** the best matching Slates out of 300 drops, with the best of 40 Lenses.
- **Ideal:** the best out of 2,000 drops at double Item Rarity, with the best of 300 Lenses and one in the Centre Star.

Seconds to kill a plain standard monster at level 89:

| Build | No board | Typical | Picked | Ideal |
|---|---|---|---|---|
| Greatsword | 23 | 15 | 2.0 | 0.7 |
| Bow | 41 | 18 | 3.9 | 1.1 |

For comparison, moving a level 70 kit from Mithril to Tungsten was worth about x1.35.

## Where the spread comes from

**1. Choosing lines, not filling tiles.** At level 89 a picked board has about twice the Slates of a typical one, but five times the damage. Typical boards also stop growing after level 50, because they run out of matching Slates before they run out of Aether.

**2. Many separate multipliers.** No single source is responsible. This is what each one is worth on the simulated level 89 boards. Each figure is the damage lost by removing only that source, so they don't multiply up to the total.

| Source | Picked | Ideal |
|---|---|---|
| Mastery (the "more" damage per tile) | x1.7 to x2.0 | x1.65 to x1.8 |
| Attributes | x1.5 to x1.9 | x1.3 to x2.5 |
| Crit lines | x1.4 to x1.8 | x1.4 to x2.8 |
| % damage lines | x1.1 to x1.35 | x1.2 to x1.4 |
| Attack or cast speed | x1.2 | x1.3 to x1.6 |
| Chain Bonus | x1.2 to x1.3 | x1.2 to x1.3 |

**3. Crit runs away at the very top.** Crit Chance, Critical Strike Multiplier and increased Critical Strike Bonus all multiply each other, so a crit reaches x5 to x10 on ideal boards. If increased Critical Strike Bonus were added instead of multiplied, the best boards would lose 10 to 30% and picked boards 3 to 9%. It's part of the spread, not the cause.

**4. The Aetheric Conduit amulet.** It gives +42 Aether at every level. It still drops from the general gear roll (chests, strongboxes, the Gear Shop) from level 10, at about 1 in 70 items there and 1 in 150 later. A level's own Aether is 28 at level 10 and 186 at level 89.

| Level | Own Aether | With the amulet | Picked board | Picked, with the amulet |
|---|---|---|---|---|
| 10 | 28 | 70 | x2.0 | x3.9 |
| 30 | 68 | 110 | x3.4 | x6.7 |
| 50 | 108 | 150 | x5.1 | x10 |
| 70 | 148 | 190 | x7.5 | x13 |
| 89 | 186 | 228 | x10 | x16 |

**5. The Mana Unique Slates are fine.** The Brimming Edge and The Wellspring Codex add 10 to 65% damage, and boards with one end up close to picked boards without (x12 against x10 at level 89; x23 against x16 with the amulet).

## Your saved boards

Worn with the same crafted kits. All four characters wear an amulet with +42 Aether.

| Character | Slates | Greatsword | Bow | Inferno | Life + Ward |
|---|---|---|---|---|---|
| Artorias, level 29 | 9 | x1.8 | x1.8 | x1.1 | x1.1 |
| Ariamis, level 68 | 10 | x1.1 | x1.1 | x1.2 | x1.0 |
| Zeo, level 79 | 28 | x12 | **x29** | x2.7 | x2.1 to x2.9 |
| Ariamis, level 100 | 30 | x2.0 | x2.2 | **x24** | x1.5 to x1.8 |

- The huge gaps in the last report were mostly boards being tested with weapons they weren't built for. Zeo's is a Piercing board; the level 100 one is Fire.
- Zeo's x29 comes from crit (x2.6), attributes (x2.0), Mastery (x2.0), two copies of The Brimming Edge (x1.4), Chain Bonus and attack speed. A crit deals x10.
- The level 68 board uses 73 Aether and has almost nothing for these builds: it's a Lightning board.

## What I'd do

1. **Conduit: +6 Aether at level 10, rising to +42 at level 89.** That is 20 to 25% extra at every level, still a strong amulet. Existing amulets would keep what they have.
2. **Leave Mastery, Chain Bonus and attributes.** They were built to answer the monster curve, and a focused board does answer it.
3. **Leave crit for now.** If the top end feels silly in play, add increased Critical Strike Bonus to the multiplier instead of multiplying by it.

## What this doesn't cover

- Lines that need a condition aren't counted: damage against Ignited or Staggered, damage at range, penetration, ailments. The level 100 Fire board has a lot of these, so it's stronger than shown.
- Skill webs, skills, bosses, higher monster rarities and Figment Tiers aren't included.
- With only three boards per build, ideal boards vary a lot; repeat runs gave level 89 averages between x21 and x74 for a single build. Typical and picked averages mostly stayed within about 25%.
- The amulet rows add 42 Aether but don't subtract the amulet it would replace.
- Boards were filled one Slate at a time from the centre out. A careful player would do somewhat better, for example by aiming Lenses at Slates.

Rerun with `tests/balance/probe_fate_boards`; the commands are at the top of the script.
