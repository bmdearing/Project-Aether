# FPS melee reference 01: stance motion study

Reference only. Nothing from this footage is copied or shipped; these are
measurements and lessons for our own clips.

- **Source:** the user's `video.mp4` (1280x720, **30 fps**, 2:18). From the HUD
  and quest text it looks like *Dark Messiah of Might and Magic* sword play.
- **Precision:** 30 fps means every timing below is +/- 33 ms (one frame).
- **Method:** ffmpeg contact sheets at 10 fps for each timestamp, then every
  frame (30 fps) around the key moments; the dark 1:20 clip was brightened.

## Design direction (user, 2026-12-20)

- Melee weapons get **stances that change how the weapon moves**, not
  abilities. Abilities stay with caster weapons and the more interesting
  uniques.
- Each move uses a **motion value** (a share of the weapon's damage) that
  matches how hard it hits: a fully charged slam takes a big share, a rapier
  flurry many tiny ones (good for on-hit % procs).
- User examples: Katana Iaido (hold sheathed, strike fast), Mace
  Earthshattering Slam (hold longer, 3 stages), Rapier (opening stab turns
  into a run of quick stabs while held).
- Kicks will not be in the game.

## Breakdown by timestamp

### 0:13-0:15: block, kick, raised slash
| Time | What happens |
|---|---|
| 13.4-13.6 | Block: blade lies **low and horizontal across the screen**, sparks at the contact point; the red damage flash still shows, so the block was only partial. |
| 13.7-13.9 | Kick (reference only): camera dips and tilts, the leg enters frame, enemy is shoved back. |
| 14.1-14.2 | Blade comes up **vertical in the centre** (high guard). |
| 14.3-14.8 | Falls in a wide diagonal arc to the right, ending low right. About **0.7 s**: a slower, heavier cut than the others. |
| 15.0-15.3 | Settles into the low diagonal hold (see next). |

### 0:14-0:17: shoulder stance and stab (the user's favourite)
**Hold (15.3-16.6, about 1.3 s):** hilt at the bottom right (right shoulder),
blade **flat and edge-up**, running diagonally toward the centre-left at
about 30 degrees. The player walks, turns and **takes a hit (15.9-16.3)
without leaving the pose**. It's a carry stance, not a pause.

**Release, frame by frame:**
| Time | Frames | Phase |
|---|---|---|
| 16.633 -> 16.667 | 1 | Anticipation: the grip rises and turns, so the tip lifts. |
| 16.667 -> 16.700 | 1 | Extension: the arm shoots out to the screen centre, tip on the enemy's chest. |
| 16.700 -> 16.900 | 6 (200 ms) | **Stick:** the arm stays extended and the blade stays *in* the target, pushing. |
| 16.933 | 1 | Contact flash and blood. |
| 16.967 -> 17.067 | 3 (100 ms) | **Rip-out:** a cut sweeps from lower left to upper right with a wide translucent smear. |
| 17.1 -> 17.2 | 3 | Settle back to a low horizontal carry. |

Release to settled takes about **0.55 s**, and the strike itself is 1-2 frames.
All the weight comes from the long hold beforehand and the stick afterwards.

### 0:19-0:21: left-shoulder coil, then a cross cut
| Time | What happens |
|---|---|
| 19.4-19.7 | Blade raised on the right, then brought up through the centre. |
| 19.8 | Tipped back over the **left shoulder**. |
| 19.9-20.2 | **Coiled hold, about 0.4 s:** the hand and guard sit at the bottom left, the blade behind the head and off-screen. Only the hand reads, and the threat is the missing blade. |
| 20.2 -> 20.3 | Strike crosses the whole screen in **3 frames or fewer (100 ms or less)**, with blood at contact. |
| 20.4-20.9 | Follow-through carries the bloodied blade up on the right. |
| 20.9-21.4 | It chains straight into a second downward cut. The follow-through *is* the next windup. |

### 0:34-0:37: charging the stab again (the coil, seen clearly)
| Time | What happens |
|---|---|
| 34.9-35.0 | Blade raised vertical at the right edge of the screen. |
| 35.15 | Upright in front of the right shoulder, hilt at chest height. |
| 35.2 | **Off hand reaches forward, open-palmed**: it aims the stab. |
| 35.25-35.3 | Blade rotates down to **horizontal at shoulder height**, hilt by the right shoulder, edge flipped, pointing left and forward along the line of the off-hand arm. |
| 35.35-35.55 | Drawn back further until the right arm and shoulder fill the bottom of the screen. |

Prep to the coiled pose takes about **0.4 s**. Then a skill-point screen flash
interrupts the clip, and the release lands about 37.0-37.3 (blood at 37.3).

### 1:20-1:23: leap and downward slash (brightened)
| Time | What happens |
|---|---|
| 1:21.8-1:22.0 | The camera is high and looking down at the enemies (airborne or on a ledge). A long blade swings down through the right of centre. |
| 1:22.07-1:22.53 | A big dark shape sweeps across the top of the frame: the **arm and weapon raised overhead, right against the camera**. The closeness sells the weight. |
| 1:22.6-1:22.8 | The blade drops **straight down the centre line**, vertical, and holds for about 3 frames as it follows through into the target. Blood hits the wall at 1:22.8. |
| 1:23.07-1:23.33 | A second diagonal downward cut with a large translucent smear trail. |

## What to take from it

1. **Slow, readable holds and windups; near-instant strikes.** Strikes take 1-3
   frames (33-100 ms) here. Our floor is `MIN_STRIKE` 0.1 s and the base is
   `BASE_STRIKE` 0.16 s, so ours run slower than the reference. The fix is to
   put the time into the windup and the hold, and keep the swing itself at
   about 0.1 s.
2. **A stance is a pose you live in.** Each guard has its own silhouette
   (low-diagonal carry, coiled over the left shoulder, flat at the right
   shoulder, raised high) and you move, turn and get hit in it.
3. **The off hand is part of the stance.** It reaches out and aims the stab.
   Our left hand currently sits idle unless it holds an off-hand item.
4. **Stick, then rip.** The thrust stays in the target for about 200 ms, then a
   second motion pulls it out. That gives two natural hit moments: a stab hit
   and a rip hit.
5. **Follow-through chains.** The end of one cut is the windup of the next, so
   strings of attacks flow without returning to idle.
6. **Weapons are big and close.** Blades run off the screen edges, and the arm
   fills the top of the frame on overhead swings. We need the separate
   viewmodel FOV from the overhaul plan for this.
7. **The camera barely moves.** The viewmodel does almost all the work, and the
   camera only moves on the kick and the jump.
8. **Smear trails do a lot of the reading** on 1-3-frame strikes. Our
   `_update_trail` should be tuned toward those wide, short-lived smears.

## How this maps onto our stance system

What exists today (`systems/combat/StanceAttack.gd`,
`data/stance/instances/*.tres`):

- 25 melee stance types and two stances per weapon (RMB), with charge,
  motion value min/max, reach and cooldown all on `MeleeStanceBehavior`.
- **Every charged stance plays the same viewmodel clip**
  (`StanceAttack.POSES` -> `PlayerArmRig.Attack.CHARGED`).
- **`stance_animation` is empty on every stance resource**, so there is no held
  stance pose: entering a stance doesn't change how the weapon is carried.

That's the gap this reference fills. Each stance needs a **hold pose** (a
pose you can move in, with idle breathing), a **charge transition** (into the
coil) and a **release clip** with stick, rip or follow-through. All of these
are authored in Blender, per the overhaul plan.

