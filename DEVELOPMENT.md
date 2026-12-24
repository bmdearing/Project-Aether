# Project Aether — Development Reference

System-by-system reference for working on the project: what exists, where
it lives, which numbers came from the design docs and which were invented,
and the open design gaps. Godot 4.7.1, GDScript, first-person 3D with an
endgame-first structure (a Hub with a Reality Engine leading into
instanced Figment maps), plus an early open-world Campaign (see
**Campaign world** below). The player-facing overview is
`README.md`.

**Setting.** A fast-paced FPS in a dieselpunk world with Aether magic:
engines, riveted steel, brass and amber gauges, early-20th-century guns and
machines alongside spells. Magic is the old order and diesel industry the
upstart, but magic is still immensely present. The cosmology will matter
later (not designed yet). This was the original plan (user, 2026-12-18) and
replaces the 2026-11-07 "high fantasy, steampunk pulled back" note. Current
models and maps are placeholders; new names, text, UI and assets should fit
the setting.

See **`PATCH_NOTES.md`** for the history of how the project got here — bugs
found and fixed, judgment calls made, reasoning behind non-obvious choices.
This file describes the project as it stands today.

## Design source

`documents/` holds the canonical design docs: `Project_Aether_Master_v3.pdf`
(Unified World & Design Document v3.0) and `Project_Aether_Patch_v3_1.pdf`
(supersedes v3.0 on any conflict — most notably it replaces the Skill System
section: skills come exclusively from loot-dropped Skill Tomes socketed into
weapon slots, not an allocatable node web). Check these before inventing
numbers or resolving a flagged gap — most of the scaffold's constants
(chain bonus tiers, damage type/category mapping,
Trinity Rule archetypes) were pulled from this source and match it exactly.

## What's implemented

**UI style (v4.33; dieselpunk "Dispatch Terminal" everywhere since 2026-12-21)**: every screen, card and HUD widget has one look: blackened steel plates in stepped art-deco frames with brass corner brackets and rivets, brass linework, amber readouts and highlights, and Rajdhani condensed capitals for all text (flavour text is a slanted variant; the old Cinzel/EB Garamond serifs are retired). `ui/theme/TerminalStyle.gd` defines it (colours, `box()`, `frame_rid()`, `header()`, key badges, `gauge()`); `ui/theme/AetherStyle.gd` is the shared toolkit the HUD, shops, stash, stations, cards and wiki draw through, and its old names now hold Terminal values: `GOLD` is brass, `GOLD_BRIGHT` amber, `GLASS`/`IRON`/`IRON_DEEP` steel, `title()`/`serif()` Rajdhani, `corner_ornament()` a bracket and rivet, `section_header()` the Terminal heading. Large panels are `IronPlateBox` (`panel_box()`): a steel plate with the Terminal frame drawn by `TerminalStyle.frame_rid()`. Buttons are flat steel faces (`button_face()`: brass edge on hover, amber with a heavy bottom edge when pressed), slots and recesses use `IRON_DEEP`, menus sit on the `VEIL`, titles are brass capitals. Record screens (the Wiki now; trade ledgers, worker rosters and recipes as they are built) use paper in the steel frame: `parchment_box()` on the frame plus `AetherStyle.ink_tree(content)`, which turns labels into dark ink (`ink()` keeps hue), dark flat panels into stained washes, and leaves buttons and inputs steel. `AETHER` is violet; blue stays only where it means something (Mana, `WARD`, cold, magic mods, rarity). The HUD has a steel console under the orbs and skill plate, with riveted gauge bezels round the Life and Mana globes, resting on the XP bar along the bottom edge. The project theme is `ui/theme/aether_theme.tres` (regenerate with `Godot --headless --path . --script res://tools/build_ui_theme.gd` after changing `build_theme()`). Full-screen menus use `layer = AetherStyle.SCREEN_LAYER` plus `AetherStyle.style_screen(self)`, and the HUD hides while one is open. Tooltips are drawn by the `TooltipFollow` autoload, not Godot's popup (its delay is set out of reach): it reads the hovered control's tooltip every frame, so a tooltip shows at once, swaps the moment the cursor crosses into another slot, follows the cursor and rebuilds every 0.25s to track changes. Controls still supply content through `tooltip_text`/`_get_tooltip()` and `_make_custom_tooltip()`. Scene changes go through the `LoadingScreen` autoload (`LoadingScreen.change_scene(path)`): a threaded load behind a plate with the destination, a tip and a progress bar. `tests/ui_capture/shot.sh` screenshots UI states.

**Player** (`entities/player/Player.gd`): first-person `CharacterBody3D`
(WASD relative to body facing, mouse look, jump, sprint, crouch, slide).
Melee or ranged attack, dispatched automatically by whatever's equipped
in `PRIMARY_WEAPON` (`Weapon.is_ranged`), each a real swept/static
`Area3D` hitbox driving `DamageCalculator`. Parry (`F`) via
`ParryRiposteHandler`. **Riposte** (Souls rules, user 2026-12-23): a parried
melee blow cancels the enemy's action and makes it reel for 1.5 s
(`ComposureComponent.open_riposte()`, `OPENING_SEC`; `Enemy._play_reeling()`
plays the parried/stagger clip, or leans the model back if it has none) and
knocks it back a step. A Composure break opens the same window. Bosses and
unstoppable enemies open only on a break; a deflected projectile opens
nothing. While it reels, a **tap** of attack up close starts the riposte at the
press (`PlayerMeleeAttack._try_riposte()`: visceral lock, invulnerable, 1.4x
motion value and the 1.5x broken bonus). A **held** (heavy) attack is always
an ordinary hit, and an ordinary melee hit uses the opening up. A swing under
way or queued, or a press begun before the opening, never becomes a riposte. The
Broken state's own 1.5x damage bonus still lasts 4 s.
**Visceral gate** (2026-12-18): Riposte and Backstab only when the target is
within 1.5 m past its body and under the crosshair
(`PlayerMeleeAttack.lined_up_for_visceral()`); otherwise a normal hit.
**Backstab** (user 2026-12-23): a fresh tap close behind a rank-and-file enemy
(`_try_backstab()`), for a Riposte's damage; held, charged, remembered and
mid-combo swings into the back are ordinary hits. A red diamond
round the crosshair marks a lined-up visceral. **Counter damage** (2026-08-30, user request, exact wording): melee-
attacking an enemy while ITS OWN attack is mid-swing (`EnemyMeleeAttack`/
`EnemyRangedAttack.is_attacking()` - Telegraph-or-Strike / Windup) instead
deals a flat +15% bonus, a separate, smaller bonus than Riposte's -
`EventBus.counter_hit` fires alongside the normal hit rather than
replacing it. Health/Ward/Mana
resource components.

**First-person viewmodel** (`entities/player/player_arm/PlayerArmRig.gd`,
`entities/player/viewmodel/WeaponModelLibrary.gd`, v4.24): every weapon
type has a model (pack FBX or built from primitives), gripped at a handle
position measured from the mesh. Gloved hands and sleeves; two-handers
put the second hand on a second grip, off-hand shields/foci sit in the
left hand, gauntlets show both fists. Poses are hand position + tip
direction + face direction; attack clips are keyframed per weapon family
(light/heavy/charged) and timed to `PlayerMeleeAttack`'s phases. Ranged
gets recoil, muzzle flash, reload and a live bowstring; spells get a cast
gesture. A procedural layer adds mouse sway, walk bob, sprint tuck,
landing dip and equip raise. The shield model only rises while
`ShieldBlock.is_raised`. `tests/viewmodel/capture_viewmodel.tscn` renders
contact sheets of animations for review (needs a window; `grid.sh` takes an
optional world FOV and `cel`, and a `wall` mode).

**Viewmodel FOV** (`ViewmodelMaterials.gd`, 2026-12-20): the rig draws at a
fixed 80° FOV whatever the FOV setting, dash/visceral kicks or zooms, and
in front of the world, so walls never cut through it. Every material under
the rig is swapped for a copy with `fov_override`/`z_clip_scale`; custom
shaders get the same through `shaders/viewmodel.gdshaderinc` (cel twins
and `spell_hand_charge` include it). Viewmodel geometry is on render layer
18 (the minimap and map cameras cull it) and casts no shadows. Muzzle and
weapon-tip world positions are mapped with `ViewmodelMaterials.to_world()`
so shots and FX leave from where the weapon shows on screen. Facing a wall
closer than 0.85 m lowers and tucks the weapon (not while swinging or
aiming).

**Wrists and smooth motion** (`ViewmodelArms.gd`, `PlayerArmRig.gd`,
2026-12-21): clips aim the weapon freely; the solver keeps a wrist a person
has, and nothing in it may jump between frames. While a melee swing plays,
`grip` holds slide the handle diagonally across the palm (`GRIP_DIAGONAL`
40°, index knuckle to heel, as a real sword grip; `grip_tilt` eased per
hand by the rig) so a thrust can point along the forearm; at rest it runs
straight across, which reads as a held grip (user: the diagonal at rest
looked like the hand was not holding the mace). `limit_wrist` (called by
`PlayerArmRig._limit_wrist` before the off hand copies the main hand) turns
the item about the fist only to keep the bend within `WRIST_MAX` (55°); the
hand's roll round the handle moves the hand, never the weapon, and fades
out when the forearm lines up with the handle. The forearm's share of the
twist is `2 atan(FOREARM_TWIST tan(t/2))`, which takes the whole turn at
±180° instead of flipping. Clip keys blend whole orientations
(`Track.sample`: quaternion cubic for the roll, the authored tip path kept),
so a blade can never flip its facing between keys. Tried and removed the
same day: an elbow swing to absorb twist, and twist/correction carried
between frames (each traded one pop for another). **Regression guard:**
`tests/viewmodel/test_viewmodel_motion.tscn` (headless) plays every moveset
swing on nine melee setups and fails on a wrist past 63° or a weapon/forearm
pop; run it after any rig, clip or solver change. Authoring tools:
`probe_wrists.tscn` (worst bend per clip, limit off>on), `probe_jitter.tscn`
(per-frame jumps), `probe_pose_search.tscn` (wrist-friendly tip/face pairs
for a hand offset); `grid.sh` takes sample times as a 7th arg.

**Gun models** (2026-12-23, `tools/blender/build_guns.py`): one model for each
of the ten gun types, shaped after the Engineering Bench drawings. Gunmaker and
parts do not change the model. Each gun has a small brass gauge on its left
side that takes the damage-type colour. Aim poses expect the sights at 0.106 m
above the trigger hand on pistols, 0.118 on long guns and 0.2 on the Machine Gun.

**Caster weapon models** (2026-12-23, `tools/blender/build_casters.py`): Staff,
Wand, Spell Gauntlet (and its left), Rod, Tome, Grimoire, Talisman and Fetish.
Only the models are new; what they do is unchanged. Their stones use the
`accent_gem` material, which `WeaponModelLibrary` gives the damage-type colour
with light on its facets, where plain `accent` stays a flat glow.

