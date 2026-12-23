---
name: aether-models
description: Build, check and wire 3D models for Project Aether (weapons, armour, enemies, props) with the Blender MCP and the aether_kit pipeline. Use for any request to make, remake or improve a model, a new weapon base type's model, an enemy model, or a ground-drop item model.
---

# Project Aether model pipeline

Models are built procedurally in Blender (through the Blender MCP) from Python scripts in the repo, so every model is reproducible, reviewable and re-tunable. Never hand-edit a .glb.

## Files
- `tools/blender/aether_kit.py`: shared kit. It contains worn materials, `finish()` (bevel, weighted normals, wear bake), `Body` (UAL mannequin measurements by ray cast), `Character` (UAL-skinned characters), `open_loft`, `solid`, `review()` and the exporters. Geometry primitives (`lathe`, `loft`, `tube`, `box`, `prism`, `at`, `sphere`, `cyl`, `blade`, `rect_sweep`, `ellipse`) come from `build_melee_weapons.py`.
- `tools/blender/build_aether_models.py`: one `target_*` function per model, plus `BUILD` / `EXPORT` switches. New models go here.
- `tools/blender/build_melee_weapons.py`: the older flat-colour weapon and item builders (still the source for most weapons and accessories).
- `tools/models/validate_glb.py` + `budgets.json`: hard checks on exported .glb files (stdlib Python).
- `tools/model_post_import.gd`: Godot post-import script. It sets "vertex colour as albedo" on `_w` materials.
- `tests/models/check_models.tscn`: Godot-side import check.
- `tools/blender/build_trees.py`: grove tree doodads (ashen canopy, palms). In game `TreeTint.apply(node, palette)` recolours them from a `TreePalette` (`data/tilesets/tree_palettes/*.tres`, seasons) via `shaders/tree_recolor*.gdshader`; materials are matched by name (leaf/frond/bark/moss). Lineups: `tests/ui_capture/capture_grove.tscn -- <out> <a.glb@palette.tres> ...`.

- `tools/blender/build_trees.py` also builds the greatwoods (40 m giant canopy, category `doodad_giant_tree`) and the `*_far` stand-ins the open world draws past 250 m. A new tree for the world needs both, plus a row in `WorldFlora.MODELS`.
- `tools/blender/build_bridges.py`: road bridge modules (`assets/models/doodads/bridges/`) that `WorldBridges` chains end to end. Runs headless: `blender -b --factory-startup --python tools/blender/build_bridges.py`.
- `tools/blender/build_buildings.py` (house, Mine) and `build_holdings.py` (Quarry, Lumber Camp): houses and Holding structures from `building_kit.py` parts (`Build`: `wall` with openings, `window`, `door`, `roof`, `girder`, `tube`, `lamp`, `at()` frames). Headless, one process per name, so run names in parallel. Textures come from `building_textures.py`. On first export set `import_script/path="res://tools/building_post_import.gd"`. Holding grades are layers on one origin. Look check: `tests/world/capture_buildings.tscn -- <folder> [shot prefix]`. The exporter only writes vertex colours that the material reads (hence the Color Attribute node); editing the post-import script needs the .glb reimported.
- `tools/blender/build_trevinstir.py` (parts in `town_kit.py`): the city set, `tv_*` houses, workshops, dock pieces and ships. Same export and post-import script as the buildings; street pieces and boats go to `assets/models/doodads/town/`. `tools/build_town.gd` places them. Tints multiply the texture, so on `plate`, `plank` and `timber` go bright or it reads black.
- `tools/blender/build_props.py`: loose props (scrap, ore, logs, farm and yard pieces) and the foundry, from `prop_kit.py` (`Mound` + `lie` for heaps, `chunk`, open `pipe`, `gear`, `sheet`, `bag`, `tuft`). Same materials, export and post-import script as the buildings; new tileable materials go in `prop_textures.py`, which also writes the `.tres`. Budget `doodad_prop`. Look check: `tests/world/capture_props.tscn -- <folder> [name prefix ...]`. Faces are single-sided: a prop that looks hollow has its winding reversed.