### The user's three examples

| Weapon | Today | Proposed |
|---|---|---|
| **Katana: Iaido** | `HIDDEN_STRIKE` already behaves this way: hold RMB, charge up to 3 s, motion value 1.4 -> 4.5. | Keep the mechanics. New **sheathed hold pose**: blade in the scabbard at the left hip, right hand on the hilt, off hand on the scabbard, a slight crouch. Release = a draw-cut across the screen in about 100 ms with a long smear, then sheathe again on recovery. |
| **Mace: Earthshattering Slam** | `OVERHEAD_SLAM`: one smooth 0.6 s charge, motion value 1.4 -> 2.4, radius 2.2 m. | **3 stages** at 0.5 / 1.1 / 1.8 s held, with a visible and audible tick per stage and the mace lifting higher each stage. Motion value **1.6 / 2.6 / 4.0**, radius **2.2 / 2.8 / 3.5 m**. Stage 3 adds the aftershock (the existing `AFTERSHOCK_DELAY` hook). Rooted while charging (as now), cooldown 6 s. |
| **Rapier: thrust into flurry** | `CHARGED_THRUST`: one stab, motion value 1.8. | Opening stab, motion value **1.4**; **keep holding** to chain quick stabs every **0.12 s at 0.2 motion value each**, up to 10 (2.0 total). A full flurry totals 3.4 over about 1.6 s. Each stab is its own hit, so it rolls every on-hit chance. Reuses the Flurry hit logic from dual wield. |

These numbers are my proposals and unconfirmed. For scale, a normal thrust
is x1.0 every ~0.92 s (`BASE_WINDUP` + `BASE_STRIKE` + `BASE_RECOVERY`).

### New stance candidates from this footage

- **Shoulder Guard -> Piercing Lunge** (0:14-0:17, 0:34-0:37): hold flat at the
  right shoulder with the off hand aiming; release a lunge stab that sticks
  (hit 1), then rips out (hit 2). Fits a one-handed sword, Greatsword or
  Spear: your call.
- **Left-shoulder coil -> Cross Cut** (0:19-0:21): a coiled hold; the release
  cuts across and its follow-through chains into a second cut.
- **High guard -> Falling Cut** (0:13-0:15): a raised vertical hold that drops
  into a wide diagonal. Slower and heavier.
- **Plunge cut** (1:20-1:23): attacking while airborne becomes a downward cut
  down the centre line. Proposed motion value 1.5 plus 0.25 per metre fallen,
  capped at 2.5. It pairs with the existing ledge climb and verticality.

### Stances that currently read as abilities (for the user to rule on)

Under "stances change motion, abilities belong to casters", these are the
ones that currently fire projectiles or spawn effects. They are possible
candidates for conversion:

- Cutlass A: `WATER_SLICES` (projectiles that gain cold damage).
- Greataxe A/B: `EARTHQUAKE` (spawns a field) and `SHATTER`.
- Pressure Fist A: `PRESSURE_BLAST`.
- Shock Lance A/B: `DISCHARGE` and `REPULSE`.
- Whip A/B: `CRACK` and `ENTANGLE`.

## Next steps

1. Rulings on the numbers and the candidate list above.
2. The overhaul's stage 1 (separate viewmodel FOV and framing), which the big,
   close weapons in this footage depend on.
3. Build one stance end to end in Blender as the test case. My suggestion:
   **Katana Iaido**, since its mechanics already exist and only the motion is
   missing.
