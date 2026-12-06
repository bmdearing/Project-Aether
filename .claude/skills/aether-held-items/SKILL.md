---
name: aether-held-items
description: Model, fit and wire anything the player holds in first person in Project Aether - melee weapons, guns, bows, crossbows, thrown weapons, wands, staves, shields, foci, tomes and gauntlets - and the first-person arms and hands that hold them. Use for a new held item or weapon type, remaking a held model, fixing how a hand sits on a weapon, adding a hand pose, or changing the viewmodel arms. Load aether-models too for the general Blender pipeline and budgets.
---

# Held items and first-person hands

Everything the player holds is shown by `PlayerArmRig` (entities/player/player_arm/) on real IK arms (`ViewmodelArms`). A held model only looks right if it is authored in **grip space** and its hand sits where the arms expect. This skill is the contract between the two.

## The pieces
- `tools/blender/build_melee_weapons.py`: builders for every weapon and off-hand model. `BUILDERS` (melee, foci, shields...) and `RANGED` (guns, bows, crossbows) map key -> (object name, builder, weapon_type, family, hide_hand). `main()` exports `assets/models/<weapons|equipment|items>/<key>.glb` and merges the manifest (`weapons_manifest.json`) with each root's empties as markers. Run it in Blender with `BUILD = ['key']` and `EXPORT` set (replace those lines before `exec`).
- `entities/player/viewmodel/WeaponModelLibrary.gd`: loads the manifest model (else a pack model or a code-built fallback), swaps `accent*` materials for the damage-type glow and `trim*` for the item's trim colour, and lifts markers into metadata. `FAMILY` maps weapon_type -> animation family.
- `entities/player/player_arm/PlayerArmRig.gd`: per-family rest/guard/aim poses (`RESTS`), attack clips, sway, the off hand's mode (`OffMode`: HIDDEN, TWO_HAND, ITEM, GAUNTLET, DUAL) and `_update_arms()`, which picks each hand's **hold** and **finger pose**.
- `entities/player/viewmodel/ViewmodelArms.gd` + `assets/models/viewmodel/fp_arms.glb/.json`, built by `tools/blender/viewmodel_arms.py`: both arms of the Quaternius Superhero_Male base (CC0, the body the user approved), cut at the shoulder joint, wool sleeve and laced leather bracer. Shipped low-poly (about 1.9k tris, one 1024 atlas with colour, AO and a painted top light baked in, no normal map), matching the low-poly characters. Two-bone IK from a shoulder point to the hand, elbow toward a pole, forearm takes 55% of the hand's roll, an out-of-reach hand stretches the upper arm (it is behind the camera).

