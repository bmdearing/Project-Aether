# Character Model Study (2026-12-04)

Why: the facet engine's procedurally painted, slider-driven face kept looking like a mannequin with a face drawn on. Before going further we studied how other games build low-poly characters, faces in particular.

Method: we took apart the original WoW 3.3.5-era character models from the local client and measured them (triangles per geoset, head topology, texture layout). We also used the WC3 study from earlier in this session (footman, paladin, Jaina) and published interviews for Dota 2, Diablo III, Torchlight and DAoC/EQ. The extracted Blizzard files stay in the session scratchpad for study and are never added to the repo.

## Measured: WoW original character models (WotLK client)

| Model | Body (geoset 0) | Naked + hair + ears + default boots/gloves/legs | Head incl. hair and ears | Skin texture | Hair texture |
|---|---|---|---|---|---|
| Human male | 624 | 1054 | ~270 | 512x512 | 128x64 |
| Human female | 676 | 1176 | ~325 | 512x512 | 128x64 |
| Orc male | 726 | 1164 | ~205 | 512x512 | 128x128 |
| Dwarf male | 698 | 1082 | ~230 | 512x512 | 128x128 |
| Night elf female | 734 | 1206 | ~330 | 512x512 | 128x128 |

Our facet knight and ranger are about 1750 tris with gear, with about 790 tris of body. That is in the same range, so **triangle count is not the problem**.

### How the head is built
- **Hand-placed, irregular topology, not a grid.** Triangles are packed around the brow ridge, eye sockets, nose (5-8 tris), mouth and jaw corner. The back of the skull is a handful of big planes. The side profile is strong: a brow shelf, a nose that sticks out, a chin and a jaw angle.
- **Eyes are tiny separate pieces of geometry** with their own small patch of the texture.
- **Ears are small geometry fins** (geoset 7xx, 6-42 tris) that can be switched on or off.
- **Hair is geometry plus alpha-tested cards**: the scalp mesh with a painted scalp texture, then a hairstyle geoset (50-600 tris). Ponytails and topknots are cut-out cards.

### How the face is made
- **The face is a hand-painted portrait**, a half face mirrored across the centre line. It takes 256x192 px of the 512 skin texture, about **19% of the atlas** (WC3 is 15-20%). Lighting, wrinkles, brows, lids and lip shapes are all painted in.
- **Character creation is a set of discrete swaps, not sliders.** The final skin texture is built in layers:
  `skin(tone) + FaceLower/FaceUpper(face#, tone) + ScalpLower/Upper(hair#) + FacialLower/Upper(beard#, colour) + underwear`.
  The human male alone ships 249 face textures (12 faces x about 21 tones). The geometry choice is one hairstyle geoset plus up to three facial-hair geosets.
- **There are no face sliders at all.** Variety comes from painted art, combined.

### How gear works (the cheap part)
- **Most armour is texture, not mesh.** Chest, legs, wrists and gloves paint into fixed regions of the body skin texture: arm upper/lower, hand, torso upper/lower, pelvis upper/lower, foot. Each geoset group then swaps a small piece of mesh: flared sleeves, boot tops, glove cuffs, robe skirt, tabard, cape, belt.
- **Only helms, shoulders and weapons are separate models**, attached to bones.

## Measured: Dota 2 heroes (local install, texture budgets read from the VPKs)
- **Modular heroes.** Each hero is a body model plus one model per cosmetic slot, for example Axe: body, armor, belt, hair, ponytail, weapon; Dragon Knight: body, helmet, shoulders, bracers, skirt, shield, weapon. Slots are swapped as whole meshes and textures, never painted onto the body.
- **Small textures per part.** Body colour maps are 512x256 or 512x512. Most parts are 256x256, small parts 256x128 or 128x128. Every part has its own normal map and a mask map (spec and detail masks), so detail is painted plus a normal map. There's no single hero atlas.
- **Lighting ramps.** Heroes use a `diffusewarp` 256x32 ramp and `fresnelwarp` rim ramps: a shader-side painterly light response instead of light baked into the colour.
- I couldn't read triangle counts: the meshes are meshoptimizer-compressed with KeyValues3 metadata. Valve's open-source Source 2 Viewer can export them to glTF if we want them.