## Workflow (every model)
1. **Brief**: confirm what it is, where it shows (first person, ground drop, enemy at 5-20 m), and the art direction (see Spec).
2. **Build** in `build_aether_models.py`. Run it in Blender with `EXPORT = False` and `BUILD = ['key']` (replace those lines in the source before `exec`).
3. **Review in Blender**: `kit["review"]([root_or_rig], path, views=..., focus=(centre, radius))` renders an EEVEE contact sheet. Read the PNG. Use a fresh file name each time, because the Read tool can show a cached image. Check silhouette at a distance, a close-up of details, and for characters 2-3 poses (`rig.animation_data.action = bpy.data.actions["Sword_Attack_Armature"]`, `scene.frame_set(n)`). Critique honestly and iterate before exporting.
4. **Export**: `EXPORT = True`.
5. **Validate**: `py -I tools/models/validate_glb.py <files>`. It must say 0 failed.
6. **Godot import**: on the first export of a new .glb, run `--import`, then set `import_script/path="res://tools/model_post_import.gd"` in its `.import` file and run `--import` again. Then run `Godot --headless --path . res://tests/models/check_models.tscn --quit-after 300 -- res://path.glb`. It must say 0 failed.
7. **In-engine look**: enemies via `tests/ui_capture/capture_model.tscn -- <out.png> <Model.tscn> <clip> <sec>` (windowed); weapons via `sh tests/viewmodel/grid.sh out.png "Type,Compare" idle|charged`.
8. **Wire it in** (checklists below), then run only the tests that touch it.
9. **Log feedback**: add the user's verdict to the Feedback log below.

## Spec
- **Tone**: high fantasy on the cusp of industry. Steel, brass, leather, wool and Aether crystal. Early firearms only (wheel-lock or flintlock), no steampunk gauges.
- **Axes** (Blender, metres): Z up, the front of a character or armour faces -Y, left side +X. These export to Godot as +Y up with the front at +Z (enemy `model_yaw_offset = 0`).
- **Weapons** use grip space: +Z is the tip, the origin is the centre of the main fist, -Y is the face. Two-handers need an empty named `offhand_grip`, and heavies put it below the origin (-0.22 to -0.25). A material named `accent*` becomes the damage-type glow in game.
- **Body armour** is authored on the UAL body, then shifted so the waist (z 0.98) sits at the origin. LootPickup lays it on its back.
- **Characters** use the UAL skeleton (65 bones, T-pose rest), feet on z=0, about 1.83 m tall.
- **Budgets** (`budgets.json`): weapon 4k tris, two-handed 5k, body armour 12k, accessory 2.5k, UAL enemy 45k with at most 14 materials. Textures: none so far; keep them at or under 1024 px if added.
- **Materials**: palette names only (`MATERIALS` in `aether_kit.py`, plus the older ones). Add new colours to the palette, never ad hoc. Use `worn(name)` materials (`<name>_w`), which multiply the colour by the baked wear layer. Glowing materials are `aether_crystal`, `eye_glow`, `accent` and `gem_*`.
- **Finish**: hard-surface parts get `finish(bevel=0.0015-0.003)`. Open shells go through `piece(..., solidify=t, smooth_open=True)`. Every mesh gets wear, which `piece`, `finish` and `Character.finish_all()` all bake.

