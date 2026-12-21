# Overhaul Draft: Melee Movesets ("2D to 3D" melee)

Status: **draft for review** (2026-12-20). **2026-12-21: pivoted to Vermintide 2 / Darktide-style melee, see section P first; the directional parts below are superseded.** **Section P step 1 built 2026-12-21** (light/heavy chains, Greatsword block and sword readied-parry stances with their chains, directional code removed).
 Built so far: B1 steps 1 (viewmodel FOV)
and 2 (moveset framework: D1, D2, D3, D4, D5 basics, G3 on R), flow F1-F2, named
movesets chosen by style (R1) and the twirl moveset (9a). See DEVELOPMENT.md.
`DEVELOPMENT.md` is the source of truth for what exists today. The motion
reference is `reports/FPS_Melee_Reference_01.md`.

Each proposal has an ID (D1, G3...), so you can rule in short form, for
example "D2 yes, G4 change to...". Everything marked **[proposal]** is
Claude's suggestion and stays unconfirmed until you rule on it.

---

## P. Pivot: Vermintide 2 / Darktide melee (user, 2026-12-21)

**Ruling (firm):** melee should feel like **Vermintide 2 and Warhammer
40,000: Darktide**, keeping stances and movesets but **dropping the
directional combat** (mouse direction picking the swing). This replaces
sections 2 (direction from the mouse), 3 (height), the direction part of
6 (flow) and the directional enemy guards in 7 (E1, E4). Sections 1, 8, 9 and
9a carry over with the changes below.

**What carries over:** every clip authored so far (overhead, rising, both
side cuts, stab, halo cut, pirouettes, smears), the wrist/smoothness work and
its regression test, named movesets chosen by crafting style (R1), the
ability-stance cull (A1/A2), materials tuning moves (R2).
**What goes:** the push/R-special ideas from the first draft, `AttackDirection` and the crosshair arrows, direction-change
flow stacks, "five directions" (D1), directional enemy guards.

### How it plays (Claude's defaults, all **provisional** until you play them)

- **V1 Light chain.** Tap LMB: the weapon's light attacks play in a fixed
  order (e.g. Greatsword: cut from the right, cut from the left, overhead,
  back to the start). Each weapon/moveset has its own 2-4 step chain, so
  learning a weapon means learning its rhythm. Lights are fast, cleave a
  little, stagger little.
- **V2 Heavy chain.** Hold LMB about 0.35 s: a charged heavy attack, released
  when you let go (or automatically at full charge). Heavies have their own
  2-step chain (e.g. Greatsword: wide sweep, then overhead slam). They hit
  harder, cleave more and stagger more.
- **V3 Chain hopping.** A light right after a heavy continues the light chain
  at a set step (usually step 2), so "heavy, light, heavy" is a different
  rotation from "light, light, light". This is where Vermintide's depth comes
  from, and each moveset can wire it differently.
- **V4 RMB holds the stance (ruled, firm, 2026-12-21).** Holding RMB puts the
  weapon in its stance. Every stance has a **defence** and its **own LMB
  chain**:
  - **Defence: block or readied parry**, set by the stance (so by the
    moveset/style). A **block** stance stops hits in front and costs
    Composure per hit. A **readied parry** stance (Dark Messiah style)
    parries the next attack that hits you while it is held, then opens the
    attacker for your follow-up. Without a shield, a weapon only blocks if
    its stance is a block stance.
  - **Stance chain:** LMB while holding RMB plays the stance's own attack
    sequence, different from the plain LMB chain. Example, greatsword block
    stance: block, **pommel smack** (stagger), **rising slash** bottom-left to
    top-right, then a finishing attack.
  - Shields: with a shield in the off hand the stance is the shield block.
- **V5 Out of stance, LMB cleaves** like Vermintide/Darktide (V1-V3): light
  and heavy chains through crowds. The stance is for duels, elites and
  timing; the open chains are for hordes.
- **V6 Parry follow-up.** A successful readied parry opens the attacker; the
  stance chain's first attack right after it counts as the riposte (bonus
  damage, the existing riposte handler).
