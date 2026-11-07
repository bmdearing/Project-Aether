# MDX -> glTF pipeline

Converts Warcraft III Reforged `.mdx` models (like `assets/models/Arator the
Redeemer/Arator_Midnights.mdx`) into `.glb` files Godot can import natively.
Godot has zero built-in support for `.mdx`; this bridges that gap using
[`war3-model`](https://github.com/4eb0da/war3-model), an npm library that
parses both classic and Reforged MDX (confirmed against this project's real
Reforged file, not assumed).

This directory sits outside Godot's asset scan (`.gdignore`) - `node_modules`
and generated `.glb` files here are gitignored (see the project root
`.gitignore`), not part of the game itself.

## Setup

Node.js is required (installed via `winget install OpenJS.NodeJS` on this
machine, 2026-08-30 - if `node`/`npm` aren't on PATH in a given shell, use
the full path: `C:\Program Files\nodejs\node.exe`).

```
npm install
```

## Usage

```
node mdx_to_gltf.js <input.mdx> <output.glb> [scale] [--no-anim]
```

`--no-anim` skips animation baking (Stage 2, below) if you only need
geometry/skeleton/skin - mainly useful for faster iteration while debugging
the base rig, since animation baking is the slower step.

`scale` is optional (default 1.0) - Reforged assets are commonly authored at
a much larger internal unit scale than classic WC3. There's no universal
"correct" factor, it needs visual tuning per model against something of
known scale (this project's Player capsule is 1.8 units tall) - **and
verified visually**, not just trusted as a number. Two real bugs already
came from getting this wrong:

- **Calibrate against the actual mesh bounding box, not the MDX's own
  declared `Info.MinimumExtent`/`MaximumExtent`.** That metadata can be
  loose/padded - Arator's declared extents span ~220x142x288 units, but
  the real mesh bounds (measured via a structural test after export) are
  ~98x114x87. The first scale choice (`0.0066`) was picked against the
  wrong number and rendered far too small in actual gameplay before this
  was caught. `0.02` (against the real ~114-unit height) reads as an
  appropriately larger-than-the-player boss.
- **The scale is applied to a plain wrapper node ("ModelRoot"), not to
  a skeleton joint node.** A joint node's `scale` gets absorbed into
  Godot's internal `Skeleton3D` bone data on import rather than staying a
  literal scene-tree transform - setting it there silently does nothing
  to the actual skinned render, regardless of the value. If you're
  touching this code, don't scale anything inside `skeleton.roots`
  directly.

Example:
```
node mdx_to_gltf.js "../../assets/models/Arator the Redeemer/Arator_Midnights.mdx" out.glb 0.02
```

Then copy/move the `.glb` into `assets/` somewhere under Godot's scan and it
imports like any other 3D scene (`--headless --import` forces a full import
pass without opening the editor UI, if verifying from a script/CI-like
context rather than the editor itself).

## What's implemented (Stage 1, 2026-08-30)

Geometry, skeleton, and skinning - verified both structurally (a scratch
test confirmed exact vertex/joint/mesh counts against the source file) and
**visually** (a real windowed screenshot of the imported model in Godot: a
correctly-proportioned, upright, untextured character holding a sword, no
mesh tearing or twisted limbs). See `mdx_to_gltf.js`'s own header comment for
the two load-bearing facts this was built against (skin weight byte layout,
bind-pose math) - both confirmed by reading `war3-model`'s actual rendering
source, not assumed from general MDX documentation, since this is a Reforged
(v1200) file with a different convention than classic WC3 write-ups describe.

`inspect_bones.js`/`inspect_extents.js` are the diagnostic scripts used to
confirm the skin-weight/bind-pose math and the scale issue respectively -
kept as reusable inspection utilities for the next model dropped into this
pipeline, not one-off throwaways. `spike.js` is the original parse-and-dump
sanity check (geosets/bones/sequences/textures/materials) - run it first on
any new `.mdx` to see its structure before converting.

## What's implemented (Stage 2, 2026-08-30)

Animation baking. Each MDX Sequence becomes one glTF animation - every
animated node's per-frame LOCAL matrix (`Translate(pivot)*Translate(T)*
Rotate(R)*Scale(S)*Translate(-pivot)`, confirmed against `war3-model`'s
`updateNode()`) is sampled at a fixed 30Hz rate across the Sequence's frame
interval, decomposed into T/R/S via `gl-matrix` (a `war3-model` transitive
dependency - it exposes the exact same `fromRotationTranslationScaleOrigin`
function `war3-model`'s own renderer uses, plus `getTranslation`/
`getRotation`/`getScaling` for the decomposition side, so this isn't
hand-rolled math), and axis/scale-converted per component
(`convertVec3`/`convertQuat`/`convertScale` - note scale uses a different
conversion than position/rotation: axes still swap, but magnitudes never
get sign-flipped). `GlobalSeqId`-scoped channels (independent looping
tracks - idle blinking, cloth sway - layered on top of whichever Sequence
is active) are scoped out - their default/rest value is used throughout
instead. WC3's Hermite/Bezier interpolation (`LineType`) is approximated as
linear - most of this model's own channels are already `LineType` Linear in
practice, checked directly against the file.

Verified both structurally (an `AnimationPlayer`/`Animation` resource
count/name/track check) and **visually** - two real windowed screenshots,
one mid-`Walk 1` (clear stride, correct cloth/robe flow) and one mid-
`Attack 1` (full weapon follow-through, torso twist into the swing) - no
mesh tearing or exploded geometry in either. `loop_mode` isn't set by the
importer (Godot's own default is `LOOP_NONE` for every imported
`Animation`) - that's a gameplay decision, so it's left to be set at
runtime by whatever wires these up (see `FigmentBoss.gd`'s own
`_setup_animation_player()` for the convention: loop the idle/walk clips,
leave attack/death one-shot).

## Batch conversion and materials (Stage 3, 2026-10-05)

`models.json` lists every converted model with its scale (MDX units ->
metres, tuned by eye against the 1.8 m player). Convert all of them, or
only the named units:

```
node convert_all.js [unit_id ...]
node fix_dds_headers.js <dir> [--dry-run]
Godot --headless --path . res://tools/build_mdx_wrappers.tscn --quit-after 400
```

- Each `.glb` is written next to its `.mdx`, with a sidecar
  `<name>.mdxmeta.json`: per geoset, the resolved diffuse/normal/ORM/
  emissive `.dds` files (by basename, from the model's own folder), blend
  mode (`FilterMode`), two-sided/unshaded flags, missing base-game
  textures, and visibility per sequence (from geoset alpha, which glTF
  can't carry). It also records idle-pose bounds and duplicate sequences.
- Mesh nodes are named `Geoset_<index>` so Godot can match them to the
  sidecar. Empty geosets are skipped.
- Both material layouts are read: v1000 (one texture per layer in slot
  order diffuse/normal/ORM/emissive) and v1200 (explicit IDs on one layer).
- `Decay*` (60 s corpse rot) and `Cinematic*` sequences aren't baked.
- Rotation and scale keys are taken from the evaluated channels instead of
  decomposing the baked matrix: decomposing a zero-scale key (WC3's way of
  hiding a bone) gave NaN rotations.
- `mdx_load.js` strips 4 extra bytes from Reforged light records that
  `war3-model` 4.0.1 rejects (`heropaladin.mdx`). Lights aren't exported.
- Base-game textures (`Units/...`, `Textures/...` paths a model references
  but doesn't ship) are pulled from a local Warcraft III Reforged install by
  `wc3_textures.js`, which `convert_all.js` runs first when `models.json`
  names a `wc3_install`. Only referenced files are extracted, as `.dds` next
  to the `.mdx`; already-present files are skipped. `casc_reader.js` is a
  minimal read-only CASC/TVFS reader (local storage only, no encryption)
  written for this, since CascLib's Node bindings need a C++ toolchain.
  Lookup tries the exact path in the `_hd`/`_de` mods first, then the same
  file name elsewhere (e.g. `Textures/Bandit_ride_Corpse_*` lives under
  `units/creeps/brigand/`).
- Zero-weight skin influences are written as joint 0: the Brigand pads them
  with index 255, past its 144 bones, which Godot rejects.
- `fix_dds_headers.js` rewrites a wrong linear-size header field in
  block-compressed `.dds` files, which Godot 4.7 refuses to load (the
  Omniknight pack's files). Pixel data is untouched.
- `tools/build_mdx_wrappers.gd` builds `entities/enemies/models/<Unit>Model.tscn`
  per model: the `.glb` + a `HumanoidAnimTree`, rooted on `MdxModel.gd`,
  with an `ORMMaterial3D` (or `StandardMaterial3D` without an ORM map) per
  geoset. Geosets without a shipped diffuse get flat gray; untextured
  blend/additive effect geosets are hidden. Emission uses a black color,
  because Godot's default emission operator adds the color to the texture.
  It prints every untextured geoset.

## Tileset doodads (Stage 4, 2026-10-06)

`doodads.json` lists each tileset family's doodads by placement role plus
its ground textures; `node extract_doodads.js [family ...]` extracts them
into `assets/models/doodads/<family>/` (models converted at 0.018, ground
sheets under `ground/`). Then rerun the wrapper build. Doodads are a newer
MDX revision (v1800): see `mdx_load.js` for the light/camera fix-ups and
`mdx_to_gltf.js` for the zero-weight fallback to classic matrix groups.

## Texture budget (2026-10-09)

Godot ships `.dds` files as-is (no import step), so their size on disk is
their size in the build. `convert_all.js` and `extract_doodads.js` finish
with two passes over `assets/models/`; run them by hand after dropping in a
model pack by any other route:

```
node texture_budget.js [--dry-run]
node dedupe_textures.js [--dry-run]
```

- `texture_budget.js` caps the longest side by dropping top mip levels.
  The remaining mips are the original filtered, block-compressed levels, so
  nothing is re-encoded. Caps: model diffuse/normal 1024, ORM/emissive 512.
  Ground sheets (`*/ground/`) keep full diffuse/normal, since they're atlases
  of 256 px cells seen at the player's feet; their ORM is capped at 1024.
  The role comes from the file name (`normal`, `orm`, `emissive`/`emmissive`/
  `glow`, otherwise diffuse). A close-up at 1440p of the Threshold Knight
  showed no visible difference after cutting 2048 maps to 1024.
- `dedupe_textures.js` keeps one copy of each byte-identical `.dds` and
  points every `res://` reference (scenes, resources, scripts) and sidecar
  entry at it. Sidecar entries for shared copies hold a `res://` path instead
  of a basename. `texture_links.json` records removed -> kept, and
  `mdx_sidecar.js` uses it, so reconverting a model resolves to the shared
  copy. If a removed copy is re-extracted, the next pass removes it again.

## Spell effects (2026-10-09)

`node mdx_fx.js <effect.mdx> [scale]` converts a WC3 spell effect: the .glb
for its geosets (via `convert()`) plus `<effect>.fx.json` with what glTF can't
carry - ParticleEmitter2 emitters, layer blend modes, layer/geoset alpha and
color, texture (UV) translation - sampled at 30 Hz per sequence with
war3-model's own Hermite/Bezier/windowing rules (`mdx_interp.js`).
`entities/effects/mdx_effect/MdxEffect.gd` plays it in Godot.

- Use the classic SD models (`war3.w3mod:abilities/spells/...`). The HD copies
  are PopcornFX references (`.pkfx`) with no geometry or emitters.
- Fetch their textures with `node wc3_textures.js <wc3_dir> <model.mdx> --sd`.
  The HD textures were redrawn for PopcornFX and look wrong (green fire) on
  the classic models.
- Not converted yet: ribbon emitters, event objects (spawned models, ground
  splats, sounds), texture rotation/scaling, layer shading other than
  unshaded.
- Look check: `tests/ui_capture/capture_effect.tscn -- <out_prefix> <fx.json>
  <times,csv> [scale] [start] [speed] [geo|fx]` (windowed).

## Classic models with BLP textures (2026-10-24)

Classic (v800) models ship `.blp` textures, which Godot can't load. Convert
them to `.png` first, then convert the model as usual:

```
node blp_to_png.js <model dir> [--flatten]
```

`--flatten` writes PNGs from subfolders (`war3mapImported/`) into the model's
own folder, where the sidecar looks for textures by basename. The sidecar
resolves a texture to `.png` when there's no `.dds` of that name. On classic
models only the first material layer is the diffuse; layers above it become
`overlays` in the sidecar (texture, blend, alpha, `uv_scroll` from a looping
texture animation), which the wrapper builder draws as next passes with
`entities/enemies/models/mdx_overlay_layer.gdshader`. The PNGs are imported
by Godot (VRAM-compressed), so the texture budget pass doesn't touch them.
First used for the Almighty test boss (`almighty_yhwach`/`almighty_awakened`).

## Retargeting another model's clips (2026-11-07)

A models.json entry can carry `"retarget"` (mdx_retarget.js) to bake
another model's sequences onto its own skeleton, for rigs that share no
bones (the Frost Adept's classic Winter Mage rig runs Aurelia's Reforged
clips). `map` names target bone -> source bone for the body. Rotations
are world-space changes from each model's reference pose (`target_ref` /
`source_ref`, the first frame of each idle), so the source idle plays as
the target's own idle. Bones with `"position": "source"` follow the
source pivot's movement, scaled by the `hip` height ratio. Other mapped
bones stay attached to their parent, and unmapped bones (hair, capes,
effects) loop the target's own idle. Retargeted clips take the geoset
visibility of `target_ref` (or a clip's `"visibility"`). Props held in a
hand keep the target's grip, so a staff can point differently from the
source's.

## Not yet implemented

- WC3 Hermite/Bezier interpolation is approximated as linear;
  `GlobalSeqId` tracks are still scoped out.
- Normal maps are used as-is (no green-channel flip). They look right in
  screenshots, but the convention wasn't checked against a reference.
