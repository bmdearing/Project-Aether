class_name TreePalette
extends Resource
## Colour scheme for the grove flora doodads (assets/models/doodads/grove). The meshes
## keep their painted light; TreeTint maps it through these ramps, so one tree mesh can
## be summer in one tileset and autumn in the next. Presets: data/tilesets/tree_palettes/.

@export_group("Foliage")
@export var foliage_shadow := Color(0.10, 0.14, 0.06)
@export var foliage_mid := Color(0.24, 0.42, 0.14)
@export var foliage_light := Color(0.62, 0.78, 0.30)
## Patches of this colour scattered through the canopy (red leaves in autumn, blossom in spring).
@export var foliage_accent := Color(0.70, 0.30, 0.10)
@export_range(0.0, 1.0) var accent_amount := 0.0
## Painted value that reaches the top of the ramp; lower = brighter canopy.
@export var foliage_value_top := 0.8

## Second and third leaf colours, mixed in leaf by leaf: the sunlit young leaves,
## and those in the shade. Both are matched to the ramp's brightness.
@export var foliage_warm := Color(0.45, 0.50, 0.10)
@export var foliage_cool := Color(0.08, 0.36, 0.24)
@export_range(0.0, 1.0) var hue_variety := 0.6

@export_group("Bark")
@export var bark_shadow := Color(0.12, 0.09, 0.07)
@export var bark_mid := Color(0.30, 0.22, 0.15)
@export var bark_light := Color(0.52, 0.42, 0.30)
@export var bark_value_top := 0.5

@export_group("Moss")
## Moss, or snow, in the moss colours: at the foot of trunks and on top of roots and branches.
@export_range(0.0, 1.0) var bark_growth := 0.8
## Hanging strands under the canopy (ashen trees).
@export var moss_shadow := Color(0.08, 0.12, 0.11)
@export var moss_light := Color(0.3, 0.42, 0.38)

@export_group("Flowers")
## Flower heads on grass tufts and lilypads.
@export var flower_color := Color(0.95, 0.9, 0.85)

@export_group("Style")
## Flat colour bands (0 = smooth gradient).
@export_range(0, 8) var bands := 0
## Bright silhouette edge on the foliage.
@export_range(0.0, 1.0) var rim := 0.0
@export var rim_color := Color(1.0, 0.95, 0.8)
## Light through the leaves: keeps a closed canopy from going black underneath.
@export_range(0.0, 1.0) var through_light := 0.0
## How much repeated trees differ from each other.
@export_range(0.0, 0.5) var instance_value_jitter := 0.08
## Wind on foliage and grass (1 = default, 0 = still).
@export_range(0.0, 3.0) var wind := 1.0
## Leaves drifting down from broadleaf canopies (0 = none, 1 = autumn). See LeafFall.
@export_range(0.0, 3.0) var falling_leaves := 0.0