## Published sources (secondhand, lower confidence)
- **Dota 2** (top-down camera): items get "a handful of 256 textures" and "few thousand polygons". Triangles go to the silhouette, and surface detail goes into the normal map and paint. The base texture is baked curvature, directional light and AO, then painted over. ([80.lv](https://80.lv/articles/creating-characters-for-dota-2/)) Valve's per-slot budget pages didn't come through on fetch.
- **Diablo III**: "Style over realism", "Strong Silhouettes", "Bold Use of Color", a painterly style. Gameplay features were listed first and the art style was built to fit them. ([80.lv](https://80.lv/articles/blizzard-art-philosophy-in-diablo-iii/), [GDC 2012](https://gdcvault.com/play/1015306/The-Art-of-Diablo))
- **Dark Age of Camelot**: each model carries a helmet head and a regular head with hair, swapped without loading a new model. ([postmortem](https://www.gamedeveloper.com/disciplines/postmortem-mythic-entertainment-s-i-dark-age-of-camelot-i-))
- **WoW's own revamp**: the old models went from "less than 1,000 to over 5,000" polys in the Warlords of Draenor revamp. Original gnome 956, dwarf 1,160 (fan-sourced). Faces were painted as a half texture and mirrored. ([Wowhead](https://www.wowhead.com/news/warlords-of-draenor-female-human-model-226814))
- **Torchlight**: comic-book, painterly characters, where "hand painted" is a look more than a technique. ([Polycount](https://polycount.com/discussion/comment/1038403))
- **Diablo 2**: pre-rendered sprites, so it isn't relevant to faces. Path of Exile and Last Epoch use sculpt, bake and PBR pipelines with far higher budgets; their faces barely read at ARPG camera distance.

## What this says about our direction
1. **Our weak point is the face texture, not the polygon budget or the sliders.** Every reference face that works is painted art. Procedural blobs and strokes will not get there, however much they are tuned.
2. **Head topology should be authored once, by hand, in WoW's density pattern**, not produced as a parametric grid. A fixed base head of about 250 tris with real planes would beat the slider grid. Proportion sliders can stay as bone scales and a few blend shapes.
3. **Character creation should be discrete layered choices**: face texture x skin tone, a hairstyle geoset with a scalp layer, beard geosets plus a painted layer, ears. That matches every shipped MMO of the era and keeps each option looking as good as its art.
4. **Gear can be mostly texture.** Paint armour into body texture regions and add small swap meshes (cuffs, boot tops, skirts, capes). Only helms, shoulders and weapons need separate rigid models. That is cheaper and cleaner than the thick shell pieces we build now, and it removes the clipping problems.

## Options for the face art itself
- **A. Generated face paintings.** Paint each face as a mirrored half-face portrait in the face region, using image generation in Blender (costs credits) or another tool, then clean it up and composite it in code. Fast variety, but quality and consistency need checking.
- **B. Hand-painted by the user or an artist** in the face region of a template we export (with a UV guide). Best quality, slowest.
- **C. Bake from a sculpt.** Sculpt a higher-detail head in Blender, then bake its lighting and AO into the face region and paint colour over it. Consistent with the geometry, more setup.

Recommended next step: build one hand-topologised base head (WoW-like density, about 250 tris) on our rig, export a face-region template, and test it with one face texture from option A or C before changing the engine.

## What we did (2026-12-04)
- **Option C, first try:** the source head for the bake was itself written in code (a height field with gaussian features). The bake pipeline worked, but the head looked wrong. Anatomy written as formulas does not get there.
- **Option C with artist heads:** the source is now a CC0 artist head from Blender Studio's "Human Base Meshes" bundle (neutral sculpting head, plus the heads of the realistic male and female bodies). Each one is fitted to the rig by landmarks measured on its centre-line profile. Face sliders become radial deformations, and hair and beard become thickness. The hand-placed ~350-tri layout is ray-cast onto it, and its colour, normals and AO are baked into the mirrored head chart. Baselines: neutral, male, female, male_heroic, female_heroic (`HEAD_PRESETS` in `tools/blender/facet_head.py`).
- Long hair is a separate draped shell (`hair_long`), which matches WoW's hair geosets. Without it, female heads read as male.
