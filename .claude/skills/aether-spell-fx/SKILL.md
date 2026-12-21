---
name: aether-spell-fx
description: Make or polish spell and casting visual effects and their shaders for Project Aether - what the hands do while a spell charges, the release, projectiles, beams, novas, ground marks, impacts and lingering fields - in the game's own procedural style (Godot shaders, glow quads, CPU particles). Use for a new spell's look, a spell that looks flat, wrong, too big or covers the HUD, per-element styling, or any new .gdshader for magic.
---

# Spell and casting effects

Aether's spell effects are procedural: Godot spatial shaders, glow quads and CPU particles, built in code and checked from the player's own camera. No converted WC3 effects (the user rejected Flame Strike as off-style and far too big) and no baked flipbooks.

## Toolkit
- `shaders/spell_energy.gdshaderinc`: the shared look. `e_noise`/`e_fbm`/`e_churn` (churning filaments), `e_noise_wrap` (seamless round tubes), `e_fresnel`, `e_ramp(color, heat)` (coloured rim -> colour -> white-hot core, values above 1 so the glow blooms), `e_hud_clear(VERTEX, SCREEN_UV, near_start, near_end)`. Include it in every new spell shader.
- Shaders: `spell_energy` (orbs, crystals, shells; `SpellFx.energy_material()`), `spell_flame` (Inferno, Flame Wall), `spell_lightning` (LightningArc), `spell_streak` (fast movers), `spell_sweep` (crescents), `spell_ring`, `spell_ground_mark`, `spell_ghost`, `black_hole*`, `spell_hand_charge` (the casting palm, below).
- `entities/effects/spell_fx/SpellFx.gd`: `glow_material`/`glow_quad`, `emitter`, `burst`, `shards`, `flash`, `light_pop` (range capped by `MAX_LIGHT_RANGE`), `shockwave`, `ground_mark`, `tube` (cached lathed meshes), `sweep`, `ramp`/`curve`, `free_after`/`stop_after`.
- `SpellCastFx.play(id, ...)`: per-spell flourishes on top of the range ring (hooked from `PlayerAbilityCast._play_range_effect` and `_flash_ring`). `GroundFx.spawn(...)`: decal scorches, frost, rot (see the ground FX memory for the user's look rulings). `ProjectileLook`: shaped shots and tracers. Bigger effects have their own scene under `entities/effects/<name>/` (inferno_pillar, tornado_field, lightning_arc...).
- Damage-type colours: `Constants.DAMAGE_TYPE_COLOR`; the element enum is `Constants.DamageType` (0 kinetic, 1 piercing, 2 explosive, 3 fire, 4 cold, 5 lightning, 6 aetheric, 7 entropic, 8 pale).

## The casting hands
A spell (not a Skill, not Manasaber) cast without a conduit weapon puts the weapon away and casts from bare hands (`PlayerArmRig._begin_hand_cast`, from `EventBus.cast_started`; length = windup + `HAND_CAST_RELEASE`). During it:
- Fingers go to pose `cast`, the hands follow `CAST_MAIN` / `CAST_OFF` and weave (`HAND_WEAVE`).
- Each palm (`ViewmodelArms.palm_anchor(side)`, +Z out of the palm) carries a glow: a `spell_hand_charge` billboard quad (`color`, `element`, `charge` 0..1 over the windup, then held through the release) plus sparks and element specks (`_style_specks`: fire embers rise, cold flakes fall, lightning crackles, aetheric motes orbit inward, entropic motes sink, pale wisps hang, physical grit scatters).
- Any FX shader that can sit on the viewmodel (hands, weapon, tip) must include `res://shaders/viewmodel.gdshaderinc` and call `viewmodel_projection(PROJECTION_MATRIX);` first in `vertex()`, or it draws at the world FOV, offset from the hand (see aether-held-items). Standard materials are handled automatically.
- `spell_hand_charge` shapes per element: fire licks upward, cold six-fold shards with glints, lightning thin re-struck arcs, aetheric a turning ring of rune ticks, entropic a dim core in a smouldering rim, pale soft slow wisps, physical grit.
- Look check: `sh tests/viewmodel/grid.sh out.png "Longsword" handcast:fire 640` (any `Constants.DamageType` name). Columns are 0-0.85 s into a 1 s windup.

## Rules (learned the hard way)
- **First-person scale.** Check from the player's camera, never a third-person rig. Hand effects are a few centimetres to ~0.15 m; world effects that start at the player must start ~3 m out or fade near the camera.
- **Keep the HUD clear.** Anything that can sit in the bottom third of the screen or right at the camera uses `e_hud_clear` or `fade_near_camera`.
- **No shadows.** Every effect mesh and particle system gets `cast_shadow = SHADOW_CASTING_SETTING_OFF`; transparent and additive meshes still cast them, and it looks like a broken shader.
- **Lights.** `light_pop` only, range at most `MAX_LIGHT_RANGE` (7 m); longer ranges show their cut-off as a line on the floor. No extra directional lights.
- **Float hash.** `e_hash` tears into blocks at large coordinates under Forward+: wrap `TIME` (`mod(TIME, 120.0)`) and keep noise coordinates small; use an integer lattice hash for world-space noise over big areas.
- **Additive + unshaded + depth_draw_never** for energy; `cull_disabled` for shells seen from inside. Colours above 1.0 are deliberate: the per-style glow blooms them.
- **Fast movers** (20-40 m/s) are parented streak meshes, not particles (CPU particles gap at that speed).
- **Per element, not per colour.** An element should read by its motion and shape (rising, falling, crackling, orbiting, sinking) even in grey.
- Damaging spells have 0.5-1 s cast times; the hand charge is what fills that time, so it must read on its own.
- Cache meshes and materials that are rebuilt per cast (`SpellFx.tube` keeps a cache; `LootWarmup`/`MaterialKeeper` pre-warm shaders to stop first-cast hitches; see the spike probe memory).

## Workflow
1. Brief: the spell, its element, cast time, radius/range, and what should read at a glance. Ask before inventing a signature look for a named or story spell.
2. Build from the toolkit first; write a new shader only for a new kind of shape. New shaders include `spell_energy.gdshaderinc`, take `color` (source_color), `intensity`, `alpha` and a `seed`, and document what they draw in a header comment.
3. Hook it in: hand charge and release in `PlayerArmRig` (hand casts), cast flourish in `SpellCastFx.play`, the spell's own scene for persistent fields, `ProjectileLook` for shots.
4. Check it: `tests/ui_capture/capture_spell.tscn --resolution 1280x720 -- <out_prefix> <ability_id> <times,csv> [style] [distance] [twist]` (windowed; casts at dummies in a real map's boss room) and the `handcast:<element>` viewmodel sheet for the hands. Read the PNGs at full size; try a dark style and a bright one.
5. Headless parse check (warnings are errors here), then only the tests that touch the spell.
6. Log the user's verdict below.

## Feedback log
Newest first.
- 2026-12-06: `spell_hand_charge` replaces the plain glowing sphere on each palm; glows now ride the real palms of the IK arms. No user verdict yet.
- 2026-11-06: "it's time we start polishing effects" (user): expect more FX polish requests.
- v4.68: WC3 Flame Strike on Inferno rejected ("doesn't fit", "way too big"); reverted.
