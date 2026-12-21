# Melee step 1: chains and RMB stances (2026-12-21)

Section P of `Melee_Moveset_Overhaul.md`: Vermintide 2 / Darktide-style melee
with stances on RMB. Directional combat is removed.

## Controls now

| Input | What happens |
|---|---|
| Tap LMB | Next light attack in the weapon's chain (loops; 0.8 s idle restarts it) |
| Hold LMB 0.3 s | Next heavy attack (starts as the hold is reached) |
| Light right after a heavy | Picks up at light #2, not #1 |
| Hold RMB | The weapon's stance: block or readied parry |
| LMB while holding RMB | The stance's own chain |
| F | Timed parry, unchanged |

## What to try

**Greatsword (or Claymore)**
- Light chain: cut from the right, cut from the left, overhead.
- Heavy chain: wide sweep, overhead slam.
- **High Guard** (RMB): blocks hits from the front, and each block costs Composure. The bar under the crosshair shows it; when it empties your guard breaks.
- Stance chain: pommel smack (big stagger, short reach), rising slash bottom left to top right, finishing slam.

**Shortsword (or Saber, Cutlass)**
- Light chain: cut from the right, cut from the left, thrust.
- Heavy chain: overhead, rising cut.
- **Readied Parry** (RMB): parries every hit from the front while held. Each catch costs 10 Composure, and holding drains it slowly.
- Stance chain: riposte thrust, cut, overhead.
- After any parry, your next swing within 1.2 s hits x1.4.

Every other melee weapon has light and heavy chains but keeps its old RMB
stance for now (Katana, Mace and Rapier get theirs in step 3).

## Judgment calls (unconfirmed, cheap to change)

- The heavy fires when the hold reaches 0.3 s, so there's no charging past that. Vermintide fires on release; that needs a held pose in the arm rig.
- A weapon block costs 1.5x a shield's Composure.
- Readied parry: 10 Composure per catch, plus 5/s while held (the same drain as a raised shield).
- Heavies: x1.5 motion value, x1.5 Stance damage, +1 target. Lights use the old jab timing (x0.6).
- These five weapons lost their old stances: Greatsword Execute and Guard, Cutlass Parry Ready and Water Slices (section 8 already moves Water Slices to a unique), and the Saber and Shortsword pages.
- Halberd: its heavy is now a downward drive with the pole, not the sword overhead, which forced a bad wrist on a pole grip.

## Checks

- `test_movesets`: 38/38. Covers chain order and looping, the lapse restart, the heavy-to-light hop, block and parry stances, the stance chain, the follow-up, glances and the twirl moveset.
- `test_viewmodel_motion`: 204/204. It now plays each chain twice round, back to back, as in play. That caught halberd pops from rest that the old test missed; they are fixed.
- `test_stances` 89/89, `test_combat_feel` 39/39, `test_visceral` 20/20, `test_dual_wield` 27/27.
- Looked at contact sheets of the greatsword stance chain and wide sweep. Not yet played by hand.

## Next (step 2)

Cleave and stagger per attack, and head weak spots.
