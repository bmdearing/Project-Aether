# How WC3's humanoid units are built (2026-12-06)

Why: our code-built humanoids keep reading as mannequins with flat colour. This takes apart 13 classic (SD) Warcraft III units from the local install, measures how their geometry and textures are set up, and lists what our pipeline copies (`tools/blender/facet_texture.py`, the `aether-textures` skill) and what it still lacks.

Units: footman, rifleman, knight, peasant, paladin, archmage, Jaina, grunt, headhunter, peon, blademaster, far seer, Thrall. Extracted with `tools/mdx_pipeline` (`casc_reader.js`, `wc3_textures.js --sd`). The Blizzard files stay in a scratchpad and are never added to the repo. Method: every face was tagged with a body part from the bones it is skinned to, then rasterised into its texture to measure coverage, reuse, texel density and the paint under it.

## 1. Budgets

| Unit | Texture | Tris (unit's own texture) | Atlas used | Head share | Head density / body |
|---|---|---|---|---|---|
| Footman | 256x256 | 348 | 60% | - | - |
| Peasant | 256x256 | 430 | 73% | 29% | ~3x |
| Rifleman | 256x256 | 426 | 92% | - | - |
| Paladin (hero) | 256x256 | 440 | 76% | 15% | ~2x |
| Jaina (hero) | 256x256 | 558 | 57% | 20% | ~1.8x |
| Archmage (hero) | 512x256 | 512 | 48% | 26% | ~1x |
| Knight (with horse) | 512x256 | 976 | 72% | 21% | ~4x |
| Peon | 256x256 | 352 | 72% | 11% | ~2x |
| Grunt | 256x256 | 437 + 185 (berserker body) | 68% | 32% | 1.3x |
| Headhunter | 256x256 | 439 | 62% | 22% | 1.8x |
| Blademaster (hero) | 256x256 | 426 | 66% | 31% | ~3x |
| Far Seer (hero) | 256x256 | 548 | 44% | 28% | ~1.7x |
| Thrall | 512x256 | 545 | 65% | 28% | ~1x |

- **350-560 triangles and one 256x256 texture per unit.** Heroes get the same budget, sometimes 512x256. The whole unit is one material; team colour shows through texture alpha (5-35% of used texels).
- **The head is the most important region.** It takes 15-32% of the texture (head, hair, beard and helmet together) and usually gets 2-4x the texel density of the body.
- **Reuse is everywhere.** 80-100% of limb texels are shared (UV overlap measured per part): left and right limbs map onto the same paint, and weapon, belt and trim pieces reuse generic swatches. That is how 256x256 is enough.

## 2. Geometry
- Boxy and low: 5-6 sided limbs, one edge loop per joint, prism legs and boots, wedge pauldrons, capes of 2-3 quad rows. Geometry carries only the silhouette.
- **Separate small meshes for silhouette features**: fur collars and trims, pauldron spikes, belts, horns, beards, ponytails, tusks. These are cards or wedges, often with alpha cut-outs (the grunt's shoulder fur is a ring of scalloped tufts).
- Unit faces are a mask: a brow row, a nose wedge, a jaw. Eyes, lips and wrinkles are paint.
- Exaggerated proportions: big hands, feet, forearms and shoulders, small waist (orcs: huge shoulders and fists, short legs, hunched).

## 3. Texture layout
- **Paper-doll painting.** Torso, arms and legs are unwrapped flat and painted as if seen from the front, each region facing the viewer with its light baked in. The grunt's texture holds a full front and back view of a muscled orc body; the paladin's holds his whole armoured torso, belt and tabard. The UVs are hand-made flattened views, not strict projections (front/back fits were mixed).
- **The face is a large portrait**, usually a half face mirrored, sometimes a full face (grunt, peasant). Features are exaggerated: heavy brow shadow, bright eye whites (no pupils on the footman and peasant), a strong nose highlight, a dark mouth line.
- **Generic swatches fill the rest**: a wood plank with grain and pale end grain, a hair or fur patch of strokes, a metal bar, a gold ring, rivet strips, an emblem. Small parts (weapon hafts, belts, buckles, ears, teeth) all map onto these.
- **Every element has a dark outline** (1-2 px at 256) and a light bevel line just inside its upper edge.

## 4. How each material is painted (measured on crops)
Luminance percentiles (L5 / L50 / L95) and the colour of the darkest, middle and brightest bands:

| Material | L5 / L50 / L95 | Dark band | Mid | Light | What it looks like |
|---|---|---|---|---|---|
| Steel plate (footman) | 0.00 / 0.31 / 0.97 | black, violet tint | warm brown-grey | near white | chrome: white top, black horizon band, warm ground bounce below, hard white glints, rivets |
| Gold trim | 0.12 / 0.62 / 0.95 | purple-brown | pale gold | white | thick band, dark outline both sides, highlight line along its top |
| Leather boot (grunt) | 0.05 / 0.21 / 0.76 | very saturated dark brown (s 0.96) | brown | pale tan | creases as dark curves with a lit ridge above, stitching dashes, dark rim |
| Leather bag (peasant) | 0.10 / 0.37 / 0.57 | brown | ochre | yellow | stitch lines, soft creases |
| Cloth tabard (paladin) | 0.10 / 0.28 / 0.54 | dark | muted | light, low contrast | a few broad folds, sharp crease lines |
| Cloth sleeve (peasant) | 0.01 / 0.43 / 0.80 | black | warm | pale | big folds bunched at the wrist and elbow |
| Fur trim (grunt) | 0.00 / 0.22 / 0.82 | black gaps | olive | cream | separate tufts, each lit on top, black between them |
| Hair, dark (peasant) | 0.00 / 0.10 / 0.34 | black | blue-black | steel blue | strand strokes, highlights cool |
| Hair, orange (paladin) | 0.18 / 0.30 / 0.61 | brown | orange | pale orange | strand strokes |
| Wood (peasant) | 0.23 / 0.42 / 0.89 | brown | ochre | cream end grain | long grain lines, knots, pale ends |
| Orc skin (grunt) | 0.04 / 0.41 / 0.91 | blue-green h93 | green h83 | yellow-green h72 | heavy muscle definition painted in |
| Human skin (peasant) | 0.07 / 0.46 / 0.84 | grey-red h3 | orange h21 | yellow h30 | soft, ruddy cheeks and nose |
| Bone, horn (grunt) | 0.00 / 0.34 / 0.83 | black grooves | tan | cream | growth bands |

**Hue shift rule (all materials):** shadows get darker, more saturated and turned away from yellow (human skin toward red, orc skin toward blue-green). Highlights get paler and turned toward yellow. Metal darks are cold, metal mids are warm.

**Contrast:** WC3 texture paint spans nearly the full value range (L5 near 0, L95 0.8-0.97). Our legacy painter kept everything at 0.4-0.8.

## 5. What we copied
`tools/blender/facet_texture.py` (enable with `Atlas(look=dict(..., painter="wc3"))`; orcs use it):
- **Per-texel surface fields**: each atlas texel knows the rest-pose position and smooth normal of the surface it maps to, so light is painted from the real form, top-front. Back-facing surfaces are lit like the front, as WC3 paints its back views.
- **One painter per material family**: plate (chrome ramp), gold, mail, leather, cloth (folds, quilting for gambeson), fur, wood, bone, skin, glow. Hair keeps the stroke painter from facet_paint.
- **The hue-shift rule** (`tone()`), the measured value ranges, a dark outline at material and island edges (never at mirror seams) and a bevel highlight inside it.

## 6. What we still lack (in priority order)
1. **Paper-doll painting with detail.** Our body charts are angle-mapped cylinders. Painted muscle, folds and wrinkles need a front-view chart per region and hand-placed features (pecs, abs, knuckles), or a bake from a sculpt as we do for faces.
2. **Texture use.** Our 512 atlas leaves about 25% grey and gives each gear piece one cell of a 4x4 grid. WC3 reuses swatches and overlaps mirrored limbs. A shared-swatch scheme (one leather, one plate and one fur swatch reused by every piece of that material) would free cells for detail.
3. **Silhouette add-ons**: fur tufts and ragged trims as alpha cards, spikes and horns, bigger hands and feet.
4. **Portrait faces.** The head bake from CC0 heads is our best option. WC3 faces are exaggerated paintings (bright eye whites, heavy brow shadow).
