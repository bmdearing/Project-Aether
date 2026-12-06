---
name: aether-textures
description: Paint textures for Project Aether facet characters and gear in the WC3 style: plate armour, chainmail, gold trim, leather, cloth, fur, wood, bone, skin and glow. Use when adding or improving the texture of an armour piece, garment, weapon or creature, adding a new material, or when a model looks flat, plasticky or low-contrast. Load aether-models too for building and exporting.
---

# Painting facet textures, WC3 style

Background and measurements: `documents/WC3_Humanoid_Breakdown.md` (13 classic WC3 units taken apart). Code: `tools/blender/facet_texture.py`, loaded by facet_kit after facet_paint.

## The rules WC3 follows (keep them)
1. **Value range is wide.** Darks near black (L5 ~0.0-0.1), lights near white (L95 0.8-0.97). Flat mid-grey paint is the most common failure.
2. **Shift hue with value.** Shadows darker, more saturated and turned away from yellow (human skin toward red, orc skin toward blue-green, metal toward violet). Highlights paler and toward yellow. `tone(base, v)` does this; use it for any new painter.
3. **Light is painted top-front, from the form**, and the back of a unit is lit like its front.
4. **Every element is outlined.** A dark line where materials or pieces meet, and a thin bevel highlight just inside the top edge. No outline on mirror seams.
5. **Material is told by pattern, not colour alone**: plate by a chrome horizon band, mail by rings, leather by creases and stitching, cloth by folds, fur by separate lit tufts with black gaps, wood by grain and pale end grain.
6. **The head gets the texels** (15-30% of the atlas, 2-4x body density). Spend detail there first.

## Using the painters
- Turn on per character: `Atlas(fig, 512, look=dict(..., painter="wc3"))`. For a whole run of an old builder, set `fk["PAINTER_DEFAULT"] = "wc3"` before exec'ing it (facet_roster, facet_creatures). The default is still "legacy", so committed models don't change until someone re-exports them.
- The **palette name chooses the painter** (`family()` in facet_texture.py):

| Family | Palette names | Notes |
|---|---|---|
| plate | steel, iron, blackened, darksteel, gunmetal, tarnished, crimson_plate | Chrome ramp; `PLATE` sets value scale/offset/tint per palette. Iron is duller, blackened dark. |
| gold | gilt, brass | Gold chrome ramp. Trim bands from `armour(..., trim=)` are still drawn by facet_paint `_paint_trim`. |
| mail | mail | Rings in rows, lit upper halves. Use for coifs, hauberks, mail skirts. Not "iron". |
| leather | leather, leather_tan, boot_leather, worn_leather, hide_* | Saturated darks, creases with a lit ridge, stitching 3-4 px inside edges. |
| cloth | wool_*, linen*, rag, gambeson, silks... (anything unmatched) | Irregular vertical folds with sharp creases; `gambeson` gets quilted channels. |
| fur | fur_* | Pointed overlapping locks, lit at the root, black gaps. Best on a piece with a ragged hem (`panel(..., hem=)`). |
| hair | hair_* | Stroke painter in facet_paint (hair cells). |
| wood | wood | Grain lines, knots, pale end grain at the ends of the piece. |
| bone | bone, ivory, porcelain | Growth bands with dark grooves (horns, tusks, bone plates). |
| skin | skin* | Soft form light with the hue shift. |
| glow | aether_*, eye_glow, gem_*, glow_*, veil_glow, void_white, ember, accent, maw_violet | Flat bright, no outline. |

- **New colour, same material**: add the palette entry in `aether_kit.MATERIALS` with a name the family rule matches (e.g. `fur_white`, `leather_red`, `hide_bear`). Leather also needs to be in `LEATHERS` or named `*leather*`/`hide*` for the wear bake.
- **New material**: write `paint_<name>(base, F, m, pal, NZ)` returning RGB for the texels in mask `m`. Read `F.N` (smooth normal; use `_light()`), `F.local` (0-1 position inside the chart/cell), `F.dist` (px to the region edge) and the shared noise fields in `NZ`. Shade with `tone()` or a `ramp()`. Register it in `PAINTERS`, `OUTLINE` and `BEVEL`, and add the name rule to `family()`.
- Piece orientation matters: a gear piece's cell `s` runs across it and `t` along it (from its Surface st), so folds, grain and bands follow the piece. If a pattern runs the wrong way, check the Surface's st, not the painter.

## Review checklist (do this before calling a texture done)
1. Save the atlas (`bpy.data.images[name + "_atlas"]`, save as PNG to the scratchpad) and read it: no flat mid-grey regions, darks reach near black, lights near white.
2. Contact sheet at body scale plus a close-up (`focus=(Vector((0, 0, 1.25)), 0.55)`, T-pose: clear the rig action and reset bones first). Name each material out loud from the render alone; if you can't tell leather from cloth, the pattern is too weak.
3. Compare against a WC3 reference crop of the same material (re-extract with the scripts in the breakdown doc, scratchpad only). Same value range? Same hue shift?
4. Check the back view and the seams: no dark line down the chest or along a limb.
5. In-engine capture (`tests/ui_capture/capture_model.tscn`) at game distance: the material must still read at 5-20 m.

## Known limits (see the breakdown doc section 6)
- Body charts are angle-mapped, so painted anatomy (muscles, knuckles) isn't possible yet; skin is smooth form light only.
- Gear gets one cell of a 4x4 grid ("gear atlas full (16 cells)"). Pieces that end `_l`/`_r` share a cell; drop or merge pieces when you run out.
- Fur and trims are only as good as their geometry: a flat panel reads as fleece. WC3 uses separate scalloped tuft cards.

## Feedback log
Newest first. Record the user's verdicts here.
- 2026-12-06: user asked for a breakdown of WC3 humanoids and skills for texturing armour, leather, fur and the rest. Painters built and tried on the orcs, Directorate soldier and Freehold guard. No user verdict yet.