## Grip space (author every held model in it)
- Blender: origin = centre of the closed fist; **+Z = tip** along the handle (the thumb side of the fist); **-Y = face** (the side toward the wrist); +X = strike side. Godot grip space after export: tip +Y, face +Z.
- Melee, wands, staves, shields, foci, tomes: the handle runs along the tip axis through the origin. A grip is about 3.2-3.6 cm across (radius 0.016-0.018): the fingers in pose `grip` close around a 0.017 m handle, so thicker grips need a different pose or the fingers clip.
- Guns and crossbows (`Kit` builders) are authored barrel-forward in Godot axes (barrel -Z, top +Y) and `Kit` converts them; the origin is still the firing hand's fist, on the pistol grip, about 0.04-0.06 m below the bore. The hand holds them with hold `gun` (grip leaning back 17 degrees, forearm back and down).
- Bows stand upright (limbs along the tip axis), string toward the camera; the left hand holds the bow (it is the *main* hand for bows) and the right hand hooks the string.
- Markers are empties under the root, exported into the manifest: `offhand_grip` (two-handers; the second hand's grip centre; two-handed melee below the origin, -0.12 to -0.25 m; long guns on the fore-end), `muzzle`, `bow_tip_top` / `bow_tip_bottom`. The second hand copies the main hand's orientation, so `offhand_grip` must lie on the same handle line (melee) or under the fore-end (guns).
- `hide_hand` (manifest) = the model includes its own hand (gauntlets). The arm still shows up to the wrist; its hand is shrunk away.

## Holds and finger poses
`PlayerArmRig._update_arms()` chooses, per hand:
- **Hold** (`ViewmodelArms._HOLDS`, how the hand bone sits in grip space): `grip` (identity: handle along +Y, wrist toward +Z), `gun` (pistol grip), `fore` (left hand palm up under a long gun's fore-end, the barrel across the palm, forearm in from the left and below), `fist` (the punch goes along +Y).
- **Finger pose** (clips `pose_<name>` in fp_arms.glb, from `POSES` in viewmodel_arms.py): `grip`, `fist`, `trigger` (index forward onto a trigger), `hook` (bow string), `cradle` (half-closed fingers under a fore-end), `cast` (open, spread), `relaxed`.
- Families map in `_hold()` and `_hand_shape()`: pistol/rifle -> gun + trigger, support hand fore + cradle; fist -> fist + fist and the arm's own hand shrunk into the wrist (`solve(..., hide_hand)`, the gauntlet model has its own hand); bows and spears are held by the LEFT arm (main): the bow's string hand stays out of view (Skyrim baseline: bow canted top-right, left forearm straight up from the bottom, drawn nock `BOW_ANCHOR` under the bow arm, no arrow until drawn); a spear rests in the left hand pointing from the lower right toward the centre and the right hand comes up behind it (`SPEAR_REAR_GRIP`) only while an attack plays; casting a spell without a conduit -> cast; no weapon -> relaxed and the hand drops out of view; everything else -> grip + grip.
- A **new hand shape**: add it to `POSES` (per finger: spread and three curl angles; the thumb: one aim direction per bone, body space, right hand palm down with fingers along -x), check it in Blender against the red handle guide (`handle_guide()`), re-export, add the clip name to the `viewmodel_arms` category's `required_animations` in budgets.json, then select it in `_update_arms()`.
- A **new hold**: add a Basis to `_HOLDS` (built with `_basis_from(hand_y, hand_z)` in grip-space coordinates: hand Y = along the handle toward the thumb, hand Z = toward the wrist).

## Workflow for a new held item
1. Brief: what it is, which hand(s), which family (sets the poses and attack clips), real-world size. Ask for a look reference for anything named or unique.
2. Build it in `build_melee_weapons.py` (or `build_aether_models.py` for textured or newer models) in grip space, with markers. Palette materials only; `accent` for the glow; `finish()` bevels from aether-models.
3. Review in Blender with the arms: exec `tools/blender/viewmodel_arms.py` with `RUN = False`, call `build()`, `apply_pose(h.rig, "grip")`, then place the weapon root at the right hand's grip frame (`frames(h.rig)["r"]["grip"]`, convert back from glTF axes) and render close-ups with `HC["review"]`. Check the fingers close on the handle, nothing passes through the palm, and the guard clears the index finger.
4. Export, `py -I tools/models/validate_glb.py <file>` (0 failed), Godot `--import` (the post-import script note in aether-models applies to `_w` materials).
5. Look in game: `sh tests/viewmodel/grid.sh out.png "Type,Type|kite" idle 800` (also `jab`, `charged`, `fire`, `reload`, `guard`, `block`, and `inspect`: five close views of the hands at rest, front/right/left/above/below, for checking how the fingers sit). Read the PNG at full size. Check: the hand on the handle (not the blade or the barrel), the support hand on its grip, no sleeve end or stretched upper arm in view, the weapon not covering the crosshair at rest.
6. Wire it (aether-models "New weapon type" checklist: FAMILY, PlayerMeleeAttack, stance .tres, requirements, icons, base-line generator).
7. Log the user's verdict in the feedback log below.

## Changing the arms
- Rebuild: exec `tools/blender/viewmodel_arms.py` with `EXPORT = True` (and `REVIEW_DIR`). `build()` makes the full-detail arms, `build_low()` the shipped low-poly copy: decimated parts (`LOW_RATIOS`, hands densest), joined, smart-project unwrap, then `lowpoly_bake.bake_low` from the full parts, `paint_lacing()` and `compose()` with `LOW_LIGHT`. Bake at `size=256` for quick looks; the full one takes several minutes, longer than an MCP call: schedule it with `bpy.app.timers.register(fn, first_interval=0.5)` and poll the output file's time.
- Sleeve and bracer are `shell()` cuts of the body (`hero_characters.py`); their bands are `CUT`, `SLEEVE_END`, `BRACER`, `SKIN_FROM` along |x| in the T-pose. The skin colour comes from the base's own texture through the bake.
- Shoulder points, elbow pole and the drop for hidden hands are constants at the top of `PlayerArmRig.gd` (`RIGHT_SHOULDER`, `RIGHT_POLE`, `HAND_DROP`). The elbow always hangs below the arm line (`ELBOW_DOWN`) and leans toward the hand's wrist direction (`ELBOW_FOLLOW`). A rest pose's face (the wrist direction) should point down and back toward that elbow; on `grip` holds the solver also rolls the hand around the handle (up to `HAND_ROLL_MAX`) so the wrist lines up with the forearm, since a sideways-bent wrist is the first thing the user notices ("no person would hold it like that"). The shoulders must stay outside the view (the mesh's open end is at the joint).
- Reactions (`ArmReactions.gd`, added to the sway node): authored shapes `hit`, `hit_heavy` (15%+ of max Life), `dodge` (Evasion), `glance` (our melee blow lands on a raised guard), `dash`, plus held stun and knock-up poses. They mirror toward the side the cause is on and kick `CameraSway`. Driven by `Player.hit_taken`/`evaded`/`dashed` and `EventBus.enemy_hit_guarded`. Check with `grid.sh out.png "Longsword" react:<kind>` or `stun`.
- Cast glows ride on `ViewmodelArms.palm_anchor(side)` (+Z out of the palm). Spell hand effects: see the aether-spell-fx skill.

## Gotchas
- Pack models (Kickin It Studios) have origins at the guard or head, not the handle: `PACK_MELEE` hand positions were measured from width profiles. Re-measure any newly mapped pack model.
- Skinned meshes are posed far from their rest bounds: ViewmodelArms sets a large `custom_aabb`, or they get culled.
- `set_bone_global_pose` needs the parent set first: clavicle, upper arm, forearm, hand, then finger rotations.
- A forearm that takes all of the hand's roll folds the sleeve at the elbow (no twist bones); keep `FOREARM_TWIST` near one half.
- Viewmodel meshes never cast shadows.

## Feedback log
Newest first.
- 2026-12-06: user on placements: sword hand tilted (wrist pointed sideways), "elbow should come up from below ... bent from below and ready", bow "looks terrible" until matched to a Skyrim baseline (find a reference before iterating, not blind tweaks), string should run below the left arm, spear: left hand holds it, right hand comes up behind in attacks.
- 2026-12-06: user: the first arms looked "completely out of place" (realistic texture next to low-poly characters) and some hand placements did not fit. Rebuilt low-poly with painted light ("match the style, but a bit better": 1.9k tris, 1024 atlas, laced bracers). Fixed: the rifle support hand gripped the fore-end in a fist from the side (now palm up, `cradle`); gauntlet fingers poked through the gauntlet (hand hidden). No user verdict on the rebuild yet.
- 2026-12-06: first IK arms replace the box hands and cylinder arms (user asked for hand and arm models for the viewport). Self-review: grips, pistol, greatsword two-hand and tome read well; fixed a forearm twist fold and the cut sleeve end showing on long reaches. No user verdict yet. Open: gauntlet models were made for the old box hand; the sleeve does not yet follow the player's equipped armour.