**Two-hander and polearm models** (2026-12-23, `tools/blender/build_twohand.py`):
Greataxe, Maul, Spear, Shock Lance (the design doc's Volt Lance) and Halberd,
shaped for their planned movesets Fell, Quake, Reach, Discharge and Reap. Only
the models are built; the weapons still use their current swings and stances.
The lance's cell and ring use `accent`, so they take the damage-type colour.

**Other one-handed melee models** (2026-12-23, `tools/blender/build_onehand.py`):
Cutlass, Dagger, Athame, Mace and War Pick in the same approved look. The
Athame's blade line and pommel stone use the `accent` material, so they take the
weapon's damage-type colour.

**One-handed sword models** (2026-12-23, `tools/blender/build_swords.py`,
on the greatsword builder's shaders, geometry and bake): Shortsword, Gladius,
Saber, Katana, Rapier, Estoc. The Shortsword, Saber, Katana and Rapier types
hold theirs now. The Gladius and Estoc wait in the manifest for sword recipes
that name them as a `shape`; one-handed swords have no recipes yet.

**Weapon recipes** (2026-12-23, greatswords only so far; design in
`documents/Weapon_Movesets_Design.md`): one weapon type, and the recipe picks
its shape, moveset and trait. A recipe is a `StyleDef` with a `weapon_group`
(`shape`, `moveset`, `trait_stat`, `trait_value`). `WeaponRecipe`
(`data/weapons/weapon_recipe.gd`) reads them for a weapon and holds what each
shape does (`SHAPES`: damage, swing time, reach). It loads styles by path: it
and `WeaponModelLibrary` must not name `StyleCatalog`, `StyleDef` or
`WeaponStance` (script load cycle).
- **Greatswords:** Claymore, Crushing and Sundering Claymore (guard), Headsman's
  Claymore (cleave), Zweihander (montante), Warden's Zweihander (guard), Flamberge
  (halfsword), Malice (`whirling_greatsword`, twirl, the old model).
- **Crafted** ones carry `crafted_style`; **looted** ones carry `Weapon.recipe`,
  stamped by `ItemRoller.roll` and `EnemyLoadout`. A group's `weight`s sum to 1,
  so it drops recipes about as often as one style.
- **Merged lines:** `ItemRoller.RECIPE_LINES` rolls every greatsword and claymore
  line as `greatsword_line1` plus a recipe. The "Claymore" weapon type is gone;
  `ItemSerializer` turns old ones into Greatswords (damage x1.16) on load.
- **Shown** by name over the weapon type in the item card's header, and on the crafting
  screen and wiki. Item cards don't describe stances; the Behaviors tab does.
  `tests/ui_capture/capture_recipes.tscn` shoots the cards.

**Greatsword models** (2026-12-23, `tools/blender/build_greatswords.py`):
Claymore, Zweihander, Flamberge, picked by the recipe's shape
(`WeaponModelLibrary.PLAIN_MODELS` when there is none). The baked guard rig
carries the Claymore or Zweihander through `GuardedView.mount`, which needs grips
at 0 and -0.12 m and the point at 1.02 m (its `blade_tip` bone). The Flamberge's
bound ricasso has a `halfsword_grip` marker (0.21 m) for the leading hand, lifted
into the model's metadata but not used by a clip yet. Each sword is one mesh with
a baked 1024 atlas. Hold one without its recipe: `capture_viewmodel` type
`Greatsword#Flamberge@whirling_greatsword`.

**Melee movesets** (`systems/combat/moveset/`, 2026-12-21, section P of
`documents/Melee_Moveset_Overhaul.md`, Vermintide 2 / Darktide style; the
2026-12-20 mouse-direction version is gone): with one melee weapon in the
main hand, **tap LMB** plays the weapon's **light chain** and **hold LMB**
(`Player.HEAVY_HOLD_THRESHOLD` 0.3 s; the heavy starts as the hold crosses
it) its **heavy chain**. Each chain plays in order and loops; `CHAIN_WINDOW`
(0.8 s idle) restarts both; a light right after a heavy picks up at
`MeleeMoveset.light_after_heavy` (1). A press at any point in a chain swing is remembered and starts the next attack once 40% of the recovery has played (`CHAIN_CANCEL_SHARE`). A **dash cancels a swing at any point** (`PlayerMeleeAttack.cancel_attack()`: hit sweep off, remembered presses dropped, the weapon eases back to rest via `PlayerArmRig.cancel_swing()`), and no swing can start mid-dash, so a dash never carries a live hit (user ruling 2026-12-21: dodging rewards safety, not damage). Stance releases (lunges, flurries) still play out. First-person swings can also be solved from intent: `SwingSpecs.gd` describes a swing (hand positions per key, which part leads, blade hidden or shown, arms allowed to cross), and `tests/viewmodel/swing_solver.tscn` searches blade directions on the real arm rig, turning each wrist toward its elbow (`ViewmodelArms.hand_roll` near zero) and scoring wrist bend, the handle seen between the hands, the lead part aimed at a face 1 m out, arms clear of the screen centre, and continuity; it writes `SolvedClips.gd`. The pommel smack is the first solved clip (`PlayerArmRig.POMMEL := SolvedClips.POMMEL`); key `lead: "motion"` points the lead part along the hands' path (a hammer blow). A move with `one_hand` lets the left hand off a two-hander from mid-windup until late in the recovery (`PlayerArmRig._release_curve`; spec keys say `one_hand` so the solver skips the left wrist and grip checks); `elbow_out` swings the right elbow out to the side over the first half of the strike (`HOOK_POLE`, with `ViewmodelArms.elbow_down`/`elbow_follow` relaxed per side), faded wherever that pole runs along the arm and rate-limited, since a pole that flips or lines up with the arm snaps the forearm. Lights use the JAB timing/motion
(x0.6), heavies x1.0 with `MovesetCatalog.HEAVY_MOTION` 1.5, x1.5 Stance
damage, +1 target. `MovesetCatalog` builds the chains per viewmodel family
from `PlayerArmRig.MOVE_CLIPS` (heavy family, e.g. Greatsword: lights cut
from the right, cut from the left, overhead; heavies wide sweep, overhead
slam). `MeleeMove` keeps the clip, shape and effect fields; `side` (1 from
the right, -1 from the left) decides glances and which way a cut shoves.
**RMB stance** (`MeleeStance`, `MovesetCatalog.STANCES`, step 1: Greatsword
and Claymore "High Guard" = block; Shortsword, Saber, Cutlass "Readied
Parry"): holding RMB enters it (`WeaponStance.melee_stance()`; the old
`StanceBehavior` is skipped and pages don't apply). A **block** stance sets
`ShieldBlock.weapon_guard`: hits from the front (75°) are blocked like a
shield at `WEAPON_BLOCK_COST` 1.5x the Composure (no Retaliation). A
**readied parry** sets `ShieldBlock.parry_ready`: `ParryRiposteHandler`
parries any hit from the front (`READY_PARRY_COST` 10 Composure each). Both
drain Composure while held, drop while swinging, and break on empty Composure
(guard break, stance exits); the Composure bar shows. **LMB in stance** plays
the stance's own chain (High Guard: pommel smack `POMMEL` (solved by the swing solver, read off every frame of the user's Kingdom Come 2 clip, 5.62-6.30 s: the left hand lets go at once (`MeleeMove.one_hand`), the right arm whips the sword out to the lower right, the fist waits off the right edge, then the fist drops low on the right with the handle aimed at the target and shoves the pommel up and in to eye level (user's second KCD clip): crossguard upright, blade up and to the right, forearm rising from the bottom-right corner (spec keys `square` and `tip`). PLACEHOLDER: not approved, to be redone with a pose editor; the left hand returns late in the recovery; windup x0.8, strike x0.4 length, `MeleeMove.impact` 2 = double hit pause and camera jolt) x3 Stance damage,
rising slash bottom-left to top-right, finishing slam; Readied Parry: riposte
thrust, cut, overhead), restarting each time RMB is held. Any successful
parry makes the next swing within 1.2 s a follow-up (x1.4,
`PARRY_FOLLOWUP_*`). Weapons not in `STANCES` keep their old RMB stances.
**Named movesets** (R1): a crafting style can name one (`StyleDef.moveset`,
`MovesetCatalog.NAMED`), replacing the type's chains; `twirl` keeps the type's stance.
`cleave` (long cuts and full sweeps, blocks at 1.35x Composure) and `halfsword` (short
cuts and thrusts, a parry stance whose thrusts ignore Armour) bring their own stance and
play shared swings until they have their own clips.
`twirl` (Malice, style id `whirling_greatsword`): lights cut right, cut left, Halo cut; heavies
the two Pirouettes (blade round the view twice, hits all round). Moves never
turn the player's view (user ruling 2026-12-20). Halberd and staff move
clips are shifted forward (`MOVE_RECENTRE`) and their heavy is the pole's
own `POLE_DRIVE` (the sword overhead twisted a pole grip). `trail` leaves a
steel smear. Motion reference: `documents/reports/FPS_Melee_Reference_02.md`.
`tests/combat/test_movesets.tscn`; `test_viewmodel_motion` plays every chain
twice round, back to back; `capture_viewmodel` takes
`swing:<light|heavy|stance>[:step]`.

**Three distinct melee attacks** (Implementation Brief v3.3 Section 2,
2026-08-31, merged into this existing system rather than a rewrite - see
the flagged gap below): light jab (LMB tap, released under 0.6s hold,
motion value x0.6, a quicker swing), standard thrust (LMB held >=0.6s
then released, x1.0 - the same power/timing every attack already had
before the brief), and charged thrust (stance + LMB press, x1.8,
unchanged mechanically from the pre-brief "special attack," just renamed
- see Weapon Stance below). All three multipliers apply on top of the
existing per-weapon `WEAPON_TYPE_MOTION_VALUE` base. Replaces the old
combo-index cycling (`WEAPON_TYPE_COMBO_POSES`, repeated presses rotating
through a weapon's pose list) - the brief explicitly doesn't want a combo
system, so each weapon's former pose list is now a FIXED pose per attack
type instead (`WEAPON_TYPE_JAB_POSE`/`WEAPON_TYPE_THRUST_POSE` - Greatsword's
two sweeps still exist, one's just always the jab and the other's always
the thrust now, no alternation). Swing timing/arc size are both per-weapon-type
(`WEAPON_TYPE_SWING_DURATION_MULT`/`WEAPON_TYPE_SWING_INTENSITY` in
`PlayerMeleeAttack.gd`) - a Greatsword swings ~2.4x slower with a ~1.3x
bigger arc than the baseline, Dagger/Rapier/Gauntlet close to baseline
with tighter arcs. Every phase has a floor (`MIN_WINDUP`/`MIN_STRIKE`/
`MIN_RECOVERY`) that attack speed can't go below. Hits land only in the
back 40% of Strike (`STRIKE_CONTACT_START`), when the blade is crossing
the screen; impact (hitstop length, camera kick, enemy knockback, the
forward lunge) scales with `_swing_weight()`. Enemies flash white and get
shoved on every hit (`Enemy.flash_hit()`/`apply_knockback()`, bosses take
a quarter of the shove). Idle sway/bob, the
right-click stance/moveset "engine" in full, kicks, and sword/dagger/
cast-specific animations are all still future work - this is the rig
plus the melee swing riding on it, not a complete animation system.

**Raised shield** (`systems/combat/ShieldBlock.gd`, v4.26): with a shield
equipped and the inventory Behaviors tab on "Raise Shield" (the default),
RMB raises the shield instead of the weapon stance. Frontal hits are
negated and drain player Composure (bar under the crosshair, `ComposureBar`);
empty Composure breaks the guard with a 1 s `guard_break` stun. Stance names
and descriptions for the Behaviors tab and HUD live in `data/stance/StanceInfo.gd`.

**Charged stance attacks** (`systems/combat/StanceAttack.gd`, v4.27): in
stance, hold LMB to charge the active page's `MeleeStanceBehavior` and
release to fire. Rapier, Spear, Greatsword, Mace, Shock Lance, Pressure Fist
and Whip have their Stance A built; all tuning lives on the behavior
resources' "Charged attack" fields. Stances without one keep the instant
special.

**Caster stances** (`systems/combat/CasterStance.gd`, v4.31): conduits
replace the weapon stance - Spell Library (keys 1-4 cast the Stance Page,
loadout slots 5-8), Unleash, Stance Buff, Mana Stars and Battlemage, from
each conduit line's `conduit_stance_type`, `spell_page_modifier` and
`stance_buff`. Wands fire bolts on LMB; Rods are passive.

**Ranged aim stances** (v4.30): one `RangedStanceBehavior` per ranged
weapon type (`data/stance/instances/ranged_*.tres`, Patch v3.4 table),
applied by `PlayerRangedAttack` while RMB aims. Shortbow and Longbow have a
second page.

**Instant stances** (v4.29): Water Slices, Sweep, Armor Pierce, Hooking
Strike, Entangle, Repulse, Slice and Dice and Stealth fire on the LMB press
in stance (`StanceAttack.try_instant()`), tuned by the behavior's
"Instant stance" fields. Stealth also scales enemy detection
(`Enemy._detection_range()`).

**Held stances** (`systems/combat/StanceDefense.gd`, v4.28): Guard,
Fortify, Phalanx and Brace apply while RMB holds the stance, from the
behavior's "Held stance" fields. The parry stances use
`parry_window_multiplier` in `ParryRiposteHandler`.

**Weapon stance** (`systems/combat/WeaponStance.gd`, hold Right Mouse,
2026-08-30 user request): preps a per-weapon special. Melee holds a
dedicated `PoseSet.GUARD` - small, mostly rest-adjacent, always played at
intensity 1.0 regardless of weapon - while held, so the weapon stays
clearly visible and forward-facing (a first version reused the special
attack's own big windup pose at an even further boosted intensity, which
swung the sword/arm ~114 degrees around the shoulder and off past the
edge of the screen - user report, fixed by giving stance its own much
smaller pose entirely rather than reusing an attack pose at any scale).
Pressing Attack while active fires `PlayerMeleeAttack.try_charged_thrust()`
(renamed from `try_special_attack()`, 2026-08-31, same mechanic) instead
of a normal swing - a bigger, slower, harder-hitting version of
the swing (1.8x motion value, 1.4x duration, 1.1x arc) using a
weapon-specific pose (`WEAPON_TYPE_SPECIAL_POSE`): Greatsword gets an
exaggerated horizontal `BIG_SWEEP`, Dagger gets a `DASH_THRUST` that also
fires a real forward `Player.try_special_dash()` (sharing the same
dash state/cooldown as the Shift-tap dash, not a separate free resource)
before the stab lands. Ranged weapons aim instead - the camera FOV zooms
in while held, and firing while aimed deals 1.4x damage (no
spread/accuracy system exists to tighten instead). `StanceComponent.gd`
is unrelated - that's an enemy poise/posture bar, not this.

**StanceBehavior** (`data/stance/StanceBehavior.gd`, Implementation Brief
v3.3 Section 4, 2026-08-31): per-weapon-type stance tuning - a move speed
multiplier while stance is active (new: `WeaponStance.get_move_speed_
multiplier()`, now folded into `Player._effective_speed()`) and a parry
window multiplier (new: `ParryRiposteHandler.start_parry_window()` reads
it - only the window DURATION changes, not parry's damage/Ward restore/
Composure effects). Resolved by the active weapon's `weapon_type` from a
dir-scanned `data/stance/instances/`. Only `rapier_stance.tres` exists
(0.8x move speed, 1.5x parry window) - every other weapon type falls back
to a hardcoded 0.75x move speed and an unwidened parry window, per the
brief's own explicit scope (no other weapon types get one yet).

**Gear lines** (2026-12-23): each weapon, armour, shield, quiver and pouch
line is one file, `data/<weapons|armor|shields|items>/instances/<line>.tres`
(`greatsword_line1.tres`), holding its numbers at item level 1.
`Item.level_curve` (property -> (item level, value) points) takes damage,
defences, block and a quiver's implicit up from there in straight lines, and
`late_affixes` join from `late_level` (91 on the finest armour).
`ItemRoller.base_for_line(line, level)` / `at_level(base, level)` return the
item at a level; results are cached and shared, so duplicate before changing
one. To tune a line, edit its curve points. There are no per-tier files:
gear saved with an old `gen_*` id keeps its own numbers and finds its line by
`base_line_id`. Crafts are named by tier, main material and kind
(`CraftResolver.item_name`, "Grand Iron Stiletto"). The line generators in
`tools/generate_*_line*.gd` and `generate_base_types.gd` still write the old
tier files: don't run them.

**Weapon base types** (`data/weapons/instances/*.tres`, dynamically
scanned by `ItemRoller.BASE_ITEM_DIRS` for loot drops/Gear Shop stock -
no other registration needed to make a new one obtainable): Greatsword
(two-handed), Dagger, Service Pistol (ranged), and four more added
2026-08-30 - Rapier (fast/light, a pure thruster - always plays
`DASH_THRUST`, the "real" owner of that pose now that a Rapier item
exists), Bow (ranged, two-handed, real model, its own `BOW_RELEASE`
draw-and-loose fire animation), Staff (two-handed, its own `TWIRL_RIGHT`/
`TWIRL_LEFT` wrist-driven combo - not a shoulder-driven cleave like
Greatsword - and reuses `BIG_SWEEP` for its special), and **Gauntlet**
(the fastest weapon in the game, always `JAB`s - an elbow-extension-
driven punch, not a blade-swing pose at all - and doubles as this
project's first conduit-flavored weapon: Aetheric damage instead of
Kinetic, and a `flat_intellect` implicit instead of crit chance, so
equipping it both hits harder for its own damage type AND raises the
Intellect that scales spells - through the existing generic
`flat_<stat>` affix system, which already sums from whichever weapon
slot an item sits in, no new "conduit" mechanic needed). Every melee type
now has a genuinely distinct swing/punch/thrust pose, not just a scaled
copy of another weapon's motion (`PlayerMeleeAttack.
WEAPON_TYPE_JAB_POSE`/`WEAPON_TYPE_THRUST_POSE`/`WEAPON_TYPE_SPECIAL_POSE`),
and ranged weapons
finally have a fire-reaction animation too (`PlayerRangedAttack.
_play_fire_animation()`, cosmetic only - doesn't touch the instant-fire
timing). Real 3D models exist for Greatsword/Dagger/Bow/Staff
(`Player.WEAPON_MODEL_SCENES`, from the same purchased low-poly pack);
Service Pistol/Rapier/Gauntlet have no matching model in that pack and
fall back to the tinted placeholder box. No caster weapon that gates an
innate *ability* exists yet, and spellcasting itself remains entirely
independent of the weapon slot - Gauntlet boosts spell damage by raising
a stat, it doesn't grant or modify which spells you can cast. A `StatSheet`
has three stats, **Strength/Agility/Intellect** (v4.8; Prowess/Finesse/
Resolve before that, and the original six Vitality/Strength/Instinct/
Arcane/Enigma/Intellect before v3.8). Every stat effect is a percentage,
regardless of the weapon/ability's own damage type:
- **Strength**: +1% increased Weapon Damage per point (additive with every other % increased for attacks and weapon skills) and +4 Life per point.
- **Agility**: +1% increased Attack Speed, Evasion and Critical Strike
  Chance per point (each in the same increased% bracket as gear's own
  bonus; attack speed also shortens ability cooldowns via
  `Player.get_action_speed_multiplier()`).
- **Intellect**: +1% increased Spell damage (additive with every other % increased for spells) and +3 Mana per point. It doesn't scale Ward.

`Constants.DAMAGE_TYPE_MAIN_STAT` doesn't feed damage; it only picks a
rolled Slate's Main Stat line. **Mastery and Supercharge were removed**
(v4.8/v4.9). Regen, cast/move speed and Resilience are gear-affix-only
(`StatSheet.misc_bonus`, `EquipmentComponent.compute_misc_bonuses()`);
Crit Damage/Debuff Effectiveness/Stamina are real stat keys
(`StatText.TEMPLATES`) with no consumer wired up yet. There's no manual allocation on
level up. Stats come from four sources summed in `StatSheet.get_stat()`:
the fixed baseline (`player_baseline.tres`), +0.6 each per level above 1
(`GameState.get_level_stat_bonus()`), gear `flat_<stat>` affixes
(`EquipmentComponent.compute_stat_bonuses()`), and placed Slates' stat
lines, each amplified by `(1 + its chain's bonus)` (`ChainCalculator.
slate_stat_bonuses()`).

**Crouch & Slide** (`entities/player/Player.gd`, `Ctrl`): both invented,
no doc-sourced design exists for either. Hold Ctrl to crouch (shrinks the
collision capsule + lowers the camera, smoothly interpolated, slower move
speed). Tap Ctrl while sprinting and moving to slide instead — a burst of
speed along the current heading that decays over half a second, ending
into a crouch if Ctrl is still held or standing back up otherwise. No
headroom/ceiling check on standing up — every generated room is a simple
open box, nothing low enough to clip into yet.

**Dash** (2026-08-30, user request, exact wording: "Tapping shift and a
direction should allow players to dash in a direction"): reuses the
`sprint` action (already bound to Shift) instead of a new binding -
`just_pressed` fires once on the initial keydown regardless of how long
the key stays down afterward, so a tap dashes and continuing to hold
still sprints normally on top of it. A fixed-impulse burst that decays,
same shape as Slide above, on a 1s cooldown; works in the air and while
stationary alike (Slide requires sprinting + a floor). **Movement speed
is also reduced while melee attacking** (user request, exact wording) -
0.5x for the whole Windup-through-Recovery window of a swing, not just
the instant Strike - and while channeling Flame Jets (0.4x, see Abilities
below) - both read through `Player._effective_speed()` the same way
Instinct/status-effect speed modifiers already do.

**Combat formula** (`systems/combat/DamageCalculator.gd`, v4.8):
- **Weapons:** `base x (1 + Str%) x Motion Value x (1 + sum Increased%)
  x product(More)`. Scaling grades were removed in v5.2.7; nothing scales
  a weapon or spell except attributes and modifiers.
- **Spells (v4.14):** `the spell's own base damage at its level x
  (1 + sum Increased%) x product(More)`. Each spell has a unique level-1
  range (`Ability.base_damage_min/max`) that grows 7% per level (compounding),
  compounding. Increased% takes Intellect (1%/pt), the Chain Bonus,
  increased Spell damage, the equipped Conduit's local Spell damage, and
  whatever the spell's tags let in (e.g. increased Area damage for Area
  spells). Conduits no longer carry flat spell power; spells work with no
  Conduit at all.

`calculate()` computes `power = base + stat_value x grade_multiplier`;
both weapons and spells now pass their base with `stat_value = 0.0`, so
`scaling_grade` (and an ability's legacy `motion_value`) no longer
affects damage. Increased% is one additive pool (the Chain
Bonus feeds it per damage tag); More multipliers stack. Followed by a
**Critical Strike System** (also Section 11, doc-exact numbers): base crit
chance is fixed per weapon/spell type (`Constants.WEAPON_BASE_CRIT_CHANCE`,
2%-8%), multiplied by (1 + Agility% + gear increased crit); a crit deals
150% damage plus gear crit damage. `Weapon`/`Ability` each expose `predict_damage()` (an
expected-value blend for stat-card display, doesn't jitter between hover
peeks) and `roll_damage()` (an actual random crit roll, used by real
attacks/casts). Order of operations (Patch v3.2, superseding the Master
doc's Ward-bracket design): Armor mitigates Physical damage (`Armor /
(Armor + 30 x Hit Damage)`, Section 16), Resistance mitigates Elemental/
Esoteric damage (`fire_resistance_pct`/`cold_resistance_pct`/
`lightning_resistance_pct`/`esoteric_resistance_pct` gear affixes, the
last unifying Aetheric/Entropic/Pale per the patch) - then Ward absorbs
whatever's left **regardless of damage type** (the old Esoteric-only
restriction is gone) before the remainder hits Health.

**Ward** (`entities/components/WardComponent.gd`, Patch v3.2): a pure
buffer with no mitigation of its own, now with real regen - a 2s delay
after any hit (reset by every subsequent hit), then 4% of max Ward/second
passive, +5% on every kill, +15% on a successful Parry (that ratio
predates the patch, still invented - see flagged gap). Every restoration
source scales by the same Enigma-driven `restoration_multiplier` (+1%
per point, "Ward Restoration is a unified stat"). **Pool size comes from
armor only** - each equipped Armor/Shield's own base `ward_value` plus any
rolled `flat_ward` affixes (`EquipmentComponent.compute_ward_bonus()`,
renamed 2026-08-30 from `compute_flat_ward_bonus()` after a user bug
report - it only ever summed the affix, never the base `ward_value` field
Section 25's generator populates on ~170 armor pieces, so equipping one
silently granted zero Ward despite a real, prominent tooltip line saying
otherwise; see flagged gap for the rest of that pass), no baseline pool at all -
Enigma applies as an INCREASED% multiplier on top of that base (2%/point,
invented rate - no doc-exact number exists for this specific multiplier),
not its own flat contribution, so zero Ward-granting gear means zero
Ward regardless of Enigma investment. (An earlier pass gave every
character a flat base + a flat per-Enigma-point bonus, so a fresh,
completely ungeared character started with 900 Ward out of nowhere -
user-caught, fixed.) **Resistance Shred** (patch
addition: reduces a target's Resistance for 8s, diminishing-returns
stacking - highest source full value, every other at half its own value)
is implemented as a real, tested mechanic
(`StatusEffectComponent.apply_resistance_shred()`) with no current
applier - the patch introduces it via a Throwable-focused Unique this
project can't build yet (no Throwable weapon category exists).

**Enemies** (`entities/enemies/`, `data/enemies/`): the Enemy Roster v1
from *Project Aether — Enemy Roster & Factions* (`documents/`), plus the
v4.14 additions below. Regular units are each an `EnemyDefinition` (`data/enemies/definitions/`) on
one of two generic scenes: `units/MeleeUnit.tscn` (`EnemyMeleeAttack`) or
`units/RangedUnit.tscn` (`EnemyRangedAttack`, picked by
`EnemyDefinition.is_ranged`). `EnemyRoster.create_unit(id)` builds one.
Health and damage come from `archetype_category` + `mob_level` through
`Constants.MOB_BASE_*`; every other number is a playtest placeholder.

| Unit | Faction | Category / level | Damage | Attack |
|---|---|---|---|---|
| Unchartered Cutthroat | unchartered | light 1 | Kinetic | melee |
| Unchartered Javelineer | unchartered | light 1 | Piercing | ranged (kites) |
| Unchartered Brigand | unchartered | standard 1 | Piercing | melee |
| Unchartered Enforcer | unchartered | heavy 2 | Kinetic | melee |
| Unchartered Chieftain | unchartered | elite 3 | Kinetic | melee |
| Directorate Adjudicator | directorate | elite 3 | Kinetic | melee, 15% Ward |
| Synod Vindicator | synod | elite 4 | Aetheric | melee, 25% Ward |
| Synod Exarch | synod | elite 4 | Cold | ranged (kites), 30% Ward |
| Legion Threshold Knight | karvis_legion | elite 5 | Pale | melee, 20% Ward |
| Hollowed Shambler (Zombie Footman model) | hollowed | standard 1 | Kinetic | melee, packs of 3-5 |
| Legion Dreadknight (Nathrezim) | karvis_legion | elite 5 | Entropic | melee, 15% Ward |
| Synod Warden / Ember / Aether Golem (Arcane Golems) | synod | heavy 3 | Kinetic / Fire / Aetheric | melee, armored, Ward |

Xalatath (`entities/enemies/xalatath/`) is a second Pinnacle boss:
melee up close, Entropic bolts beyond 5 m (`EnemyRangedAttack.min_range`).
`PinnacleArena` picks one of its bosses at random.

Only basic attacks exist: no pack roles, synergies, status riders, blocks,
spells or channels yet. `GeneratedMap` spawns packs from
`Constants.ENEMY_PACKS_NORMAL` (Unchartered, Hollowed, Synod golem and
other packs); the boss room holds only its FigmentBoss. The Vindicator,
Dreadknight and Gilded Sentinel spawn as Ascendants (Enemy Rarity, below). `TestArena` has one
of each unit in a row. `directorate_soldier.tres` has no model and isn't
spawned.

**Attack lock**: an enemy is rooted from the start of its attack wind-up
until its attack animation finishes (`Enemy.is_attack_locked()`).
**Animation speed**: walk/run playback is scaled to actual ground speed
over the clip's authored speed (MDX sequence MoveSpeed, carried into
`MdxModel.clip_move_speeds` by the wrapper builder, or
`AnimationSet.walk_clip_speed` when the MDX has none), so feet don't slide.
**Kill box** (`autoloads/KillBox.gd`, every scene): an enemy that falls
below y = -25 dies (normal rewards). So does the player, except in the
Hub (root in group `hub`), where they go back to the last ground they
stood on.
**Mob balance (v4.14)**: `Constants.MOB_BASE_HEALTH` light 30 / standard
55 / heavy 110 / elite 280 / boss 1600 (a level-1 standard mob is ~4 hits
from the starter greatsword); `MOB_BASE_DAMAGE` 5/9/15/24/45. The
FigmentBoss has 700 Life and hits for 40 at level 1, scaled by Area Level.

All units chase the player (`chase_range`/`stop_distance`/
`retreat_distance`), no pathfinding, and are gap-aware:
`_check_gap_jump()` raycasts the gap ahead and only jumps
(`jump_velocity` 7.0) if the unit's speed can clear it.

**Attack telegraphs are the animation itself** - no color flash. When a
wind-up starts, `EnemyAnimationController.play_attack()` time-stretches the
attack clip (`AnimationNodeAnimation` custom timeline) so its hit frame
(`AnimationSet.attack_hit_fraction`, 0.45 default, 0.4 for the
Javelineer/Brigand) lands exactly when the strike resolves or the shot
fires - a longer wind-up reads as a slower, bigger swing. Playback speed is
clamped to 0.4x-2x. A red flashing
sphere above the head means its `ComposureComponent` is broken
(Riposte-able).

**Enemy models** (`entities/enemies/models/`): Warcraft III stand-ins
converted by `tools/mdx_pipeline/` (see its README). Each unit has a wrapper
scene (`<Unit>Model.tscn`: the `.glb` + a `HumanoidAnimTree`, rooted on
`MdxModel.gd`) generated by `tools/build_mdx_wrappers.tscn`, which builds
`ORMMaterial3D`/`StandardMaterial3D` per geoset from the model's `.dds`
files. `MdxModel` also shows/hides geosets per playing clip (WC3 hides
corpse and alternate parts through geoset alpha). Clips map through one
`AnimationSet` per unit (`data/enemies/animation_sets/`); idle/walk loop
and one-shots don't (`EnemyAnimationController._apply_loop_modes()`). A
unit with no hit-reaction clip doesn't flinch. `EnemyDefinition.
model_yaw_offset` turns each model's front (+X for every converted model)
to +Z. Base-game textures a model references but doesn't ship are
extracted from the local Warcraft III Reforged install by the pipeline
(`models.json`'s `wc3_install`), so every geoset of all ten models is
textured.

**Abilities** (`systems/abilities/`, `data/abilities/`): 18 hand-authored
spells (17 + Flame Wall, invented, see below). 9 predate this README's
own doc-checking convention (Ice Pulse, Comet, Winter's Eye, Frost Armor
- real Section 26 names - alongside Cinder Lance, Inferno, Static
Discharge, Stormcall, Entropic Decay, invented, never in the doc - user
direction: keep both sets, don't retire the invented five). The other 8
are transcribed from Section 26, "Ability Staging Ground" (a real doc
section a prior PDF-based pass never found): Flame Jets, Meteor (Fire),
Thunder Javelin, Thunder Sweep (Lightning), Black Hole (Entropic),
Caltrops (Physical), Blink and Purge (Utility). Cast on `1`-`4`
(`PlayerAbilityCast`), drawing from a Mana pool (`ManaComponent`).

**Cast types** (Patch v3.7, `Ability.cast_type`): INSTANT (everything by
default), CAST_TIME (Comet 1.2s/Winter's Eye 0.8s/Meteor 1.6s/Black Hole
1.0s - a real, interruptible windup via `entities/player/
CastTimeHandler.gd`; only a stun (Freeze/Electrocute) cancels it - plain
damage doesn't - and nothing is refunded), or
CHANNELED (Flame Jets - already its own bespoke channel loop in
`PlayerAbilityCast.gd`, untouched; the CastType exists for future use but
currently behaves exactly like INSTANT, channeled cast-speed interaction
is explicitly deferred). Cast Speed (`StatSheet.cast_speed_bonus`) speeds
up a CAST_TIME windup; Cooldown Recovery Rate (`cooldown_recovery_rate`)
speeds up cooldowns - deliberately separate pools, Cast Speed never
touches cooldowns or weapon attack speed, only a Slate mod (stub, no real
instance yet) can convert some Cast Speed into Cooldown Recovery.

**Most abilities still execute as a self-centered damage nova** sized by
`radius`, on press. **A growing set of exceptions now have their own real
mechanic** (2026-08-30 pass, per the user's own description of each -
see `PATCH_NOTES.md` for the full writeup of what changed and why):
- **Black Hole** pulls enemies toward its center for 2.5s (real physics,
  not visual) AND ticks real Entropic damage every 0.25s to anything in
  the pull radius - no instant hit at cast anymore.
- **Caltrops** ticks Piercing damage every 0.5s to anything standing in
  its field AND applies a new generic `"slow"` status effect
  (`StatusEffectComponent.gd`, independent of Cold's own Chill).
- **Cinder Lance** and **Thunder Javelin** fire a real traveling,
  PIERCING bolt (`PiercingBolt`, new shared effect - unlike the ranged-
  weapon `Projectile.gd`, doesn't stop at its first hit) aimed at the
  camera's crosshair.
- **Earth's Answer** (2026-12-21, Kinetic, CHANNELED): hold to gather
  rock in the palm, or at the tip of a conduit weapon or wand
  (`PlayerArmRig.begin_earth_gather`). A stage every 0.4 s (its
  base_cast_time, so cast speed and Swiftness shorten it), up to 4, at
  1.0/1.75/2.6/3.6x damage; stages past the first cost another 40% of the
  Mana cost each. Release throws an `EarthBall` that breaks on the first
  enemy or wall and adds 25% of the hit as Explosive damage. A tap still
  throws at stage 1 once it arrives; a Slate auto-cast throws at stage 2.
  Web twist **Sundering** breaks 5% of the target's Armour per stage for 6 s
  (`StatusEffectComponent.apply_earth_break`, strongest break kept).
- **Flame Jets** is a real hold-to-channel (not ground-targeted): re-aims
  at wherever the camera is CURRENTLY looking every tick, slows the
  player to 0.4x movement speed, and drains 8% of its Mana cost every
  0.15s while held on top of its upfront cost - cuts off immediately (no
  grace tick) the instant the key releases or Mana hits 0. Not
  interruptible by taking damage (`CastTimeHandler` fires CHANNELED
  abilities immediately, with no windup to interrupt).
- **Winter's Eye** launches a fast orb toward the target point that ticks
  proximity Cold damage + Chill to the nearest 3 enemies within range as
  it travels (an approximation of "a spiral of icicles" - ticks, not
  literal spawned sub-projectiles, spinning cosmetically as it goes),
  then detonates for a burst hit on arrival or after 3s, whichever comes
  first.
- **Thunder Sweep** fires 8 `PiercingBolt`s radiating outward in a full
  circle from the player, flattened to the ground plane.
- **Flame Wall** (new, invented - no Section 26 entry exists for it):
  ground-targeted, spawns a wall oriented perpendicular to the caster-
  >target line; Ignites enemies on entry, ticks damage to anything
  standing inside.
- **Frost Armor** is a pure self-buff at cast (no AoE hit) - for 8s,
  every enemy melee strike that lands on the player triggers a real Cold
  retaliation burst + Chill back at the attacker
  (`EnemyMeleeAttack._resolve_hit()` -> `PlayerAbilityCast.
  trigger_frost_armor_retaliation()`), matching the doc's own wording
  exactly. Previously had no retaliation mechanic at all.
- **Blink and Purge deal no damage at all** ("No attack component" per
  the doc for both) - Blink raycasts the player forward up to 8m
  (stopping short of a wall), Purge clears every debuff currently on the
  player; Purge's other half (stripping buffs from surrounding enemies)
  isn't built - no enemy-buff system exists in this project to strip
  anything from.

Every other ability (Comet, Inferno, Stormcall, Meteor, Ice Pulse, Static
Discharge, Entropic Decay, Winter's Eye's own detonation, Flame Jets'
`applies_status_effects`, etc.) still uses the generic instant-nova path,
several with a bespoke cast VFX instead of the generic expanding ring
(`CometImpact`/`InfernoPillar`/`StormcallBolt`).

**Spell levels (v4.14)**: spells go from level 1 to 20, raised on the
Abilities screen (`N`) for Gold plus **Crystallized Aether** (a currency
that drops on its own 18% roll per kill, 1-3 + rank/tier bonus). Aether
cost is 2 at level 1 and curves up to 120 for 19 -> 20
(`Ability.get_upgrade_aether_cost()`). **Level damage (2026-12-18)**: each
spell has an authored flat `damage_per_level_min/max` (set so level 20 matches
the old x6.07 curve; 0 falls back to 26.68% of the level 1 base), added at a
steady one level's worth per level up to 20. Gear's "+N to level of
(Fire/...) Spells" adds levels on top and can go past 20; there the n-th level
over 20 adds `1 + 2n/(n+4)` levels' worth (x1.4, x1.67, x1.86 ... toward x3,
`Ability.level_steps()`; Skills' 3% motion per level uses the same steps).
Each level over 20 also grants 1% reduced cooldown, plus 2% Area (Area tag), 3%
Duration (Duration tag), 3% Projectile Speed (Projectile tag) and +1 Limit
per 4 levels (Limit tag). **Tags** (`Ability.tags`: Area of Effect,
Projectile, Duration, Limit, Channelling, Movement, Utility, plus Spell and
the damage type) decide which modifiers apply: increased Area damage /
AoE radius, Skill Effect Duration, Projectile Speed, Mana cost reduction
and Cooldown Recovery all read them. **Limits** (Tornado 3, Black Hole 1,
Flame Wall 2, Caltrops 3): casting past the limit removes the oldest
instance. **Cooldowns (v4.32)**: only Blink and Purge keep one; every other
spell is limited by Mana plus a short shared cast recovery
(`Ability.base_recovery_time`, 0.3s, scaled by cast speed). Flame Jets
channels for as long as the key is held and Mana lasts. Slate auto-cast
fires at most every 2s. **Status chance**: each spell rolls
`Ability.status_chance` per hit for each of its statuses, plus the
caster's "+% chance to cause X" gear (`StatusEffectComponent.try_apply()`);
weapon hits roll gear chance alone (`roll_gear_ailments()`). Gear chance only
works through hits of the matching damage (`AILMENT_DAMAGE_TYPES`: Ignite
Fire, Chill Cold, Shock/Electrocute Lightning, Unraveling Entropic,
Aetherburn Aetheric, Pallid Pale, Bleed any physical). Stance riders
that aren't ailments (Armor Shred, Suppressed, Slow, Entangle) always land.
`ui/ability_bar/` shows equipped abilities
with a cooldown wipe and Mana cost; `ui/abilities/AbilitiesScreen.gd` is
the equip/upgrade menu.
**The player starts with zero abilities** — per Patch v3.1's Skill
System replacement, every ability has to be unlocked via a `SkillTome`
drop (see Loot generation below) before it shows up in the Abilities
screen at all. The Hub's SpellTestShop unlocks every ability for free,
for testing without grinding drops. **Not built from Section 26**:
Purity From Within (a Fire self-damage-drain aura that also buffs other
spells - needs a persistent toggle/channel ability archetype beyond what
Flame Jets' own timed channel covers), Blinkstrike (teleport-to-enemy + a
strike scaled by the equipped melee weapon rather than the Ability's own
scaling - breaks the generic damage model every other ability shares),
and Conduit/Prowess (both explicitly "(Passive)" in the doc - no passive-
node system exists outside gear/Slates/Stats).

**Ailment Threshold, visuals and corpses** (2026-11-27): non-damaging ailments build up hit damage against the owner's threshold (`StatusEffectComponent.ailment_threshold()`, enemies 25% of Life scaled by rarity/boss, player 50% of Life plus gear) before a successful roll lands them; damaging ailments and zero-damage applications skip it. `AilmentVisuals` (one per Enemy) draws ailments with `shaders/ailment_overlay.gdshader` plus embers/arcs/shake and an `IceSpike` for Freeze, and dresses the corpse by `Enemy.last_damage_type`. Dead enemies with a death clip lie as corpses (`systems/combat/Corpses.gd`, 20s, 30 max) for corpse spells (Corpse Explosion, Dredge, Reanimate, Restless Dead). Enemy AoE warnings are `BossTelegraph` (`shaders/aoe_marker.gdshader`, wave front reaches the edge on impact). Map mob count is `GeneratedMap.MAP_MOB_TARGET` for every layout.

**Undead allies and mob plates** (2026-11-27): `entities/minions/UndeadAlly.gd` is a raised monster (Reanimate, Restless Dead) wearing its definition's model; it lives in `GameState.undead_allies` and is re-raised round the player on each area load (`UndeadAlly.restore_all()` from `Player._ready()`). Enemies pick an ally as `move_target` when it's closer than the player (`Enemy._pick_ally_target()`), and `EnemyMeleeAttack`/`EnemyRangedAttack` resolve hits on `Enemy.ally_target()`. Allies have no collision layer, so player shots pass through them. Dredge spawns roster units with `Enemy.spawn_as_corpse` / `level_override`. `EnemyHealthBar` is the compact plate PlayerHUD draws over every creature in view (allies green); its level number is gold, green 3+ levels below the player, orange 3+ above, red 6+ above (`EnemyHealthBar.level_color()`); `BossHealthBar` has three dresses (`Style.ASCENDANT`/`FIGMENT`/`PINNACLE`, picked in `PlayerHUD._update_boss_bar()`). Crafting: `GearModifierPool.AFFIX_SIDES` sets each line's prefix/suffix side by hand, `is_defensive()` keeps damage-type families offensive, `CraftingResolver.FOCUS_ONLY_STAT_PREFIXES` keeps conversion/gain lines out of unfocused crafts, and Ascend (`&"ascend"`, choice = explicit index) raises a line one tier for boss residue.

**Status Effects** (`entities/components/StatusEffectComponent.gd`,
Section 09): bidirectional — a copy lives on both Player and Enemy, so any
future enemy-side applier works with zero new plumbing. Covers Ignite
(Fire DoT, ticks over 4s), Chill (Cold, -30% move/action speed, 3
applications escalate to Freeze), Freeze (full immobilization), Electrocute
(Lightning stun/stagger), and Unraveling (Entropic, +25% Esoteric damage
taken). Damaging ailments (Ignite, Bleed, Aetherburn) never stack and never
crit per tick: each is a share of the hit that applied it (so a crit hit
makes a crit-sized one), and a new one replaces the running one only when
it is at least as strong (`_takes_hold()`). Those were the 5 effects with a
real applier at first, via each spell's
`applies_status_effects` (see Abilities above). **A 6th, `"slow"`, was
added 2026-08-30** for Caltrops specifically (-35% move/action speed,
stacks multiplicatively with Chill if somehow both are active) - not
doc-named, invented because reusing Chill for a Physical/Piercing effect
would have been a thematic mismatch (Chill is explicitly Cold-flavored
per `Constants.STATUS_EFFECT_DAMAGE_TYPE`). **A 7th, `"shock"`, was added
2026-09-06** for Spark specifically (Lightning, +20% Lightning damage
taken for 4s, non-stacking/refresh-on-reapply, no stun) - Spark applies
Shock instead of Electrocute now; Thunder Javelin/Thunder Sweep still
apply Electrocute, unchanged. Resilience (gear-affix-only, `flat_
resilience`) reduces Ignite's tick damage; Debuff effectiveness has a
hook (`StatusEffectComponent._debuff_effectiveness_multiplier()`) but is
a flat 1.0 since no stat drives it anymore. Stunned
targets have their `EnemyMeleeAttack`/`EnemyRangedAttack` state machine
paused (Enemy side) or lose jump/parry/attack input (Player side). Active
effects show as a colored chip row top-left on `PlayerHUD` and as small
floating dots above an Enemy's head. **Scorch** (v4.21): +6% Fire damage
taken per stack, max 5, 4s - from Flame Jets, Flame Wall and Cinder Lance.
Bleed/Armor Shred/Stagger-Stun and Aetherburn/Pallid aren't modeled yet — see gaps below.

**Equipment & Items** (`data/items/`, `data/armor/`, `data/shields/`,
`data/weapons/`, `systems/equipment/EquipmentComponent.gd`): Section 13
equip slots (Helmet/Body Armour/Gloves/Boots/Primary Weapon/Offhand/
Amulet/Belt/2 Rings), two-handed-weapon-clears-offhand rule enforced.
`Weapon.is_ranged` decouples melee/ranged attack dispatch from equip slot,
so a pistol (or any ranged weapon) equips to `PRIMARY_WEAPON` like a
two-hander and naturally replaces one. Patch v3.5 (2026-09-01) cut
Sidearm/Conduit/Secondary as their own slots - any weapon now routes into
Primary or Offhand via `Weapon.is_main_hand`/`is_offhand` instead
(`EquipmentComponent.equip()`), and rings dropped from 4 to 2. Throwables
are no longer equipment at all - see the Throwable Stack entry below.
`ui/inventory/InventoryScreen.gd` is the character screen and the bag in
one (2026-12-18), shown as two pages of the Tab menu. **Equipment** (`C`, the
`CharacterScreen` proxy, `is_showing_stats()`) is a Hero panel:
`CharacterHeader` and Basic/Advanced across the top; a Gear list of carried
gear (filter + search, click to equip); the doll, with armour slots in a
column left of a turning 3D figure (`HeroPortrait`, a SubViewport;
your own character in the gear you wear), weapons on its
right and trinkets under it (`DOLL_CELL` cells, `_layout_doll()`); then one
stats column (Offense, Defense, Misc, Record, `_merge_stat_columns()`;
Advanced puts `StatDetailsPanel` there). **Inventory** (`B`,
`is_showing_items()`) keeps the Hero panel on the left (no gear list) and
puts the bag plate down the right edge, with a `CentreGap` between them and
the lighter `INVENTORY_VEIL` so the game shows through. The bag: slots-used count, search, Compact
and Deposit Materials on top, the bag slots (`BagSlot`) down the left of the
grid (`BAG_CELL` 62 px), the pouch at `POUCH_CELL` (51), coin, status line and
key hints. **Combat lock**: the screen notes the player's combat state
(`ConsumableEffects.is_in_combat()`) when it opens; while it was in combat,
equipping, crafting, Lenses, style/plan/Figment use, bags and menu potions
refuse with "... is locked in combat." (`_locked()`) and a red banner shows;
sorting, moving and reading stay free. The plates wrap `CharacterPanel`, so
reach the body through `_body`, not a node path.

**Tab menu (Dispatch Terminal, 2026-12-18).** Every main screen is a
full-screen page; there are no floating windows. `MenuTabStrip.SCREENS` lists
the pages in three `GROUPS`: Character (Equipment, Inventory, Abilities, Fate
Board), World (Map, Story, Figment Tree), Records (Achievements, Damage). The
strip shows the groups with the open group's pages spelled out. Tab
(`open_menu`) opens Equipment or closes the open page; Q / E (`menu_prev` /
`menu_next`, rebindable) step through every page, skipping pages the level
lacks, unless the page claims the key (`claims_key()`: Q over a hovered item
drops it, Q/R with a Slate selected on the Fate Board flip/rotate it) or a
text box has focus. Story and Achievements are `MenuShellPage` placeholders
that PauseMenu adds. The look is `ui/theme/TerminalStyle.gd`: blackened steel
plates (`wrap()`, stepped deco corners, brass brackets, rivets), amber
readouts, Rajdhani capitals, `header()` chevron headings, the tab `band()`,
key badges and a segmented `gauge()`. Tab pages set `TerminalStyle.style_screen(self)`
(page theme with the TerminalGroup/TerminalPage tab variations, veil, brass
titles; runs again deferred for built-later nodes) plus `wrap()` on their main
panel. Everything else gets the same look through AetherStyle (see UI style).
Item slot buttons, spell icons and grid cells keep their rarity/element
colours. Every
Item, Slate and currency id draws as a code-drawn vector icon
(`ui/icons/IconArt.gd`, shown by the `ItemIcon` Control in the grid,
`ItemSlotButton`, and the HUD weapon plate), fitted at `IconArt.ART_ASPECT`.
New item types or currency ids need an arm in `IconArt._draw_key()`;
unknown ones fall back to a gold orb with their first letter.
Abilities route to `ui/icons/SpellArt.gd` (one function per ability_id, used by
the HUD AbilityBar, the Abilities screen and Skill Tome covers); a new spell
needs an arm there or it shows its damage type's glyph.

**Controls** (`ui/settings/GameSettings.gd`): every remappable action is in
`REMAPPABLE`; the Settings Controls tab lays them out by area of the game
(`CONTROL_GROUPS`: Movement, Combat, Spells, Consumables, World, Screens,
Inventory, Fate Board). A key can repeat across areas never active together.
Sprint, crouch and stance (RMB) can each be held or toggled
(`GameState.toggles`), with aiming a ranged weapon its own option apart from
guards and shields: read those three from `Player.held_actions`
(`HeldActions`), never from `Input`. The tab also has aim and scope
sensitivity and inverted look; anything that follows the mouse goes through
`GameState.look_delta()`. The `WindowFocus` autoload opens the pause menu, and
optionally mutes, when another window takes over or the game is minimised; it
ignores test scenes.

**Graphics options** (`ui/settings/GraphicsOptions.gd`, 2026-12-24): window,
picture and quality options in `GameState.graphics`, saved in settings.cfg's
`graphics` section and listed on the Settings Graphics tab (`GraphicsTab`).
High everywhere is the default and the look the game is tuned for; a preset
sets the quality rows only. The `GraphicsQuality` autoload applies them: it
watches the main view's Environment and suns each frame, keeps the values the
map authored and scales or switches from those, so maps set theirs as if at
High and never read the options. `WorldGrass` (`QUALITY`) and `WorldFlora`
(`VIEW`) follow their own rows. A new costly effect needs a row, or a place
in an existing one, and a value in each preset.
`tests/world/capture_graphics.tscn -- <folder>` (windowed) pictures and times
every preset.

**Consumables** (`systems/consumables/`, 2026-12-18): potions, weapon oils
and elixirs stack in the inventory by id (`Consumables.DEFS`). Healing and
Aether Draughts (Q / Z, `use_health_potion` / `use_mana_potion`) restore 35%
Life / 40% Mana over 2.5 s, one of each flowing at a time, refused at full;
`PotionBelt` shows them left of the Life orb. Oils (right-click) coat the
weapons: flat typed damage to attacks (`added_<type>_damage`, 1.3x a ring's
range at your level) plus an ailment chance, 120 s that only run in combat
(an engaged enemy within 45 m, or a hit dealt/taken in the last 5 s); one
oil at a time. Elixirs (right-click) last an hour of play: Fortune (Item
Rarity), Insight (XP), Wayfarer (Move Speed), Long Wick (lantern burn). The
Player's `ConsumableEffects` runs them and writes
`StatSheet.consumable_misc_bonus`; state is `GameState.consumable_oil` /
`consumable_elixirs` (saved). Drops: `Consumables.roll_drop()` per kill,
bosses leave both potions; the Gear Shop stocks 20 of each potion, two oils
and an elixir. **Loot barrels** (`LootBarrel`): 3-6 clusters per generated
map (`GeneratedMap._spawn_barrels()`, broken ones kept for portal returns);
one melee swing, shot or blast breaks one; Copper and/or a consumable,
30% empty.

**Throwable Stacks** (`data/items/ThrowableStack.gd`, Patch v3.5 Section
3): a stackable inventory consumable, not an equipment slot - `Player.
active_throwable` holds the currently selected stack, `use_throwable()`
(bound to middle-mouse, the new `throw_secondary` action) consumes one
and fires `EventBus.throwable_used`. `PlayerHUD` shows an icon + count in
the top-right corner, "0" shown plainly rather than hidden when empty.
How a stack gets acquired/selected is out of scope for this pass (no
crafting/acquisition system invented, per the brief) - starts null.

**Inventory**: see "Crafting, inventory, stash & portals" below.

**Stat cards** (`ui/item_card/`): hovering any item, Slate, or ability
anywhere in the UI shows a rich PoE-style card (stats, affixes, flavor
text, rarity-colored border) via `ItemCard.gd` + `ItemSlotButton.gd`
(wired through Godot's `_make_custom_tooltip()` hook, `0.03s` delay - was
`0.15s`, dropped further for a near-instant feel per user request).
**Card layout (2026-12-18 simplification, user-asked, WoW-like compactness
in our own style):** left-aligned, 300px wide, no dividers - sections are
6px gaps (`CardDivider` draws nothing; `ItemText` still copies it as a
separator). Name first (Rajdhani, rarity colour), then a small line with the
rarity word and flags (`Mythic · Corrupted · Equipped`; plain "Item" is
omitted), then a two-column row (`LeaderRow`: label left, value right,
values with digits in the HUD number font) - `Two-Hand | Claymore`.
Weapons: `174 to 238 Aetheric Damage | Speed 0.59` and
`(122.2 damage per second) | Crit 4%`; defences are plain lines
(`127 Ward`); spells pair their stats (`8 Mana | 4.5m range`). Flavour is
quoted. Aether identity: the name block (ended by `_mark_header()`, or the
first subtitle) sits on a smooth rarity-colour wash (one vertex-coloured
quad - stacked strips showed bands) closed by a gold rule that fades at
both ends, plus gold corner brackets. Slates and spells keep their rounder
corners and Slate/element border colour; crafted tiers add inner lines.
Celestial, Divine and Mythic items also get `shaders/item_card_rarity.gdshader`
over the wash (`ItemCard._set_rarity_fx()`): motes born at the top border
drift down and fade before the wash ends - cold twinkling stars, golden
embers under light shafts, and turning rose petals with a sheen.

Holding **Alt** while a card is showing swaps its content to **Alt
Info** in place (Patch v3.8, `ItemCard.gd`'s own `_input()`) - Honed,
Item Level, and level requirement. Release Alt and it
swaps back to the normal card, same native tooltip window the whole time
- no second popup, no click-to-pin, no clickable glossary links or full
tier ranges anymore. Replaces the previous `AdvancedTooltip.gd` autoload
(a real second `CanvasLayer` with its own floating card, deleted
entirely) - that version's own "release Alt closes it, unless the mouse
is over the card" hold behavior is gone along with it; Alt Info has
nothing to hover onto since it's the same card, not a second window.

**Damage is a per-hit range.** Every weapon hit rolls its base damage
uniformly within `base_damage_min`..`base_damage_max`, and every spell
cast rolls the spell's own base damage range at its level
(`Weapon`/`Ability.roll_damage()`); stats, motion value, chain bonus and
crit apply on top. The old single per-drop roll (`rolled_base_damage`)
is unused.
Weapon cards show one "min to max X Damage" row per damage type present -
the item's own range, in white, or in blue with the item's local increased
Weapon Damage applied (`ItemCard._build_attack_power_lines()`). The
character's Strength is not on the card; the character screen's Main
Hand Damage includes it. Crit Chance/Spell Damage/Attack Speed/Cast Speed
follow the same rule - one value, blue when a **local mod** changes it
(v4.10, `local_*` stat keys in `data/affixes/weapons/generic|conduit/`:
local Weapon Damage and Crit apply to that weapon's own hits via
`Weapon._base_hit()`, local Attack Speed to that weapon's attacks, and a
primary Conduit's local Spell Damage and Cast Speed to every spell). Spell
cards show "Level N", the tag line, the spell's base damage (blue with
modifiers applied), and any over-cap bonuses; the
character screen's Main Hand/Offhand Damage shows the per-hit range at
that weapon's motion value.
Scaling Grade moved to Alt Info; the old socket-count text line was
replaced with real socket art (small filled/outline circles, `ItemCard.
SocketRow`) - `Item.sockets` (Patch v3.8, how many of an item type's
`max_sockets` a specific rolled instance actually has, rolled 0..
max_sockets on drop) is genuinely new, `max_sockets` itself (the type's
overall cap, raised by Bore/Corruption) is unchanged. **Ability cards**
drop Motion Value and Predicted Damage entirely (never meant to be
player-facing) and gain a Cast Type line (Patch v3.7's `Ability.
cast_type` - "Instant"/"X.Xs Cast"/"Channeled").

**Fate Board** (`systems/fate_board/`, `ui/fate_board_editor/`, Section
10): grid Slate placement gated by an Aether budget, flood-fill chain
detection with tiered bonuses (`Constants.CHAIN_BONUS_TIERS`, doc-exact).
UI is a 150x150 grid inside a `ScrollContainer` (2026-09-01, up from a
bounded 32x32 window - much closer to the doc's "effectively unlimited"
board, though still technically bounded), opens with `P`. Hold LMB and
drag to pan around the board; a plain click (no drag) still places or
removes a Slate. RMB drops the currently held Slate if one is pending,
or removes whatever's at the clicked cell otherwise. Two cells that
belong to the same placed Slate render with no line between them (one
solid shape); a line is still drawn between different Slates, or against
empty space. The palette shows the hand-authored `data/slates/instances/`
samples (11 now - see below) as an always-available catalog, plus every
real `SlateRoller` drop in `GameState.owned_slates` - those are finite:
placing one removes it from the palette until it's pulled back off the
board.

**Layout now persists** (2026-08-30, user-reported: "Slates do not
persist between scenes, they need to stay on the character") - Player is
a fresh instance every Hub<->Map reload, and `FateBoard` used to be
recreated empty every single time (`Player._ready()` unconditionally did
`FateBoard.new()` with nothing to restore it from - the Fate Board's own
`aether_used`/`placements` state was live-only, never synced anywhere).
`FateBoard.place_slate()`/`remove_slate()` now call `GameState.
sync_fate_board()` on every change, persisted the same way equipment/
ability loadout already are (`GameState.fate_board_placements`,
`SaveManager` save/load) and restored by a new `Player._apply_saved_
fate_board()` alongside the existing loadout restore. This supersedes the
older "only ownership persists, not layout" design note that used to be
in `SaveManager.gd`.

**Slates must now connect** (2026-08-30, user direction: "Slates should
have to connect with each other, not be placed freely") - every placement
must be orthogonally adjacent to (or overlap) either an already-placed
Slate or `FateBoard.ANCHOR_CELL`, a fixed cell at the board's center that
always counts as "already placed" so an empty board still has one legal
starting point. Only enforced at placement time, not re-checked on
removal - removing a Slate that leaves others "orphaned" from the anchor
is allowed (an invented simplification; the doc doesn't specify either
way). `FateBoardEditor`'s status line now explains *why* a placement
failed (insufficient Aether / cell occupied / not connected) instead of
printing the raw internal reason string.

**Slates now have an animated background** (2026-08-30, user reference
image: moving color-shifting nebula texture per Slate type) - a canvas
shader (`ui/fate_board_editor/slate_nebula.gdshader`) renders a drifting,
per-cell-phase-offset noise field tinted by `Constants.DAMAGE_TYPE_COLOR`
with sparse twinkling stars, sampling a small `cell_data` texture
`FateBoardGrid.gd` rebuilds only when placements actually change (not on
every hover-driven redraw). This was the first deliberate exception to
this project's earlier no-shader placeholder-art convention - motion is
the actual content being asked for here, not just a static color, and a
CPU `_draw()` loop redrawing hand-rolled noise across every occupied cell
every frame would be both slower and far more code than the GPU doing the
same thing. `StatOrb.gd`'s Life/Mana/Ward orbs joined it 2026-08-30 (user
request: "make a shader for the Life orb, Mana orb, and Ward shield... to
make them look interesting") - a single `canvas_item` `ShaderMaterial` on
a `ColorRect` sized to exactly the circle's own diameter (so `UV` maps
cleanly onto it) replaced the old `_draw()`-based liquid fill entirely,
adding an animated wavy waterline, a liquid depth gradient, a surface-
glow highlight, and a soft fresnel rim glow that a flat
`draw_colored_polygon()` fill couldn't produce. The "no-shader" framing
is now more historical than descriptive - not a hard rule any more, just
what most of the UI still happens to look like.

**Spell-designated Slates** (Section 10's Unique "The Unbound Chorus":
"Designate one Spell skill - that skill automatically triggers when its
cooldown expires") - `Slate.requires_spell_designation` marks a Slate as
needing one of the player's owned Abilities bound to it before it can be
placed; `FateBoardEditor` shows a picker (any owned Ability, not just
what's in the 4-slot hotbar - the whole point of a Slate-granted cast is
it doesn't cost a hotbar slot) and the choice is stored on
`FateBoard.PlacedSlateData.designated_ability_id`, persisted the same way
the rest of the layout is. `PlayerAbilityCast._process_slate_autocasts()`
fires the designated ability automatically once its cooldown (tracked in
the same `_cooldowns` dict a real press would use) reaches 0, at the
doc's own reduced 60% damage, no resource cost, no Riposte/Composure
interaction - all three straight off The Unbound Chorus's own modifier
list (`unbound_chorus.tres`), not generic behavior. This is scoped to
exactly that one doc-sourced mechanic; other interaction types a Slate
could have with a designated spell (buff it, retrigger it on some other
condition, modify it) would need their own concrete Slate designs to
build against, same as this one did - none exist in the doc yet.

**Slates now do something** - two mechanical pathways out of the Fate
Board, both landing on `StatSheet`:
1. **Stat contribution** (Section 10's "Stats Per Tile": 0.3 Main
   Stat/tile keyed by the Slate's tag via `Constants.
   DAMAGE_TYPE_MAIN_STAT`, 0.15 Random Stat/tile, 5+ tile Slates only -
   v4.9 cut these from 1.7/0.8 to 0.6/0.3, v4.53 halved them again so
   chains carry more of a board's attributes) sums across every PLACED Slate into
   `StatSheet.slate_bonus`, same channel gear's `flat_<stat>` affixes
   use. Since v4.9 each Slate's stat lines are multiplied by (1 + the
   bonus of the chain it sits in) (`ChainCalculator.
   slate_stat_bonuses()`); non-stat modifiers are never amplified. A
   lone Slate counts as its own chain (its own tile count).
2. **Chain Bonus** (`ChainCalculator.bonus_by_tag()`) feeds `Weapon`/
   `Ability._base_hit()`'s `increased_percents` as real "increased
   damage" for that tag's category. Since v5.7.0 the tiers are reversed
   (0.25% / 0.5% / 0.75% / 1% per tile), so big chains pay most.
3. **Mastery** (v5.7.0, `ChainCalculator.mastery_by_tag()`): each tile
   gives `Constants.MASTERY_PER_TILE` (0.2%) more damage of its tag, times
   (1 + its chain's bonus); a "more" multiplier in
   `StatSheet.outgoing_more_multiplier()`.

Mastery (a third pathway, amplifying scaling grade and chain bonus) was
removed in v4.8. Section 10 itself leaves chain amplification of stat
rolls "deferred pending balance evaluation"; v4.9 implements it as a
design decision. **`SlateRoller`** (mirrors `ItemRoller`)
rolls all five of Section 10's axes - Tag, Shape (from a small invented
template pool, freely rotated/flipped at placement), Size (the doc's own
2-4/5-9/10-11 tile brackets, each with its own rarity band and design
identity), Modifier Count, and Modifier Values (the stat formula above is
deterministic per tile count, not randomized) - and drops as loot (10%
chance per kill, same flat-independent-roll convention as Tomes/Brands).

**The Hub is a Memory Nexus** (`levels/hub/MemoryNexus.gd`, built in code
at load): marble platforms in a black void under a blue and violet nebula,
rebuilt from our own models on 2026-12-24. The walkable area is one
signed-distance shape (`CIRCLES` + `BRIDGES`) shared by the collision and
`shaders/nexus_floor.gdshader`: two-tone dark marble with gold inlay rings,
breaking into Voronoi flakes with glowing blue borders toward the edge.
- **Centre:** spawn. Named archways (`nx_gate`) mark the way to each platform.
- **North:** the stepped dais is the Reality Engine (`RealityEngineFx` builds
  all of it): a huge ring with a torn-out top, a crystal turning in gimbals
  inside it, and a floor lens (`nx_focus`, the scene's origin) it shines down
  on. Standing at the lens wakes it (faster spin, stronger beam, torn pieces
  drawing in) and shows the prompt; opening the menu flares it (`surge()`).
- **West, Traders:** a colonnade with the Gear Shop, Aether Exchange and
  Lenscrafter. **East, Archive:** curved shelves with the stash, spells,
  unique catalogue, Recombinator and Slate Splitter. `DRESS` lists the model,
  prompt height and reach of each.
- **South-west, Workshop:** a shaftworks drives a belt to each of the ten
  stations (`st_<station_id>`). **South:** two portal frames and a clock
  that runs backward.
- **The void:** places from the world as memories (`REMEMBERED`: lighthouse,
  gothic house, observatory, cottage, carousel, greatwood, a train on a
  viaduct), each on an island chained to a mooring, under the
  `nexus_remembered` haze.

Models come from `tools/blender/build_nexus.py` (`doodads/memory/`, budget
`doodad_memory`) and wear only the Nexus's own materials, which are pure
shaders: `nexus_marble`, `nexus_metal` (gold, blued steel) and
`nexus_memory` (glowing glass; vertex colour sets its hue). Keep that palette:
the building textures (grey stone, rust, red) don't belong on its platforms.
Look check: `tests/ui_capture/capture_nexus.tscn -- <folder> [shot ...]`.
Falling off returns you to the last solid ground (no penalty in the Hub). **Fraying edge** (2026-12-18):
every 0.35-1 s a shard in the flake band (`MemoryNexus` "Crumbling edge",
`nexus_shard.gdshader`, drawn like the floor's fringe flakes) trembles,
peels up, drifts slowly outward and upward and burns away into glowing
specks. Pooled (18), no collision.

**Hub, Figments, and the Reality Engine** (`levels/hub/`,
`entities/interactables/reality_engine/`, `data/figments/`): `MainMenu.tscn`
(project's main scene) leads to `Hub.tscn`, a non-combat room. This whole
system is entirely invented - no doc content covers it at all (Section
24 lists "Endgame content loop" as explicitly not designed either).
Walk up to the Reality Engine (renamed from "Map Device" per user
request) and press `E` to choose a **Figment** (renamed from "Map" -
`FigmentItem`, `data/figments/`, tier-scaled enemy-damage/enemy-health/
loot-quantity/loot-rarity affixes) and enter the procedurally generated
Map it configures. The selection screen (reuses `ShopScreen`, the same
generic list UI GearShop/SpellTestShop already share) lists every owned
Figment plus an always-available free Tier 1 offer, so there's never a
hard floor on playing even before any Figment has dropped. **Figments are
now droppable** (`Enemy.gd`, 6% chance/kill, scaled near the killing
Map's own tier via `FigmentRoller.roll_for_drop()`) and **craftable** -
right-clicking one in the Inventory empowers it
(Gold-gated, `CraftingSystem.empower_figment()`) that raises its tier and
strengthens its rolls, making it harder on purpose. Tiers, mods and the tree are described below. Leaving a Map is
manual (Pause menu's "Return to Hub," or death).

**Figments have a boss, and killing it "completes" the Figment.**
`FigmentBoss` (`entities/enemies/figment_boss/`, shown as "Figment
Chieftain") is an invented first pass (Section 24 flags boss design as
undesigned): 1760 health, 61.6-damage melee hits, 250 XP and 120 Gold, on
the Unchartered Chieftain's model at 1.5x scale. One spawns on every
Vault's platform. Its death fires `EventBus.figment_completed`, which
feeds Figment Tree points (see below).

**Lord of the Elements** (`entities/enemies/lord_of_the_elements/`): the
first Pinnacle boss, spawned at `PinnacleArena`'s `BossSpawnPoint` with
`rank = BOSS`. Each attack takes the next element in a Fire -> Cold ->
Lightning cycle. The active element's orb (`ElementOrb`) can be overloaded,
dropping that element for 20 s; his spells react with each other
(`ElementReactions`: steam, chained lightning, shattered ice); Cataclysm is
survivable only in the sigil two casts ahead; in phase 3 he lands and fights
with parryable per-element combos. The Herald (`Xalatath`, `MawArena`) and
Ataras (`SandArena`) are described in PATCH_NOTES v4.48, v4.69 and v4.70;
Ataras's v5.3.0 rework (Sand Pillars at 85/65/45%, the Fiery Sun at 35%
that only pillar cover survives, four new melee moves and Mirage Barrage)
is in his own header comment.

**Boss spell effects (v4.79)** (`entities/effects/boss_fx/BossFx.gd`): every
`BossBrain` ability gathers a glow at the boss's hand over its telegraph,
lands with an element-specific impact (fire scorch and embers, frost shards
and mist, a lightning bolt from above, a void implosion, dust and cracks),
and hazards keep an aura while they last; charges trail, summons open a
gate, pulls draw a vortex and phase changes roar. Pinnacle bolts gather at
the hand and fly as glowing shots. The bosses add their own: the Herald's
Void Lash, channelled Void Beam (core, sheath, sparks and a hum) and Feed
the Maw tendrils; Ataras's sand crescents, sand-spear thrust and globe
gates; the Lord's element sweeps on his combos and Cataclysm's burst.
Sounds are `SoundLibrary`'s `boss_*` slots, cut from CC0 OpenGameArt packs
(`tools/sfx_pipeline/fetch_cc0.js` downloads them into the raw library,
`process_sfx.js boss/` cuts them). `Enemy.begin_channel()` loops a set's
channel clip (`AnimationSet.ability_cast`, else `attack_special`) for
channelled abilities. `tests/ui_capture/capture_boss_fx.tscn` screenshots
the effects.

**Area Level** (`systems/figment_tree/AreaLevel.gd`, v4.75, user design):
the one number a Figment's monsters, drops and XP follow; player level
never feeds monster stats (it gates equipping and the XP gap). Depths 1-23
(the levelling stage) are Area Level 1-67, Tier N is
68 + N (69-89), Pinnacles are 90. Past-100 hooks (2026-12-18): a Figment
mod `area_level` (`FigmentItem.AREA_LEVEL_MOD`, none roll yet) adds its value
to the Area Level, `Pinnacle.BOSSES[id]["level"]` and `Pinnacle.enter(..,
level_bonus)` set a fight's level (`Pinnacle.area_level`), capped at
`MAX_AREA_LEVEL` 200; drops roll at most item level `ITEM_LEVEL_CAP` 100
(`AreaLevel.drop_level()`) until 100+ rewards are designed. Monster level = Area Level for every unit
(flattened); health and damage compound per level (`HEALTH_GROWTH` 1.085,
`DAMAGE_GROWTH` 1.047, fitted to real saves 2026-11-06), and
per Figment Tier on top (`TIER_HEALTH_GROWTH` 1.1, `TIER_DAMAGE_GROWTH`
1.04: x7.4 Life, x2.3 damage at T21; Depths and Pinnacles don't ramp; see
`tests/balance/probe_map_mobs`), with Figment mods, rarity and boss mods on top. Drops use Area Level + rank
bonus as item level.
Monster Armour grows with Area Level at `HEALTH_GROWTH`
(`DamageCalculator.enemy_armour_at_level`), so it stops the same share of an
on-level hit everywhere, as Evasion already did. Every regular monster sits
in its archetype's budget (`tests/balance/mob_scaling_model.gd`: effective
Life and DPS each at most 1.6x the plain unit's, power 0.85-1.9x; Unchartered
Peon is fodder); `probe_mob_scaling` prints the numbers and the multipliers
that would fit, `test_mob_scaling` checks the budget, flat hits-to-kill from
AL1 to 89 and every unit's live stats in Depths and Tiers. `mob_arena` runs
real AI fights against a Hub player for every unit and level (args levels=,
mobs=, repeats=, speed=, verbose=1; Normal rarity only) and writes
`documents/reports/mob_arena/arena_<stamp>.md` with flags (never hits, DPS
off the model, kill time off the paper). A melee unit's stop distance is
capped at 0.85x its attack range (`Enemy.MELEE_STOP_SHARE`).
`probe_kit_combat` puts crafted and looted kits on a live character and prints
seconds to kill and hits to die by Area Level (no Fate Board, no Tier ramp).
`probe_fate_boards` adds simulated or saved boards to the same kits and prints
what each board source multiplies damage and Life by. XP: credited at the player's level times
`xp_multiplier()` (zone 7 + 10% of level: below tapers to 0, above up to
+20%). The levelling stage: `FigmentItem.depth`, `FigmentRoller.roll_depth()`,
`FigmentProgress.levelling_complete()`/`max_drop_depth()`,
`GameState.depth_cleared`; the Reality Engine's free run is the next Depth
until Depth 23 is cleared, then Tier 1. The Campaign climbs them too, once its
Engine works at level 20 (user, 2026-12-24): it starts at Depth 7 (Area Level 19),
and a character who levelled on in the world skips the Depths more than about
five levels below them, never Depth 23 (`FigmentProgress.depths_behind()`).

**Enemy Rarity** (`entities/components/EnemyRarityComponent.gd`,
`data/enemies/EnemyAffix.gd`, `data/enemies/affixes/`; Patch v3.9 plus user
direction 2026-10-09): drives drop rolls, drop item level and Aether drops
(`Constants.EnemyRank` only marks bosses since v5.2.9). Rolled **per pack** in
`GeneratedMap._spawn_pack()` (`Constants.ENEMY_PACK_RARITY_WEIGHTS`
70/20/8/2); bosses and summons are Normal.
  - **Normal**: no modifiers.
  - **Elite** (blue): the whole pack is Elite and shares one pack affix that
    every member carries: Driven, Swift, Ironclad, Frenzied (survivors
    enrage when a packmate dies), Volatile (explodes after a ground warning
    when it dies), Frostbitten / Searing (hits Chill / Ignite), Bloodthirsty
    (leech and regeneration). ×1.5 Life, ×1.2 damage.
  - **Champion** (yellow): one leader of an otherwise Normal pack, with one
    real aura (Warlord's Presence, Haste, Fortitude, Renewal) that applies its
    stat lines to every enemy within 10 m, the Champion included and whether
    or not they spawned with it (a ring on the ground marks the reach), plus a
    50% chance of a second Champion affix (Dreamer, Bulwark or another aura).
    ×3 Life, ×1.6 damage.
  - **Ascendant** (orange): a Synod Vindicator, Legion Dreadknight or
    Gilded Sentinel (`ASCENDANT_UNITS`) with up to two Normal escorts and
    two affixes from its own pool: Unyielding, Juggernaut (ignores slows,
    stuns, staggers, knockback), Arcane Shell (Ward that refills), Empowered,
    Soul Eater (stronger as enemies die nearby), Blink Strike (teleports
    beside you), Frost Nova (telegraphed Chilling nova), Archon (spawns as two
    that split its Life, each dealing 65% of its damage). ×3 Life and ×1.5
    damage on top of an elite-class unit. Shown on the boss-style bar while
    no boss is fighting you.
    Each also casts its unit's own spells (`AscendantSpells.SPELLBOOKS`,
    run by a phaseless `BossBrain` with `require_sight`: only in combat,
    only with a clear line to you, 3.5 s between spells). Vindicator
    (Aetheric): Judgement, Consecrate, Vindicate. Dreadknight (Entropic):
    Dread Grasp, Blight Pool, Death March. Listed on the Monsters wiki page.
  - **Veilborne Choir removed (2026-12-11):** its seven units, models,
    packs, the Veil Destroyer Figment boss and the Cantor Ascendant are gone.
    Its five perks moved to other sources (Dread Matron, Synod Arcanist,
    Hollowed Hush, Gilded Sentinel, Aether Golem) and were renamed after
    them. The Herald of the Maw now summons Maw-touched soldiers to break
    her pylons. The Figment Tree's Veilborne fork is now a Directorate fork,
    and saved points in it carry over.
Affixes are data: stat lines (more damage/Life, move/attack speed, damage
taken, regeneration, Ward, leech, on-hit status, unstoppable), an optional
aura, and a `mechanic` id the component runs. Health bars list each rare
enemy's affixes. Stat scaling is read by `Enemy` (`rarity_component`), not
applied in the component's own `_ready()` (children ready before parents).

**Figment tiers, bands and mods** (`data/figments/figment_mods.gd`,
`FigmentRoller`, v4.72, user design): tiers 1-21 in three bands, Low (1-7),
Mid (8-14) and High (15-21). Mods come from three pools, and each band opens
one more: Low rolls Pool I only (1-3 mods), Mid rolls I-II (2-5) and High
rolls I-III (4-7). Values grow 5% per tier within a band. Every mod adds
Pack Size and Item Rarity (`FigmentItem.recompute_rewards()`).
Easy mods pay mostly in Pack Size, hard ones in Rarity.
  - **Pool I:** monster Movement Speed, Area of Effect, Cast Speed; more Boss Life.
  - **Pool II:** monster Attack Speed, Crit Chance and Crit Damage (monsters
    always have a 5% base crit chance, `Enemy.BASE_CRIT_CHANCE`; x1.5 base), extra Projectiles; more Boss Area and
    Boss Speed (cast, attack and move).
  - **Pool III:** monster Damage, damage conversion (30-50% to a random
    Fire/Cold/Lightning/Aetheric/Entropic/Pale, split and mitigated separately
    in `Player.take_damage()`); more Boss Damage.
`boss_*` mods hit the Figment boss and Ascendants (`Enemy.is_map_boss_target()`).
Enemy hooks: `Enemy.map_mod()`, `get_area_multiplier()`, `get_cast_speed_multiplier()`,
`get_extra_projectiles()`, `roll_crit()`, `get_map_conversion()`. BossBrain casts
a scaled copy of each ability (`_scaled()`): radius x area, telegraph / cast speed
(never below 60% of the original), plus extra volley projectiles. Pack Size adds
copies of a pack's own units (`GeneratedMap._grow_pack()`). Figments rolled
before v4.72 keep their old monster damage/life multipliers. Empowering one
strips those legacy mods.

**Endgame progression** (`systems/figment_tree/FigmentProgress.gd`): every
completion is recorded per style and tier (`GameState.figment_completions`,
"style:tier"). Each style is worth three Figment Tree points, one for its
first clear in each band (36 styles x 3 = 108 since 2026-11-07; v4.72 user
change from one per tier). Figments drop, and can
be empowered, at most one tier above the highest tier completed, so tiers open
one at a time. The free Reality Engine run is always Tier 1. `MILESTONES` is
the frame for the endgame story. Its texts are placeholders: the premise is
only that the Reality Engine is rebuilding one scattered memory, and whose it is
and the final encounter once every band of every style is cleared are still to be designed.

**Figment Tree** (`systems/figment_tree/FigmentTree.gd`, screen
`ui/figment_tree/`, `L` / Tab menu): a passive tree that steers what spawns in
Figments. The root is always allocated; a node needs a link to an allocated
node; a refund is free as long as everything else still reaches the root;
"Refund All" clears it. 83 nodes in six sectors (small nodes 1 point,
notables 2-3): **Terrain** (style family weights for dropped Figments, plus
notables that add Quantity in that family), **Factions** (pack weights for
Unchartered/Hollowed/Synod/Directorate packs, plus notables that add Rarity
against that faction), **Monsters** (Pack Size and Elite/Champion/Ascendant
weights; Ascendancy gives them an extra drop roll), **Rewards** (drop chance
per category: currency, Slates, Lenses, uniques, gear), **Encounters**
(extra chests, chest loot, boss Gold/XP, boss drop rolls, extra Maw Fragment
chance), **Figments** (Figment drop chance, a chance for a dropped Figment to
roll a tier up, and Deeper Reality: +1 mod). Effects are summed by
`FigmentTree.effect(key)` and apply only inside a Figment. Known gap: changing
the tree while a portal back into a Figment is open can reshuffle that map's
packs when it is rebuilt.

**Lenscrafter** (`entities/interactables/lenscrafter/`, v5.11.0): a Hub NPC on the west
platform, a clockwork artisan at a grinding bench. VendorScreen stock of 6 Lenses (rolled at 2x loot rarity, rerolled on
level-up), buys Lenses only, and a "Lens Services" list for carried Lenses:
Recut (radius modifier, 60 Gold), Regrind (Lens modifiers, 80), Polish (rarity
+1 up to Rare, 120/300). **Recombinator** and **Slate Splitter** (`entities/interactables/recombinator/`,
both `SlateStation` with a mode; rules in `systems/crafting/SlateRecombinator.gd`),
side by side on the east platform. Both open `ui/slate_bench/SlateBenchScreen.gd`:
bench boxes on the left, the inventory on the right; drag a Slate onto a box or
right-click it, click a box to take it back, closing returns everything
(inventory, then stash). Recombinator: two Slates of the same kind -> one
(100 Gold; better roll of a shared modifier, each other modifier kept at 65%,
Rare limits). Splitter: a Slate with 2+ crafted modifiers -> two halves (150
Gold; both marked split, can't split again). Lenses must be taken out first.
All prices are placeholders.

**Shops** (`entities/interactables/gear_shop/`,
`entities/interactables/spell_test_shop/`,
`entities/interactables/brand_shop/`, `ui/shop/ShopScreen.gd`): three Hub
interactables, same walk-up-and-`E` pattern as the Reality Engine.
**GearShop** sells 6 `ItemRoller`-rolled items per Hub visit for Gold (a
brand-new invented currency — see gap below), cost scaled by rolled
rarity, plus a "Reroll Stock" action button (invented `15` Gold) to
refresh the offered items on demand without leaving. (The AmmoStore was
removed in v5.12 when ammo became unlimited.) **SpellTestShop**
lists every ability under `data/abilities/instances/` for free — an
explicit testing/debug tool (user-requested), not a designed economy
feature, so you can unlock everything without grinding Tome drops while
testing other systems. (The old BrandShop was removed with the Cube in
Rev2 - Brands drop as loot only.) The shops share one generic `ShopScreen` (caller supplies the entries + a buy
callback, plus an optional single "action" button for GearShop's reroll —
same "one shared screen" shape `ItemCard` already uses for item/slate/
ability display). New-game starting Gold is 1,000,000 (2026-09-06, dev/
testing convenience — `GameState.reset_to_defaults()`; Continue restores
whatever a save actually has).

**Loot generation** (`data/items/item_roller.gd`,
`data/abilities/tome_roller.gd`, `entities/pickups/loot_pickup/`,
`entities/pickups/gold_pickup/`): killing an enemy can drop up to six
different things (Gold, Gear, a Skill Tome, a Brand, a crafting
consumable, or a Slate — first match wins, "one drop max per kill" per
the existing convention). **Gold**: `Enemy.gold_reward` (per-archetype, invented)
spawns as a visible `GoldPickup` — a small spinning coin, auto-picked-up
on touch — rather than being granted instantly.
**Coin (2026-12-11):** money is Copper, Silver and Gold, 100 to the next
(`systems/economy/Coin.gd`). It's stored as one Copper total,
`GameState.coin`, and shown as "12g 4s 50c" on the HUD and shops.
**Coin rescale (2026-12-17, user: "make gold scarce"):** every price and
drop is in Copper. Enemy definitions roll drop points
(`gold_reward_min/max`); `AreaLevel.coin_per_point(level)` (a log-interpolated
table, user's bands) turns them into Copper: commons drop Copper early, low
Silver at 30-50, two-digit Silver at 60-90, and from 90 any monster has a 1%
chance of a whole Gold (`coin_drop`). Non-boss drops stop at 99s 99c, so
elites cap there too. Figment bosses roll 40 points (uncapped) and chests
15-45 at their tier. Shops (1 old Gold = 10 Copper), Lenscrafter, Slate bench, ability level-ups and Figment empowering
are x10 in Copper; the crafting stations went lower (Rime Tar Condenser 40 Silver, Extractor 5 Silver). Gold is meant to
be a savings milestone, not pocket change. Money code uses `GameState.coin`
and `Coin.format`; `GameState.gold` (whole Gold) is left for old callers.
Saves carry `coin_scale`; older ones are divided by 1000 on load. **Gear**: invented `35%`
base chance — `ItemRoller.roll()` duplicates
one of the existing hand-authored base items (a real weapon, armor piece,
shield, or accessory — see gap below for why) and re-rolls its rarity +
affixes. Rarity -> affix count now matches Section 18's real table
exactly (Common 0, Uncommon 0-2, Rare 0-6 — a Rare item genuinely can
roll with few or no affixes, per the doc's own "Rarity determined by
base quality, not affix count"), skewed toward higher rarity by the
Map's `loot_rarity_multiplier` (also previously inert, now real). Affix
*values* roll in 5 tiers (Tier 1 best, each ~80% of the tier above —
loosely modeled on the doc's own mod-tier tables' shape, e.g. Section
16's Flat Armor Mod Tiers), gated by a `power_level` (the active Map's
`tier`, or player level as a fallback for the Hub's GearShop) — higher
power unlocks access to better tiers, not a guaranteed roll of one.
(**Superseded 2026-12-16**: Phase A of the crafting overhaul removed gear modifier rolling; drops are bare bases. The history below is kept for reference.) **Weapons roll from a separate, real affix library as of Patch v3.9**
(`data/affixes/weapons/<type>/*.tres`, 96 files across the 9 damage types
+ generic + base-type-exclusive, `ItemAffix.weapon_type_filter` gates the
exclusives by type key or by kind, "melee"/"ranged"/"conduit" — transcribed directly from the Patch v3.9 doc's own Tier-1
tables) instead of the generic `AFFIX_POOL` below for Rare weapons
specifically — split into real prefix/suffix pools (max 3 each, no
duplicate `stat_key`s), still scaled through the exact same tier-decay
mechanism as everything else since the doc never gives tiers past T1.
Every other item category (Armor/Shield/accessories) still rolls from
`AFFIX_POOL` unchanged.
`flat_<stat>` affixes (`flat_strength`/`flat_agility`/`flat_intellect`)
are real, not descriptive-only — gear's stat source (see Player section
above); `flat_ward` and the 4 `*_resistance_pct`
affixes are real too as of Patch v3.2 (Ward pool size, Resistance
mitigation - see the Combat formula section above); the damage/armor
increased-% affixes are still descriptive-only (see flagged gap).
**Skill Tomes**: a flat invented `3%` chance per drop roll gives a `SkillTome`
for a random ability the player doesn't already own (`TomeRoller.gd`); the
Gear Shop also sells Tomes of the basic skills in `GearShop.TOME_ABILITY_IDS`
(bought Tomes are learned at once). Item Rarity (Quantity and Magic Find were removed 2026-12-16) also raises modifier tiers and
drop quality (`Loot.gd`, 2026-11-27). Gear/Tomes both spawn as a
`LootPickup` — a floating/bobbing placeholder sphere colored by rarity,
auto-picked-up on touch (a judgment call, see gap below). Gear lands in
the slot inventory (`GameState.inventory`, persisted in full) and is
equippable from `InventoryScreen`, or stays on the ground if there's no room; a Tome unlocks its ability into
`GameState.owned_ability_ids` and shows up in `AbilitiesScreen`.

**Crafting Overhaul Phase 1** (2026-12-16, `documents/` brief
`Aether_Crafting_Overhaul_Phase1_ClaudeCode_Brief.md`, phases A-G). Phase A
wiped the old systems; every save from before `SaveManager.SAVE_VERSION` (3)
is refused.
- **Removed in Phase A**: Rev3 crafting (Siphon, residue pools, Siphon station
  and screen, `CraftingResolver`, foresight, Vestige/killed-boss tracking),
  gear modifier rolling (`AFFIX_POOL`, `data/affixes/weapons/`,
  `GearModifierPool`, the affix half of `ItemRoller`), jewels and gems (items,
  rollers, socket overlay, the gem grid in the Currency tab), Item Quantity and
  Magic Find (Item Rarity stays), the tetris grid and `FootprintTable`, the F6
  debug inventory, and `AmmoInventory`. No migration code is left anywhere.
- **Crafted rarity** (Phase B): gear below Unique sits on
  `Constants.CraftedRarity` (Basic, Grand, Rare, Heroic, Epic, Arcana,
  Celestial, Divine; names in `data/items/rarity_text.tres`), stored as
  `Item.crafted_rarity` + `Item.rarity_score`. `systems/crafting/RarityScore.gd`:
  score = share-weighted mean of the slots' material rarity values (a slot
  with several units averages them; gem and fuel slots skipped), tier =
  `RARITY_BANDS`, benefit multiplier = smooth `RARITY_MULT_CURVE` (1.0-3.0).
  Colour, beam (`CRAFTED_RARITY_BEAM`) and card frame lines
  (`CRAFTED_RARITY_FRAME`) per tier; `Item.uses_crafted_rarity()` picks it.
  Uniques/Mythics, Lenses and Monster Infrequent green are unchanged.
  Enemy gear (Phase E) takes its tier from its materials.
- **Materials** (Phase C): 131 `MaterialDef`s in `data/materials/<id>.tres`
  (generated; ids listed in `MaterialCatalog.IDS`, names in
  `material_text.tres`). Group, line, rarity value (flat 6.0) and
  `role_benefits` are placeholders. Materials are inventory stacks keyed by
  id; a Trophy's key also holds its grade and source enemy
  (`teeth#3@orc_grunt`), so only matching Trophies stack, and its rarity value
  comes from the grade (`TROPHY_GRADE_VALUE`). `CurrencyText` names/describes
  material keys through `MaterialCatalog`. The stash has a Materials tab
  (`SlotInventory.Accepts.MATERIAL`, "materials" affinity).
  `MaterialAffinity.blend` mixes affinities (strong family + weaker broad
  lean) by slot share. `DamageRangeProfile` + `DAMAGE_RANGE_PROFILES` give
  each damage type's min/max shape (not wired into combat yet).
  `EnemyDefinition.trophies` lists each enemy's Trophy types; `Enemy` drops
  one at `TROPHY_DROP_CHANCE` (Bosses always), grade rolled by
  `Trophies.roll_grade` with `TROPHY_LEVEL_BIAS`. New faction names are in
  `data/world/faction_text.tres`; enemies keep their old faction ids.
- **Styles and crafting** (Phase D): `StyleDef` (`data/styles/<id>.tres`;
  `StyleCatalog.IDS`) = a gear line (`item_kind`, at the craft level via
  `ItemRoller.base_for_line`), slots
  `{role, allowed_categories, share, count_rule}` (main ingots
  `1 + ceil(level / 9)`), a fuel slot (its share is the bonus added to
  compatible materials), sockets (-1 = the base's socket rules), station and
  profession. **Armour families** (2026-12-22): six styles, each making a
  helmet, body armour, gloves or boots (`StyleDef.pieces`: EquipmentSlot ->
  base line; `CraftPlan.piece` picks one): Plate (Armour), Brigandine (id
  `gambeson`, Armour/Evasion), Runeplate (Armour/Ward) at the Forge, Leathers
  (Evasion, Tanner) at the Tannery, Nightweave (Evasion/Ward) and Robe (id
  `cloth_robe`, Ward) at the Loom. A smaller piece takes
  `CraftResolver.PIECE_SHARE` of the material lines and main units (helmet
  0.5, gloves and boots 0.4); enemy kits use the same families and share. The
  Tannery both processes and crafts (`StyleCatalog.STATIONS` `crafts`,
  `WorkshopScreen.set_making`, `TanneryView`). **Style grades and additions**
  (2026-12-22): `StyleDef.additions` lists the optional slots a style offers
  (`StyleDef.ADDITIONS`: plating = metal read as main, padding = fabric read as
  liner, engraving = stone, mineral or Trophy read as trim). Each has share
  `STYLE_ADDITION_SHARE` (0.2), adds `STYLE_ADDITION_FAILURE` (3 points), stays
  out of the rarity score and takes no fuel bonus. A style is learned at Field;
  a repeat recipe raises it to Guild, then Master's
  (`CraftingProgress.raise_grade`, saved as `grades`).
  `CraftResolver.working_grade` is the grade a craft works at, and its addition
  limit: Guild needs item level 25, Master's item level 50 and the workbench
  (`STYLE_GRADE_LEVELS`). A style without additions stays at Field. Enemy gear
  never carries additions. **Shields** (2026-12-22) are
  six styles of their own (category `shields`), one per family's defences and
  material slots: Tower (Armour), Kite (Armour/Evasion) and Sigil Barrier
  (Armour/Ward) at the Forge, Buckler (Evasion) at the Tannery, Mystic Buckler
  (Evasion/Ward) and Rune Shield (Ward) at the Loom. They take the off-hand
  share, 0.6 (`CraftResolver.piece_share`). **Pairings** (2026-12-22):
  `Pairings.PAIRS` names two materials that give an item one extra effect when
  both are in it (any slot, socket or fuel). `Pairings.active(plan)` picks the
  one an item gets (`CraftPlan.pairing` is the player's choice),
  `CraftResolver.build_item` stores it as `Item.pairing` (saved), and
  `Pairings.value_of` scales it by item level and piece share.
  `PairingEffects` (child of Player) runs the effects of equipped gear; copies
  don't stack. `CraftingProgress` saves what a character has found: `pairings`,
  and `seen_materials`, the pairing materials it has ever held
  (`note_material`). Stations light the parts through `StyleOutline.draw_lit`.
  Test: `tests/pairings/test_pairings.tscn`. Weapons have one placeholder
  per family (blade, hafted, bow, firearm, fist, caster). `CraftPlan` holds
  the picks; `CraftResolver` gives needed units (`slot_count`: the style count
  x `CRAFT_TIER_UNIT_MULT` by result tier, x1.25 Heroic up to x3 Divine; fuel
  and gems stay 1), layers (a Damascus billet
  main = its two metals at `DAMASCUS_LAYER_SHARE` each, its folds raise the
  ceiling and the failure), score/tier, stats (benefits x share x rarity mult) as plain item
  lines, steering, failure chance (`CRAFT_FAILURE_BASE` x expertise x
  station x Master's x the main billet's folds, + soft gate), loss on failure
  (`FAILURE_LOSS_SCOPE`) and the craft. Rolls are seeded from the plan and
  `CraftingProgress.nonce`. Celestial/Divine need the station's Master's
  workbench, as do **Master's styles and materials** (`StyleDef.master`,
  `MaterialDef.master`; `CraftResolver.master_material`). Processing a Master's
  material needs it too, at stations that take one
  (`ProcessingRecipes.needs_master`; the Smelter has none, so Darksteel and
  Adamantium smelt freely). The workbench is drop only: **Master's Plans**
  (`MasterPlans`, right-click to install; `MASTER_PLANS_*`: Area Level 30+,
  x10 for bosses). Master's materials today (a placeholder section):
  Starlite, Abyssium, Adamantium, Darksteel, Orichalcum, Godseye, Amphyere,
  Bloody Heart, Kilaxes, Entwood, Ivorywood, Pristine Leather, the seven
  dragonhides, Wraithskin, Krakenskin, Aetherweave, Temporal Silk, Voided Silk,
  Demonhair. No style is master yet. **Material tiers:** a material's tier
  is the band its `rarity_value` falls in (`MaterialCatalog.tier_of`), on the
  same eight-tier ladder as crafted items; values sit inside their band
  (`documents/reports/Material_Rarity_Ladder.md`). Master's materials are all
  Arcana or higher; the picker dims them without the workbench. **Part
  rules:** `MaterialDef.role_benefits` lists the parts a material goes in
  (`fits_part`, enforced by `StyleDef.allows`, so picker, craft check and
  `EnemyLoadout` all follow it; `all` = any part; no benefits = any part).
  A benefit line with `on: weapon|armour` only applies to that item kind
  (`StyleDef.is_weapon`). **Orphaned stats on materials** (2026-12-19,
  `documents/reports/material_expansion.md`): each Trophy gives one weapon
  and one armour line in secondary/trim (grip and stock read those too), e.g.
  Horn Riposte crit / Ward on Parry; typed gems have a `trim` list, which a gun
  sight reads before `enhancement` (per-element ailment lines); fuels have a
  `fuel` list that `CraftResolver._fuel_part` applies at the fuel slot share x
  rarity, weapons only (conversion and gain as extra). Five new fuels carry the
  rest: Voltaic Slurry, Aether Distillate, Grave Pitch, Pallid Ether, Frost
  Cordite; 2026-12-23 added Tungsten, the Arcana metal (Directorate and Karvis
  Legion gear, Arcana monster loot; no Master's workbench) (131 materials). Trophy and fuel lines are set in their files; gem
  trim lines are in the generator (`GEM_TRIM`). Values come from `tools/crafting/material_parts.py`
  (category templates x per-tier growth by stat class: flat pools and
  defences x1.14, attributes x1.072, percentages x1.039, resistances and Move
  Speed x1.0; extra main line at Epic+, elemental resist lines). **Item level
  and material tier share item power evenly** (user, 2026-12-23): level says how
  strong gear is for where you are, tier how good a make it is.
  `CraftResolver.level_multiplier` scales each line by `LEVEL_MULT_MAX` of its
  `LEVEL_STAT_CLASS`; a new stat key on a material needs a class there. Items
  made before this keep their lines. Item level still picks a stepped base for
  weapon damage and defence until bases merge into styles
  (`documents/Item_Level_Design.md`). Part shares are main 1.0 / secondary 0.6 / liner and trim 0.4.
  `tests/balance/probe_crafted_kit` prints an on-level kit every 10 Area
  Levels; see `documents/reports/Material_Part_Rules.md` and
  `documents/reports/Item_Rescale.md`.
  **Monster loot** (`systems/loot/MonsterLoot.gd`): faction junk stacked as
  `loot_<id>#<tier>` (Materials tab), dropped by `Enemy._maybe_drop_monster_loot`
  (`LOOT_DROP_CHANCE`, bosses `LOOT_BOSS_COUNT`), tier centred on Area Level
  (`LOOT_TIER_PER_LEVEL`), then thinned by `MonsterLoot.scarcity_step`
  (`LOOT_TIER_KEEP`: Grand keeps its tier 80% of the time, down to 2% at Divine,
  else step down a tier and check again; Item Rarity multiplies the chance up
  to `LOOT_KEEP_RARITY_MAX`), so
  top tiers stay rare in their own zones. Sells to the Gear Shop by the stack
  (`LOOT_TIER_SELL_MULT`; `VendorScreen._sell_stack`) or breaks down whole at
  the Salvage Station (`LOOT_SALVAGE_CHANCE`, worse than gear); yields pick a
  material of the category at the loot's tier. `CAPTURE_LOOT=1` with the
  salvage station or shop capture. **Town demand** (`systems/economy/TownMarket.gd`):
  materials and loot sell by the stack at the Gear Shop for base
  (`MATERIAL_SELL_PRICE` / loot price) x plenty/scarcity x over-tier cut,
  / (1 + pressure / depth); pressure per good per town lives in
  `GameState.markets` (saved) and eases over play time
  (`MARKET_RECOVERY_SECONDS`). GearShop exports `market_id`, `market_level`
  (0 = player level), `plentiful`, `scarce`. `CAPTURE_MARKET=1` with the shop
  capture. **Jewellery** (Gem Bench `ring` / `amulet` styles, craft-only bases
  in `data/items/crafted/`, loaded via a res:// `item_kind`): slots band,
  setting (optional), chain (amulet), one Enhancement gem. Slots may be
  `optional` and read benefits `as` other parts; `CraftResolver.jewellery_stats`
  multiplies the setting by the band (`JEWEL_*` constants), a bare band gives
  its own Trim line. `workshop gem [amulet] [bare]` captures. Crafted weapons take their dominant damage type's range.
  `ProcessingRecipes` (Smelter, Tannery, Refinery + Rime Tar Condenser),
  `Salvage` (per-unit returns, capped). `GameState.crafting`
  (`CraftingProgress`: known styles, expertise XP, upgrades, nonce) saves
  with the character. `StyleRecipe` items drop rarely and are learned by
  right-clicking them. The hub's south-west workshop platform
  (`MemoryNexus._build_workshop`) holds a `CraftingStation` per station,
  each opening `WorkshopScreen` (Dev mode adds a fill button). The
  Recombinator stays where it was.
- **Crafting screen** (Phase G): gear stations open `CraftView` in a
  1440x860 frame: Styles (known styles, item level, expertise bar), the
  Blueprint (a `MaterialTile` per slot, fuel and sockets; clicking
  one opens a picker of fitting materials from the inventory and stash,
  best value first, greyed when short) and the Result (a `RarityBar` with
  the tier bands, the multiplier, a live `ItemCard` of the item the seeded
  roll would make, failure chance, the exact failure loss, Craft).
  Processing, Salvage and the Extractor keep compact lists. Material cards
  (`ItemCard._add_material_lines`) show grade and source (Trophies), rarity
  value, lean, affinity, damage type, fuel targets and benefits by role;
  crafted items keep that to the Alt card: style, score and rarity multiplier,
  then each part (`Item.craft_parts`, saved; built by `CraftResolver.parts`,
  which `stats` sums) with its benefit, multipliers (part share, band,
  rarity, folds) and result. Wiki tabs
  Materials, Styles, Trophies, Stations (`CraftingWiki`). Captures:
  `capture_ui` modes `workshop`, `workshop_card`, `workshop_hub`, `sigils`.
  Styles sit under collapsible categories (`StyleDef.category`, names in
  `StyleText.categories`). **Profession sigils** (`ProfessionSigil`, drawn
  in code): a medallion per profession, plus Smelter, Refinery, Salvage and
  Extractor symbols; shown in the station header, on each style, by the
  expertise bar and over each hub station (SubViewport -> Sprite3D).
  **Item outline** (`StyleOutline`): the Forge, Loom, Engineering Bench and
  Gem Bench draw the item the style makes in the middle of the blueprint. An
  empty slot's parts are dashed outlines; a picked material fills them in its
  colour, sockets included. Shapes are polygons per slot role, one set per
  style id (`_build`, `_build_gun`; guns are dieselpunk: riveted receivers,
  vented jackets, drum, pan and stick magazines); a style without its own
  uses `CATEGORY_SHAPE`. The ring and amulet are drawn by `GemBenchMount`.
  Add a shape with each new style. `capture_ui` mode `outlines` renders them
  all; `CAPTURE_STYLE=<id> CAPTURE_PICKS=main:steel,...` shoots one part-filled.
  **Stages**: a station whose view returns true from `staged()` (the Forge so
  far) splits the screen into pages behind a stage bar, moved between freely
  (`CraftView.go_to`): Pattern (`StyleCard` grid, piece, item level,
  expertise), Materials (the drawing with the style's own slots, a tall
  picker, the result) and Finishing (fuel, additions, sockets; optional).
  What a failure costs and the rarity multiplier are tooltips there. The
  station reopens on Materials with its last plan
  (`CraftingProgress.last_plans`, not saved). `CAPTURE_STAGE=0..2` picks the
  page in `capture_ui` mode `workshop`. Material names in the stations go
  through `AetherStyle.readable`, which lifts dark colours.
  **Per-station views**: `CraftView.for_station` picks the view; a station
  view extends CraftView and overrides its hooks (`_word` for headings and
  buttons, `_dress_style_button`, `_dress_craft_button`, `_new_slot_tile`,
  `_new_score_bar`, `_picker_height`) or a whole column. The Forge
  (`ui/workshop/forge/`) lays the blueprint on a drawn anvil (`ForgeAnvil`:
  main on its body glowing in the predicted rarity colour, the stage's other
  slots in rows above, fuel in a coal hearth),
  ingot-mould slots (`ForgeSlot`), the rarity as hot metal (`ForgeHeat`),
  iron pattern tags, and Strike (sparks, or a crack on failure, from
  `last_craft`). Words: Patterns / On the anvil / Quench / Chance to crack.
  **Damascus** is a Forge recipe, not a slot: "Fold Damascus" is the
  last pattern card (`CraftView.select_fold`, `Damascus.Fold`): two different
  metals or alloys, a fuel, 1-`DAMASCUS_MAX_FOLDS` folds and a pair count;
  each pair takes one of each metal and `DAMASCUS_FOLD_FUEL` fuel per fold
  and makes `DAMASCUS_BILLETS_PER_PAIR` billets. Folding never fails. A
  billet is a material keyed `damascus~<folds>~<metal>~<metal>` (metals
  sorted; `Damascus.key`, def `data/materials/damascus.tres`, not in
  `MaterialCatalog.IDS` so it never drops); its value is its metals' mean,
  and it only fits a style's main slot. On the anvil the first metal sits on
  the face, the second left, folds and pairs above them. `workshop fold`
  captures it.
  The Loom (`ui/workshop/loom/`) draws a loom (`LoomFrame`) whose cloth
  previews the picks (main = body, secondary = weft stripes, trim =
  selvedges, liner = hem, a sheen in the rarity colour), the main slot on the
  cloth, other roles as spools threading to the warp beam, fuel heating a dye
  pot, sockets as bead settings; spool slots (`LoomSlot`), the rarity as a
  woven band (`LoomBand`), indigo cloth-label styles, and Weave (the shuttle
  crosses the shed, or warp threads snap on failure). Words: Drafts / On the
  loom / Off the loom / Chance to snag. **Bench stations** (Gem Bench,
  Engineering Bench, Laboratory) extend `BenchView` (`ui/workshop/bench/`):
  the blueprint is a drawn `BenchScene` with the slot tiles placed around
  it (main bottom centre, other roles on top with threads to `focus()`,
  fuel left, sockets right), slots extend `StationSlot` (the main
  one pulses in the rarity colour), and `play_set(ok)` plays the
  after-craft effect. The Gem Bench
  (`ui/workshop/gem_bench/`) holds a ring upright in a ring clamp
  (`GemBenchMount`: band in the main material with a trim inlay, the stone
  in the secondary's colour in claws, socket stones on the band's sides, a
  lamp glow in the rarity colour), velvet-tray slots (`GemBenchSlot`), the
  rarity as a row of cut gems (`GemBenchGems`), and Set (claws close with a
  sparkle, or the stone fractures). Words: Designs / On the bench /
  Finished piece / Chance to fracture. The Engineering Bench
  (`ui/workshop/engineering/`) draws a clockwork device on a blueprint
  sheet (`EngineeringRig`: housing = main, drive gear = secondary, small
  gears, pipe and boiler = trim, a fuel lamp, socket lenses; gears turn
  idly), riveted brass porthole slots (`EngineeringSlot`), the rarity as a
  pressure gauge (`EngineeringGauge`), and Assemble (gears spin up with
  steam, or jam and throw teeth and a spring). Words: Schematics / On the
  drafting table / Assembled / Chance to jam. The Laboratory
  (`ui/workshop/laboratory/`) draws a flask on a ring stand over a burner
  (`LabApparatus`: liquid = main, swirl = secondary, cork and stand =
  trim, condenser to a receiving vial that fills with the score, socket
  vials in a rack), glass-jar slots (`LabSlot`), the rarity as test tubes
  (`LabTubes`), and Brew (the liquid flashes to the rarity colour with
  vapour, or boils over and cracks). Words: Formulae / On the burner /
  Decanted / Chance to spoil. None of the three has styles yet, so
  `capture_ui workshop gem|engineering|lab` previews a stand-in style
  (`_stand_in_style`) through `CraftView.preview_styles`; a style whose
  `item_kind` has no base can't be crafted (`CraftResolver.error`).
  `CAPTURE_STRIKE=1` with `capture_ui workshop [loom|gem|engineering|lab]`
  shoots it mid-strike (`CAPTURE_AT` sets when); add `CAPTURE_FAIL=1` for
  the failure look. **Salvage Station**: `SalvageView`
  (`ui/workshop/salvage/`): salvageable gear on the left (crafted first),
  the picked piece in a vice by a grinding wheel (`SalvageRig`, a
  `ProcessStage`), its craft materials as iron tags (Up to n, then
  Returned/Lost after a breakdown), the return chance, and Break down
  (confirms first when the piece has a Monster Infrequent perk; the wheel
  spins up, sparks fly, the piece splits). `capture_ui station
  salvage_station` adds a crafted plate; `CAPTURE_STRIKE=1` breaks it. **Processing stations** (Smelter, Tannery,
  Refinery) share `ProcessView` (`ui/workshop/process/`, built by
  `WorkshopScreen._build_process`; `STYLES` holds each station's accent,
  tag look and words): recipes in the station's look, its drawn scene (a
  `ProcessStage`), input/output/byproduct `ProcessTag`s (cut leather tag,
  riveted iron plate or brass label), a batch picker (-, +, 10, Max) with
  the profession's expertise, and the action button, which plays the scene.
  Scenes: `TanneryRack` (a laced hide; a fleshing blade scrapes it into
  the leather's colour), `SmelterFurnace` (brick furnace, the crucible
  tips and pours into an ingot mould that cools to the metal's colour),
  `RefineryStill` (copper pot still, vapour along a swan neck through a
  coiled condenser, the flask fills). `CAPTURE_STRIKE=1` with `capture_ui
  station <smelter|tannery|refinery>` runs a batch of 10 and shoots
  mid-scene (`CAPTURE_AT=seconds` to pick the moment).
  **Station backdrops** (`StationBackdrop`, code-painted placeholders until
  generated art): a tinted glow, a faint silhouette of the station's
  equipment and drifting motes behind each station screen; `capture_ui
  station <id> [bare]` shoots one. A station with
  `ui/workshop/backdrops/<id>.gdshader` gets that painted scene instead
  (all ten have one). Forge is standalone; the other nine include
  `backdrop_common.gdshaderinc` (hashes, SDFs, wall materials, motes, light
  shafts, `finish`, `edge_shade`) at the top, define `scene(p)` (distance,
  material id) and `sd_occ(p)`, then include `backdrop_lighting.gdshaderinc`
  (normals, soft shadows). `opacity` (0.45) keeps menus readable; bare
  capture mode raises it to 1 to judge the art. Each station has its own
  scene, materials and light: Smelter clay furnace and pour, Refinery copper
  still, Tannery hides in a sunbeam, Loom with twill cloth and shuttle, Gem
  Bench lapidary wheel and crystal caustics, Engineering pegboard/gears/
  pendulum, Laboratory alembic and flasks, Salvage scrap heap and grinder
  sparks, Extractor rune wall and crystal arc.
- **Enemy gear and drops** (Phase E, kits 2026-12-18): an enemy carries the
  gear it uses, its `MonsterArmoury` kit (definition file name -> pieces:
  weapon type or exact armour/shield line, style, chance, drop weight). Each
  piece is crafted through `CraftResolver` with the kit line swapped in for
  the style's base (`EnemyLoadout.kit_style`), materials at its level
  (`MATERIAL_LEVEL_PER_VALUE`) kept to the faction palette
  (`FACTION_MATERIALS`, `stray` chance to leave it). Helmets, gloves, boots
  and shields take `PIECE_SHARE` of the material lines (a "piece" factor in
  the Alt breakdown). Optional pieces rise with quality and Item Rarity
  (`OPTIONAL_LIFT`); spares from the kit roll at `ENEMY_GEAR_SECOND_CHANCE` x
  `SPARE_SCALE` x Item Rarity, then x`ENEMY_GEAR_EXTRA_DECAY` (no cap). No kit
  = no crafted gear carried or dropped (beasts, constructs, most Hollowed and
  bosses). Drop order is weighted by slot (weapon first most often).
  `MonsterArmoury.validate()` (run by test_drops) checks the table; add a kit
  when a new humanoid gets a model. Generated at first ask, usually death.
  **Every material has a source** (2026-12-22): gear, monster loot, or a
  Holding when `MaterialDef.holding_only` names its kind: the crops, and the
  top end of each line that reaches Celestial or Divine (user). Adamantium is
  `processed_only` (Smelter). Neither kind drops (`MaterialDef.drops()`), and
  no recipe may need one until
  Holdings produce; test_drops `sources` checks all of it.
  **Rarer materials are scarcer** (user, 2026-12-22): a pick weighs each tier
  by `MATERIAL_TIER_WEIGHT`, shared by the tier's materials, and
  `TROPHY_LIFT_MAX` keeps Trophy grades in order. A faction palette with only
  rare fits for a part mostly falls back to ordinary materials
  (`EnemyLoadout._keeps_palette`), so no faction wears Epic by default. Pristine
  Leather (Arcana) takes three hides. Check any change with
  `tests/balance/probe_material_drops`; coverage gaps are listed in
  `documents/reports/Material_Review.md`.
  The material level gate is hard: an item level 5 enemy never carries
  Starlite (level 74); test_drops checks every kit at item level 7.
  Enemy rarity/Boss quality steps and Item Rarity lean picks toward
  higher-value materials and Trophies (its own, `ENEMY_GEAR_TROPHY_CHANCE`),
  so the gear's crafted tier rises. A gear drop (`Enemy._gear_drop`) is a
  Unique/Mythic when the rarity roll reaches one, else the next carried item
  (with Item Rarity's quality roll). Since 2026-12-18 the only catalog unique
  is the Band of Wishes (Mythic), so Unique rolls always fall through; the
  `unique_*` mechanics in `UniqueEffects` stay unused for a redesign. Trophy grades also take Item Rarity
  (`TROPHY_RARITY_BIAS`). The Common cull spares perk items and non-Basic
  tiers. Stat keys combat reads are kept; their text lives in
  `data/items/stat_text.gd` (`StatText`).
- **Modifier rolling that remains**: Lenses (`LensModifierPool`) and Slates
  (`SlateModifierPool`), both through `systems/crafting/ModRoller.gd`, on one
  rarity system (Phase E): `RARITY_MOD_COUNT` 2/3/4 for Common/Uncommon/Rare,
  `RARITY_VALUE_LUCK` (x Item Rarity) tilting toward better tiers, and
  `SLATE_PAIRING` weighting modifiers that pair with one already rolled (same
  damage type or a shared `ModRoller.FAMILIES` family). The wiki Modifiers
  page shows only these.
- **Physical crafting items**: Orb of Tempering (quality on weapons and
  armour) and the **Stone of Vharos** (the old Shard of Tharsis, id still
  `shard_of_tharsis`): corrupts an item, 50% No Change, 50% Resocket
  (`CorruptionSystem`, `CorruptionOutcome.Resocket`). Corrupted items only
  take Tempering. Right-click either in the inventory or the stash's
  Currency tab, then click an item. Names/errors live in
  `data/crafting/currency_text.tres`.
- **Figment crafting** (Phase F): **Dust of Dreams** (`dust_of_dreams`, a
  crafting consumable) rerolls every mod on a Tier Figment, like a fresh drop
  of that Tier (`CraftingSystem.dust_figment`). The **Stone of Vharos** on a
  Tier Figment always makes a **Hellscape** (`CraftingSystem.make_hellscape`,
  `FigmentItem.is_hellscape`, corrupted): monster Life and damage x1.5, speed
  x1.2 (`HELLSCAPE_*`, via `FigmentItem.monster_*_mult()`), +100% Item Rarity
  (`HELLSCAPE_RARITY_BONUS` in `recompute_rewards`). Hellscapes can't be
  dusted, empowered or corrupted again; Depth Figments take neither.
  Enemies drop Dust on their own uncommon roll (`Constants.roll_dust_count`:
  `DUST_DROP_CHANCE` x Item Rarity, piles of 1 + up to 2 x Item Rarity);
  chests can still roll it as currency. The Orb of Extraction and its
  Infrequent Orb (`PerkOrb`) are retired: the Extractor moves perks.
- **Monster Infrequents** (`data/perks/`): one of the enemy's carried items
  (`MonsterInfrequent.roll_from`; a fresh enemy-style item when none fits)
  with one perk (`Item.perks`); its tier comes from its materials. Dropped
  only by the perk's source enemies (`PerkCatalog`, 20 placeholder perks) at
  `DROP_CHANCE x MI_RARITY_SCALE`, shown green with a bigger beam.
  `PerkEffects` (on the Player) runs them; two copies count once. The
  Recombinator's Gear tab (`GearRecombinator`) takes two infrequents of the
  same type; each perk survives at 65%, 1-2 kept. The workshop's Extractor
  (`Extractor`, `EXTRACT_COST` Gold) moves all of an infrequent's perks onto
  another gear item as one package and destroys the source; refused up front
  past `MAX_PERKS` or when a perk doesn't fit. Dev: the Gear Shop stocks 6
  MIs at 1 Gold.
- **Inventory (B)**: a slot inventory (`systems/inventory/SlotInventory.gd`,
  `GameState.inventory`). GW2-style bags: the Backpack (`BACKPACK_SIZE` 20)
  plus `BAG_SLOTS` (4) bag slots. A bag is an `InventoryBag` item, one size
  per crafted rarity grade (`BAG_SIZES` 6..40, `BAG_PRICES`); Basic-Epic
  from the Gear Shop, Arcana-Divine from the Tannery (`bag_5`..`bag_7`).
  Right-click a bag or drop it on a slot to equip it (`GameState.equip_bag`;
  a full row of slots swaps out the smallest smaller bag); click an empty
  bag's slot to take it out. The board is one 10-wide `SlotInventory` whose
  `sections` (one per bag) each start a new row; `is_usable()` shuts the
  cells past a bag's end. Compact (`SlotInventory.compact()`) merges stacks
  and packs gear first, then items, then stacks. Every item
  takes one slot; currency stacks to 100 per slot. Right-click or drag onto
  a paper-doll slot to equip (displaced gear takes the freed slot, or the
  swap is undone if there's no room), click the paper doll or drag a piece
  back to the grid to unequip, left-drag moves, Q drops the hovered item. Full
  inventory leaves pickups on the ground ("Inventory full" on the HUD).
  Older saves with a bigger inventory shrink on load; what no longer fits
  goes to the pouch, then the stash (`SaveManager._fit_inventory`).
- **Materials pouch**: `GameState.pouch`, a `SlotInventory` of
  `Accepts.POUCH` (crafting materials only, not monster loot) shown under the
  inventory in the inventory, stash and vendor screens. Pickups and craft
  results go to it before the inventory (`GameState.carry`), and crafts draw
  from it (`MaterialSource.player`). One size per crafted rarity grade
  (`Constants.POUCH_SIZES`, Basic 6 / Grand 8 / Rare 12 / Heroic 16 / Epic 20 /
  Arcana 26 / Celestial 32 / Divine 40); `POUCH_WIDTH` 10 wide with
  `SlotInventory.capacity` shutting the rest of the last row. Players start
  with Basic. The next grade up is a Gear Shop button
  (`MaterialsPouch.shop_action`, `POUCH_PRICES`) or a Tannery recipe
  (`ProcessingRecipes` `pouch_1`..`pouch_7`, leather + fabric, gems from
  Arcana up; one grade at a time). Right-click a material to move it between
  pouch and inventory.
  **Deposit Materials** (`MaterialsPouch.deposit_all`) sends every crafting
  material in the pouch and bags to the stash's Material Storage. It works
  only in a safe zone (`GameState.in_safe_zone()`: the Hub, or a campaign
  settlement's grounds, set by `WorldPlaceTracker` in `GameState.safe_zone`).
- **Stash**: the chest in the Hub (E) opens 4 general tabs plus Currency,
  Materials, Slate and Figment tabs. General, Slate and Figment tabs are a
  fixed `Constants.STASH_TAB_SIZE` (12x8); Currency and Materials are
  unlimited (`SlotInventory.unlimited`). The Materials tab keeps itself sorted
  (`SlotInventory.sorter` / `resort()`; `Stash.material_sort`, a Sort by
  picker): Name (name, then grade, the default), Grade or Category. Old saves'
  grown tabs shrink to the fixed size on load and keep extra rows only if
  their items wouldn't fit (`Stash._fit_tab`). Drag between sides or
  right-click to send. Dump to Stash also empties the pouch. The Materials tab shows as GW2-style
  Material Storage (`MaterialStorageView`): slots grouped under category
  headers, one per material (Trophies one per held grade), faded at 0;
  click takes a stack, Shift+click takes all. Sort by Name or Grade. Shared by every
  save slot (`SaveManager.stash_path()`).
- **Old saves**: `SaveManager.slot_is_outdated()` / `stash_is_outdated()`
  check `save_version`. The slot list shows "Old save (can't be loaded)" and
  the main menu offers "Start Fresh" (`delete_outdated_saves()`); nothing is
  deleted without that click.
- **Portals**: T opens a portal in a generated map; walking in saves the
  map (seed, defeated enemies, loot on the ground, portal spot, Figment)
  to `GameState.portal_map_state` and the save file, and the Hub's return
  portal rebuilds it exactly. Unlimited (`Constants.MAX_PORTALS = -1`).
  The run ends on death or when a new map is entered.
- **Throwing weapons** (v5.12) are main-hand weapons, not the old Secondary
  slot: Throwing Knife, Throwing Axe, Javelin and Grenade (the doc's
  Throwables tables, `data/weapons/instances/throwing_knives_line*`,
  `impact_hatchet_line*`, `pressure_javelin_line*`, `grenade_line*`).
  `Weapon.is_throwing()`; they're `is_ranged` with `AmmoType.THROWN`, a small
  magazine (6/4/3/2) and a reload, no stance, never dual wielded. Knives and
  axes fly straight (Kinetic), javelins arc and pierce 3 enemies (Piercing),
  grenades arc and explode for 3.5 m (Explosive);
  `PlayerRangedAttack.THROW_PROFILES`. Line 2 javelins (Pressure) burst for
  2.2 m and line 2 grenades for 4.5 m; increased Area of Effect scales the
  blasts. The viewmodel family is `&"thrown"` (overhand throw, the held
  model hides until the hand comes back). Infusion Grenades are retired
  (`ItemRoller.EXCLUDED_ITEM_TYPES`: bases kept for saves, never roll); `ThrowableStack.gd`
  and its HUD hooks remain unused.
- **Quivers and pouches** (v5.12): offhand items (`Item.item_type` `quiver` /
  `pouch`, `data/items/instances/quiver_line*`, `pouch_line*`) that sit
  beside even a two-handed ranged weapon. A quiver fits a bow or crossbow, a
  pouch any gun (`Item.fits_weapon()`); equipping a weapon they don't fit
  unequips them. Two lines each with an implicit that grows with item level (Bleed
  chance / Projectile Speed; Reload Speed / Critical Strike Damage); they
  roll from `ItemRoller.QUIVER_MODIFIERS` / `POUCH_MODIFIERS`.
- **Ammo is unlimited** (v5.12): `PlayerRangedAttack` keeps a fixed huge reserve, so magazines and reloads are the only limit. No ammo drops or store.
- **Dropping items** (v5.12): hover an item in the inventory and press
  `drop_item` (Q). It lands 1.2 m ahead as a pickup that always waits for
  Interact (`LootPickup.dropped_by_player`), currency included.
- **Item marks** (`Item.Mark`): hover an item in a grid and press
  `mark_trash` (Z, shown as **Junk**: sold when the Gear Shop opens,
  `GearShop.sell_trash`), `mark_salvage` (Y, 2026-12-21: broken down when
  the Salvage Station opens, `Salvage.salvage_marked` from
  `WorkshopScreen.open`, gear only, perks lost with no prompt) or
  `mark_favored` (V, never sold). The same key again clears the mark.

**Infusion/Shrivening Stone** reroll or clear a weapon's
`infused_damage_type`. Uniques and Mythics refuse both (v5.11.0).

**Stone of Vharos**: see the Crafting Overhaul Phase 1 entry above (Phase A cut corruption to No Change / Resocket).

**Slate Affix Pool** (Patch v3.6, new — `data/items/SlateAffix.gd`,
`systems/crafting/SlateAffixPool.gd`, `data/slates/affix_pool/`): a
tag-organized pool of rollable Slate modifiers, entirely separate from
gear's own `ItemRoller.AFFIX_POOL` — the only crossover is Veiltouch
above. Currently 36 hand-generated stubs (3 per tag × 12 tags: the 9 real
damage types plus spell/attack/generic), not real design — scaffolding
for a future procedural Slate-affix roll. Hand-authored Slates still use
their own fixed `SlateModifier` list, untouched by any of this.

**Map screen** (`ui/map_screen/`, `M`): the whole generated Map photographed
from straight above when it opens (`MapView`, an orthographic camera; roofs
hidden for the shot), fog over cells you haven't stood in this visit, and live
markers (you, monsters in explored cells, unopened chests, portals, start,
Vault). Wheel zooms on the cursor, drag pans, Space centres on you. The side
panel lists the Figment's Tier/Depth, Area Level, mods, monsters and chests
left and cells explored. The Hub and test arenas have no generated Map and
say so.

**Procedural map generation** (`systems/level_generation/MapGraph.gd`,
`levels/generated_map/GeneratedMap.gd`): a fresh, differently-shaped Map
every time you enter one — no fixed seed. **Each Figment type has its own
layout rules** (`MapLayout`, chosen by `MapTileset.layout`), and each style
then reshapes its kind through the tileset's Layout fields (grid size, room
count, how winding the graph is, room sizes, corridor width, wall height,
pillar chance, cave outcrops, mound count/size, pass width, cliff height),
so styles of one kind play differently (v4.51). Since 2026-11-07 the shape
also changes per map: a style lists `grid_options` (grid sizes such as 7x3 or
6x4, one rolled per map; long grids start at a short end) and, for open
fields, `field_shapes` (`MapGraph.SHAPES`: rect, l, t, plus, ring, zigzag,
blob; cells outside the shape are a crag of high ground, or open sea on a
flooded map). Rooms, canyons and streets get extra links between
neighbouring rooms (`loop_chance`, default 0.15-0.2) so some routes loop.
Loops never go around a step of the start-to-Vault route, so a climb on it
stays required. Loose scatter keeps a 3.2 m lane clear between joined cell
centres.
**Organic open fields and canyons** (2026-11-08, `OrganicField`): the grid
only places things; the ground's shape ignores it. Each cell's site is
jittered off its centre (`GeneratedMap.cell_offset`, used by
`_cell_to_world`). The ground is a signed distance field: a rounded clearing
per site, a corridor per connection, a noisy edge, the grid's edge trimmed in
bays (never past a site's core or a corridor's middle), and a rock wall on
the midline between neighbouring sites that aren't connected (so clearings
never merge into a way the graph doesn't have). Marching-squares contours of
it place ridges (open) or cliff blocks (canyons), invisible edge walls and
the tree line. Small gaps become heaps or contour-shaped rock outcrops,
deep blocked ground gets heaps (open) or a mesa cap (canyons). Terraces are
plateau polygons (contours of the raised sites, wider than their clearings)
extruded with collision from convex pieces; `terrace_top()` reads them.
`_link_organic_tiers()` adds one climb link per connection that steps up.
Organic open fields without water use a carved, winding graph (68-85% of
the grid, edge start, loops); river and shore maps keep every cell. Flooded
island maps, the Park, rooms and streets still build on the grid
(`boundary_edges()`, embankments on rectangular fields, face links).
`tests/maps/debug_links.tscn -- <style> <seed>` dumps a map's heights,
plateaus, links and blockers near the start.
**Caverns** (`layout = "cavern"`: Caves, Underground Sea, Mine): an
OrganicField with `CAVE_SHAPE` (chambers on narrow tunnels), noisy full-height
rock faces along the outline (visual; invisible edge walls collide), a lumpy
ceiling and stalactites on `TerrainBuilder.CAVE_CEILING_LAYER` (left out by the
minimap and Map screen), chamber fill lights and wall torches
(`_build_cavern_lights`), pools in flooded chambers, an altar for the Vault.
**Highland** (`MapTileset.highland`, Plateau): the open field is a mesa top
dropping `highland_drop` m to a valley of distant mesas; tiers are clipped to
the lip (`OrganicField.clip_tiers`). **Shore strips** (`sea_sides`): one strip
per side with a noise-wandering shoreline (`WaterBuilder._strip_depth`) and foam.
**League sites** (`GeneratedMap.league_sites`): every map keeps 1-2 open
sites (radius up to 7 m, at a room, cell or plaza centre, never the start or
Vault cell, never next to each other) clear of doodads, hills, mounds,
pillars, chests, pools and the secret. Streets widen a junction into a small
square for one. Packs still stand there. `MapEncounters.LEAGUE_TABLE` is
rolled once per site (30% an Aether Rift, otherwise nothing): the node is built at the site
centre, gets `setup_site(map, site)` and survives a portal trip through
`capture_state()`/`restore_state()`. `tests/maps/test_map_sweep.tscn` builds
every style over a few seeds and checks the route to the Vault, the sites
and the water.
**Aether Rift** (`entities/interactables/rift/AetherRift.gd`, shader
`aether_rift`): a hairline in the air on a league site that tears open when the
player comes within 9 m in plain sight. 18 Aetherials (Shardlings, Aether-Taken
Wolves and Raiders) come out one at a time, faster as it goes, at most 9 alive
at once, a Champion Shardling last. When all are dead it collapses and drops 2
currency, an Aether Shard Cluster and up to 2 gear items. Kills are kept over a
portal trip. Test: `tests/rift/test_rift.tscn`; look: `tests/rift/capture_rift.tscn`.
  - **Dungeon** - `rooms`: rooms of varied rectangular size joined by
    walled corridors. Cellblock: many small cells on long narrow corridors,
    bushy with dead ends. Undercroft: few huge pillared halls, 6.5 m walls.
    Mine: a long winding chain of rough rooms with rock outcrops along the
    walls. Foundry Pit: big halls with 7.5 m walls. Frozen Crypt (Snow):
    mid-sized colonnaded rooms.
  - **Open field** (Dunes, Tundra, Frostwood): one open field, no interior
    walls. A cell grid (`MapGraph.generate_full_grid()`) drives spawning
    and the Map screen; the start is the middle of one edge and the
    Vault is the far side. Walkable mounds (Tundra: big rolling hills;
    Frostwood: nearly flat, dense trees via `scatter_scale`), ridges plus
    an invisible wall around the edge, 1-2 packs per cell, the boss on a
    raised crest with two ramps.
  - **Streets** (City: Residence, Downtown, Trainyard, Harbor; v4.73):
    `StreetBuilder`. Cells are junctions, plazas, the start square or the boss
    courtyard; connections are streets. Each edge has a wall 2.5 m back and
    buildings fronting the street (`MapTileset.buildings`/`landmarks`,
    `building_scale`), lamps, props, steam vents, rails (`rails`) and a
    waterfront (`waterfront`). Park is an open field with `park_walks` (ParkBuilder, below).
    Opt-in extras, so far only Downtown (2026-12-23): `avenue_width` widens the
    way from the start to the Vault, with `parked` vehicles and no plazas on it;
    `viaduct_*` runs an elevated railway over it (a platform per crossing, 10 m
    spans, stretched to fit unless `cell_size` is a multiple of 10; only the columns
    are solid); `vault_landmark` closes the courtyard; `skyline` towers fill
    empty cells and a ring outside; `road_*` lays a carriageway with kerbs.
    Downtown is built from `tools/blender/build_downtown.py` models and
    Trevinstir pieces, wrapped in `entities/environment/doodads/downtown/` to
    face +X (`eave_depth` meta = how far steps and canopies stand out). Their
    exact "Solid" bodies are dropped for plain boxes. Look checks:
    `capture_map` views `avenue`, `alley`, `plaza`, `vault`.
    **Harbor** (2026-12-24, `tools/blender/build_harbor.py` plus Trevinstir's ships,
    crane and lighthouse, wrapped in `entities/environment/doodads/harbor/`):
    `waterfront` makes one outer row the quay (never the boss's row; the start's when
    it can), `quay_width` wide. `_join_quay` fills its gaps and draws it out to
    `QUAY_CELLS`, using `MapGraph.link`, which refuses a link that would open a way
    round the climb to the Vault. The floor stops at the edge, the sea lies `SEA_DROP`
    below it with ships moored (`moored`, the biggest always), and an unseen wall holds
    you on the quay. Cranes (`quay_crane`) stand on their own columns, so you walk
    between the legs. `hb_ironclad` closes the courtyard; gasometers and a powerhouse are
    the skyline. Views `quay` and `sea`.
    **Trainyard** (2026-12-24, `tools/blender/build_trainyard.py`, wrapped in
    `entities/environment/doodads/yard/`): `rails` with an `avenue_width` of 22 makes
    the way to the Vault a main line of three tracks (`LANES` apart), side streets a
    single one. `_lay_crossing` joins them with curves and straights; a line that leads
    nowhere ends in a buffer stop. `_stand_wagons` puts short rakes on the outer tracks
    only, never across a side street, so the middle is always open. Signal gantries
    (`rail_gantry`) stand on two solid legs. The climb is a brick loading dock. The
    courtyard has a flat `turntable`, its `turntable_fan` of tracks and `ty_roundhouse`,
    whose wrapper sets `open_front` so no city wall shows across the stalls. The secret
    outcrop never takes an avenue crossing. View `dock`.
    **Residence** (2026-12-24, `tools/blender/build_residence.py`, wrapped in
    `entities/environment/doodads/residence/`): the avenue is a boulevard with
    `street_trees` in railed `tree_bed`s along both kerbs (only bed and trunk are
    solid). `_pick_garden_square` keeps one side square for `square_centres` (a
    garden or bandstand; `tree_spot` metadata plants a tree in it) before the league
    sites are picked, and its pack stands beside it. `street_span` strings washing
    over side streets. `climb_face` is the facing of the climb. The courtyard closes
    with `rs_crescent`; its garden railing is where its solid front is.
    On every avenue style a side street's first house stands `CORNER_INSET` back
    from the avenue, clear of the corner house's bays and steps.
  - **Park** (2026-12-24, `ParkBuilder.gd`, `tools/blender/build_park.py`): an open field
    laid out as a public park. `plan()` runs before anything is placed: the promenade
    goes cell by cell to the Vault and is rounded off, so it meets every cell border
    square on at its middle, where the bridge (the stream always crosses it) and the steps up the
    one terrace stand. `plan_walks()` runs once the secret and league sites have
    their cells and leads side walks to the `square_centres`, then flower beds.
    Hills, reeds and packs ask `blocks()` / `clear_of_features()`. Railings, an unseen wall and a road
    lie between the field and the houses; `vault_landmark` (the palm house) stands in the
    railings' line behind a flat court instead of the dais. The steps are walked as a ramp.
  - **Canyon** (Badlands, Glacier Pass): open basins on a spanning tree,
    separated by jagged cliff lines. Connected basins meet through one
    pass; Glacier Pass is a long winding chain with narrower passes and
    taller ice cliffs. The boss stands on a mesa with ramps. Geometry for
    both open layouts is `TerrainBuilder.gd`.
  - **Journeys** (2026-12-24, `JourneyBuilder.gd`): organic open fields and canyons can say
    what the map is about (`MapTileset`, "Journey"). `boss_landmark` stands behind the Vault
    on ground of its own (`OrganicField.court`, on the free side the way in leads straight at),
    and the boss waits before it on the level instead of on the dais; with no free side the
    dais stays (about 1 map in 40). `route_post` marks the way every `route_step` metres, on both
    sides with `route_pair`; `route_span` is strung between posts at `route_height`;
    `route_stops` are passed first to last, facing the way. Keep a landmark under about
    36 x 20 m. Check: `tests/maps/test_journeys.tscn`.
    The four Desert maps use it (`tools/blender/build_desert.py`, `ds_*`): Dunes a crashed
    airship and the trail it left, Badlands a pipeline to a drilling rig, Mesa way-stones to
    a temple cut in the cliff, Plateau a telegraph line to an observatory.
    The five Coast maps too (`tools/blender/build_coast_maps.py`, `cm_*`): Beach a flagged lane
    past sea mines to a stranded submarine, Shore a hand rope to a light station, Ocean channel
    beacons to a sea fort, Tropical Island torches and flags to a longhouse, Volcanic Island an
    ore ropeway to a sulphur works. Spans are left out where they would cross a league site.
    The open Snow maps (`tools/blender/build_snow.py`, `sn_*`): Frostwood hung lanterns past a
    trapper's sled and a smokehouse to a hunting lodge, Taiga wayside shrines to a stave church,
    Tundra fire drums past an expedition's camp to a mammoth being cut from the ice, Glacier Pass
    a guide rope past bronze wreckage to a colossus frozen in the glacier.
    The three caverns too (`tools/blender/build_interiors.py`): the landmark gets a hollow of its
    own with its back sunk in the rock, the altar goes, and stops stand with their backs to a
    chamber's wall. Caves lamp stakes to a great geode, Underground Sea way-lamps to a wrecked
    submarine, Mine a rail track (`way_strip`) to a tunnel borer.
  - **Interiors** (2026-12-24, `InteriorBuilder.gd`): the same for built rooms (`MapTileset`,
    "Interior"). `vault_piece` fills the back wall of the boss's room, whose ceiling rises to
    fit; the boss waits in the middle, with no altar. `room_sets` stand against the walls, one to
    three a room by its size, in turn so neighbours differ (`RoomDresser._place_room_sets`). `way_strip`
    lies along the floor to the piece, broken at ledges, stairs and league sites. Cellblock a
    breached vault door, Foundry Pit a blast furnace fed by the molten runnel, Undercroft an archive
    engine at the end of a carpet, Frozen Crypt (`build_snow.py`) a king dead on his feet in split
    ice at the end of a frozen seam of Aether. Keep a piece within the room (boss room = largest room
    + 5 m, 20 to 32 m) and under about 7.5 m deep. Checked by `test_journeys.tscn` too.
  - **Flooded fields** (2026-12-24: Ocean, Tropical and Volcanic Island): an OrganicField in its
    rolled shape (`field_shapes`), so the coast is irregular. `TerrainBuilder._build_sea_floor` slopes
    the ground down past the edge and cuts rivers into it; one water sheet covers shallows and
    deep, coloured by the real depth. Unseen walls stand on the coastline; plateaus drop to the seabed.
    Forest, Wetland and Wilds use it too, one model script per family over the shared
    pieces in `tools/blender/journey_kit.py`: `build_forest.py` (`fr_*`: Plains a windmill farm
    between lantern fences, Hills a sealed barrow and its cairns, Aspen Grove a sawmill fed by a
    log flume, River Valley a dam and its power line), `build_wetland.py` (`wt_*`: Bayou a
    grounded paddle steamer, Jungle a stepped temple) and `build_wilds.py` (`wd_*`: Savannah the
    hunters' land-train, Scrubland a fallen war walker behind barbed wire). A strip from the boss
    to the landmark is kept clear of loose doodads, so trees don't hide it.
    Look checks: `capture_map` views `landmark` and `way`, `capture_set.tscn` for a sheet of models.
The rest of this section describes the Dungeon (`rooms`) layout. Split into two layers on
purpose: `MapGraph.gd` is pure data (no `Node3D`, no geometry) — a
randomized spanning-tree room-and-corridor layout on a grid,
guaranteeing every room is reachable from the start room. `GeneratedMap.gd`
turns that graph into actual walls/floors (simple `BoxMesh`/`PlaneMesh`
pieces), dressed by the Figment's tileset style (below). The generation
*algorithm* doesn't know or care what the rooms are made of.
  - **Rooms and corridors**: each room is centred in its grid cell with a
    footprint rolled from the style's range (`room_half`); walls sit just
    outside the floor with a doorway wherever a connection exists, and
    every connection is a walled corridor from doorway to doorway. Cells
    are sized so a corridor always fits between the biggest room and the
    boss room. Big enough rooms may get four pillars, and big rooms hold a
    second pack.
  - **Boss room** (the Vault, farthest from the start): larger than the
    style's biggest room, one flat floor with nothing to fall into (the
    old jump-gap platform trapped bosses), four pillars, and a glowing
    altar opposite the entrance. Killing the boss opens a portal home on
    the altar (`boss_portal_point`; the top of the dais in open layouts),
    outside the portal limit.
  - **Tilesets** (`data/tilesets/`, plan: the Tileset Plan doc): each
    Figment rolls a random `MapTileset` style (`FigmentItem.tileset_id`,
    named "<Style> Figment"; older Figments get a random one on entry).
    Built so far (`MapTileset.FAMILIES`, 36 styles): Dungeon (Cellblock,
    Undercroft, Foundry Pit), Deep (Caves, Underground Sea, Mine), Desert
    (Dunes, Badlands, Plateau, Mesa), Wilds (Scrubland, Savannah), Forest,
    Wetland (Bayou, Jungle), Snow (Tundra, Frostwood, Glacier Pass, Frozen
    Crypt, Taiga), Coast (Beach, Shore, Tropical Island, Volcanic Island,
    Ocean), City and Pale. A style sets the floor and wall WC3 ground
    textures (`shaders/wc3_ground.gdshader` picks one of the sheet's
    variant tiles per 2.3 m cell, with noise patches of a second ground),
    the doodads, and the light, fog and sun. `RoomDresser` places an arch
    fitted to every doorway, props backed against walls clear of doorways,
    torches/braziers with a `FlickerLight`, corner clusters, and floor
    props. Every prop claims its footprint, and nothing is placed over
    another prop, a pillar, the altar, a doorway, the doorway-to-doorway
    lanes or the pack area. Trees collide only at the trunk.
    Doodads are WC3 models extracted by `tools/mdx_pipeline/
    extract_doodads.js` (`doodads.json`; `replaceable` names the WC3
    replaceable texture for models like trees) into `assets/models/doodads/`,
    with wrappers in `entities/environment/doodads/`. Kits added
    2026-11-07: `ruins` (Sunken Ruins: palms, coral, wrecks), `volcanic`
    (Outland rock, magma, scorched trees), `wilds` (Barrens trees, thorns),
    `bayou` (Felwood), `deep` (Underground) and `taiga` (snowy Lordaeron trees).
    **Water** (`WaterBuilder`): rivers and streams on cell boundaries;
    `pools_per_cell` shallow ponds (Bayou, Shore tide pools); `flooded`
    fields lie entirely under shallow sea with hills as islands; `sea_sides`
    turns 1-2 outer sides into a strip of shallows (`sea_band` cells deep,
    fading at the shore) that look out over deep water (`OCEAN_Y`, below the
    floors so land hides it); `flooded_room_chance` floods rooms ankle-deep
    (Underground Sea). You wade wherever your feet are below a sheet's
    surface (`sea_wade_slow`, pools and channels 0.7). Sea-level scatter uses
    the style's `water_props` (coral, weed). `shallow_water_color` /
    `deep_water_color` tint all of a map's water; still water ripples in
    world space (`world_ripples`).
    **Pale (v4.83)**, off since 2026-12-24 (`MapTileset.OFF_FAMILIES`: not in
    `spawn_ids()`, so never rolled, listed or counted; the styles still load): Bone Flats (open field), Hollow Reach (canyon) and
    The Unbuilt (streets). Bone-white desaturated ground (`ground_desaturate`,
    tints above 1) with clustered pits from `shaders/pale_pits.gdshaderinc`
    (`floor_pit_amount`/`wall_pit_amount`, used by the ground shader and by
    `pale_bone.gdshader` on the doodads). The doodad kit is primitive meshes
    built by `tools/generate_pale_doodads.tscn` (bones, pitted boulders,
    meaningless chalk structures and buildings) into
    `entities/environment/doodads/pale/`. Pale styles hold the clock
    (`fixed_time`) and roll Ashfall weather. The `pale_pit_strength` global
    shader uniform scales every pit; Settings > Reduce Hole Patterns sets it
    to 0.25.
  - **Indoors and outdoors (v4.79)**: rooms layouts with no sun
    (`GeneratedMap.is_indoor()`) get a ceiling slab over every room and
    corridor at wall height. It's visual only: a collider would bake into
    the navmesh as a roof island and catch downward floor rays. Styles with
    a sun get a `MapAtmosphere`: a 15-minute day/night clock (sun arc warm
    at dawn/dusk, blue moonlight, sky/ambient/fog darkened at night from
    the style's day values) and one weather per map, rolled from the map
    seed on its own RNG by family (forest/city: rain, storms with
    lightning and thunder; snow: snow, blizzard; desert: sandstorm; pale:
    ashfall; coast, wilds, wetland: rain and storms; Volcanic Island: ashfall
    via `MapAtmosphere.STYLE_WEATHER_ODDS`). Weather
    dims the sun, thickens the fog (capped at `MAX_FOG_DENSITY`), falls in a
    box that follows the camera on render layer 20 (the minimap leaves it
    out) and layers its loop onto the style's ambience. The time of day
    survives a portal trip. `tests/ui_capture/capture_weather.tscn`
    screenshots any style, time and weather.
  - **Renderer (v5.9)**: Forward+. `MapTileset.make_environment()` adds
    SSAO, glow and volumetric fog from `FAMILY_RENDER` by family; a style
    overrides any of them with `ssao_intensity`, `glow_intensity`,
    `glow_threshold` or `volumetric_density` (-1 = family default), plus
    `exposure`. Shadow-casting light energies are Forward+ values; set them
    through `ShadowLight.directional()` / `omni()`, which divides them back
    down on the Compatibility fallback (it lights shadowed lights about
    twice over). The day/night sun turns every frame (stepping it made shadows
    jump), and `ShadowLight.soften_moving()` gives it the wide
    filter (sampled by Settings > Graphics > Shadows) that hides the shimmer a turning light puts on shadow edges. `CAPTURE_TIMING=<file>` on the capture harnesses records
    frame times.
  - `levels/test_arena/TestArena.tscn` still exists as a static hand-built
    sandbox for direct-from-editor testing, but the Reality Engine no longer
    sends you there — `GameState.MAP_SCENE` now points at
    `GeneratedMap.tscn`.

**Character Screen** (`ui/character_screen/`, `C`): a large STRENGTH/
AGILITY/INTELLECT row up top (PoE-style, always live), then all three
`StatSheet` stats split into Offense/Defense/Misc, plus Predicted Main
Hand/Offhand Damage and Crit Chance/Damage (crit-inclusive, keyed by
equip slot so a ranged weapon in the main hand shows a real crit line),
Life/Mana regen, Action/Move Speed, and current Level/XP — built via
`StatSummaryBuilder.gd`, shared with the Inventory screen's own stats
column. Read-only — stats only change by equipping different gear
(Section 12), there's no allocation UI here.

**Experience & Leveling** (`entities/components/ExperienceComponent.gd`):
killing an enemy grants XP (`Enemy.xp_reward`, tuned per archetype).
Leveling up (invented curve: `100 * 1.25^(level-1)` XP per level) no
longer grants stat points — Section 12 explicitly rules out level-up
allocation ("all stats come from gear... no manual allocation on level
up"), so a level's only remaining effect is display (`PlayerHUD`'s 4th
bar, "Lv N", and the Character Screen) plus standing in for a Map-tier
signal when the Hub's GearShop rolls its stock (no Map context exists
there). Persists across Hub<->Map scene reloads and app restarts the
same way equipment/ability loadout does (`GameState.player_level`/
`player_xp`, `SaveManager`).

**Save/Load** (`autoloads/SaveManager.gd`): five slots,
`user://save_slot<N>.json` (v4.76; the old single save moves into slot 1),
picked from the main menu (`SaveSlotPanel`); the last-used slot loads at
boot. New Game can also make a Level 90 Test Character
(`systems/dev/EndgameTestCharacter.gd`). Persists equipment (including full data for
rolled/pathless items via `data/items/item_serializer.gd`, not just a
path), owned rolled loot, Fate Board layout including any Spell Slate's
designated ability (`GameState.fate_board_placements` - see Fate Board
above, 2026-08-30 fix), ability loadout + spell levels (old saves' ranks
convert to level rank + 1), player level/XP, Gold, unlocked ability ids
— not current Health/Ward/Mana,
player position, or map state. `StatSheet`'s raw values
need no save path of their own — Section 12 means they never change from
`player_baseline.tres`'s fixed defaults, and the gear-derived bonus on
top is re-summed live from the (already-saved) equipment on every load.
Saves at
every meaningful transition point (reaching the Hub or the world, leaving
the Hub, quitting, closing the window), not a timer. `GameState.last_place`
("hub" or "world", set by `LoadingScreen` on arrival) decides where Continue
goes (`GameState.resume_scene()`), in either game mode; quitting inside a map
or arena resumes where it was entered from. `GameState` (`autoloads/GameState.gd`) is the live in-session
source of truth for the same data, so gear/abilities/gold/level/rolled
loot also survive ordinary Hub<->Map scene transitions, not just app
restarts — a rolled item's `resource_path` is empty
(`Resource.duplicate()`), so `EquipmentComponent.get_all_equipped_refs()`
stores either a path (hand-authored items) or a full `ItemSerializer`
dict per equipped slot, whichever the item actually has.

**Main Menu background** (`levels/main_menu_background/`): a procedural
night-storm scene rendered into a `SubViewport` behind the menu buttons -
layered mountain silhouettes (`MountainRange.gd`, a `SurfaceTool`-built
ridge flat) **plus a foreground tree band** (`TreeSilhouette.gd`, new -
22 procedural conifer silhouettes, same flat-facing-camera trick, scaled/
seeded per-tree so a cluster doesn't look copy-pasted - user request: "add
trees to the landscape"), a night sky (`shaders/night_sky.gdshader`:
hashed stars, a moon, drifting cloud cover that occludes them, and a
lightning-flash uniform), falling rain (`CPUParticles3D`), and rain/
thunder audio synthesized at runtime sample-by-sample
(`systems/audio/ProceduralRain.gd`/`ProceduralThunder.gd` push into an
`AudioStreamGenerator` - no audio files needed for those). Thunder fires
at random intervals (tightened to 6-16s) and syncs a light flash to the
rumble - **the flash itself was a real, user-caught bug**: the shader
damped it to near-zero exactly where the camera actually looks (it only
read strongly near the sky's zenith, off-screen given the camera's
near-flat forward angle), and boosting the moonlight's energy never
touched the mountains/trees at all since both use unshaded flat-color
materials that ignore scene lighting entirely - the flash was
sky-only and essentially invisible in practice. Fixed on both fronts
(`MainMenuBackground._set_flash()` now also lerps every registered
silhouette material's own albedo directly) plus a quick second flicker
for realism. Menu music (`MainMenu.gd`) loops `assets/music/lament.mp3` -
the one real audio asset in the project, everything else here is
generated.

**Audio buses** (2026-12-18, `default_bus_layout.tres`): Master plus
Music, Effects, Ambience (rain, wind, thunder) and Interface (clicks,
crafting), each with a slider on the Settings Audio tab
(`GameState.bus_volumes`, saved in settings.cfg). `AudioManager` moves any
player still on Master to Effects as it enters the tree; music players set
`bus = Music`, ambience and thunder use Ambience. While any menu or NPC
screen is open (`AetherStyle.menu_open`) the Music bus dips 7 dB and
low-passes to 900 Hz, as if heard from the next room.

**Footsteps** (2026-12-23): `Footsteps` (a child of the Player) plays one
sound each time the camera bob reaches its low point, from the pool of the
surface `GroundSurface.under()` finds: water first, then a `surface` meta,
a `surface_<name>` group or a telling model name (pier, crate, girder) on the
thing underfoot or its parents, then the open world's paving, roads, snow and
ground layer, or the generated map's floor and patch sheets
(`GroundSurface.STYLES`: a new map style needs a row). Its patch lookup copies
the ground shader's noise; keep the two in step. To make something sound right
underfoot, `set_meta(&"surface", &"metal")` on its body or root. The player's
steps play flat, not in 3D, because at zero distance the 3D curve pushes any
volume to its ceiling. The files in `assets/sfx/footsteps/` come from
`tools/sfx_pipeline/build_footsteps.js`, all levelled alike, so volumes live in
`Footsteps.gd`. Test: `tests/audio/test_footsteps.tscn`.

**The player's character model** (2026-12-24): the character made in New Game is
the one used everywhere. `ui/character_screen/CharacterModel.gd` holds
`avatar_base.glb` (made by `tools/blender/build_avatar.py`) and shows the saved
look (`GameState.player_portrait`) plus worn gear. Characters from before the
creator get the default look.
- **Where:** the creator and the View 3D window (`AvatarPreview`), the Hero
  panel (`HeroPortrait`), and the world (`entities/player/PlayerBody.gd`).
- **In the world:** you see your legs and waist when you look down, and the
  whole body casts your shadow. The first-person arms and weapon stay a separate
  viewmodel, and the shadow holds no weapon. The visible part is the body mesh cut at
  the waist and capped, on the viewmodel layer (18); the shadow caster is on
  layer 17, which the hip lantern's light skips.
- **Clips:** `assets/animations/player_body.res`, copied from the Universal
  Animation Library by `tools/models/build_player_clips.tscn`. Steps run off
  `Footsteps.stride_phase`, so a foot lands on each step sound.
- **Armour sets** (2026-12-24): a set is one .glb in
  `assets/models/equipment/worn/`, made by `tools/blender/build_worn_armour.py`
  (headless; `--review <folder>` renders it), with meshes named
  `<Slot>_<Piece>` for Helmet, Chest, Gloves and Boots. `ArmourSets.SETS`
  maps an armour base to its set, and each slot shows on its own. A set loads
  when a piece of it is first worn. Built so far: `plate` (great helm, cuirass,
  tassets and tabard, gauntlets, greaves and sabatons), for the Greathelm,
  Guardian's Helm, Warplate, Guardian's Plate, Gauntlets and Sabatons; and
  `leather` (split-tailed coat with scarf, belt and shoulder strap, bracers,
  turned-down boots, bare flying cap no base uses yet), for the Ranger's
  Coat, Scout's Gloves and Strider's Boots; and
  `robe` (split robe with a dark mantle, stole and Aether-crystal clasp,
  circlet, wrapped hands and shins, slippers), for the Circlet, Robe, Hand Wraps
  and Slippers; and `brigandine` (riveted cloth vest over mail, splinted
  bracers and greaves, flying cap with steel bands and goggles), for the
  Ranger's Cap, Brigandine, Mitts and Greaves; `shroud` (hood and face wrap,
  ragged cloak over strapped leather) for the Cowl, Shroud, Shadow Grips and
  Shadow Striders; and `runic` (barbute, blued plate with lit runes over cloth
  skirts) for the Runic Helm, Runic Plate, Vambraces and Runic Sabatons.
  Variations are sets of their own that can leave slots out: `guardian` (sallet
  and bevor, fluted harness, cape) covers only the Guardian's Helm and Guardian's
  Plate, worn with the plate gloves and boots; `scout` (short laced vest,
  bandolier, ankle boots with leg wraps) covers the Scout's Vest and Scout's
  Boots, worn with the leather gloves.
  `AvatarDye.gdshader` makes strongly blue or violet gear paint glow. Hair shows under the circlet (`SHOWS_HAIR`). The
  Scout's Hood keeps the creator's hood. The tabard, scarf, leather sleeves, robe and
  brigandine take the character's cloth colour. Pieces you see when looking down are listed
  in `PlayerBody.SEEN_PIECES`; under a set's chest the body mesh stops at the hips.
- **First-person arms** wear the same sets: `ArmGear` (entities/player/viewmodel/)
  moves a set's arm pieces onto the arms' own skeleton, the chest's from the
  body armour and the bracer and hand plate from the gloves. It skips pieces that
  reach the shoulder and anything weighted to fingers (mittens, finger plates),
  because these hands have real fingers; `ArmourSets.PALMS` colours them instead.
  A new set needs a `PALMS` entry for its gloves, and a `FULL_SLEEVES` entry if its
  chest covers the elbow. The greatsword's own rig (`GuardedView`) uses it too.
  Look check: `tests/viewmodel/capture_arms.tscn -- <out.png> [weapons] [strike]`.
- **Bases without a set** still use the first version: `CharacterModel.CHEST`
  picks a chest piece and tint by armour family, gloves colour the cuffs,
  `HELMETS` puts a hood up for the Scout's Hood and Cowl, and other helmets and
  boots show nothing.
- **Look check:** `tests/player_body/capture_body.tscn -- <folder>` (windowed).

**Menus & HUD**: `MainMenu` (Continue/New Game/Settings/About/Quit),
`PauseMenu` (`Esc` — Resume/Return to Hub/Quit; Inventory/Fate
Board/Abilities/Character/Map are hotkey-only, not buttons),
`DeathScreen` (on `HealthComponent.died`, offers Return to Hub or Quit),
`ui/player_hud/` (always-on Life/Mana orbs flanking the ability bar -
Ward renders as an inset vertical strip along the right edge of the Life
orb, 20% of its width, filling/draining top-to-bottom same as the main
Life liquid fill (`StatOrb.set_ward_value()`, 2026-08-30, replacing the
previous outer-ring design per user direction) - a notched XP bar
spanning from the level badge at the far left to near the right screen
edge, its text inline on the bar itself (GW2-style layout), now a moving
yellow/gold/orange gradient with twinkling stars visible in the filled
portion (`xp_bar.gdshader`, 2026-08-30, replacing the previous static
6-color rainbow gradient per user direction) - the fill now tweens from
its old value to its new one on every XP gain instead of snapping
(`PlayerHUD._on_xp_changed()`, 0.5s), and a level-up crossing plays the
fill-to-full, snap-back-to-empty, fill-to-new-remainder sequence rather
than jumping straight to a smaller-looking ratio. **2026-09-06:** a
second, brighter trail layer (`_xp_trail_clip`) now snaps instantly to
the new ratio on every gain while the main fill tweens up to meet it -
inverse of the health bar's damage trail (main drops instantly, trail
lingers) - a Gold counter, and an active-weapon indicator that flashes
whenever the equipped weapon changes),
`ui/debug/DebugOverlay.gd` (numeric
readout of damage/chains/casts/parries — no art needed to validate
formulas).

### v5.12 spells and systems

- **New spells** (`PlayerAbilityCast`, numbers in its constants):
  **Thunderstorm** (toggle; every 2 s a bolt on each enemy within 10 m,
  each round draining 40% of its cost; enemies inside are Drenched),
  **Nova** (Lightning ring round you, 0.6 s cast), **Puncture** (stabs the
  nearest enemy in a 35-degree cone within 3.5 m: guaranteed Bleed and
  Punctured, +40% Bleed damage taken for 6 s), **Invocation of Arach**
  (marks the enemy at the crosshair for 8 s; a marked kill raises a
  `SpiderMinion`; with the spell prepared, hits on bosses, Ascendants and
  marked enemies have a 10% chance (0.5 s internal cooldown) to raise one;
  at most 10 spiders, Entropic bites, 15 s), **Inner Power** (toggle: no
  Mana regeneration, 2x it as Life regeneration, 10% more Aetheric; while
  it is on the bar at all you deal no Physical damage -
  `StatSheet.inner_power_multiplier()`), **Aether Rebuke** (id `manasaber`, a Skill since 2026-10-27; costs 40% of
  maximum Mana; a 140-degree sweep with the melee weapon's hit as Aetheric,
  1% more per 4 Mana spent, capped at +75%; slashes on the viewmodel, `PlayerArmRig.play_slash()`), **Charged Reflexes** (toggle: ranged
  attack speed x1.3 and reload speed x1.4, each shot drains 15% of its cost).
  Toggles live in `GameState.toggled_spells`, switch off for free, when Mana
  runs dry, or when taken off the bar.
- **Booming Blade** drains 30% of its cost on every trigger
  (`BOOMING_BLADE_TRIGGER_COST`) and switches off when Mana can't pay.
  **Black Hole** costs 90 Mana and has a 10 s cooldown.
- **Boss range punish** (`BossBrain`, bosses only): a player who stays more
  than 13 m away for 5 s is pulled in and slammed, and the next time
  shelled with a 4-blast barrage; the two alternate, 10 s apart. This
  replaced the boss fight ammo packs.
- **Lens Star rolls** (`FateStars`): each site rolls its bonus from a larger
  pool and its value from 60-140%, seeded by the Lens and the Star (a
  Timeless Jewel); about one site in six is a Notable at 3x (Rare and better
  Lenses always light one), drawn bigger in brighter gold.
- **Spell levels in the Hub** draw Crystallized Aether from the inventory,
  then the stash (`AbilitiesScreen._spend_aether()`).
- **Camera Bob and Sway** setting (`GameState.camera_motion`): off stops
  the camera's walk bob, mouse sway and landing dip; hit kicks and shakes
  stay.
- **Enemy gap jumps** refuse a "gap" that is really a wall (no floor under
  it) and any jump with a wall across it at head height
  (`Enemy._wall_between()`), which had carried enemies up and over walls.
- **Body size overrides**: `EnemyDefinition.body_height_override` /
  `body_radius_override` for models whose rest pose doesn't match how they
  stand.

**Campaign world** (`levels/world/`, `World.tscn` / `CampaignWorld`): New Game
unlocks Campaign, and Campaign characters start in an open world instead of
the Hub (`GameState.WORLD_SCENE`).
- **The world:** built from world-map seed 3 (`tools/worldmap`, exported to
  `data/world/` by `export_game.py`). It's 4000 x 2000 map pixels at 32 m each
  (128 x 64 km), with peaks to about 1.9 km. East and west wrap, and the north
  and south end at the ice.
- **Ground:** a geometry clipmap (`WorldClipmap`) draws ground and water to
  the horizon. Heights are a B-spline plus value-noise detail, matched on CPU
  (`WorldData`) and GPU (`shaders/world_height.gdshaderinc`). Floor-kit ground
  layers come per biome.
- **Ground look** (2026-12-23, look awaiting the user's verdict): `world_terrain.gdshader`
  with sheets from `WorldGround`. Where layers meet, the higher parts of each sheet
  show through (`ground_height`). Slopes past about 40 degrees turn to that style's
  own wall sheet, projected from the side, and to a five times larger copy with
  distance; snow stays on flatter ground and rock ledges. Parallax to 14 m and fine
  grit to 9 m. Sheet sizes must divide `WorldClipmap.TEX_PERIOD`. Costs about
  1-1.5 ms more GPU time at 1440p on an RTX 2070 Super, and about 55 MB.
- **Water** (2026-12-23, look approved): `tools/worldmap/water.py`
  traces the generator's rivers into channels that only run downhill, gives each lake one
  level, and cuts beds and banks into the ground, checked against the smoothed ground the
  game draws. Rivers stay under `WADE_DEPTH`. Run `tools/lay_roads.gd` after any change to
  heights or water, and `tools/worldmap/check_water.py`, which lists water that belongs to no
  river, lake or sea. `world_water.gdshader` draws waves, currents, breakers and foam; past
  the fine clipmap levels `world_terrain.gdshader` paints the water itself, so far banks
  stay smooth (`world_water_level.gdshaderinc` is shared). Wading slows you by depth
  (`CampaignWorld.slow_at`) with the maps' `WaterWakes`. No swimming yet.
  `tests/world/capture_water.tscn` saves views of listed spots.
- **Collision and streaming:** collision is streamed `HeightMapShape3D`
  (`WorldCollision`) under a floating origin. Deep water can't be waded into.
  `WorldSim` runs simulated travellers.
- **What stays loaded** (user, 2026-12-23: loading must keep feeling light as the world
  fills up): nothing is kept that is too far off to be seen, and far things are only drawn.
  Anything new placed in the world follows the same rules:
  - Small things load a little past the distance they are drawn to, not with the town or
    forest they belong to.
  - Whole models (collision, lamps) stand near the player only. Past that, one MultiMesh
    per model (`WorldTowns._build_far`, `WorldFlora._dress`).
  - Work is spread over frames by a time budget, both standing and taking down.
  - Lamps that have faded out are switched off (`visible`). Each lit lamp is matched to every
    wall when the floating origin moves: a town's 1,000 lamps cost 0.2 s a time.
  - `tests/perf/probe_world_streaming.tscn` prints nodes, bodies, memory and frame times at
    a few spots and in flight, a sprint and far faster. Run it after adding a kind of thing.
- **Leaves** (2026-12-23, look approved): crowns, bushes, palms and
  ferns are cards of painted leaves round dark cores (`leaf_clump`, `spray`,
  `frond_strip` in `build_trees.py`), not solid lumps. The sheets in
  `assets/textures/leaves/` come from `tools/blender/leaf_textures.py`: value in red, a
  random number per leaf in blue / red. `tree_leaves.gdshader` lights each crown as one
  soft mass and mixes three hues leaf by leaf: the palette's ramp, `foliage_warm` (sunlit)
  and `foliage_cool` (shade), by `hue_variety`. `TreeTint.LEAVES` maps materials to sheets.
  These .glb files import with LODs off. Costs 1-4 ms more GPU time than the old lumps at
  1440p on an RTX 2070 Super, most under the giants.
- **Bark** (2026-12-24, look approved): trunks, roots and branches are smooth
  tubes with the bark wrapped round them, grain along the wood (`sheet` in `tube()`,
  `build_trees.py`). Sheets in `assets/textures/bark/` come from
  `tools/blender/bark_textures.py`: value in red, height in green, a random number per ridge
  in blue. `TreeTint.BARK` maps materials to sheets (furrowed, gnarled, plated, palm,
  weathered). The value moves along the palette's bark ramp, and `TreePalette.bark_growth`
  sets how much moss (snow in taiga and winter: the moss colours) grows at the foot and on
  top of roots.
- **Leaf cards, second UV**: glTF flips v, so the shader reads `1 - UV2.y`. Cores must come
  out at -1: read unflipped they fluttered most of all and swelled through the leaves.
- **Trees and plants** (2026-12-22): `WorldFlora` places them by hash from the
  ground style under them (`TABLE`: models, spacing, size, palette). Chunks are
  planned on worker threads, one MultiMesh per model: full trees to 250 m,
  `*_far.glb` stand-ins to 1.8 km, undergrowth to 150 m, and past that the
  ground shader tints forests. Trunks and boulders near the player are solid.
  Roads, settlements and cave entrances stay clear. River valley forests grow
  greatwoods: 40 m trees with a closed violet canopy (`greatwood.tres`).
- **Swamps and bogs** (2026-12-24, look and numbers unconfirmed): the bayou ground grows
  its own set (`tools/blender/build_bog.py`): cypresses, willows, stilt-rooted trees, drowned
  snags, logs and stumps, knees, tussocks, bog cotton, pitcher plants, arum and peat moss.
  The world's map has almost no water there, so `WorldFlora` lays peat pools (`pools` in
  `TABLE`, `POOLS`) on near-level ground: each brings its own bank and water, standing just
  over the ground, with reeds, lilypads and bog flowers round it. They come from the ground
  alone (`_pools_in`), so both rings and `WorldGrass`'s clearings agree on where they are. A
  pool is a model, not world water: no wading, splashes or swimming. Logs and stumps are
  solid but low (`LOW`). Pictures: `capture_bog`.
  The bayou Figment map grows the same set through scenes in `doodads/grove/` (its own streams
  and pools are real water, so it has no peat pools).
- **Waiting, sleeping and days** (2026-12-24, numbers unconfirmed): `WorldRest` counts the days
  (`GameState.world_day`, saved; midnight starts the next) and moves the clock. **Wait**
  (`wait_time`, U) works in any quiet spot in the open world: the sky sweeps to the chosen hour
  in 3 s, a fight breaks it off, and it gives nothing else. **Sleep** takes a bed
  (`open_bed(cost)`): full Life and Mana, Rested (10% more Experience for 20 minutes, kept with
  the elixirs) and `restock_shops()`: new Gear Shop stock and full demand in every town (user
  ruling: sleep restocks, waiting does not). Skipped hours pass no play time, so elixirs, the
  world simulation and meteor rolls don't run through them. Timed encounters should read
  `atmosphere.time_of_day` and `world_day`. Holdings get a bed once they can be owned.
- **Coasts** (2026-12-24, look and numbers unconfirmed): `tools/blender/build_coast.py` makes
  the corals, coral arch, seaweeds and shells, `build_wrecks.py` the ship wrecks, rowboat, cargo,
  driftwood and flotsam; scenes in `doodads/coast/`. Five coast Figments and the Underground Sea
  use them. Coral takes its pattern from `coast_reef.gdshader` (UV.x is the kind of surface),
  weed sways through `coast_weed.gdshader`; the import script sets both. In open fields a
  style's `landmarks` stand once each where there is room, before the loose props
  (`TerrainBuilder._place_landmarks`): the big wrecks use this. Open-world beaches grow
  driftwood, kelp, shells and flotsam through `WorldFlora` (`logs`, `ELSEWHERE`).
  Pictures of props where they stand on a map: `capture_in_map`.
- **Swamp air** (2026-12-24, look and numbers unconfirmed): `SwampAir` lays mist over low
  ground (`ground_mist.gdshader`: one full-screen pass that walks each view ray to what it
  hits) and puts marsh lights over pools and streams at night (`marsh_light.gdshader`; they
  draw away as you come near). `LOOKS` says which styles have it: bayou, and thinner in the
  jungle. `MapAtmosphere` drives it: thickest at dawn, dusk and in rain, thin at noon. In a
  Figment the mist lies at one level; in the open world it reads the ground's height and kind
  from `WorldGrass`'s map (`lend_field`) and fades in near such ground. Water draws at
  priority -2 and mist at -1, so rain, spells and glows stay on top of it. It does not touch
  what enemies see. Pictures and frame times: `capture_swamp -- <folder> <style id | world>`.
- **Grass** (2026-12-23, look awaiting the user's verdict): `WorldGrass` keeps a field
  of blades round the player out to 110 m. `KINDS` are the grasses (17: meadow, fescue,
  timothy, savannah, rushes, marram and so on: height, width, lean, colour, seed heads or
  blooms) and `MIXES` says which grow on each ground style and how thickly; each kind
  grows in drifts. Nothing is streamed: `world_grass_field.gdshader` draws a 256 m map of
  height, cover and ground layer when the player crosses an 8 m tile, and
  `world_grass.gdshader` stands every blade from it. Roads, paving, yards, camps, steep
  rock, deep snow and the tide line stay bare; rushes line fresh water. It sways in gusts,
  parts round the player, casts no shadows and is not on the minimap. A material that
  needs the terrain's own maps goes in `WorldClipmap.riders`.
  `tests/world/capture_grass.tscn` saves every biome and the edges, and times it.
- **Roads and bridges** (2026-12-22): `tools/lay_roads.gd` turns the World
  Map's roads into `data/world/road_net.bin` (`WorldRoadNet`: line segments, a
  nearest-segment index per map pixel, and bridges where a road crosses
  water). The ground shader draws worn earth from it. `WorldBridges` builds
  bridges near the player: arched stone over rivers and inland water, timber
  trestle over sea-level water. `deck()` raises the middle clear of the water
  and runs past the banks to come down; the road leads straight onto both ends.
  `WorldData.set_banks` levels the ground at both ends, tilted where a deck runs
  down from a high bank, so no slope buries it. Models: `build_bridges.py`, on the
  buildings' shared materials (`building_post_import.gd`).
  A road that would bridge the water's edge into an older bridge walks round it
  on the shore instead (`WorldRoadNet._kept_ashore`).
- **Stone sheets:** `cutstone` is dressed blocks in courses (stations, viaducts,
  quays, bridges); `quarried` is raw rock with drill grooves (the Quarry only).
  Sheet-metal materials (`rust`, `rustplate`, `corrugated`) draw both sides.
  Everything else hides its back faces, so wind a face counter-clockwise from outside.
- **The aqueduct railway** (2026-12-23): three lines of stone viaduct with
  trains on them, stopping at 22 cities (`data/world/rail_lines.json`, node
  ids in order). `Godot --headless --path . res://tools/lay_rail.tscn` routes
  them over the terrain into `data/world/rail_net.bin` (`WorldRailNet`); run
  it after a new world export or a change to nodes or roads. Routes are
  searched again round ground that would need piers over `TALL`. `WorldData`
  levels the ground under each station and `WorldFlora` keeps trees off the
  line. `WorldRail` builds what is near: 32 m arches (two `rail_half`; a
  `rail_span` where an odd 16 m is left), tapering piers, tracks, stations.
  Models: `tools/blender/build_rail.py`.
  - **Riding:** E at a station's ticket window opens `DeparturesScreen`: every
    stop on that line, its Area Level and the fare (2 Copper a km, at least
    4). You stand in the middle carriage, look and walk freely, and E skips
    to the last 420 m. No boarding in a fight and no attacks aboard; a game
    saved aboard resumes at the station you left.
  - **Trains:** the track on a line's right is for the player's train, which
    waits at every station. On the left one shuttle runs between each two
    stations by the clock (`shuttle_at`). `RailTrain` is one train.
  - The World Map draws the lines (`WorldMapRailLayer`). Checks:
    `tests/world/test_rail.tscn`, `tests/world/capture_railway.tscn --
    <folder> <station> [shot]`, `tests/world/capture_rail.tscn` for the models.
    Sounds: `node tools/sfx_pipeline/build_rail.js`.
- **Trevinstir, the first town** (2026-12-23): a level 4 city at node
  `settlement_018`, about 1.3 km across with 2,937 buildings. Seven streets leave a
  courtyard with a fountain; four outer districts and a harbour of quays, wharves and
  timber piers built out into the bay.
  - **Models:** `tools/blender/build_trevinstir.py` (parts in `town_kit.py`) makes
    the `tv_*` files: houses, shops, inn, hall, workshops (smithy, machine shop,
    carpenter, steam house, gunsmith), warehouses, dock pieces and ships.
  - **The Rustyard:** the breakers' quarter east of Foundry Flats, with homes made of
    wrecks, a breaking shed, a magnet crane, a scrap mountain and a half-cut steamer on the
    beach. Models in `tools/blender/build_rustyard.py` (`tv_rust_*`), laid out by
    `_rustyard()` in the baker.
  - **Paving:** every way has a kind (`TownGround.KINDS`): street, centre, brick, cobble,
    mill, dock, rustyard, field, track. The bake stores it per metre; `world_terrain.gdshader` (`PAVING`,
    `KERB`) says which sheets and scale a kind uses. The fourteen sheets are painted by
    `tools/blender/paving_textures.py` into `assets/textures/paving/` as texture arrays. A new
    kind needs a row in all three tables. Footsteps read it too (`GroundSurface`).
  - **Layout:** `PLAN` in `tools/build_town.gd` holds the streets, districts and
    `docks`, in metres from the courtyard. Bake it, after editing the plan or the
    terrain, with `Godot --headless --path . --script res://tools/build_town.gd -- plan.png`
    (about 45 s; the picture is a map of the result). It writes
    `data/world/towns/<node>.bin`: levelled ground, paving and every piece.
    `left_out` is an area cut away after everything is laid out (West Plateau's two
    outermost columns), so trimming an edge moves no house elsewhere.
  - **Farms (2026-12-24, west side only so far):** `PLAN.farms` lays cart tracks, fields,
    two farmsteads, the last cottages with their gardens, field pipes and oil pumps from the
    west streets to about 350 m out, thinning into scrub (`_scrub`). `land` is the watered
    ground: the bake marks it with a carriageway value under -9 (`_farmland`), and the terrain
    and grass shaders (`town_farm` in `world_height.gdshaderinc`) give it the savannah's soil
    and living grass. Fields keep the land's own slope. Crops are 6 m patches in
    `assets/models/doodads/farm/` (`tools/blender/build_farm.py`), only ever drawn, to 350 m.
    Look check: `tests/world/capture_town.tscn -- <folder> farm`.
  - **Props have a reason to be there:** `PROPS` lists what each trade keeps against its
    own walls, and cranes get one block of cargo and a cart. Pavements stay clear.
    Don't scatter props at random.
  - **In game:** `TownGround` reads the ground and paving for the terrain and shader;
    `WorldTowns` stands houses whole within 200 m and street pieces within 270 m, nearest
    first, over several frames; the rest of the town is drawn only, to 2.4 km. A warp lands
    in the courtyard. Doors are shut and there are no people yet.
  - **Portal to the Memory Nexus:** a standing `Portal` before the inn
    (`WorldTowns.PORTAL_AT`) and one on the Nexus's south landing (`TownPortalSpot`)
    lead to each other, for every character. You step out in front of the other end
    (`GameState.through_town_portal`). Continue returns to whichever end you left off at
    (`resume_scene()`); death still uses `home_scene()`.
    Test: `tests/world/test_town_portal.tscn`.
  - `tests/world/capture_town.tscn -- <folder> [view name part, "_" = all] [hour 0-1]`
    saves pictures and frame times.
- **Buildings** (2026-12-23, look approved): `tools/blender/building_kit.py`
  (walls with openings, windows, doors, roofs, pipes, lamps) with
  `build_buildings.py` (`house_a`, the Mine) and `build_holdings.py` (Quarry,
  Lumber Camp) make `assets/models/doodads/buildings/`. A Holding's three
  grades are layers on one origin: grade 3 shows all three files. Shared
  materials are in `assets/materials/building/`; `building_post_import.gd`
  puts them on and makes the lamps light up. Doors are shut (no interiors).
  `WorldHoldings` stands them on every Mine, Quarry and Lumber Camp, facing the
  road (`WorldRoadNet.gates`); other kinds are empty yards until they have
  models (`WorldNodes.KIND_MODELS`; run `tools/lay_roads.gd` after adding one).
  `NodeLedger.grade()` picks the layers, 1 until Holdings can be built on; in
  Dev mode Page Up/Down changes it where you stand. The road bake sends roads
  round the yards. `tests/world/capture_buildings.tscn` stands them in the world:
  F6 to walk (Page Up/Down for the next one), or a folder after `--` for
  screenshots.
- **Regional houses** (2026-12-23, look awaiting the user's verdict): `tools/blender/build_houses.py`
  makes one house per building style, each with its industry showing:
  `house_victorian`, `_clay` (Spanish), `_gothic`, `_norse`, `_desert`, `_stepped`
  (Aztec), `_island` and `_hellenic`. `build_house_variants.py` makes a `_b` and `_c`
  of each from the finished house: floors added or cut out, recoloured, mirrored,
  with sheds, boilers, awnings or masts added (recipes in `VERSIONS`; `band()` slices
  at a height, so choose heights that cross no gear). Textures are in
  `house_textures.py`. They are not placed in towns yet; `capture_buildings` stands
  each first version at a settlement it suits, `capture_sites -- <folder> house_`
  photographs them all.
- **Regional town buildings** (2026-12-24, look awaiting the user's verdict):
  `tools/blender/build_regions.py` (parts in `region_kit.py`) makes nine pieces in each
  of the seven styles beside brick: `<style>_home_1`, `_home_2`, `_shop`, `_inn`,
  `_forge`, `_hall`, `_store`, `_well` and `_lamp` (the lamp is in `doodads/town/`).
  `home_1` and `shop` of clay, gothic, desert and hellenic stand wall to wall.
  `tools/measure_town_kits.gd` writes `data/world/town_kits.json`: models by role,
  footprints, and the style of every settlement (its `TOWNS`, provisional). Seven towns
  use them (next entry). `tests/world/capture_town_kits.tscn` photographs each style as a
  square and a row.
- **Towns from the regional kits** (2026-12-24, look awaiting the user's verdict): Ventimara
  (clay), Brezhava (gothic), Kaldvik (norse), Qa'at (desert), Tezca (stepped), Aotai (island)
  and Megara (hellenic), laid out by `tools/build_kit_towns.gd`.
  - **Bake:** `Godot --headless --path . --script res://tools/build_kit_towns.gd -- <folder>
    [node id ...]` writes `data/world/towns/<node>.bin` and a plan picture into the folder.
    To add a town, put its node id in `PLANS`; style, models and footprints come from
    `town_kits.json`, its size from `nodes.json` (`SIZES` has village and town so far). Run it
    again after changing roads, heights or footprints.
  - **Layout:** the roads that reach the node are the streets, on the road's own line. A round
    square has the well in the middle, the hall facing the main road in, then inn, shops and
    forge. Homes fill the streets nearest the square first. `lanes` in a plan adds streets
    where few roads come in; on a hillside run them along the contours. The tool fails if
    anything overlaps, stands in a street or doesn't fit.
  - **Small places are plain** (user, 2026-12-24): small homes and dirt streets. A town has a
    paved square, a hall and one or two large houses; a village has none of these. Brick and stone
    streets are for larger places.
  - **Trade and people:** a piece's `counter` {trade, front} puts a shop counter before that
    building, clear of its own front. `TownGround.walks` are the residents' errands
    (`MarketWalkers`), `TownGround.arrive` is where a warp lands. The market code that reads
    the first two was still uncommitted on 2026-12-24, with `test_kit_town_trade`.
  - `WorldData.town_of(id)` finds a town. Don't use `towns[0]`; the order is by file name.
  - Tests: `test_kit_towns` (floors, overlaps, arrival), `test_kit_town_trade` (counters,
    residents). Pictures: `capture_kit_towns.tscn -- <folder> <hour 0-1> [node id ...]`.
- **Set pieces** (2026-12-23): `tools/blender/build_sites.py` makes 18 pieces in
  `assets/models/doodads/sites/` (tents, palisade, ruins, airship wreck, dens, dragon
  nest and so on). `WorldSetPieces` stands them on the ground.
- **Creature ranges**: `WorldWilds` gives each 400 m cell of the world at most one
  range, always the same one: wolves, boars, bandits, orcs, shardlings, Hollowed,
  or Maw things, by ground style (`TABLE`), with more game near Hunting
  Grounds. None near roads or places, none in The Spine. `CreatureBand` runs the
  foes: roaming, grazing, camping or standing still, with a leash. Dead ones stay
  dead for 45 minutes (`GameState.world_wilds`). Three easy groups (`STARTERS`: boars,
  wolves, boars) stand 60-110 m past the edge of Trevinstir, where characters start.
- **Wandering packs** (2026-12-24, numbers unconfirmed): `WorldRoamers` keeps up to three
  packs (four off the roads, where they come sooner and from 46-60 m) roaming round the player, for grinding XP and loot. They come from the same
  `WorldWilds.TABLE` and Area Level, appear 75-110 m off outside the view (135-170 m
  inside it), and the nearest calm one wanders over (`CreatureBand.move_to`). A lost pack
  is replaced within seconds and nothing is saved. None in built towns or near Holdings,
  rifts, stations and quest areas; settlements not built yet count as open country.
  Area Level 1 packs are at their smallest, with no champion. Loot 300 m behind you is
  removed. Test: `test_world_roamers`; `probe_early_levels -- <region index>` measures how
  long a level takes standing still in each region.
- **Sites along the way** (2026-12-24): `EncounterDirector` puts one short-lived, unmarked
  site 136-165 m ahead of a player on the move: a ransacked wagon, a toll barricade, a boar
  stampede, a disturbed burial, a field apothecary (`SITES`), or a fight between two groups
  that you can join or leave to it (`WorldSkirmish`; its casualties give no XP). A second
  director stands a camp off the roads. They follow the local creatures and Area Level,
  share the packs' limit of `MAX_FOES`, are never saved and go when you leave. Test:
  `test_world_encounters`.
- **Travellers and market walkers** (2026-12-24): `TravellerBody` gives `WorldSim` agents
  a dressed, walking body with a look fixed by their id. `MarketWalkers` runs a few residents'
  errands round a town's square while you are near it.
- **Ruins and crypts** (2026-12-24, numbers provisional): `WorldRuins` gives a share of the
  world's 1 km cells an unmarked ruin, from the cell's hash and the ground (level, wild, off
  roads and dens); `LAYOUTS` arrange the `build_ruins.py` models, varied by seed, through
  `WorldSetPieces`, which dresses `rocks/` pieces with `RockTint` and gives them bodies. Each
  hides a `WorldCrypt`: a flush slab laid within 110 m, and stairs, one room and a `RuinChest`
  (`build_crypts.py`) built only when it is heaved aside. The opening reuses the cave cut
  (`World.cut_ground`); bodies inside get a collision exception with `WorldCollision`, whose
  cut edges are cliffs, and stand on the crypt and ground laid by it. The player cannot climb
  steps, so stairs carry a ramp along their edges. `World.underground_at` covers caves and
  crypts. Larger dungeons still belong in their own zones. Opened chests: `GameState.world_ruins`.
  Test and pictures: `tests/world/test_world_ruins.tscn` (`-- <folder>` for pictures).
- **Critters** (2026-12-24, look and numbers unconfirmed): `WorldCritters` keeps up to six
  small groups of harmless animals round the player, by ground style (`TABLE`): deer and
  stags, hares, foxes, crows, frogs by water, lizards, crabs. Hares and foxes are white on
  snow, crows and lizards come only by day, and the Pale, the Spine, the Maw's region, towns
  and places have none. A `Critter` (`entities/critters/`) is not an `Enemy`: one blow, shot,
  blast or area spell kills it, and it gives no XP, loot or kill credit. It bolts when you
  come near (later if you walk slowly or are stealthed), and its group goes with it. No physics
  and no skeleton: it moves over `WorldData`'s ground, and `shaders/critter.gdshader` swings the
  legs. Nothing is saved. Test: `test_critters`; pictures: `capture_critters`.
- **Falling stars** (2026-12-24, numbers and look unconfirmed): on about one night in seven
  spent in the open world, `WorldMeteors` brings a `Meteor` down 17-25 m from the player.
  It needs open, near-level, treeless ground away from roads, settlements, Holdings, rifts
  and quest areas, and holds off while you ride, fight or are underground. The landing is
  marked; standing in it hurts. Five Starborn climb out at the region's Area Level (3 imps,
  a demon, a Champion demon), and the stone breaks open on its loot when they are dead.
  Not a place: nothing on the map, nothing saved, over if you go 75 m away or warp.
  Dev mode: F8 calls one down, day or night. Test: `test_meteors`; pictures: `capture_meteors`.
- **Starborn** (`entities/enemies/starborn/`, faction `starborn`, creature type Demon, no gear
  drops): night sky inside a crust of meteoric iron, glowing orange until it cools
  (`cool_from_impact`). The **demon** rakes with both claws and has two marked moves aimed
  once, so stepping out dodges them: Star Leap and Nebula Breath (`NebulaBreathFx`). The
  **imp** keeps its distance and throws starlight. Move timing is shared with the clips in
  `tools/blender/build_starborn.py`.
- **World Area Levels** (user, 2026-12-23): nothing in the world follows the player's
  level. Each region has one Area Level (`level` in `regions.json`, 1-68, set in the map
  editor's Regions mode); unpainted land takes the nearest region's
  (`WorldRegions.level_at`). Creatures, rifts and quest areas ask
  `CampaignWorld.area_level_at()`; `AreaLevel.current()` is the player's spot. A quest
  area may name its own `level`, and one holding a last material (every dragon) is at
  least `WorldQuestSites.LAST_OF_LEVEL` (60). The World Map's Area levels button (V) tints
  and labels the regions. Which region has which level is a placeholder, rising outward
  from the Wytchlands (1), then the Meager Realms (5) and the Halan Vale (9). A new character
  starts there in Trevinstir's courtyard (user, 2026-12-24; `start_pixel` in `world.json`,
  written by `export_game.py`).
- **Where to go** (user, 2026-12-24): `WorldGuide` shows a banner whenever a tougher region
  starts to suit the character's level (up to one level above it). No banner teaches the map
  key: players find the map themselves (user, 2026-12-24). `WorldMapTip`, the card at the top of the World Map, says
  a click on any land travels there until the character has done it once, and always names the
  region that suits their level.
- **Constellations and star shrines** (user, 2026-12-23; names, shapes, spots and numbers are
  Claude's and provisional): seven constellations (`Constellations.ALL`) hide among the stars of
  every `map_sky` sky, in the open world and in Figments with a night. Their stars don't
  twinkle. Each has a shrine in the open world (`WorldShrines`, `StarShrine`,
  `data/world/shrines.json`), unguarded, off the roads and on no map until visited. The secret
  clue: a constellation hangs in the direction of its shrine as seen from Trevinstir, lower
  the further off, so moving a shrine moves its constellation. At night a shrine's ring shows
  its stars without lines; looking at the same stars in the sky for 1.3 s finds the
  constellation and draws its lines for good. By day E waits for night. A found one can be
  attuned to at its shrine (E), one at a time; the bonus joins the Fate Board's misc stats
  in `Player._apply_fate_board_bonuses()` (Item Rarity in `Loot.multipliers()`). Saved as
  `constellations_found` and `attuned_constellation`. `tools/place_shrines.tscn -- replace`
  picks new spots. Test: `test_shrines`; pictures: `capture_shrines`.
- **Quest items** (user, 2026-12-24; the first is the Escapement, a provisional name):
  `QuestItems` lists things a character finds once and uses in one place. They are not
  inventory items, so they can't be dropped, sold or lost; the inventory names the carried
  ones under the pouch. State is `GameState.quest_items` (lying, carried, used), saved, with
  `EventBus.quest_item_changed`. `QuestItemPickup` is one lying on the ground: it ticks, glows
  and is taken with E.
  **The Escapement:** in the Campaign the Reality Engine is dead (still and dark, no menu)
  until this part is fitted in its lens. It falls at level 20 (user) at one of eight spots in the
  Nexus, picked per character, and stays there; a banner says so wherever you are.
  Its Figments then climb the Depths to Tier 1 (see Area Level). Fragmented Reality levels through the Engine, so there it always works. The portal to the
  Nexus stays open at any level (user). Dev mode: F8 in the Nexus drops the part at any
  level. Test, and pictures with `-- <folder>`: `tests/quests/test_escapement.tscn`.
- **Quest areas**: `WorldQuestSites` stands the 32 places in
  `data/world/quest_sites.json`, four each of eight kinds (`QuestSiteKinds`: convoy,
  bandit_camp, ruin, stones, airship, den, dig, roost). Quests use `spot(id, "giver")`,
  the `arrived` and `cleared` signals, `set_quiet()` and `refill()`; no quest uses
  them yet. Visited sites show on the World Map; in its editor Ctrl+Alt+click adds or
  removes one, Ctrl+Alt+wheel picks the kind. `tools/place_quest_sites.tscn -- replace`
  scatters them afresh. Test: `test_world_wilds`; pictures: `capture_wilds`.
- **Dragons** (2026-12-23, look awaiting the user's verdict): `build_dragons.py` and
  `clips_dragon.py` make the Drake, Young, Adult, Blue, Purple and Gold Dragon and the Elder Wyrm. Dragons
  are legends (user, 2026-12-23): none roam the wilds, one holds each of the seven
  Dragon Roosts and stays dead. Each roost names its
  dragon (`unit` in `quest_sites.json`): seven dragons, one for each hide. Pictures: `capture_dragons`.
  Numbers are placeholders.
- **The last materials** (user, 2026-12-23): the 19 Celestial and Divine materials and
  Orichalcum are finite for each character (`MaterialDef.limited`, `LastOf`). They never
  drop or appear in enemy gear, "any herb" style recipes skip them, failed crafts, salvage
  and the Extractor give them back, and selling one takes a second click. Each has one
  source in `data/world/last_sources.json`: a quest area, where a `LastSource` hands it
  over once the guards are dead (E), or a Holding, which can't be worked yet (Starlite,
  Godseye, Bloody Heart). What was taken is saved in `GameState.world_sites[site].taken`.
  Darksteel and Adamantium are smelted only, so their ingredient limits them. Cards and
  the World Map show what is left. New top-tier materials need a source there
  (`test_drops -- last_of`).
- **Dragon fight** (2026-12-23, `Dragon.gd`, one script for all seven; `KINDS` holds each
  one's element, phases and extra attacks; `EnemyDefinition.unit_scene` points at it).
  The heart is the weak spot, from the front only: a hit always crits and deals 50% more,
  or double while it flares (roars, and from the draw of a breath to its end). Dealing 6%
  of max Life to it during one breath chokes the dragon and it lies stunned for 4.5 s.
  The breath pours where the head really points; under the neck is safe, and so is solid
  cover. The tail sweeps behind it and can be jumped, the wings throw close players back,
  and pounces and spat bolts answer distance. It bites only what is in front. Shots can
  hit neck, head, legs and tail through `EnemyPart` (its own collision layer, seen only by
  player projectiles); blades measure to the nearest one (`Enemy.melee_mark`). Spells
  that ray-cast still need the body. Tests: `tests/dragon/test_dragon`; pictures:
  `capture_dragon_fight`.
- **Dragon look**: modelled on the feel of Dragon's Dogma (user, 2026-12-23): heavy,
  plated, four legs and two wings, with a burning heart showing through the ribs and
  cracks of light up the throat. All four share the `BREED` plan through `grown()`; the
  Elder's heart is Aether, its wings torn. Each model scene carries a `Heart` light on
  `spine_02`. The heart is only a look so far, not a weak spot. Triangle limit 32,000.
- **Levelled ground**: `WorldData.set_pads()` flattens a 30 m disc under every
  Holding with buildings (not Hunting Grounds), easing into the land over
  18-200 m. `ground_at()` includes it, `raw_ground_at()` doesn't. The shaders
  get the 8 nearest pads from `WorldClipmap`; `world_ground()` in
  `world_height.gdshaderinc` and `ground_at()` must stay in step. Pads are read
  from `nodes.json` when the world loads, so a moved node needs a restart.
- **Loose props** (2026-12-23): `tools/blender/build_props.py` (pieces in
  `prop_kit.py`, textures in `prop_textures.py`) makes 51 props in
  `assets/models/doodads/props/`: rusted scrap for the industrial city, and
  ore, timber, farm, greenhouse, hunting and foundry props for Holdings, plus
  the `foundry` building. They share the buildings' materials and post-import
  script. The Trainyard and Harbor map styles use the scrap; nothing places the
  Holdings props yet. `tests/world/capture_props.tscn` shows them all.
- **Map rocks** (2026-12-24): `tools/blender/build_rocks.py` makes the 27
  rocks, spires, stalagmites and arches in `assets/models/doodads/rocks/`
  (wrappers in `entities/environment/doodads/rocks/`) that 28 Figment map
  styles and three boss arenas use. A rock carries only its carving, wear and
  tone. `RockTint.apply(node, style)` gives it the style's own cliff colour,
  with the style's ground lying on top and banked at the foot
  (`shaders/rock.gdshader`), so one set serves every biome. Anything that
  places a rock must call it (`RoomDresser._spawn` does).
  `tests/ui_capture/capture_rocks.tscn` lines them up in any style.
- **Bones, craters, logs** (2026-12-24): `build_bones.py` (five skeletons and
  skulls) and `build_rocks.py` (craters, geysers, a fissure, cracks) share the
  rocks' folder and `RockTint`, which picks by material name: `rock_bone` is
  ivory whatever the style, under half the ground cover; `rock_lava`,
  `rock_water`, `rock_aether` and `rock_pit` are the pools
  (`shaders/rock_pool.gdshader`). Fallen logs and stumps come from
  `build_trees.py` into `grove/` and take the style's tree palette; bark
  materials ending `_log` keep moss low. The `prop` view of
  `tests/ui_capture/capture_map.tscn` photographs one in a generated map
  (`LOOK_FOR=rocks/Bones`).
- **Dungeon props** (2026-12-24): `tools/blender/build_dungeon.py` (pieces in `props/dg_*`), worn by
  the wrappers in `entities/environment/doodads/dungeon_kit/`, which turn the front to +X. A
  lamp's wrapper undoes `RoomDresser.LIGHT_PROP_SCALE` and says where its light goes with
  `light_at` (metres); lamps without it keep the old height. `MapTileset.line_cavern_walls`
  stands a cavern's wall props along the rock (`TerrainBuilder._line_cavern_walls`).
- **Ruins** (2026-12-24): `build_ruins.py` makes the columns, obelisks, arches, walls,
  statues, graves and rubble in the rocks' folder, coloured by `RockTint`. Slots are pressed
  into the sculpt (`Rock.slots`, no boolean); one cut with `glow=True` is written to the
  paint sheet's alpha and `rock.gdshader` lights it violet. `RockTint.FINE` keeps a dungeon's
  brick sheet off the stone. Open-field layouts never place `archways` or `wall_props`, only
  `floor_props`.
- **Ice** (2026-12-24): `build_ice.py` makes claws, blocks and glacier towers in the rocks'
  folder on the rock sculptor. `RockTint` gives its `rock_ice` material `shaders/ice.gdshader`
  (opaque; the depth is painted) with the style's ground on top. The towers are `landmarks`:
  open fields and canyons stand each once, and never place `wall_props`.
- **Mushrooms and ember lily** (2026-12-24): `build_fungi.py` into `fungi/`, vertex coloured, one
  `fungus` material (`shaders/fungus.gdshader`) that draws each surface by the kind in UV.x. The
  giants' wrappers carry an unshadowed, distance-faded light and are the Caves' `landmarks`.
- **Warcraft III assets left**: `documents/WC3_Asset_Audit.md`, regenerated by
  `py -I tools/models/wc3_audit.py > documents/WC3_Asset_Audit.md`. The plan
  for replacing them is `documents/WC3_Replacement_List.md`.
- **Caves and dungeons are separate zones** (user, 2026-12-22): only their
  entrances will stand in the world; walking in will load the zone. Not built
  yet: the entrance, the loading and the marker. The older streamed caves
  (`caves/CaveSystem`, `WorldStreamer`) are off behind
  `CampaignWorld.streamed_caves`.
- **Hip lantern:** N lights it. It burns `GameState.lantern_oil`. While lit, a
  gauge sits on the weapon plate (oil, time left, flasks) and the ammo counter
  moves above it. The paper doll has a lantern slot (`ui/inventory/LanternSlot.gd`)
  whose card is `ItemCard.display_lantern()`. Lanterns and oil are not items
  yet; buying them is planned.
- **Saving:** the player's spot saves to `GameState.world_spot`.
- **World Map screen** (M, `ui/world_map/WorldMapScreen.gd` with
  `WorldMapView.gd`): a 3D map in its own `SubViewport` world.
  - **Terrain:** one 800 x 400-vertex plane displaced by the height and water
    maps (`shaders/world_map_terrain.gdshader`), coloured by `data/world/map.png`.
    Heights are exaggerated x1.6 (`MAP_EXAG`), and water is glossy with ripples.
  - **Forests:** three shapes (cone, round, giant), one MultiMesh per shape
    and 250 px map tile, holding only the cells that grow a tree
    (`WorldMapView._grow`, from the ground layer and `WorldMapView.FOREST`).
    The trees shader (`world_map_trees.gdshader`) sets each tree's spot, size
    and kind (broadleaf, conifer, autumn, jungle, dry, giant canopy) and drops
    it on water and roads.
  - **Bridges:** `map_bridge.glb` stands at every crossing in the road net.
  - **Wrap:** the terrain and forests are drawn three times side by side for
    the east-west wrap.
  - **Camera:** the scene is built on the first open (about 0.6 s) and the
    map opens centred on you. The camera orbits: the wheel zooms toward the
    cursor (80-4200 units, tilting steeper as you zoom out), left-drag or WASD
    pans, and right-drag turns and tilts.
  - **Picking:** `WorldMapView.pick()` ray-marches the coarse heights
    (`WorldData.coarse_ground_px` / `coarse_water_px`), which feed the hover
    readout and click-to-warp.
  - **Node panel** (2026-12-21): outside the editor, clicking a node opens
    `NodeInfoPanel` (population, Taxes Garnished / Paid, workers working /
    idle / total, structures owned / idle / total) from `NodeLedger`; the
    next click elsewhere or Esc closes it. Population is worked out from
    size, kind and level; the rest reads `GameState.node_ledger` (saved) and
    stays zero until the Connections economy runs.
  - **Poles:** the camera never sees past the north or south ice. Zooming
    out stops once the view is as tall as the map, and near a pole the
    target slides back toward the middle.
  - **Picture:** `data/world/map.png` is full size, 4000 x 2000, one
    picture pixel per map pixel (2026-12-11; it used to be half size).
  - **Secret land:** a few patches the height data has as dry land are
    painted as sea on `map.png`. The user kept them on purpose (2026-12-10)
    as places to hide things, so don't "fix" the picture. The map draws them
    as sea (no relief, trees or pond levels), hover reads "Deep water", and a
    click there won't warp. They're still walkable in the world.
    `tools/find_secret_islands.gd` lists them in
    `data/world/secret_islands.json` (5 islands out at sea, about 0.3-1.3 km²,
    near the east-west seam, plus 55 hidden shore strips) and writes
    `secret_mask.bin`, which the map reads. It judges coasts on the picture
    averaged to half size, and islands already on the list stay secret even
    where the picture draws them. `export_game.py --paint-secrets` then
    paints each island, its shallows and contour rings over with the sea
    around it (Godot can't write a PNG that size). **Run both after any
    world export,** after `export_game.py` (which adds them itself): the 5 islands
    came from a seam stitch the world no longer uses (see below), so they're
    kept in `tools/worldmap/secret_islands_patch.npz` (terrain, shelf, ground
    layers) and put back into the sea by that command.
  - **Seam (2026-12-11, user):** the world is seed 3's own export
    (`out/2026-12-10_164706_seed_3`), whose east and west edges meet through
    `export_game.py`'s 2 km blend. A stitch with a wrapped render (`stitch_wrap.py`,
    commit 044ab0e) was undone because it replaced the land around the seam,
    including the land bridge between the west and the northeast. The blend
    leaves a visible line in some places (forest cover, mountain shading).
  - **Overlay:** `_Overlay` draws your arrow over the 3D view.
  - **Connections nodes** (2026-12-11): `levels/world/WorldNodes.gd` loads
    and saves `data/world/nodes.json` (missing until the first save). The
    user places nodes by hand; 2026-12-22 Claude named them all from the
    user's list, added 49 places and linked them at the user's request.
    The design is in
    `documents/Overhaul_Connections_Crafting_Trading.md`, Part 9.1.
    - **Types** (2026-12-16, the user's list): Settlement with a tier (camp,
      village, town, city, capital); Holding with a kind (Hunting Ground,
      Quarry, Mine, Lumber Camp, Farm, Greenhouse, Hunting Lodge); Outpost;
      Landmark (2026-12-21), only a place: no level, owner, workers or
      structures. It links like any node, and has its own Quest flag (a
      marker for now; no quest system reads it).
      A Holding's kind sets its symbol and the site it starts with; it can
      hold other sites too (stone, ore, timber, fibre, herb, hide, each with
      material-id yields). A Hunting Ground has no sites, only an enemy
      faction as its family. Aether wells were removed. Older files load:
      the old Hunting Ground type becomes a holding kind, and a Holding
      without a kind takes it from its first site. Every node also has a level, an owner, a region, notes
      and flags (port, waypoint, hidden, caravan stop). Fields that don't
      apply to a type are left out of the file.
    - **Positions** are metres from the map's north-west corner, not
      pixels, so a change of map resolution doesn't move them. Links are
      `{a, b, sea}` and are drawn by hand.
    - **Drawing:** `ui/world_map/NodeSymbols.gd` draws the symbols in vector
      calls: settlements are round iron plates with ivory buildings that
      grow with the tier (tent, house, house and tower, walled city, the
      capital crowned and gold-rimmed), with an owner-coloured ring when
      owned. Holdings are hexagons in their kind's colour
      (`WorldNodes.KIND_COLORS`: dark red, light grey, dark grey, light brown,
      straw, light green, dark brown) with a glyph (claws, cut stones, pick,
      pine, wheat, leaf, arrow) and a pip per other kind of site. Outposts
      are iron diamonds with a watchtower. Landmarks are verdigris shields
      with a standing stone, and a gold pip when flagged Quest. All but
      landmarks have a level badge; ports have a blue dot. The editor panel shows a symbol legend when nothing is
      selected. `WorldMapNodeLayer.gd` draws them.
      Settlement names stay visible further out than the others.
    - **Roads** (2026-12-22): `levels/world/WorldRoads.gd` gives each link a
      road or sea lane, kept in `data/world/roads.json`. A* over the height
      map: steep ground and water cost more, and ground already under a road
      costs less, so roads share trunks and junctions. Sea lanes go round
      headlands. A road is only used while both ends are where they were when
      it was laid; the editor lays missing ones when it saves, and until then
      the link is straight. After changing nodes.json by hand, run
      `Godot --headless --path . --script res://tools/lay_roads.gd` (`-- all`
      lays every road again, about 30 s). Roads are part of the map's ground:
      `road_mask.bin` holds the distance to the nearest road per map pixel,
      the terrain shader paints worn earth from it and
      the forest shader clears trees beside it. map.png is not touched. Sea
      lanes are a dashed mesh (`shaders/world_map_roads.gdshader`). The
      same run bakes the walkable world's roads and bridges (`road_net.bin`);
      the editor redoes it on a worker thread after a save.
    - **The Spine** (the land bridge past Karlima) has no nodes or links on
      purpose: a quest will open it (user, 2026-12-22).
    - **Editor (Dev mode only):** the Map editor button or F6 shows the side
      panel `ui/world_map/NodeEditorPanel.gd`. Ctrl+click on land places a
      node of the chosen type. Click selects, and dragging moves. Shift+click
      on a second node links or unlinks the pair; a link starts as sea if
      most of the straight line is painted sea. Delete removes a node,
      Ctrl+Z undoes (200 steps), and Ctrl+S saves. Closing the editor or the
      map also saves. Clicks don't warp while the editor is on. The editor
      gets mouse input first through `WorldMapView.input_hook`, and WASD
      doesn't pan while a text field has focus.
  - **Regions** (2026-12-11): `levels/world/WorldRegions.gd` keeps a painted
    mask, one byte per 4x4 map pixels (128 m), 0 = none, else a region
    index. It's stored deflated in `data/world/regions.bin`, with the region
    list (index, id, name, colour) in `regions.json`. Both files are missing
    until the first save. Faction territory isn't stored; it comes from who
    owns the nodes.
    - **Editor:** the Map editor panel's Regions tab switches the mouse to
      `ui/world_map/WorldMapRegionLayer.gd`. Left-drag paints the chosen
      region with a brush of 0.5-20 km. A stroke keeps to the surface it
      starts on: begun on land it skips water, begun on water it skips land.
      Shift+drag erases both. Ctrl+click
      flood-fills the joined land (or sea) that shares one region, stopping
      at coasts and other regions. Alt+click picks the region under the
      cursor. Ctrl+Z undoes (40 steps). Wheel, right-drag and WASD still
      move the map.
    - **Drawing:** while the tab is open, the terrain shader tints the land
      by region (`map_region`, `region_palette` and `region_tint` in
      `shaders/world_map_terrain.gdshader`), with borders on land only, and
      names are written at each region's middle. The hover line shows the
      region name everywhere, in play too.
    - **Nodes** take the id of the region painted under them on save; the
      node panel shows that region read-only.
  - **Countries** (2026-12-11): the larger, looser layer above regions
    (planned: Nagaryn, Coatlan, Tressermore; factions are smaller governments
    inside or across them). The same WorldRegions format in
    `data/world/countries.json` + `countries.bin` (`WorldRegions.load_countries`,
    `kind = "country"`, ids `country_NNN`), painted in the Map editor's
    Countries tab exactly like regions. Countries and regions are painted
    separately, so a region can cross a country border.
  - **Faction territory** (2026-12-11): `levels/world/FactionTerritory.gd`
    works it out from node owners; nothing is stored. Each owned node
    spreads influence over a disc that fades to its edge: a settlement
    reaches 2.5/4/7/11/15 km (camp to capital) +0.5 km per level, with weight
    0.6/1/2/3/4 +0.25 per level. An outpost reaches 3 km +0.6 per level (weight 1),
    and any holding 2 km +0.2 per level (0.6).
    Every node also keeps a 1.5 km core, so a foreign node shows as an
    enclave. A 256 m land cell goes to the faction with the most influence;
    sea stays unowned. These numbers are unconfirmed.
    - **View:** the Map editor's Factions tab tints territory
      (`WorldNodes.OWNER_COLORS`) through the same shader uniforms as
      regions. Its legend lists nodes and km² per faction. Nodes stay
      editable in this tab, and the territory is redone a moment after any
      owner, level, size or position change (not mid-drag).
- **Aether Rifts in the world** (2026-12-23): `levels/world/WorldRifts.gd`
  stands the Figment `AetherRift` at the spots in `data/world/rifts.json`
  (six so far, one 500 m from the start). The spots are their own list:
  a rift is an event, not a place, so it is never a landmark or Connections
  node. In the map editor, Alt+click adds or removes one, saved at once
  (no undo).
  - It opens within 9 m, at the player's level as it first opens (the world
    has no area levels yet). Leaving past 60 m, warping or dying shuts it and
    keeps the kills; once beaten it stays closed. Progress is
    `GameState.world_rifts`, in the save.
  - Quest hooks: `rift_opened(id)`, `rift_closed(id)`,
    `WorldRifts.is_closed(id)`.
  - `WorldMapRiftLayer` marks them: "?" until opened, then a violet tear,
    grey once closed. A faint beam stands over a shut one.
  - Checks: `tests/world/test_world_rifts.tscn`, look check
    `capture_world_rift.tscn`.
- **Place banners** (2026-12-11): `levels/world/WorldPlaceTracker.gd`
  (child of CampaignWorld as `places`) checks the player's map pixel 4 times
  a second and shows `ui/place_banner/PlaceBanner.gd`: a centred brass
  capitals title, a rule and a slanted subtitle.
  - **Region:** shown on arriving and after a new region holds for 1 s,
    with the country painted there as its subtitle. Land with a country but
    no region shows the country as the title.
  - **Place:** shown inside a named node's grounds. Settlements cover
    160/260/450/700/1000 m (camp to capital) +20 m per level, holdings
    200 m, Hunting Grounds 400 m, outposts 160 m and landmarks 200 m. You leave a place only past
    1.4x its radius. The subtitle is the kind plus the owner, e.g.
    "Village · The Freeholds". Nodes without a name are skipped.
  - **Discovery:** the first visit is bigger and stays longer (3.6 s, against
    2 s later). Seen ids are saved in `GameState.world_discovered`. The same
    banner won't repeat within 90 s.
  - **Grouping** (user, 2026-12-24): banners asked for within 0.3 s, or while one is
    up, share the next one. The highest `Rank` (news, then place, then region) is the
    title and the rest are lines under it. Entering a place settles its region at once,
    so both arrive together. Quest news uses the same queue in the open world.
  - The map editor shares the tracker's node and region data, so renames
    show at once. These numbers are unconfirmed.
- **Tests:** `tests/world/test_world.tscn` (headless checks) and
  `capture_world.tscn` / `capture_world_map.tscn` / `capture_node_editor.tscn` /
  `capture_region_editor.tscn` / `capture_place_banner.tscn`
  (windowed look checks, which save PNGs to the folder given after `--`; the
  node editor one also checks links, undo, id renames and the save round
  trip in user://, never the real nodes.json; the region one checks paint,
  sea fill, undo and the region save round trip the same way, plus faction
  territory, enclave cores and owner changes).

## Controls (current bindings)

| Action | Key |
|---|---|
| Move | WASD |
| Look | Mouse |
| Sprint | Shift |
| Jump | Space |
| Crouch (hold) / Slide (tap while sprinting + moving) | Ctrl |
| Parry | F |
| Attack (melee or ranged, depending on active weapon) | Left Mouse |
| Weapon stance (hold) - preps a special melee attack, aims (ranged), or raises a shield if Behaviors is set to Raise Shield | Right Mouse |
| Reload | R |
| Swap weapon set (tap) / stance page (hold) | X |
| Cast equipped ability (slot 1-4) - hold + release to aim for Comet/Inferno/Stormcall | 1 / 2 / 3 / 4 |
| Pause menu (Resume / Return to Hub through a portal / Quit) | Esc |
| Open a portal to the Hub (generated maps; elsewhere returns directly) | T |
| Open Fate Board directly | P |
| Open Inventory directly | B |
| Open Abilities (equip/upgrade) directly | N |
| Open Character Screen directly | C |
| Open Map Screen directly | M |
| Open Figment Tree directly | L |
| Rotate pending Slate *(Fate Board editor only)* | R |
| Flip pending Slate *(Fate Board editor only)* | Q |
| Drop the hovered item *(inventory)* | Q |
| Interact *(Reality Engine, shops, Stash chest - Hub only)* | E |
| Range rings round the player (RangeRings: 5 / 10 m solid, 15 / 20 / 25 m dashed) | Alt (hold) |

P/B/N/C/M work from anywhere — gameplay, the pause menu, or another such
screen — and jump straight to their target, closing whatever else was
open. Pressing the same key again while already on that screen closes it.
C while the inventory is open toggles its stats column instead. None of the five have a `PauseMenu` button — hotkey-only.

## Flagged design gaps (need your call, not resolved unilaterally)

Checked against the code on 2026-10-15. Each item is a number or rule the
design docs leave open, so the current value is a placeholder or judgment
call. How each one got here is in PATCH_NOTES.md.

**Combat**

1. **Ward restore on Parry**: 15% of max Ward
   (`WardComponent.PARRY_RESTORE_PERCENT`); the docs defer it to
   playtesting. The Ward pool (`flat_ward` only, times Enigma's multiplier)
   is user direction. Resistances run from -200% (`DamageCalculator.
   RESISTANCE_FLOOR`) to a 75% maximum.
2. **Stance depletion weights**: Physical 1.0 / Elemental 0.6 / Esoteric
   0.35 follow the doc's ordering but not its numbers (it has none).
   Ordinary attacks also carry x0.2 (`StanceComponent.
   ATTACK_STANCE_DAMAGE_MULTIPLIER`) so Parry stays the main Stance breaker.
3. **Armour uses one formula for all Physical damage**: Section 16 says
   Kinetic is mitigated fully, Piercing partially and Explosive by a flat
   reduction, but gives no ratios.
4. **Ability numbers are invented** per ability (motion value, cooldown,
   cost, radius, cast time, base crit chance) across 33 abilities; the docs
   give the formula and flavour only. Weapon base crit chance is doc-exact
   (`Constants.WEAPON_BASE_CRIT_CHANCE`, 29 weapon types).
5. **Status effect numbers are invented** (durations, magnitudes, stack
   thresholds); the docs name each effect and its behaviour only. Built:
   Ignite, Bleed, Scorch, Aetherburn, Chill, Freeze, Shock, Electrocute,
   Unraveling, Pallid, Armour Shred, plus curses, Drenched, Entangle and
   Forbidden Fire. Blind isn't modelled (the doc defers it), and Stagger is
   a combat interrupt rather than a status.
6. **No Stamina pool**: Dash (with i-frames) and `ShieldBlock` (spending
   Composure) stand in for it; the Stamina gear stat feeds Composure.
7. **Movement numbers are invented**: player jump 9.1 with x1.7 gravity,
   enemy jump 7.0, ledge climb from 0.5 to 2.15 m, slide speeds. Raised
   rooms, terraces and the Vault's gap are sized around these, so
   retuning jumps needs a check against `tests/v520/test_verticality`.

**Items and economy**

8. **Affix tier gating is invented**: the item-level ladder 83/72/61/40/21/1
   (`ItemRoller.GEAR_TIER_LEVELS`) and the tier weights. The tier value
   ranges themselves are doc-sourced.
9. **Base catalog guesses**: Section 25's tiers are doc-exact, but each
    weapon type's damage type, two-handedness and range are a consistent
    guess (`tools/generate_base_types.gd`'s `WEAPON_TYPE_META`).
10. **Equip requirements are invented**: `ItemRequirements` maps item
    level to character level. Gear has no stat requirements (removed
    2026-12-18); the old `Item.*_requirement` fields are kept only so
    stored resources load.
11. **Crafting numbers are placeholders**: Monster Infrequent drop chances
    and perk values, the Recombinator keep chance, the Stone of Vharos
    50/50 odds, the slot inventory/stash sizes. Quality doesn't raise modifier
    values, and conduit spells don't use weapon quality.
12. **Gold** is an invented currency; all prices are invented.
13. **Slates and the Fate Board**: Chain Bonus is read as increased damage
    for its tag (the doc never says what it modifies). Shape templates,
    Hybrid chance and Aether costs are invented. The board is a bounded
    150x150 grid, not the doc's "effectively unlimited" one; its Aether
    budget is 10 plus 2 per level (user request).
14. **Figments** are an invented system: affix pool, tier curve, drop
    scaling, and the Tier ramp on map monsters (x1.1 Life, x1.04 damage per
    Tier).
15. **XP and leveling**: no doc curve exists. Level 99's requirement is
    pinned to 2^32 - 2 (user request); `MAX_LEVEL` is 100; XP past it is
    discarded.
16. **Monster scaling is invented**: Area Level growth (Life x1.037,
    damage x1.035 per level), the level-gap damage multiplier, pinnacle Life
    (design 62-71M, 20-30M in Dev mode) and the flat 250k pinnacle Ward.

**World**

17. **Map generation parameters are invented**: grid size, room counts,
    per-style layouts, verticality heights, one secret room per Figment,
    `MapEncounters` weights and the Watcher's deals.
18. **Enemy roster defaults** (the roster brief's open questions):
    FigmentBoss uses the mounted Chieftain model, the Lord's
    elements go Fire -> Cold -> Lightning, and every unit keeps a 1.9 m
    capsule whatever its model size.
19. **The Watcher found after the boss**: his deals change the current
    Figment, so once its boss is dead they do nothing, and the instant ones
    (currency, hoard) cost nothing. Options raised: carry the deal to the
    next Figment, or offer only the challenge. Undecided.
20. **The Pale is blindingly white**: it looks right but is too bright to
    play comfortably. Needs a fix (exposure, ground tint or fog), undecided.
21. **Skill Tomes unlock an ability outright**: Patch v3.1's per-weapon
    skill sockets (3 per weapon) aren't built. Sockets return as gem slots
    in Phase D of the crafting overhaul.

## Explicitly not built yet

A Stamina pool (gap #6), per-weapon skill sockets (gap #21), and co-op.

## Opening this project

1. Install Godot 4.7.1+ (Forward+ renderer; it falls back to GL
   Compatibility on GPUs without Vulkan or D3D12, see `ShadowLight`).
2. Open `project.godot` from the Godot project manager.
3. Run the project (F5) — `ui/main_menu/MainMenu.tscn` is the main scene.
   "New Game" (or "Continue Game" once a save exists) drops you into
   `levels/hub/Hub.tscn`; walk up to the Reality Engine and press `E` to enter
   a freshly generated Map (`levels/generated_map/GeneratedMap.tscn`,
   different every time — see "Procedural map generation"). To iterate
   directly on enemy/combat work without going through the menu each
   time, you can still open and run `Hub.tscn` or the older static
   `TestArena.tscn` sandbox directly from the editor (F6) — both work
   standalone.
4. In a generated Map you should see several connected rooms with real
   walls, one or more enemies per room, and a Vault room (denser enemies,
   a jump-gap to an elevated platform) somewhere in the layout — walk/look
   around immediately, mouse is captured on scene start.

## Pixel-art icons (Aseprite)

Spell icons can be 32x32 pixel art built with Aseprite's Lua API
(`tools/aseprite/`). Each `tools/aseprite/spells/<id>.lua` draws one icon
with the `iconkit.lua` helpers. `build.lua` writes a layered
`assets/icons/spells/src/<id>.aseprite` (backdrop, outline, art, fx) and
exports `assets/icons/spells/<id>.png` at 8x. `SpellArt.draw()` uses the PNG
when one exists and the vector art otherwise.

```
Aseprite.exe -b --script-param ids=nova,comet --script tools/aseprite/build.lua
```

`ids` defaults to all scripts. `stage=export` only re-exports the .aseprite
files, so hand edits in Aseprite survive; `stage=draw` regenerates them from
the scripts and overwrites those edits. `sheet=<png>` writes a contact sheet.
Run `Godot --headless --path . --import` after adding PNGs.

The coin icons are a second set: `--script-param set=coins` builds
`tools/aseprite/coins/{gold,silver,copper}.lua` (each calls `K.coin`) into
`assets/icons/coins/`. Their imports have mipmaps on, since they draw at text
size. `Coin.draw()` puts an amount with its coins on any canvas (the HUD weapon
plate); `CoinLabel` is the Control for menus (shops, Slate bench, Purse).

## Exporting

`export_presets.cfg` (gitignored — machine-local, not committed) has two
64-bit presets, each a single embedded-pck executable: **Windows
Desktop** -> `builds/windows/ProjectAether.exe` and **Linux** ->
`builds/linux/ProjectAether.x86_64` (`builds/` is gitignored too). Both
require Godot 4.7.1's export templates installed (Editor menu: Editor ->
Manage Export Templates). To export from the command line:
```
godot --headless --export-release "Windows Desktop" "builds/windows/ProjectAether.exe"
godot --headless --export-release "Linux" "builds/linux/ProjectAether.x86_64"
```