## Recipes
- **Torso shells** (armour, coats, robes): `torso_shell(body, zs, grow)` or `body.ring(z, n, grow, xlim=shoulder_xlim(z), hull=...)` per height, then `open_loft(rings)`. `hull=True` wraps both legs, for skirts. Above z 1.36, `shoulder_xlim` narrows the shell so it slopes over the shoulders. More `smooth` gives cleaner silhouettes.
- **Garments that must deform** (hose, sleeves, gloves, boots): `ch.garment(name, bones, mat, offset, thickness, thresh, keep, decimate=)`. Hands and fingers are dense, so use `decimate=0.25`.
- **Rigid parts** (helmets, weapons, crystals): build them under `temp_root()`, then `adopt_root(ch, root, "Head")`. Free-form fitted parts (cuirass, tabard) use `adopt_root(ch, root)`, which copies the nearest mannequin weights.
- **Layering**: an outer rigid layer clips an inner soft layer when the body deforms. Keep only the inner layer's visible part (for example `build_gambeson(top=1.06)` under a cuirass).
- **Body variants**: `ch.body(mat, keep=...)` copies the mannequin skin; drop hidden faces with `keep`. `emaciate()` is an example of a per-bone reshape.
- **Clips**: `ch.export(path, clips)` with UAL names. In Godot, a `_Loop` suffix is dropped (Idle_Loop becomes `Idle`). Available: Idle_Loop, Walk_Loop, Walk_Formal_Loop, Jog_Fwd_Loop, Sprint_Loop, Sword_Idle, Sword_Attack, Punch_Jab, Punch_Cross, Hit_Chest, Hit_Head, Death01, Spell_Simple_*, Pistol_*, Roll and more (`bpy.data.actions`).

## Hero characters (the standard for humanoids, 2026-12-06)
Named humanoids are built on an artist body, not generated geometry. `tools/blender/hero_characters.py` uses the Quaternius Universal Base Characters (CC0, `tools/blender/data/ubc/`): Superhero_Female and Superhero_Male, about 14k tris, on the same 65-bone skeleton as UAL, plus rigged hair, beard and brows in `hair/`. Run it in Blender with `BUILD = ['key']`, `EXPORT`, `REVIEW_DIR`, `REVIEW_TAG` and `BAKE` globals. Output is `assets/models/characters/hero_<key>.glb` (budget category `hero_character`: 45k tris, 14 materials, 1024 px; materials prefixed `hero_`). `aurelia()` is the template.
- **Body**: `Hero(name, "Superhero_Female")`. Call `h.bvh()` first, because surface queries break after body faces are dropped. `recolour_skin(h, tint)` recolours the skin by luminance × tint.
- **Hair and headwear**: `h.attach(DATA/hair/<style>.gltf, "Hair")` + `tinted_hair(ob, colour, name)`. Don't model hoods or cowls from the body: every attempt was rejected.
- **Fitted gear** (cuirass, belt, leggings, greaves, vambraces, gloves): `shell(h, name, pick, offset, mat, trim=, cuts=, simplify=)` copies body faces by a bone-weight predicate and offsets them along their normals, so weights carry over.
  - `cuts` are bisect planes (neckline, armholes, hem); `trim` adds a raised gilt band on open edges.
  - `simplify` smooths the shell away from the body (BVH hold-off), so plate doesn't follow every muscle and toe.
  - Then call `drop_body_faces` for skin hidden under the gear.
  - Don't solidify: it spikes. Surfaces are single-sided.