- **V7 Stance count.** **[provisional]** One stance per moveset; a crafting
  style picks the moveset and so its stance. Ability-like stances (A1)
  become stance chains or their finishers. No R special, no stance-page swap.
- **V8 Movement attacks.** Sprint attack (a lunge), a dodge into an attack
  (a fast quick cut out of the dodge), and the slide/plunge attacks from S1
  stay as proposed.
- **V9 Cleave and stagger.** Every attack has a **cleave budget** (how many
  bodies it passes through, heavier enemies use up more) and a **stagger
  power**. Lights: low cleave, low stagger; sweeping heavies: high cleave;
  overheads/stabs: little cleave, high single-target damage and stagger.
  This replaces the per-direction shape rules (D5) with per-attack ones.
- **V10 Weak spots.** Head hits deal extra damage (Vermintide's headshots).
  We already have the real hit point for blood, so this is cheap to add.
- **V11 Enemies.** Rank-and-file come in hordes that cleaving heavies are
  for; elites have armour that stabs/overheads beat; elites and bosses can
  block, and a heavy or a stance stagger (pommel smack) breaks their block. No directional guards.

### Costs and build order

- Cheap: the chain is a list of the existing `MeleeMove` rows instead of a
  direction lookup; the old 3-hit combo already queues and chains.
- Medium: the RMB stance (block or readied parry; ShieldBlock, Composure and
  the parry handler already do most of it) with its own chain, per-attack
  cleave/stagger.
- New: horde-weight enemy waves and head weak spots.
- Order: (1) light/heavy chains + the RMB stance (greatsword block stance,
  sword readied parry) with stance chains, directional code removed;
  (2) cleave, stagger and weak spots; (3) stances for Katana, Mace, Rapier,
  twirl; (4) remaining weapons; (5) enemy
  blocks and horde tuning.

### Open calls (default in brackets)

- **Q1 Heavy in stance:** holding LMB in stance charges a heavier version of
  the next stance attack [yes], or stance attacks are never charged.
- **Q4 Cost of a readied parry:** held parry drains Composure slowly and
  only covers hits from the front [yes], so it can't be held forever for
  free; or a parry only counts in the first ~0.4 s after pressing RMB.
- **Q2 Stamina:** Composure doubles as stamina [yes] or a separate shield-pip
  bar like Vermintide.
- **Q3 Dodge:** we have a dash. Keep it as the dodge [yes], with a dodge
  attack and a short window where the dash avoids hits.

---

## 0. Rulings so far (user, 2026-12-20)

- **Goal:** melee goes from "2D" to "3D". Where a swing comes from, what height
  it lands at, how you were moving and what the enemy is doing all matter.
  Melee should be interesting to engage in.
- **Stances change how the weapon moves**, not which ability fires. Motion
  values match how hard each move hits.
- **Swing direction comes from mouse movement.**
- **Readable directional guards: elites and bosses.** Normal enemies may use
  parts of it wherever that plays well.
- **RMB engages the stance.**
- **Ability-like stances are cut down.** A few stay, mostly on uniques.
- **The crafting style/recipe shapes the moveset.** Different recipes give
  different moves.

Second round (user, 2026-12-20):

- **D1 ruled:** five directions, as proposed.
- **A1 / A2 ruled:** the cull list stands.
- **R1 ruled (changed):** the moveset belongs to the weapon type. **The
  style swaps which guards the weapon has**, and that is what changes the
  moveset. See R1 below.
- **G3:** you didn't remember what the cut-off "perhaps one of the rapier's"
  meant, so the question is dropped and G1/G3 stand as proposed.

Third round (user, 2026-12-20):

- **R1 ruled again (replaces the above):** **Movesets are their own named
  type, and each crafting style says which moveset its weapon uses.** A weapon
  with no style moveset (uncrafted, or a style that names none) keeps its
  weapon type's default moveset. Built: `StyleDef.moveset`,
  `MovesetCatalog.NAMED`.
- **A twirl moveset** of pirouettes, twirls and slashes for a two-handed
  sword (reference: Dark Souls 3's Milady). Built as the `twirl` moveset on
  the new **Whirling Greatsword** style (see section 9a).
- Side cuts must turn the blade so the edge leads (built: forehand from the
  right, a true backhand from the left).

---

## 1. The moveset table (replaces the stance special cases)

Today `StanceAttack.gd` has 25 hand-coded stance types. Every charged one
plays the same `CHARGED` viewmodel clip, and `stance_animation` is empty on
every stance resource.

- **M1 [proposal]** One data-driven **Moveset** resource per weapon moveset.
  Rows are keyed by **guard x movement state x direction**, and each row is a
  **Move**:
  - the clip (hold, windup, strike, recovery)
  - the motion value (or a min/max with charge stages)
  - the hit shape (arc / line / point / ring) and reach
  - the number of hits and the interval between them
  - the Stance damage multiplier
  - properties: pierce, knockback direction, glance, lift, root, stick-and-rip
- **M2 [proposal]** One generic executor runs any Move. The existing charge
  logic, Composure, parry, aimed critical spots, lunge movement and hitstop are
  reused as they are. Most of the 25 stance types become rows; the few that
  are true abilities move to uniques (Part 8).
- **M3 [proposal]** A missing row falls back to the guard's default Move, so a
  weapon can start with a handful of rows and grow.

## 2. Direction from the mouse

- **D1 [ruled 2026-12-20]** Five directions:
  - **overhead:** mouse moved up
  - **rising:** moved down
  - **cut from the left:** moved right
  - **cut from the right:** moved left
  - **thrust:** no clear movement
- **D2 [proposal]** The direction is read from the mouse movement over the
  **last ~0.12 s before LMB is pressed**, plus the first ~0.08 s of the
  windup. A movement only counts as a direction above a small threshold;
  anything below it is a thrust (or the guard's default).
- **D3 [proposal]** A small direction arrow by the crosshair shows what you
  are about to throw, and it locks at the windup.
- **D4 [proposal]** During the windup the camera turns at ~50% sensitivity, so
  picking a direction doesn't throw off your aim. It returns to full on the
  strike.
- **D5 [proposal]** The direction changes the attack itself, not just the clip:
  - **Horizontal cuts:** wide arc that hits several enemies; **glances** off
    walls and pillars (short recoil, the swing ends early).
  - **Overhead:** narrow and committed; x1.3 Stance damage; knocks down
    normal enemies at full charge.
  - **Rising:** launches light enemies (the existing knock-up reaction);
    good against low targets.
  - **Thrust:** longest reach, narrow line, pierces 1 extra enemy, never
    glances: the move for tight corridors.

**Risk:** the mouse both aims and picks the direction. D2 and D4 are the
answer to that; they need playtesting before more rows get built on top.

## 3. Height

- **H1 [proposal]** Height comes from where the crosshair is on the target
  when the hit lands:
  - **Head:** the existing aimed critical spot.
  - **Body:** the default.
  - **Legs:** a slow for 1.5 s, and +50% Stance damage against
    charging/leaping enemies.
- **H2 [proposal]** Overheads favour the head and rising cuts the legs, so
  direction and height work together, not against each other.

## 4. Movement state picks the move

- **S1 [proposal]** These movement states each pick their own row:
  - **Standing / walking:** the normal directional moves.
  - **Sprint attack:** a lunge (the existing lunge movement), forward
    momentum added, motion value x1.2.
  - **Airborne attack:** a plunge cut down the centre line, motion value
    1.5 + 0.25 per metre fallen, capped at 2.5. The fall is measured from the
    jump's peak.
  - **Slide attack:** a low sweep at leg height (H1 applies automatically).
  - **Backstep attack** (moving backwards): a counter-cut. Faster windup and
    +100% damage if the enemy is mid-swing.
  - **Ledge drop attack** (off a ledge onto an enemy): counts as a plunge with
    the full fall.
- **S2 [proposal]** Crouch has no move of its own for now. Stealth and
  backstab stay as they are until the awareness system lands.

## 5. Guards (RMB)

- **G1 [proposal]** **Holding RMB** puts you in your weapon's guard: a hold
  pose you move in, like the shoulder carry from the reference. While held,
  LMB fires that guard's moves, and charged Moves charge on LMB hold.
  Letting go of RMB returns you to the free stance (normal attacks).
- **G2 [proposal]** Each moveset has **1-2 guards** (the old A/B pairs
  become guards). The guard:
  - changes the default move and how the directions behave
  - sets a **protected zone** (high guard covers head and overheads, low
    guard covers legs and rising cuts), where blocked hits drain Composure
    as the shield does now
  - sets move speed while held (the existing `move_speed_multiplier`)
- **G3 [proposal]** With two guards: **tap R** swaps them, with a short
  transition clip.
- **G4 [proposal]** **Parry stays a press timing.** Pressing RMB just as an
  enemy swing lands parries it (the existing window, with the guard's
  `parry_window_multiplier`).
- **G5 [proposal]** **Shields:** with a shield in the off hand, RMB raises the
  shield as it does today, and the weapon's guard is the one the shield
  allows (a shield + mace has no high guard, for example).

Your three examples as guard rows:

| Weapon | Guard | Move |
|---|---|---|
| Katana | **Sheathed** (blade in the scabbard, hand on the hilt) | Hold LMB to channel (the existing Hidden Strike, up to 3 s, motion value 1.4 -> 4.5); release = a draw-cut in the chosen direction, ~100 ms, then re-sheathe. |
| Mace | **High** (mace raised) | Overhead with **3 charge stages** at 0.5 / 1.1 / 1.8 s; motion value **1.6 / 2.6 / 4.0**, radius **2.2 / 2.8 / 3.5 m**, stage 3 adds the aftershock. Rooted while charging. |
| Rapier | **Shoulder** (blade flat at the shoulder, off hand aiming) | Thrust: opening stab, motion value **1.4**; keep LMB held for quick stabs every **0.12 s at 0.2 each, up to 10**. Each one is its own hit and rolls on-hit chances. |

## 6. Flow

- **F1 [proposal]** Each Move's recovery has a **chain window** (the last 40%).
  An attack in a *different* direction started inside it skips its own windup
  down to the minimum: the follow-through *is* the windup.
- **F2 [proposal]** **Momentum:** each chained change of direction builds 1
  stack (max 3), each giving +8% attack speed and +5% damage. A repeated
  direction or a 1 s gap clears it. A visible pulse on the trail shows the
  stacks.
- **F3 [proposal]** Katana's Flowing Cuts (stance B) is folded into F2 as the
  Katana's stronger version (max 5 stacks), so it isn't a separate mechanic.

## 7. Enemy side

- **E1 [proposal]** **Elites and bosses hold a visible guard**: high, left,
  right or low. They show it with their weapon pose (no icons), and change
  it every few seconds or when hit.
  - An attack into the guard is **blocked**: 25% damage, a glance recoil,
    and it drains *your* Composure a little.
  - An attack into an open side: full damage and **+50% Stance damage**.
- **E2 [proposal]** **Normal enemies have no guard**, but direction still
  matters against them:
  - knockback goes the way the blade moved, into walls, off ledges or into
    other enemies
  - sweeps cleave groups
  - thrusts pierce a line
  - full-charge overheads knock down
- **E3 [proposal]** **Hit reactions match the direction**: a cut from the left
  staggers them to the right, a rising cut lifts them, an overhead buckles
  them. These come out of the clip work already planned for enemies.
- **E4 [proposal]** **Bosses can read you**: if 4 hits in a row come from the
  same direction, their guard moves there. This pushes you to vary your
  attacks, which ties into F2.

## 8. Ability-like stances

- **A1 [ruled 2026-12-20]** These become motion movesets:
  - **Greataxe** Earthquake -> a high-guard 3-stage overhead like the mace,
    but a wider line instead of a ring.
  - **Shock Lance** Discharge -> a lunge thrust that releases a charge on the
    stick.
  - **Whip** Crack -> a long-range rising crack that knocks back.
- **A2 [ruled 2026-12-20]** These move to uniques (removed from the base weapons):
  - Cutlass **Water Slices** (projectiles)
  - Pressure Fist **Pressure Blast**
  - Shock Lance **Repulse**
  - Whip **Entangle**
  - Greataxe **Shatter**
- **A3 [proposal]** A unique can **override one row** of a moveset (e.g. its
  thrust fires Water Slices) or add a guard. That is how uniques carry the
  remaining abilities.

## 9. Crafting: the style decides the moveset

Today there are 9 `StyleDef`s (one placeholder per family). A style picks
the base line and the material slots.

- **R1 [ruled 2026-12-20]** Each **weapon type** owns one moveset, with all
  of the guards that type can ever use. A `StyleDef` gains a **guards** field
  that picks which of those guards (1-2) the crafted weapon gets. Swapping
  guards changes the moveset, since each guard brings its own rows. For
  example, a sword *Duelist* style gets the shoulder guard (the stick-and-rip
  lunge), and an *Executioner* style gets the high guard (the falling cut).
  Both share the sword's free-stance moves.
  - **[proposal]** Every weapon type keeps a **default guard pair**, the ones
    ported from its current A/B stances, for drops and placeholder styles.
- **R2 [proposal]** **Materials tune the moves, they don't replace them.**
  Slot roles map to move properties:
  - the **head/blade** material's weight changes swing speed vs motion value
    (heavy = slower, harder, more Stance damage)
  - the **grip/haft** material changes chain-window length (F1) and parry
    window
  - **fuel** keeps its current role (bonus/conversion)
  - Kept small: about ±15% at the extremes.
- **R3 [proposal]** **Master styles** get a third guard, or a unique row
  (e.g. a Master rapier whose flurry ends in a disarming twist).
- **R4 [proposal]** The crafting screen and the item card show the moveset: the
  guards, plus one line per signature move with its motion value.
- **R5 [proposal]** Enemy-carried gear (Phase E) uses the same styles, so an
  elite's guards come from the moveset its weapon was made with. Their
  movesets and yours share one table.

## 9a. The twirl moveset (built, numbers unconfirmed)

Pirouettes, twirls and slashes for a two-handed sword, given by the
**Whirling Greatsword** style (`moveset = twirl`, makes the greatsword line).
It keeps the Greatsword's guards.

- **T1 Halo cut** (still): the blade swings out left, over the top of the
  view and round to the right (a blade circling the head, seen from inside),
  then a diagonal cut with a steel smear. Windup x1.15, MV x1.1, at least
  40° wide. Motion reference: `reports/FPS_Melee_Reference_02.md`, which
  also proposes W1-W5 (halo guard, low drag guard, sprint lunge, chest rest,
  one-handed release).
- **T2 Pirouette** (left or right): the view stays still; the blade cuts
  across, leaves past one screen edge, comes round under the view and back in
  from the other side for a second pass. It hits all round you: +2 targets,
  MV x0.85, strike x2.4, never glances. Steel smear through the cut.
- **T3** Overhead and rising rows are the standard ones.
- **T4 Longer flow:** up to 5 flow stacks (others 3), so alternating
  pirouettes and twirls keeps speeding up.
- **T5 ruled (user, 2026-12-20):** no forced camera turns, ever; they
  disorient players. The first pirouette turned the view 360° and was
  replaced by the blade-only wrap-around above.

## 10. Animation and build order

The moveset only works if every row has its own readable clip. That makes
this the same project as the animation overhaul.

- **B1 [proposal]** Build order:
  1. **Viewmodel foundation:** a separate viewmodel FOV, framing, no wall
     clipping.
  2. **Moveset framework:** the Move resource, the executor, mouse
     direction (D1-D4) and guards on RMB. The existing stances are ported as
     rows with their current clips, so nothing is lost on day one.
  3. **First weapon end to end:** Blender-authored hold/windup/strike/recovery
     clips for every row. **Suggested: the one-handed sword**, since the
     reference footage is sword play and it covers all five directions.
  4. Your three examples: Katana sheathed, Mace 3-stage, Rapier flurry.
  5. The enemy guards (E1-E4) on one elite and one boss.
  6. Crafting tie-in (R1-R4), then the remaining weapon families in batches.
- **B2** You review each step in play before the next one starts.

## 11. Open questions for you

All four from the first round are answered (Part 0). Everything still
marked **[proposal]** is waiting on a ruling. A short "the rest yes" is
fine, and you can still change any of them in play later.