- **Free parts** (pauldron and knee caps, tabard and flap panels, blades, the staff, wing ribbons): `Builder` with explicit weights. Panels hang at a small offset from the legs, with a fallback for rays that pass between the legs.
- **Textures**: `bake_gear(h, parts, name)` gives every gear part a `SURFACES` procedural material, Smart-UV-projects them together and bakes one 1024 atlas (colour and metal through an emission bake, then roughness and normal). Flat palette colours were rejected as "too shiny, no textures".
- **Held weapons**: `grip_rest_matrix` places the weapon in the posed Idle_Loop hand and carries it back to rest.
- **Glow ribbons** (Aurelia's wings): `strands()` + `ripple_uv()`, played in game by `StrandRipple.gd` and the additive `elemental_strands.gdshader`.
- **Wiring**: `<Name>Model.tscn` with the glb + HumanoidAnimTree. No post-import script is needed, because there are no vertex-colour materials.

## Low-poly bake (the shipping budget for characters, 2026-12-06)
The user wants characters at the stylized WC3 budget (`facet_character` / `facet_boss`: 3k tris, 2 materials, 512 px). A hero build is the **bake source**, not the shipping asset. `tools/blender/lowpoly_bake.py` turns one into `assets/models/characters/low_<key>.glb`:
- **Geometry**: the base body is re-imported and decimated (symmetric collapse; a vertex group with weight `face_keep` on the front of the head keeps the face denser: 0.92 gave ~420 face tris of ~1470). Silhouette parts (hair, plates, panels, staff, blades, ears) are decimated copies of the hero parts. Fitted gear (cuirass, greaves, gloves, belt, leggings, vambraces) is not geometry at all: it is baked onto the body.
- **UVs**: one atlas. Smart-project everything, then the head is re-projected WC3-style as one front-planar face island (enlarged `face_scale`, 2.6) plus a back island. Pack with UV sync on, or the re-projected islands are skipped.
- **Bake**: every channel goes through an emission swap of the source materials (colour incl. metal, AO node, world normal, world position, glow), Cycles selected-to-active. Each group of low parts bakes **only from its own hero parts** (a `lo_part` face attribute), so panels don't pick up the body behind them. A white mask bake per group marks coverage. Then numpy dilation, painted light (`compose`), halved to 512, and a separate glow PNG on the same material's emission.
- **Painted gear**: `paint_tabard` paints a WoW-style tabard (band, gilt border, emblem) onto the body in 3D space from the position/normal maps. Copy it for other painted-on gear.
- Run `SPECS[key]` after the hero is built in HERO_Build (hero module namespace in `bpy.app.driver_namespace["HK"]`). Budget entry per file in `budgets.json`. In Godot: `LowAureliaModel.tscn` (same StrandRipple + HumanoidAnimTree as the hero scene).
- Gotchas: hidden source objects (`hide_render`) bake as nothing; low meshes must not be ray-visible or they shadow the AO; set the rig to REST while baking or the posed sources won't line up; Blender rewrites the whole bake image (no sentinel trick); packing a GENERATED image wipes it (write a PNG first); `fresh_scene()` deletes the shared HERO_ camera/lights from any other scene that links them.
- **Hair**: never decimate card hair (it shreds). `hair_shell` casts rays inward from a sphere round the head, keeps hits that reach hair before skin, smooths the radius and builds one shell (Aurelia: 101 tris), and the strands come back in the bake.
- Weak so far: the face lost the hero's fine shading at 512 px.

## Retargeting clips onto UAL characters (2026-12-06)
`tools/blender/retarget_clips.py` bakes another rig's clips onto a UAL rig in Blender (same method as `mdx_retarget.js`: world-space rotation change from each idle's first frame). `JAINA_MAP` maps the Reforged human rig (body, legs, fingers). For MDX-pipeline glbs pass `HIP` (height ratio) and `YAW` (WC3 models face +X: -pi/2), because their pose positions carry no pivots. Tested with DreadLordJaina's 8 clips on low Aurelia: poses carry over; the ready stance over-turns (~90 deg vs ~50), the staff follows the source grip, and Death drifts out of frame. Blizzard clips are IP: test or reference only, never exported into game assets.

## Authoring combat clips (pose-to-pose, 2026-12-06)
The user wants WC3 Reforged-style readability: turned ready stance, anticipation, a snap into a strong key pose, overshoot, hold, eased recovery. Author original clips; never copy Blizzard data.
- `tools/blender/keyframe_clips.py`: `Keyframer(rig, base_action, frame)`; poses are world-axis Euler deltas in degrees (character faces -Y: x+ pitches a bone's tip forward/down, y+ rolls to her left, z+ turns left; on a hanging arm y+ swings the tip to -X). `merge`/`mix`/`scale`/`sym`/`mirror` build poses; `clip(name, [(frame, pose, interp, ease), ...])` keys only the key frames with Blender easing (EXPO snap, BACK overshoot, SINE holds). `kf.plant(chains, ref_pose)` pins feet with two-bone IK; poses add `"_free"` (True or end bones) for hops/rears/deaths and `"_plant"` offsets for steps.
- `clips_humanoid.py` (UAL, staff in hand_r, base Idle_Loop frame 1): Ready_Idle_Loop, Cast_Staff, Attack_Staff, Hit_Snap, Stagger_Buckle, Evade_Duck, Parried. Actions get `_Armature` so `hero_characters.export` takes them like UAL clips: `HK["export"](low, path, HK["CLIPS"] + list(acts))`. A staff hand needs `hand_r` x+ about 45-90 whenever the forearm comes forward, or the staff tips upside down.
- `clips_quadruped.py` (quad rig, rest base, SIZE scales metres): Idle_Loop, Bite, Hit, Stagger, Evade, Parried, Death01; `Quad.clips()` loads it, the gaits stay procedural.
- Key frames are counted at 30 fps (`FPS`) and rescaled to the scene's rate; the Blender scenes run at 24 fps, so never key raw frame numbers outside `clip()`. A pose entry can carry `"aim": (x, y, z)` (world direction for the bone, blended by weight; it replaces earlier rotation for that bone): use it for strikes where an Euler delta leaves the weapon pointing the wrong way.
- Humanoid enemies use families (`KC.humanoid_clips(rig, family)`): staff, armed (Slash_1H), brawler (Claw_Swipe), caster (Cast_Palm), twohand/dual/bow (reactions only, their baked attacks stay). Every family gets Hit_Snap, Stagger_Buckle, Evade_Duck, Parried; the one-arm families also Ready_Idle_Loop. Family per character: `COMBAT_FAMILY` in facet_roster / facet_orcs / facet_creatures.
- `augment_glb.py` adds clips to a shipped glb without rebuilding it (import into scene AUG, NLA track per clip, re-export over the file). Use it when the builder can't be rerun from HEAD (e.g. it needs another session's uncommitted code); the round trip is pixel-identical in Godot. Restore the glb from git before re-augmenting.
- Every glTF export needs `use_active_scene=True` alongside `use_selection=True`, or objects selected in other open scenes leak into the file.
- Review: static poses side by side first (scratch `poses.py` renders `kf.solve(pose)`), then clip strips at the key frames, then in-engine `capture_model`.
- Wiring: AnimationSet `evade`/`parried` (+ `attack_heavy` via `begin_attack_telegraph(t, true)`), `attack_hit_fraction` = contact frame / length.
- Export gotcha: `export_scene.gltf(use_selection=True)` without `use_active_scene=True` also exports selected objects of *other* scenes (a 9 MB wolf with someone else's scene in it).

## Facet humanoids (WC3-style characters, 2026-12-04; superseded for named characters by Hero characters)
`tools/blender/facet_kit.py` builds slider-driven humanoids on the UAL rig (`Figure(name, sliders).build().dress(rules).realise()`, `report()` for topology/weights/joint area). `facet_gear.py` (auto-loaded) adds `armour()` pieces from `body_patch`, `dome`, `cuff`, `panel`. This reverses the 2026-11-07 "no code-built characters" ruling for this engine only: the user asked for it, for player character creation and NPCs.

What classic WC3 actually does (measured from footman, paladin, Jaina and their portraits, pulled from the local install):
- Budgets: footman 372 tris including sword and shield, paladin hero 454, Jaina 564. One 256x256 texture per unit, heroes included. Portrait heads (UI only) are 157-316 tris.
- The texture does the work. The face gets 15-20% of the atlas and is UV-mirrored (half face, doubled resolution). Armour plates, lames, rivets, gold trim and highlights are painted with baked top-down light and dark outlines at plate edges. Geometry only carries the silhouette.
- Geometry is boxy: 5-6 sided limbs, one loop per joint, prism legs and boots, pauldrons as a few big wedges, capes as 2-3 rows of quads. Unit faces are a mask: a brow row, a nose wedge, eyes painted. Hair, hoods and beards are separate shells and blobs.
- Team colour is a second layer that shows through the texture's alpha.
How the engine follows that (built 2026-12-04):
- `Figure(..., detail=0)` is the WC3-budget LOD: about 790 body tris, one loop per joint, a coarser head grid. Characters land around 1.7-1.8k tris with gear (budgets.json category `facet_character`, any file under `assets/models/characters/`).
- `facet_paint.py` (auto-loaded) is the texture stage. `atlas = Atlas(fig, 512, look=dict(hair=, hair_style=short|long|bald, beard=, eyes=(r,g,b), brow_weight=))`, then `ch = fig.realise()`, `atlas.body(ch)`, build gear with `armour(..., atlas=atlas)`, and finally `atlas.paint(ch)`. Mirrored region charts (head, torso, arm, leg), 16 gear cells, a dark swatch for plate insides. Painted light, material detail, outlines, a painted face, trim with rivets along gear boundary edges. One material `<Name>_atlas_w` = texture x vertex colour. The image is packed so glTF embeds it as `<Name>_atlas`.
- Gear: `panel(..., folds=, wrap=, hem=)` for faceted cloth (pleats, wrap round the body, ragged hem); `armour(..., back="same")` for cloth whose inside shows (capes, hoods); plate keeps the dark inside. `hood(fig)` is an open-faced hood, `helmet(fig)` a bucket helm, `pauldron(fig, side)` lames.
- Archetypes live in `tools/blender/facet_characters.py` (`knight`, `ranger`): set `BUILD`, `EXPORT`, `REVIEW_DIR` globals and exec it. Copy a builder for a new archetype or NPC. Outputs `assets/models/characters/facet_<key>.glb`; on first export set the post-import script in its `.import` as usual.
- **Baked base heads** (`Figure(..., head="male_heroic", head_look=dict(beard=True))`). `tools/blender/facet_head.py`: a CC0 artist head (Blender Studio "Human Base Meshes", extracted by `extract_base_heads.py` to `tools/blender/data/heads/{neutral,male,female}.npz` with measured landmarks) is fitted to the rig, shaped by the face sliders (nose, brow, cheekbones, lips, chin, jaw, ears, neck), given hair and beard thickness and painted (skin, lips, brows, scalp hair, beard, irises). The hand-placed `LOW_POINTS` layout (~350 tris, dense at eyes, nose, mouth and jaw, like WoW heads) is ray-cast onto it and stitched to the collar. `Atlas.paint` bakes colour, normals and AO from the source head into the head chart (painted light, mirrored half face). Presets in `HEAD_PRESETS`: neutral, male, female, male_heroic, female_heroic. Without `head=` the old procedural grid head is used. Long hair: `armour(ch, fig, "Hair", hair_long(fig), "hair_brown", None, atlas=atlas, thick=0.004, back="same")`. Archetypes: knight (male_heroic + beard), ranger (male), sorceress (female_heroic + long hair).
- Still weak: the face (user, 2026-12-04: "more texture work and shaping"), ears, elbow volume in deep bends (linear skinning), cuirass gaps at the armpits.

## Held items and spell effects
Anything the player holds in first person (weapons, guns, shields, foci) and the first-person arms: the **aether-held-items** skill (grip space, holds, finger poses, `viewmodel_arms.py`). Spell and casting effects and their shaders: the **aether-spell-fx** skill.

## Textures
For painting materials (plate, mail, leather, cloth, fur, wood, bone, skin) use the **aether-textures** skill: `facet_texture.py` painters, turned on with `look=dict(painter="wc3")`. The WC3 study behind it is `documents/WC3_Humanoid_Breakdown.md`.

## Wiring checklists
**New weapon type** (Maul is the template; grep `"Maul"`):
- `PlayerMeleeAttack` motion value, swing duration, swing family and blunt/blade list.
- `WeaponModelLibrary.FAMILY`, `Constants` base crit, `footprints.tres`, `item_requirements.gd`, `IconArt` and `StanceInfo.MELEE`.
- `data/stance/instances/<type>_stance_a/_b.tres`.
- A base-line generator `tools/generate_<type>_line.gd`. Check which implicit the bases inherit.
- The weapons manifest entry is written by the build target.

**Enemy model**:
- `entities/enemies/models/<Name>Model.tscn` (Model plus a HumanoidAnimTree instance with `anim_player = ../Model/AnimationPlayer`).
- `data/enemies/animation_sets/<name>.tres` with Godot clip names, plus `walk_clip_speed` and `run_clip_speed`.
- In the definition: `model_scene`, `animation_set`, `model_yaw_offset = 0`, `body_radius_override = 0.35`. The T-pose rest bounds are about 2 m wide and would make the collision capsule too fat, which broke test_pack_tactics.

**Ground-drop armour**: `drop(builder, key, base_line_id, body)` writes the .glb and the `equipment_manifest.json` entry.

## Gotchas
- `bpy.context.view_layer.update()` before reading `matrix_world` after moving roots. `review()` does this.
- The Blender glTF exporter only writes COLOR_0 with `export_vertex_color="ACTIVE"`. Godot keeps the colours but not the albedo flag, so the post-import script is required (check_models catches it).
- The mannequin has sparse vertex rows on the legs: measure with `Body.ring` (BVH ray cast), never by vertex bands.
- Scratch renders go in the session scratchpad. Never save .blend files into the repo.
- See also the project memories on Godot headless runs, `.import` refresh after adding assets, and staging only your own files.

## Feedback log
Newest first. Record the user's verdicts and the reasons: this is how the pipeline learns.
- 2026-12-23, Trevinstir: "Try not to just throw props and doodads to the sides". Place props where someone would have put them (stock against the trade's own wall, cargo by its crane), square to the wall, and leave the rest clear. The fountain was seen flowing up: check moving water in motion, since glTF flips V (to run down, subtract TIME). No verdict yet on the buildings themselves.
- 2026-12-23, buildings: the house and Mine look was approved for every building ("Yes, keep going"). Quarry and Lumber Camp built in the same look, no verdict yet. `finish()` merges doubles, so a face added in both windings survives as only one of them: give it the right winding.
- 2026-12-22, river bridge: the first, low version "doesn't quite look right", so the user asked for it to be higher. Arches went to 18 m wide and about twice as tall, with the deck 4-6.5 m over the water. No verdict yet on the raised one, the greatwoods or the timber bridges.
- 2026-12-06, low-poly budget: the user was disappointed we had dropped the stylized low-tri policy (hero_aurelia shipped at 30.7k tris) and asked to practise it. First result: `low_aurelia.glb` at 2,863 tris, 1.2 MB, baked from the hero (see "Low-poly bake"). Mid-way the user asked for a WoW-style tabard (reference: a long panel over the plate from collar to knee, border and chest emblem); built as a painted chest/back band plus matching front and back skirt panels. No verdict yet.
- 2026-12-06, Aurelia rebuilt on the Quaternius Superhero_Female base (`tools/blender/hero_characters.py`, data in `tools/blender/data/ubc/`, out `assets/models/characters/hero_*.glb`, budget category `hero_character`). User: "You have the humanoid model down". Gear is shells cut from the body by bone weight (plane cuts, normal offset, `simplify` to stop the plate following every muscle, a gilt `trim_band` on open edges) plus built panels and caps, all baked into one 1024 textured metal/rough atlas. Verdicts along the way: flat shiny colours rejected ("too shiny and clear, no textures"); every generated hood or cowl rejected (rough, didn't sit on the face, blocky edges, then it made the head "insanely big"), and the user asked for hair instead, so she now uses the pack's `Hair_Long`. The wings were wrong as a neon fan, as thin lines and as zigzags. The user's Tyrael references show about five broad, soft, wispy bands per side, fanning up and out and curling gently; built that way as additive ribbons. Lesson: for heads use the artist mesh plus the pack's rigged hair, and don't model headwear from the body.
- 2026-12-06, facet humanoids overall: asked to rebuild the IP bosses as Facet characters, the user stopped it: "the heads that you make for humanoids do not work, and their bodies are generally stick figures". Don't start new Facet characters until the body and head base is fixed. The candidate fix is an artist-made base (Quaternius Universal Base Characters, CC0, on the UAL rig) rather than more generated geometry.
- 2026-12-06, Aurelia (`facet_bosses.py`): my first pass (frost-crown queen in a floor-length gown with a fire mantle) was set aside when the user brought a reference, the Hive Workshop "Darkelven Sorceress" (blue skin, black hood, red collar blades, black plate with gilt, red tabard, a claw-headed staff), and asked for "strands of elemental power like Tyrael's Wings" in place of its spider legs, the elements mixed rather than banded. Tyrael's wings are many thin tapering light tendrils that ripple (root still, tips swinging, each strand out of phase) and never flap: built as forked-tip ribbons plus a UV2-driven vertex shader (`shaders/elemental_strands.gdshader`, applied by `StrandRipple.gd`). Lessons: a floor-length skirt can't follow the UAL Sword_Attack lunge (thigh weights tear it); ask for a look reference before building a named character. No verdict on the finished model yet.
- 2026-12-04, faces: the procedural face (painted strokes, then a code-written sculpt baked onto a hand-placed low head) was rejected: "the head is still insanely messed up". Study of WoW/Dota (documents/Character_Model_Study.md) showed faces are artist work, so the bake now starts from CC0 artist base heads; user then asked for several baselines (more masculine, more feminine) wired into the characters. Lesson: do not write anatomy as formulas; start from artist meshes and keep code for fitting, layout, baking and variation.
- 2026-12-04, facet humanoids: user asked for a rigorous Claude+Blender humanoid engine in the WC3 RoC/TFT style, for character creation and NPCs. User feedback during the build: hips too narrow (fixed: hull ray casts around the pelvis), face "terribly off", then "still needs a lot of work" after a 12-around head with vertex pushes. The 18x13 feature-field head plus the painted face is better; user: the face "definitely still needs work, but i think thats more texture work and shaping. You're doing really well though" (knight + hooded ranger stage). User supplied WC3/Reforged references and asked us to learn base humanoids plus gear; designs stay original (no recreating Blizzard characters).
- 2026-11-07, **user verdict on the code-built mobs (Trooper, Shambler): not up to par, "will need extensive work"; reverted.** The user picked the WC3 models because they like them a lot. Scope: **do not build creatures or characters in code.** Mobs stay WC3 (MDX pipeline) or come from a 3D generator (Tripo, Hunyuan3D or Hyper3D, which must be enabled in the Blender MCP with the user's key), with this kit only cleaning, rigging and wiring them. Use this pipeline for doodads, campaign props and set pieces, weapons and armour drops. The Hollowed tie into "the Pale", which the user says is unique in the story; ask for that lore before any Hollowed or Pale creature work.
- 2026-11-07, first batch (Maul, plate/brigandine/padded chestpieces, Directorate Trooper, Hollowed Shambler): built and self-reviewed, no user verdict yet. Self-critique fixed so far: 8 smooth flanges merged into an egg (now 6 notched gothic flanges); flat-topped shells (now the shoulder taper); pauldron domes pointed inward; gambeson poked through the cuirass; a too-clean Shambler face (now a brow, dark sockets, a face wrap and an overhanging hood).
