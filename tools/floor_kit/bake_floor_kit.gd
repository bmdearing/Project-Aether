extends SceneTree
## Bakes a family floor kit into assets/textures/floor_kit/<kit>/: a seamless
## flagstone sheet (floor_*), an ashlar wall sheet (wall_*), a plain
## dressed-stone sheet for curbs (trim_*), a close-up grit normal (detail_*),
## and floor decals (grime, cracks, a rune inlay). The floor and wall sheets
## also get a height map for the shader's parallax. Kits of type "forest"
## bake grass, dirt and rock instead (forest_gen.gd). Run from the project root:
##   Godot --headless --path . --script res://tools/floor_kit/bake_floor_kit.gd [kit] [size]
## then `Godot --headless --path . --import`.

const OUT := "res://assets/textures/floor_kit/"

## Per-kit palette and stone layout. sheet_metres must match the style's
## floor_sheet_metres so stones come out the intended size.
const KITS := {
	"undercroft": {
		"stone": Color(0.15, 0.158, 0.185), "warm": Color(0.19, 0.172, 0.15),
		"grout": Color(0.03, 0.03, 0.034), "grime": Color(0.035, 0.04, 0.05),
		"rune_glow": Color(0.45, 0.65, 1.0),
		"stones_across": 8, "sheet_metres": 8.0, "seed": 31,
		"wall_metres": 4.0, "courses": [0.5, 0.6, 0.7], "block_length": Vector2(0.75, 1.7),
		"moss": Color(0.07, 0.085, 0.07),
	},
	# Forest kits (forest_gen.gd): grass floor, dirt patches, ridge rock.
	"meadow": {
		"type": "forest", "seed": 51,
		"soil": Color(0.045, 0.032, 0.018), "grass_dark": Color(0.012, 0.045, 0.008),
		"grass": Color(0.03, 0.12, 0.014), "grass_tip": Color(0.1, 0.2, 0.03), "dry": Color(0.2, 0.17, 0.06),
		"leaf": [Color(0.12, 0.1, 0.03), Color(0.16, 0.09, 0.03), Color(0.06, 0.08, 0.02)],
		"pebble": Color(0.13, 0.12, 0.105), "rock": Color(0.12, 0.11, 0.1), "rock_warm": Color(0.16, 0.13, 0.095),
		"lichen": Color(0.2, 0.21, 0.14), "moss": Color(0.035, 0.07, 0.015),
		"grass_density": 1.0, "dry_amount": 0.25, "litter": 120,
		"grass_metres": 4.0, "dirt_metres": 4.0, "rock_metres": 6.0,
	},
	"autumn": {
		"type": "forest", "seed": 52,
		"soil": Color(0.05, 0.032, 0.016), "grass_dark": Color(0.03, 0.04, 0.008),
		"grass": Color(0.075, 0.1, 0.02), "grass_tip": Color(0.24, 0.2, 0.05), "dry": Color(0.3, 0.19, 0.06),
		"leaf": [Color(0.42, 0.16, 0.03), Color(0.5, 0.3, 0.04), Color(0.25, 0.07, 0.02), Color(0.3, 0.22, 0.05)],
		"pebble": Color(0.13, 0.12, 0.105), "rock": Color(0.12, 0.11, 0.1), "rock_warm": Color(0.17, 0.13, 0.09),
		"lichen": Color(0.24, 0.22, 0.13), "moss": Color(0.06, 0.07, 0.015),
		"grass_density": 0.85, "dry_amount": 0.5, "litter": 900,
		"grass_metres": 4.0, "dirt_metres": 4.0, "rock_metres": 6.0,
	},
	# Desert kits: "floor"/"patch" pick sand, hardpan, gravel or grass; rock
	# uses the strata generator with dust ("moss") settling on the ledges.
	"dunes": {
		"type": "desert", "seed": 61, "floor": "sand", "patch": "sand",
		"floor_p": {"sand": Color(0.25, 0.135, 0.055), "dark": Color(0.17, 0.085, 0.035),
			"grain_dark": Color(0.05, 0.03, 0.02), "grain_light": Color(0.42, 0.3, 0.16)},
		"patch_p": {"sand": Color(0.17, 0.085, 0.035), "dark": Color(0.12, 0.06, 0.025),
			"grain_dark": Color(0.04, 0.025, 0.015), "grain_light": Color(0.32, 0.2, 0.1),
			"grains": 0.14, "ripples": 0.6, "waves_a": Vector2(23, 9), "waves_b": Vector2(19, -13)},
		"rock": Color(0.17, 0.09, 0.04), "rock_warm": Color(0.22, 0.1, 0.035),
		"lichen": Color(0.2, 0.12, 0.06), "moss": Color(0.25, 0.14, 0.06),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"badlands": {
		"type": "desert", "seed": 62, "floor": "hardpan", "patch": "gravel",
		"floor_p": {"clay": Color(0.1, 0.06, 0.035), "clay_light": Color(0.17, 0.11, 0.065),
			"sand": Color(0.17, 0.105, 0.06), "crack": Color(0.02, 0.012, 0.008)},
		"patch_p": {"sand": Color(0.14, 0.08, 0.045), "stone": Color(0.12, 0.07, 0.045),
			"varnish": Color(0.04, 0.025, 0.018), "depth": 0.015},
		"rock": Color(0.11, 0.07, 0.045), "rock_warm": Color(0.15, 0.08, 0.04),
		"lichen": Color(0.14, 0.1, 0.06), "moss": Color(0.17, 0.1, 0.05),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"mesa": {
		"type": "desert", "seed": 63, "floor": "sand", "patch": "hardpan",
		"floor_p": {"sand": Color(0.21, 0.075, 0.03), "dark": Color(0.14, 0.045, 0.02),
			"grain_dark": Color(0.04, 0.015, 0.01), "grain_light": Color(0.35, 0.2, 0.1), "ripples": 0.7},
		"patch_p": {"clay": Color(0.12, 0.04, 0.02), "clay_light": Color(0.2, 0.08, 0.04),
			"sand": Color(0.21, 0.075, 0.03), "crack": Color(0.02, 0.008, 0.005), "plate_px": 120.0},
		"rock": Color(0.15, 0.045, 0.018), "rock_warm": Color(0.3, 0.17, 0.08),
		"lichen": Color(0.2, 0.1, 0.05), "moss": Color(0.21, 0.075, 0.03),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"plateau": {
		"type": "desert", "seed": 64, "floor": "grass", "patch": "hardpan",
		"soil": Color(0.07, 0.045, 0.025), "grass_dark": Color(0.05, 0.04, 0.012),
		"grass": Color(0.13, 0.1, 0.03), "grass_tip": Color(0.3, 0.24, 0.09), "dry": Color(0.25, 0.18, 0.08),
		"leaf": [Color(0.1, 0.07, 0.03), Color(0.14, 0.1, 0.05)],
		"grass_density": 0.7, "dry_amount": 0.6, "litter": 60, "grass_metres": 4.0,
		"floor_p": {},
		"patch_p": {"clay": Color(0.1, 0.065, 0.035), "clay_light": Color(0.16, 0.11, 0.06),
			"sand": Color(0.17, 0.11, 0.055), "crack": Color(0.02, 0.012, 0.008), "plate_px": 180.0},
		"rock": Color(0.13, 0.08, 0.045), "rock_warm": Color(0.18, 0.1, 0.05),
		"lichen": Color(0.16, 0.13, 0.07), "moss": Color(0.13, 0.1, 0.035),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	# Terrain kits (terrain_gen.gd): adds snow, ice and mud surfaces, and grass
	# or dirt on either layer. Grass/dirt/mud tufts read the forest keys up top;
	# snow lies on the rock ledges as its "moss".
	"tundra": {
		"type": "terrain", "seed": 71, "floor": "snow", "patch": "dirt",
		"floor_p": {"snow": Color(0.6, 0.63, 0.68), "shade": Color(0.3, 0.37, 0.5),
			"bare": Color(0.07, 0.06, 0.045), "wind": 1.0, "scours": 0.45,
			"debris": [Color(0.22, 0.18, 0.09), Color(0.15, 0.12, 0.06)], "debris_count": 1500},
		"patch_p": {},
		"soil": Color(0.04, 0.035, 0.028), "grass_dark": Color(0.04, 0.035, 0.015),
		"grass": Color(0.11, 0.09, 0.04), "grass_tip": Color(0.25, 0.21, 0.12), "dry": Color(0.2, 0.16, 0.08),
		"leaf": [Color(0.09, 0.07, 0.04), Color(0.12, 0.1, 0.06)],
		"pebble": Color(0.14, 0.14, 0.14), "litter": 60, "dirt_metres": 4.0,
		"grass_density": 0.6, "dry_amount": 0.8, "grass_metres": 4.0,
		"rock": Color(0.1, 0.105, 0.115), "rock_warm": Color(0.13, 0.12, 0.11),
		"lichen": Color(0.2, 0.2, 0.14), "moss": Color(0.55, 0.58, 0.63),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"taiga": {
		"type": "terrain", "seed": 72, "floor": "snow", "patch": "dirt",
		"floor_p": {"snow": Color(0.56, 0.59, 0.64), "shade": Color(0.26, 0.32, 0.44), "wind": 0.3,
			"debris": [Color(0.05, 0.035, 0.02), Color(0.03, 0.05, 0.025), Color(0.08, 0.05, 0.025)], "debris_count": 6000},
		"patch_p": {},
		"soil": Color(0.035, 0.025, 0.016), "grass_dark": Color(0.015, 0.03, 0.012),
		"grass": Color(0.04, 0.07, 0.025), "grass_tip": Color(0.12, 0.13, 0.06), "dry": Color(0.15, 0.1, 0.05),
		"leaf": [Color(0.07, 0.04, 0.02), Color(0.1, 0.06, 0.025), Color(0.04, 0.05, 0.02)],
		"pebble": Color(0.11, 0.11, 0.11), "litter": 1400, "dirt_metres": 4.0,
		"grass_density": 0.6, "dry_amount": 0.4, "grass_metres": 4.0,
		"rock": Color(0.085, 0.09, 0.095), "rock_warm": Color(0.11, 0.1, 0.09),
		"lichen": Color(0.17, 0.19, 0.13), "moss": Color(0.5, 0.53, 0.58),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"frostwood": {
		"type": "terrain", "seed": 73, "floor": "snow", "patch": "mud",
		"floor_p": {"snow": Color(0.58, 0.61, 0.67), "shade": Color(0.28, 0.34, 0.48), "wind": 0.2,
			"debris": [Color(0.04, 0.03, 0.02), Color(0.07, 0.05, 0.03)], "debris_count": 2500},
		"patch_p": {"mud": Color(0.04, 0.03, 0.022), "wet": Color(0.025, 0.02, 0.016), "dry": Color(0.07, 0.06, 0.05),
			"water": Color(0.02, 0.025, 0.03), "puddles": 0.3, "frost": 0.8, "rime": Color(0.5, 0.54, 0.6),
			"debris": [Color(0.05, 0.035, 0.02), Color(0.08, 0.06, 0.035)]},
		"rock": Color(0.09, 0.095, 0.105), "rock_warm": Color(0.12, 0.11, 0.1),
		"lichen": Color(0.18, 0.2, 0.17), "moss": Color(0.52, 0.55, 0.61),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"glacier": {
		"type": "terrain", "seed": 74, "floor": "snow", "patch": "ice",
		"floor_p": {"snow": Color(0.6, 0.64, 0.7), "shade": Color(0.25, 0.33, 0.5), "wind": 0.85},
		"patch_p": {"ice": Color(0.22, 0.42, 0.55), "deep": Color(0.04, 0.12, 0.22),
			"snow": Color(0.55, 0.6, 0.67), "crack": Color(0.5, 0.62, 0.7)},
		"rock": Color(0.08, 0.09, 0.11), "rock_warm": Color(0.1, 0.1, 0.11),
		"lichen": Color(0.14, 0.16, 0.18), "moss": Color(0.55, 0.59, 0.66),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"beach": {
		"type": "terrain", "seed": 75, "floor": "sand", "patch": "grass",
		"floor_p": {"sand": Color(0.42, 0.33, 0.2), "dark": Color(0.3, 0.23, 0.14),
			"grain_dark": Color(0.08, 0.07, 0.06), "grain_light": Color(0.6, 0.55, 0.45),
			"ripples": 0.45, "grains": 0.08, "waves_a": Vector2(17, 5), "waves_b": Vector2(13, -9)},
		"patch_p": {},
		"soil": Color(0.3, 0.23, 0.14), "grass_dark": Color(0.06, 0.07, 0.03),
		"grass": Color(0.15, 0.17, 0.07), "grass_tip": Color(0.35, 0.33, 0.16), "dry": Color(0.32, 0.26, 0.13),
		"leaf": [Color(0.2, 0.16, 0.1)], "litter": 30,
		"grass_density": 0.55, "dry_amount": 0.6, "grass_metres": 4.0,
		"rock": Color(0.15, 0.14, 0.12), "rock_warm": Color(0.22, 0.18, 0.13),
		"lichen": Color(0.3, 0.28, 0.18), "moss": Color(0.36, 0.28, 0.17),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"shore": {
		"type": "terrain", "seed": 76, "floor": "sand", "patch": "gravel",
		"floor_p": {"sand": Color(0.22, 0.19, 0.15), "dark": Color(0.13, 0.11, 0.09),
			"grain_dark": Color(0.04, 0.04, 0.04), "grain_light": Color(0.4, 0.38, 0.34),
			"ripples": 0.3, "grains": 0.12},
		"patch_p": {"sand": Color(0.16, 0.14, 0.11), "stone": Color(0.2, 0.2, 0.19),
			"varnish": Color(0.08, 0.08, 0.085), "stones": 1.6, "depth": 0.015},
		"rock": Color(0.09, 0.09, 0.09), "rock_warm": Color(0.12, 0.11, 0.1),
		"lichen": Color(0.3, 0.27, 0.12), "moss": Color(0.04, 0.06, 0.03),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"savannah": {
		"type": "terrain", "seed": 77, "floor": "grass", "patch": "dirt",
		"floor_p": {}, "patch_p": {},
		"soil": Color(0.12, 0.05, 0.022), "grass_dark": Color(0.08, 0.06, 0.015),
		"grass": Color(0.22, 0.16, 0.04), "grass_tip": Color(0.42, 0.33, 0.13), "dry": Color(0.36, 0.25, 0.09),
		"leaf": [Color(0.12, 0.08, 0.03), Color(0.18, 0.12, 0.05)],
		"pebble": Color(0.2, 0.12, 0.07), "litter": 40, "dirt_metres": 4.0,
		"grass_density": 0.75, "dry_amount": 0.7, "grass_metres": 4.0,
		"rock": Color(0.14, 0.08, 0.05), "rock_warm": Color(0.2, 0.11, 0.05),
		"lichen": Color(0.22, 0.2, 0.12), "moss": Color(0.16, 0.08, 0.035),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"scrubland": {
		"type": "terrain", "seed": 78, "floor": "dirt", "patch": "hardpan",
		"floor_p": {},
		"patch_p": {"clay": Color(0.1, 0.07, 0.045), "clay_light": Color(0.17, 0.12, 0.08),
			"sand": Color(0.16, 0.11, 0.07), "crack": Color(0.02, 0.015, 0.01), "plate_px": 140.0},
		"soil": Color(0.085, 0.06, 0.038), "grass_dark": Color(0.05, 0.05, 0.02),
		"grass": Color(0.12, 0.11, 0.045), "grass_tip": Color(0.28, 0.24, 0.12), "dry": Color(0.26, 0.19, 0.09),
		"leaf": [Color(0.08, 0.06, 0.03), Color(0.12, 0.1, 0.05)],
		"pebble": Color(0.17, 0.14, 0.11), "litter": 120, "dirt_metres": 4.0,
		"grass_density": 0.5, "dry_amount": 0.8, "grass_metres": 4.0,
		"rock": Color(0.13, 0.1, 0.075), "rock_warm": Color(0.18, 0.12, 0.07),
		"lichen": Color(0.2, 0.19, 0.12), "moss": Color(0.14, 0.1, 0.06),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"bayou": {
		"type": "terrain", "seed": 79, "floor": "mud", "patch": "grass",
		"floor_p": {"mud": Color(0.04, 0.035, 0.02), "wet": Color(0.022, 0.02, 0.012), "dry": Color(0.07, 0.06, 0.035),
			"water": Color(0.015, 0.02, 0.012), "puddles": 0.3, "tufts": 0.7,
			"debris": [Color(0.05, 0.035, 0.02), Color(0.08, 0.06, 0.03), Color(0.04, 0.05, 0.02)], "debris_count": 3500},
		"patch_p": {},
		"soil": Color(0.03, 0.026, 0.014), "grass_dark": Color(0.012, 0.03, 0.008),
		"grass": Color(0.035, 0.08, 0.018), "grass_tip": Color(0.1, 0.14, 0.04), "dry": Color(0.12, 0.1, 0.04),
		"leaf": [Color(0.06, 0.05, 0.02), Color(0.04, 0.06, 0.02), Color(0.09, 0.06, 0.025)],
		"litter": 300, "grass_density": 0.9, "dry_amount": 0.3, "grass_metres": 4.0,
		"rock": Color(0.08, 0.08, 0.07), "rock_warm": Color(0.1, 0.09, 0.07),
		"lichen": Color(0.16, 0.18, 0.11), "moss": Color(0.03, 0.06, 0.015),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"jungle": {
		"type": "terrain", "seed": 80, "floor": "grass", "patch": "mud",
		"floor_p": {},
		"patch_p": {"mud": Color(0.05, 0.03, 0.017), "wet": Color(0.03, 0.018, 0.01), "dry": Color(0.08, 0.05, 0.028),
			"water": Color(0.02, 0.018, 0.01), "puddles": 0.3, "tufts": 0.5,
			"debris": [Color(0.06, 0.04, 0.02), Color(0.03, 0.06, 0.015)]},
		"soil": Color(0.04, 0.026, 0.014), "grass_dark": Color(0.006, 0.035, 0.008),
		"grass": Color(0.02, 0.11, 0.015), "grass_tip": Color(0.07, 0.19, 0.03), "dry": Color(0.12, 0.1, 0.03),
		"leaf": [Color(0.05, 0.08, 0.015), Color(0.09, 0.06, 0.02), Color(0.03, 0.05, 0.01)],
		"litter": 500, "grass_density": 1.0, "dry_amount": 0.15, "grass_metres": 4.0,
		"rock": Color(0.08, 0.085, 0.075), "rock_warm": Color(0.11, 0.1, 0.08),
		"lichen": Color(0.15, 0.2, 0.1), "moss": Color(0.02, 0.07, 0.012),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	# Bark sheets for the grove trees (bark_gen.gd), 1 m square, 1024 px.
	"bark": {"type": "bark", "seed": 91, "bark_metres": 1.0, "depth": 0.01,
		"out": "res://assets/textures/bark/"},
	"tropical": {
		"type": "terrain", "seed": 81, "floor": "sand", "patch": "grass",
		"floor_p": {"sand": Color(0.55, 0.47, 0.33), "dark": Color(0.42, 0.35, 0.24),
			"grain_dark": Color(0.2, 0.15, 0.1), "grain_light": Color(0.75, 0.7, 0.6),
			"ripples": 0.4, "grains": 0.07, "waves_a": Vector2(15, 6), "waves_b": Vector2(11, -8)},
		"patch_p": {},
		"soil": Color(0.18, 0.14, 0.08), "grass_dark": Color(0.01, 0.05, 0.01),
		"grass": Color(0.04, 0.16, 0.03), "grass_tip": Color(0.16, 0.3, 0.06), "dry": Color(0.25, 0.22, 0.08),
		"leaf": [Color(0.06, 0.1, 0.02), Color(0.15, 0.1, 0.04)], "litter": 120,
		"grass_density": 0.9, "dry_amount": 0.2, "grass_metres": 4.0,
		"rock": Color(0.16, 0.14, 0.11), "rock_warm": Color(0.24, 0.19, 0.13),
		"lichen": Color(0.3, 0.3, 0.2), "moss": Color(0.04, 0.09, 0.02),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"volcanic": {
		"type": "terrain", "seed": 82, "floor": "gravel", "patch": "hardpan",
		"floor_p": {"sand": Color(0.035, 0.03, 0.03), "stone": Color(0.055, 0.05, 0.05),
			"varnish": Color(0.02, 0.016, 0.016), "stones": 1.4, "depth": 0.015},
		"patch_p": {"clay": Color(0.035, 0.03, 0.03), "clay_light": Color(0.07, 0.06, 0.055),
			"sand": Color(0.06, 0.055, 0.05), "crack": Color(0.14, 0.03, 0.006), "plate_px": 170.0, "gap": 0.045},
		"rock": Color(0.04, 0.04, 0.045), "rock_warm": Color(0.07, 0.045, 0.035),
		"lichen": Color(0.1, 0.1, 0.08), "moss": Color(0.08, 0.075, 0.07),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"ocean": {
		"type": "terrain", "seed": 83, "floor": "sand", "patch": "gravel",
		"floor_p": {"sand": Color(0.32, 0.27, 0.18), "dark": Color(0.22, 0.18, 0.12),
			"grain_dark": Color(0.06, 0.05, 0.05), "grain_light": Color(0.5, 0.46, 0.38), "ripples": 0.6},
		"patch_p": {"sand": Color(0.25, 0.21, 0.15), "stone": Color(0.35, 0.32, 0.27),
			"varnish": Color(0.12, 0.11, 0.1), "stones": 0.8, "depth": 0.015},
		"rock": Color(0.12, 0.115, 0.105), "rock_warm": Color(0.18, 0.15, 0.11),
		"lichen": Color(0.3, 0.27, 0.12), "moss": Color(0.04, 0.07, 0.04),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"caves": {
		"type": "terrain", "seed": 84, "floor": "dirt", "patch": "gravel",
		"floor_p": {},
		"patch_p": {"sand": Color(0.05, 0.05, 0.055), "stone": Color(0.1, 0.1, 0.11),
			"varnish": Color(0.04, 0.04, 0.045), "stones": 1.5, "depth": 0.015},
		"soil": Color(0.045, 0.043, 0.045), "pebble": Color(0.1, 0.1, 0.11),
		"litter": 0, "dirt_tufts": 0.0, "dirt_metres": 4.0,
		"rock": Color(0.06, 0.065, 0.07), "rock_warm": Color(0.08, 0.075, 0.07),
		"lichen": Color(0.1, 0.11, 0.1), "moss": Color(0.04, 0.05, 0.04),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"mine": {
		"type": "terrain", "seed": 85, "floor": "dirt", "patch": "gravel",
		"floor_p": {},
		"patch_p": {"sand": Color(0.06, 0.045, 0.03), "stone": Color(0.16, 0.1, 0.06),
			"varnish": Color(0.05, 0.05, 0.05), "stones": 1.3, "depth": 0.015},
		"soil": Color(0.07, 0.05, 0.034), "pebble": Color(0.13, 0.11, 0.09),
		"litter": 0, "dirt_tufts": 0.0, "dirt_metres": 4.0,
		"rock": Color(0.08, 0.07, 0.06), "rock_warm": Color(0.13, 0.08, 0.045),
		"lichen": Color(0.12, 0.11, 0.09), "moss": Color(0.08, 0.06, 0.04),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"undersea": {
		"type": "terrain", "seed": 86, "floor": "sand", "patch": "gravel",
		"floor_p": {"sand": Color(0.07, 0.08, 0.078), "dark": Color(0.04, 0.05, 0.05),
			"grain_dark": Color(0.015, 0.02, 0.02), "grain_light": Color(0.2, 0.22, 0.2), "ripples": 0.6},
		"patch_p": {"sand": Color(0.06, 0.07, 0.068), "stone": Color(0.22, 0.22, 0.2),
			"varnish": Color(0.07, 0.08, 0.08), "stones": 0.9, "depth": 0.015},
		"rock": Color(0.05, 0.06, 0.065), "rock_warm": Color(0.07, 0.075, 0.075),
		"lichen": Color(0.1, 0.14, 0.13), "moss": Color(0.03, 0.06, 0.05),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"park": {
		"type": "terrain", "seed": 87, "floor": "grass", "patch": "dirt",
		"floor_p": {}, "patch_p": {},
		"soil": Color(0.05, 0.036, 0.02), "grass_dark": Color(0.014, 0.05, 0.01),
		"grass": Color(0.035, 0.13, 0.016), "grass_tip": Color(0.11, 0.21, 0.035), "dry": Color(0.2, 0.17, 0.06),
		"leaf": [Color(0.12, 0.1, 0.03), Color(0.06, 0.08, 0.02)],
		"pebble": Color(0.15, 0.14, 0.12), "litter": 80, "dirt_metres": 4.0,
		"grass_density": 1.0, "dry_amount": 0.15, "grass_metres": 4.0,
		"rock": Color(0.12, 0.115, 0.11), "rock_warm": Color(0.15, 0.13, 0.1),
		"lichen": Color(0.2, 0.21, 0.14), "moss": Color(0.035, 0.07, 0.015),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"trainyard": {
		"type": "terrain", "seed": 88, "floor": "dirt", "patch": "gravel",
		"floor_p": {},
		"patch_p": {"sand": Color(0.06, 0.055, 0.05), "stone": Color(0.13, 0.12, 0.11),
			"varnish": Color(0.06, 0.04, 0.03), "stones": 1.8, "depth": 0.015},
		"soil": Color(0.05, 0.045, 0.04), "pebble": Color(0.12, 0.11, 0.1),
		"grass_dark": Color(0.04, 0.04, 0.02), "grass": Color(0.1, 0.1, 0.05), "grass_tip": Color(0.2, 0.18, 0.1),
		"dry": Color(0.2, 0.16, 0.08), "dry_amount": 0.7, "leaf": [Color(0.08, 0.07, 0.05)],
		"litter": 30, "dirt_tufts": 0.4, "dirt_metres": 4.0,
		"rock": Color(0.09, 0.085, 0.08), "rock_warm": Color(0.12, 0.09, 0.07),
		"lichen": Color(0.16, 0.15, 0.1), "moss": Color(0.05, 0.045, 0.04),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"bone_flats": {
		"type": "terrain", "seed": 89, "floor": "hardpan", "patch": "sand",
		"floor_p": {"clay": Color(0.42, 0.4, 0.37), "clay_light": Color(0.55, 0.53, 0.5),
			"sand": Color(0.5, 0.48, 0.45), "crack": Color(0.14, 0.13, 0.12), "plate_px": 200.0},
		"patch_p": {"sand": Color(0.48, 0.46, 0.43), "dark": Color(0.4, 0.38, 0.36),
			"grain_dark": Color(0.2, 0.19, 0.18), "grain_light": Color(0.62, 0.6, 0.57), "ripples": 0.5},
		"rock": Color(0.42, 0.41, 0.39), "rock_warm": Color(0.48, 0.46, 0.42),
		"lichen": Color(0.52, 0.51, 0.48), "moss": Color(0.5, 0.48, 0.45),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	"hollow_reach": {
		"type": "terrain", "seed": 90, "floor": "sand", "patch": "gravel",
		"floor_p": {"sand": Color(0.46, 0.44, 0.41), "dark": Color(0.38, 0.36, 0.34),
			"grain_dark": Color(0.18, 0.17, 0.16), "grain_light": Color(0.6, 0.58, 0.55), "ripples": 0.8},
		"patch_p": {"sand": Color(0.42, 0.4, 0.37), "stone": Color(0.6, 0.58, 0.54),
			"varnish": Color(0.36, 0.34, 0.31), "stones": 1.2, "depth": 0.015},
		"rock": Color(0.4, 0.39, 0.37), "rock_warm": Color(0.46, 0.44, 0.4),
		"lichen": Color(0.5, 0.49, 0.46), "moss": Color(0.48, 0.46, 0.43),
		"sand_metres": 4.0, "rock_metres": 6.0,
	},
	# Paved kits: flagstone floor + ashlar walls (this file), patch from terrain_gen.
	"cellblock": {
		"stone": Color(0.12, 0.125, 0.13), "warm": Color(0.14, 0.13, 0.115),
		"grout": Color(0.025, 0.025, 0.027), "grime": Color(0.03, 0.032, 0.03),
		"rune_glow": Color(0.9, 0.5, 0.2),
		"stones_across": 10, "sheet_metres": 8.0, "seed": 32,
		"wall_metres": 4.0, "courses": [0.4, 0.5], "block_length": Vector2(0.6, 1.2),
		"moss": Color(0.06, 0.07, 0.05),
		"patch": "gravel", "sand_metres": 4.0,
		"patch_p": {"sand": Color(0.06, 0.06, 0.06), "stone": Color(0.12, 0.12, 0.125),
			"varnish": Color(0.05, 0.05, 0.05), "stones": 1.2, "depth": 0.015},
	},
	"foundry": {
		"stone": Color(0.085, 0.07, 0.06), "warm": Color(0.15, 0.08, 0.04),
		"grout": Color(0.02, 0.01, 0.006), "grime": Color(0.012, 0.01, 0.009),
		"rune_glow": Color(1.0, 0.45, 0.1),
		"stones_across": 9, "sheet_metres": 8.0, "seed": 33,
		"wall_metres": 4.0, "courses": [0.45, 0.6], "block_length": Vector2(0.7, 1.4),
		"moss": Color(0.03, 0.025, 0.02),
		# Patch: cooled slag crust split by molten cracks.
		"patch": "hardpan", "sand_metres": 4.0,
		"patch_p": {"clay": Color(0.03, 0.025, 0.022), "clay_light": Color(0.06, 0.045, 0.035),
			"sand": Color(0.05, 0.035, 0.025), "crack": Color(0.6, 0.15, 0.02), "plate_px": 110.0, "gap": 0.05, "glow": true},
	},
	"frozen_crypt": {
		"stone": Color(0.11, 0.135, 0.17), "warm": Color(0.13, 0.15, 0.18),
		"grout": Color(0.03, 0.045, 0.07), "grime": Color(0.025, 0.035, 0.055),
		"rune_glow": Color(0.4, 0.75, 1.0),
		"stones_across": 8, "sheet_metres": 8.0, "seed": 34,
		"wall_metres": 4.0, "courses": [0.5, 0.65], "block_length": Vector2(0.8, 1.6),
		"moss": Color(0.4, 0.45, 0.52),
		"patch": "snow", "sand_metres": 4.0,
		"patch_p": {"snow": Color(0.5, 0.54, 0.6), "shade": Color(0.22, 0.28, 0.4), "wind": 0.2},
	},
	"downtown": {
		"stone": Color(0.2, 0.19, 0.17), "warm": Color(0.24, 0.2, 0.15),
		"grout": Color(0.05, 0.045, 0.04), "grime": Color(0.04, 0.038, 0.035),
		"rune_glow": Color(0.9, 0.7, 0.4),
		"stones_across": 12, "sheet_metres": 6.0, "seed": 35,
		"wall_metres": 4.0, "courses": [0.35, 0.45], "block_length": Vector2(0.6, 1.1),
		"moss": Color(0.05, 0.06, 0.035),
		"patch": "gravel", "sand_metres": 4.0,
		"patch_p": {"sand": Color(0.14, 0.13, 0.11), "stone": Color(0.22, 0.21, 0.19),
			"varnish": Color(0.08, 0.075, 0.07), "stones": 0.7, "depth": 0.012},
	},
	"harbor": {
		"stone": Color(0.15, 0.1, 0.075), "warm": Color(0.2, 0.11, 0.06),
		"grout": Color(0.03, 0.025, 0.02), "grime": Color(0.025, 0.03, 0.025),
		"rune_glow": Color(0.9, 0.7, 0.4),
		"stones_across": 16, "sheet_metres": 6.0, "seed": 36,
		"wall_metres": 4.0, "courses": [0.3, 0.4], "block_length": Vector2(0.5, 0.9),
		"moss": Color(0.04, 0.07, 0.04),
		"patch": "mud", "sand_metres": 4.0,
		"patch_p": {"mud": Color(0.05, 0.042, 0.03), "wet": Color(0.03, 0.026, 0.02), "dry": Color(0.08, 0.07, 0.055),
			"water": Color(0.02, 0.025, 0.025), "puddles": 0.3,
			"debris": [Color(0.06, 0.05, 0.035), Color(0.1, 0.08, 0.05)]},
	},
	"residence": {
		"stone": Color(0.14, 0.13, 0.12), "warm": Color(0.19, 0.15, 0.11),
		"grout": Color(0.04, 0.032, 0.022), "grime": Color(0.035, 0.03, 0.025),
		"rune_glow": Color(0.9, 0.7, 0.4),
		"stones_across": 28, "sheet_metres": 6.0, "seed": 37,
		"wall_metres": 4.0, "courses": [0.3, 0.4], "block_length": Vector2(0.5, 1.0),
		"moss": Color(0.04, 0.08, 0.02),
		"patch": "dirt", "sand_metres": 4.0, "patch_p": {},
		"soil": Color(0.06, 0.042, 0.025), "pebble": Color(0.14, 0.13, 0.11),
		"grass_dark": Color(0.014, 0.05, 0.01), "grass": Color(0.035, 0.12, 0.016),
		"grass_tip": Color(0.11, 0.2, 0.035), "dry": Color(0.2, 0.17, 0.06), "dry_amount": 0.3,
		"leaf": [Color(0.12, 0.1, 0.03)], "litter": 60, "dirt_metres": 4.0,
	},
	"unbuilt": {
		"stone": Color(0.48, 0.47, 0.45), "warm": Color(0.52, 0.49, 0.44),
		"grout": Color(0.26, 0.25, 0.24), "grime": Color(0.3, 0.29, 0.28),
		"rune_glow": Color(0.8, 0.8, 0.8),
		"stones_across": 8, "sheet_metres": 8.0, "seed": 38,
		"wall_metres": 4.0, "courses": [0.6, 0.8], "block_length": Vector2(1.0, 2.0),
		"moss": Color(0.45, 0.44, 0.42),
		"patch": "sand", "sand_metres": 4.0,
		"patch_p": {"sand": Color(0.46, 0.44, 0.41), "dark": Color(0.38, 0.36, 0.34),
			"grain_dark": Color(0.18, 0.17, 0.16), "grain_light": Color(0.6, 0.58, 0.55), "ripples": 0.6},
	},
}

var S := 2048
var kit: Dictionary = {}
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var kit_id: String = args[0] if args.size() > 0 else "undercroft"
	if args.size() > 1:
		S = int(args[1])
	kit = KITS[kit_id]
	var dir: String = kit.get("out", OUT + kit_id + "/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var kind: String = kit.get("type", "dungeon")
	if kind != "dungeon":
		var gen: Script = load("res://tools/floor_kit/%s_gen.gd" % kind)
		gen.new(self).bake(dir)
		print("BAKE_DONE")
		quit()
		return
	var t := Time.get_ticks_msec()
	_flagstones(dir)
	print("floor %d ms" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	_masonry(dir)
	print("wall %d ms" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	_trim(dir)
	_detail(dir)
	print("trim+detail %d ms" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	for n in 2:
		_grime(dir, n)
		_crack(dir, n)
	_rune(dir)
	print("decals %d ms" % (Time.get_ticks_msec() - t))
	# Optional patch layer (terrain_gen surfaces: rubble, snow, mud, dirt...).
	if kit.has("patch"):
		load("res://tools/floor_kit/terrain_gen.gd").new(self)._surface(dir, "patch", kit.patch, kit.get("patch_p", {}))
	print("BAKE_DONE")
	quit()

# --- helpers ---------------------------------------------------------------

## Periodic Worley noise on a gx x gy grid of jittered sites (cells are taller
## than wide when gy < gx), tiling exactly; unlike FastNoiseLite seamless
## cellular images it has no crossfade band with doubled edges. Returns [F2 - F1 in cell widths x cw,
## per-cell random value 0..1]. `warp` (0..1 noise) bends the lookup.
func _worley(size: int, seed: int, gx: int, gy: int, jitter: float, warp: PackedFloat32Array = PackedFloat32Array(), warp_px: float = 0.0) -> Array[PackedFloat32Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var sites := PackedVector2Array()
	var vals := PackedFloat32Array()
	for _i in gx * gy:
		sites.append(Vector2(0.5 + rng.randf_range(-jitter, jitter), 0.5 + rng.randf_range(-jitter, jitter)))
		vals.append(rng.randf())
	var edge := PackedFloat32Array()
	var val := PackedFloat32Array()
	edge.resize(size * size)
	val.resize(size * size)
	var cw := float(size) / gx
	var ch := float(size) / gy
	for y in size:
		for x in size:
			var i := y * size + x
			var w := (warp[i] - 0.5) * warp_px if warp.size() > 0 else 0.0
			var px := x + 0.5 + w
			var py := y + 0.5 + w * 0.5
			var cx := int(floorf(px / cw))
			var cy := int(floorf(py / ch))
			var d1 := INF
			var d2 := INF
			var v1 := 0.0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx := cx + dx
					var ny := cy + dy
					var idx := posmod(ny, gy) * gx + posmod(nx, gx)
					var s := sites[idx]
					# Measured in cell units (scaled by cw) so cells stretch with the grid.
					var d := Vector2(nx + s.x - px / cw, ny + s.y - py / ch).length() * cw
					if d < d1:
						d2 = d1
						d1 = d
						v1 = vals[idx]
					elif d < d2:
						d2 = d
			edge[i] = d2 - d1
			val[i] = v1
	return [edge, val]


## Seamless noise over a `size` square, as floats 0..1.
func _seamless(size: int, seed: int, freq: float, octaves: int, type: FastNoiseLite.NoiseType = FastNoiseLite.TYPE_SIMPLEX_SMOOTH, cell_return: FastNoiseLite.CellularReturnType = FastNoiseLite.RETURN_DISTANCE, rows: int = 0) -> PackedFloat32Array:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.noise_type = type
	n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_FBM if octaves > 1 else FastNoiseLite.FRACTAL_NONE
	n.fractal_octaves = octaves
	n.cellular_return_type = cell_return
	var img := n.get_seamless_image(size, rows if rows > 0 else size, false, false, 0.15, true)
	img.convert(Image.FORMAT_RF)
	var data := img.get_data().to_float32_array()
	return data

## Tangent-space normal map (OpenGL convention) from a wrapping height field.
## `depth` is metres per height unit, `texel` metres per pixel.
func _normals(h: PackedFloat32Array, size: int, depth: float, texel: float, wrap: bool) -> Image:
	var bytes := PackedByteArray()
	bytes.resize(size * size * 3)
	var k := depth / (2.0 * texel)
	for y in size:
		var yu := (y - 1 + size) % size if wrap else maxi(y - 1, 0)
		var yd := (y + 1) % size if wrap else mini(y + 1, size - 1)
		for x in size:
			var xl := (x - 1 + size) % size if wrap else maxi(x - 1, 0)
			var xr := (x + 1) % size if wrap else mini(x + 1, size - 1)
			var dx := (h[y * size + xr] - h[y * size + xl]) * k
			var dy := (h[yd * size + x] - h[yu * size + x]) * k
			var n := Vector3(-dx, dy, 1.0).normalized()
			var i := (y * size + x) * 3
			bytes[i] = int(clampf(n.x * 0.5 + 0.5, 0.0, 1.0) * 255.0)
			bytes[i + 1] = int(clampf(n.y * 0.5 + 0.5, 0.0, 1.0) * 255.0)
			bytes[i + 2] = int(clampf(n.z * 0.5 + 0.5, 0.0, 1.0) * 255.0)
	return Image.create_from_data(size, size, false, Image.FORMAT_RGB8, bytes)

## A height field normalised to 0..1, as an 8-bit greyscale image.
func _height_image(h: PackedFloat32Array, size: int) -> Image:
	var lo := INF
	var hi := -INF
	for v in h:
		lo = minf(lo, v)
		hi = maxf(hi, v)
	var bytes := PackedByteArray()
	bytes.resize(h.size())
	var k := 255.0 / maxf(hi - lo, 0.0001)
	for i in h.size():
		bytes[i] = int((h[i] - lo) * k)
	return Image.create_from_data(size, size, false, Image.FORMAT_L8, bytes)

## Linear colours as an sRGB 8-bit image.
func _rgb_image(cols: PackedColorArray, size: int) -> Image:
	var bytes := PackedByteArray()
	bytes.resize(cols.size() * 3)
	for i in cols.size():
		var c := cols[i].linear_to_srgb()
		bytes[i * 3] = int(clampf(c.r, 0.0, 1.0) * 255.0)
		bytes[i * 3 + 1] = int(clampf(c.g, 0.0, 1.0) * 255.0)
		bytes[i * 3 + 2] = int(clampf(c.b, 0.0, 1.0) * 255.0)
	return Image.create_from_data(size, size, false, Image.FORMAT_RGB8, bytes)

func _save(img: Image, path: String) -> void:
	img.save_png(ProjectSettings.globalize_path(path))

# --- flagstones ------------------------------------------------------------

## Irregular flagstones from a wrapping power diagram: one jittered site per
## grid cell with a random weight, so stone sizes vary and the sheet tiles.
func _flagstones(dir: String) -> void:
	_rng.seed = int(kit.seed)
	var g: int = kit.stones_across
	var metres: float = kit.sheet_metres
	var sites := PackedVector2Array()
	var weights := PackedFloat32Array()
	var r1 := PackedFloat32Array()
	var r2 := PackedFloat32Array()
	var r3 := PackedFloat32Array()
	var tilt := PackedVector2Array()
	for cy in g:
		for cx in g:
			sites.append(Vector2(cx + 0.5 + _rng.randf_range(-0.32, 0.32), cy + 0.5 + _rng.randf_range(-0.32, 0.32)))
			weights.append(_rng.randf_range(0.0, 0.16))
			r1.append(_rng.randf())
			r2.append(_rng.randf())
			r3.append(_rng.randf())
			tilt.append(Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * 0.07)

	var count := S * S
	var ids := PackedInt32Array()
	ids.resize(count)
	var edge := PackedFloat32Array()
	edge.resize(count)
	var rel := PackedVector2Array()
	rel.resize(count)
	var warp_x := _seamless(S, 1, 0.0025, 2)
	var warp_y := _seamless(S, 2, 0.0025, 2)
	var rag_x := _seamless(S, 3, 0.018, 2)
	var rag_y := _seamless(S, 4, 0.018, 2)
	var cell_m := metres / g
	var cand_pos := PackedVector2Array()
	cand_pos.resize(9)
	var cand_id := PackedInt32Array()
	cand_id.resize(9)
	for y in S:
		for x in S:
			var wi := y * S + x
			# Warped lookup: stone edges wander instead of running dead straight.
			var p := Vector2((x + 0.5) / S * g + (warp_x[wi] - 0.5) * 0.3 + (rag_x[wi] - 0.5) * 0.03, (y + 0.5) / S * g + (warp_y[wi] - 0.5) * 0.3 + (rag_y[wi] - 0.5) * 0.03)
			var cx := int(floorf(p.x))
			var cy := int(floorf(p.y))
			var best := 0
			var best_d := INF
			var c := 0
			for dy in range(-1, 2):
				var ny := cy + dy
				var wy := posmod(ny, g)
				for dx in range(-1, 2):
					var nx := cx + dx
					var wx := posmod(nx, g)
					var idx := wy * g + wx
					var s := sites[idx] + Vector2(nx - wx, ny - wy)
					cand_pos[c] = s
					cand_id[c] = idx
					var d := p.distance_squared_to(s) - weights[idx]
					if d < best_d:
						best_d = d
						best = c
					c += 1
			var sa := cand_pos[best]
			var e := INF
			for k in 9:
				if k == best:
					continue
				var sb := cand_pos[k]
				var span := sa.distance_to(sb)
				var pb := p.distance_squared_to(sb) - weights[cand_id[k]]
				e = minf(e, (pb - best_d) / (2.0 * span))
			var i := y * S + x
			ids[i] = cand_id[best]
			edge[i] = e * cell_m
			rel[i] = (p - sa) * cell_m

	var fine := _seamless(S, 11, 0.045, 5)
	var mid := _seamless(S, 12, 0.008, 4)
	var large := _seamless(S, 13, 0.0016, 3)
	var crack_line := _seamless(S, 14, 0.0022, 2)
	var crack_break := _seamless(S, 15, 0.006, 2)
	var grout_w := _seamless(S, 16, 0.01, 2)
	var pits := _seamless(S, 17, 0.06, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_DISTANCE)

	var stone: Color = kit.stone
	var warm: Color = kit.warm
	var grout_col: Color = kit.grout
	var height := PackedFloat32Array()
	height.resize(count)
	var albedo := PackedByteArray()
	albedo.resize(count * 3)
	var orm := PackedByteArray()
	orm.resize(count * 3)
	for i in count:
		var id := ids[i]
		var e := edge[i]
		var f := fine[i]
		var m := mid[i]
		# Joints open and close along their length; some are packed with dirt.
		var gw := 0.004 + 0.02 * grout_w[i] * grout_w[i]
		var t := clampf((e - gw) / (0.03 + 0.03 * m), 0.0, 1.0)
		var shoulder := t * (2.0 - t)
		# Chipped arrises: rough noise bites into the bevel.
		if t < 1.0 and f > 0.6:
			shoulder *= 1.0 - minf((f - 0.6) * 2.2, 1.0) * (1.0 - t)
		# Hairline cracks: a contour of warped noise, broken up, on some stones.
		var crack := 0.0
		if r3[id] < 0.4 and e > gw + 0.05:
			var c := absf(crack_line[i] - 0.5)
			crack = (1.0 - smoothstep(0.002, 0.007, c)) * smoothstep(0.45, 0.6, crack_break[i])
		var pit := 1.0 - smoothstep(0.0, 0.06, pits[i])
		var h := shoulder * (0.8 + 0.2 * r1[id] + rel[i].dot(tilt[id])) + (f - 0.5) * 0.14 * shoulder + (m - 0.5) * 0.08 - crack * 0.4 - pit * 0.12 * shoulder
		h += (1.0 - shoulder) * f * 0.08
		height[i] = h

		var col := stone.lerp(warm, r2[id] * 0.5) * (0.75 + 0.5 * r1[id])
		col *= 0.8 + 0.4 * m
		col *= 0.9 + 0.2 * f
		col *= 1.0 - pit * 0.35
		col *= lerpf(0.55, 1.0, smoothstep(0.0, 0.1 + 0.08 * f, e - gw))  # grime gathers at the edges
		var damp := smoothstep(0.62, 0.74, large[i])
		col *= 1.0 - damp * 0.3
		# Worn paths: broad lighter areas where feet polish the tops.
		col *= 1.0 + smoothstep(0.55, 0.3, large[i]) * 0.12 * shoulder
		var dirt := grout_col.lerp(warm * 0.5, f * 0.6)
		col = col.lerp(dirt, 1.0 - shoulder)
		col *= 1.0 - crack * 0.7
		col = col.linear_to_srgb()
		var o := i * 3
		albedo[o] = int(clampf(col.r, 0.0, 1.0) * 255.0)
		albedo[o + 1] = int(clampf(col.g, 0.0, 1.0) * 255.0)
		albedo[o + 2] = int(clampf(col.b, 0.0, 1.0) * 255.0)
		var ao := lerpf(0.3, 1.0, shoulder) * (1.0 - crack * 0.5) * (1.0 - pit * 0.3)
		var rough := 0.88 - damp * 0.3 + (1.0 - shoulder) * 0.07 - smoothstep(0.55, 0.3, large[i]) * 0.12
		orm[o] = int(clampf(ao, 0.0, 1.0) * 255.0)
		orm[o + 1] = int(clampf(rough, 0.0, 1.0) * 255.0)
		orm[o + 2] = 0

	var alb := Image.create_from_data(S, S, false, Image.FORMAT_RGB8, albedo)
	_save(alb, dir + "floor_albedo.png")
	_save(_normals(height, S, 0.018, metres / S, true), dir + "floor_normal.png")
	_save(_height_image(height, S), dir + "floor_height.png")
	_save(Image.create_from_data(S, S, false, Image.FORMAT_RGB8, orm), dir + "floor_orm.png")

# --- wall masonry ----------------------------------------------------------

## Ashlar courses in running bond, wrapping both ways: course heights picked
## from kit.courses and stretched to fill the sheet exactly, and each course's
## blocks filling its width from a random start.
func _masonry(dir: String) -> void:
	_rng.seed = int(kit.seed) + 7
	var metres: float = kit.wall_metres
	var picks: Array = kit.courses
	var heights: Array[float] = []
	var total := 0.0
	while total < metres - 0.2:
		var hgt: float = picks[_rng.randi() % picks.size()]
		heights.append(hgt)
		total += hgt
	for k in heights.size():
		heights[k] *= metres / total
	var px := metres / S
	# Each pixel row's course, and its distance (m) to the nearer bed joint.
	var row_course := PackedInt32Array()
	row_course.resize(S)
	var row_bed := PackedFloat32Array()
	row_bed.resize(S)
	var course_top := 0.0
	for k in heights.size():
		var bottom: float = course_top + heights[k]
		for y in range(int(course_top / px), mini(int(bottom / px) + 1, S)):
			var m := (y + 0.5) * px
			if m >= course_top and m < bottom:
				row_course[y] = k
				row_bed[y] = minf(m - course_top, bottom - m)
		course_top = bottom
	# Each course's head joints (metres, sorted) and the block id after each.
	var joints: Array[PackedFloat32Array] = []
	var block_ids: Array[PackedInt32Array] = []
	var rand := PackedFloat32Array()
	var lengths: Vector2 = kit.block_length
	var next_id := 0
	for k in heights.size():
		var cuts := PackedFloat32Array()
		var at := _rng.randf() * lengths.y
		var start := at
		while at < start + metres - lengths.x * 0.7:
			cuts.append(fmod(at, metres))
			at += _rng.randf_range(lengths.x, lengths.y)
		cuts.sort()
		joints.append(cuts)
		var ids := PackedInt32Array()
		for c in cuts.size():
			ids.append(next_id)
			next_id += 1
			for _r in 4:
				rand.append(_rng.randf())
		block_ids.append(ids)

	var count := S * S
	var fine := _seamless(S, 31, 0.05, 5)
	var mid := _seamless(S, 32, 0.009, 4)
	var large := _seamless(S, 33, 0.0018, 3)
	var rag := _seamless(S, 34, 0.03, 2)
	var mortar_w := _seamless(S, 35, 0.012, 2)
	var chips := _seamless(S, 36, 0.03, 2)
	var pits := _seamless(S, 37, 0.07, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_DISTANCE)
	# Damp streaks: noise S/8 rows tall, stretched 8x down the wall.
	var streak := _seamless(S, 38, 0.006, 3, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, FastNoiseLite.RETURN_DISTANCE, S >> 3)
	var rag_shift := int(S * 0.37)
	var stone: Color = kit.stone
	var warm: Color = kit.warm
	var grout_col: Color = kit.grout
	var moss: Color = kit.moss
	var height := PackedFloat32Array()
	height.resize(count)
	var albedo := PackedByteArray()
	albedo.resize(count * 3)
	var orm := PackedByteArray()
	orm.resize(count * 3)
	for y in S:
		var cuts := joints[row_course[y]]
		var ids := block_ids[row_course[y]]
		var bed := row_bed[y]
		for x in S:
			var i := y * S + x
			var m := fposmod((x + 0.5) * px + (rag[i] - 0.5) * 0.035, metres)
			# The block this pixel is in, and the distance to its nearer head joint.
			var c := cuts.bsearch(m) - 1
			if c < 0:
				c = cuts.size() - 1
			var dl := fposmod(m - cuts[c], metres)
			var dr := fposmod(cuts[(c + 1) % cuts.size()] - m, metres)
			var id := ids[c]
			var e := minf(bed + (rag[(i + rag_shift) % count] - 0.5) * 0.02 + (rand[id * 4 + 3] - 0.5) * 0.025, minf(dl, dr))
			var r1 := rand[id * 4]
			var r2 := rand[id * 4 + 1]
			var r3 := rand[id * 4 + 2]
			var r4 := rand[id * 4 + 3]
			var f := fine[i]
			var md := mid[i]
			var gw := 0.006 + 0.012 * mortar_w[i]
			var t := clampf((e - gw) / (0.025 + 0.025 * md), 0.0, 1.0)
			var shoulder := t * (2.0 - t)
			# Broken arrises: noise bites out of the block edges.
			var chip := smoothstep(0.6, 0.66, chips[i]) * (1.0 - smoothstep(0.04, 0.08, e - gw)) * minf(t * 3.0, 1.0)
			var pit := 1.0 - smoothstep(0.0, 0.05, pits[i])
			# Blocks stand a little proud or sit back; faces are pillowed.
			var h := shoulder * (0.75 + 0.25 * r1) + (f - 0.5) * (0.1 + 0.16 * r4) * shoulder + (md - 0.5) * 0.1 - pit * 0.15 * shoulder
			h += (1.0 - shoulder) * f * 0.1
			h -= chip * (0.35 + f * 0.15)
			height[i] = h

			var col := stone.lerp(warm, r2 * 0.6) * (0.72 + 0.5 * r1)
			col *= 0.82 + 0.36 * md
			col *= 0.9 + 0.2 * f
			col *= 1.0 - pit * 0.3
			col *= lerpf(0.6, 1.0, smoothstep(0.0, 0.08, e - gw))
			var wet := smoothstep(0.5, 0.8, streak[(y >> 3) * S + x] * 0.7 + large[i] * 0.3)
			col *= 1.0 - wet * 0.35
			if r3 < 0.12:
				col = col.lerp(moss, smoothstep(0.5, 0.85, md) * 0.35)
			col *= 1.0 - chip * 0.22
			col = col.lerp(grout_col.lerp(warm * 0.45, f * 0.5), 1.0 - shoulder)
			col = col.linear_to_srgb()
			var o := i * 3
			albedo[o] = int(clampf(col.r, 0.0, 1.0) * 255.0)
			albedo[o + 1] = int(clampf(col.g, 0.0, 1.0) * 255.0)
			albedo[o + 2] = int(clampf(col.b, 0.0, 1.0) * 255.0)
			orm[o] = int(clampf(lerpf(0.35, 1.0, shoulder) * (1.0 - pit * 0.3) * (1.0 - chip * 0.25), 0.0, 1.0) * 255.0)
			orm[o + 1] = int(clampf(0.9 - wet * 0.35 + (1.0 - shoulder) * 0.05, 0.0, 1.0) * 255.0)
			orm[o + 2] = 0
	_save(Image.create_from_data(S, S, false, Image.FORMAT_RGB8, albedo), dir + "wall_albedo.png")
	_save(_normals(height, S, 0.016, px, true), dir + "wall_normal.png")
	_save(_height_image(height, S), dir + "wall_height.png")
	_save(Image.create_from_data(S, S, false, Image.FORMAT_RGB8, orm), dir + "wall_orm.png")

## Fine grit and pitting covering 1 m, blended in by the shader near the
## camera so stone keeps its grain up close.
func _detail(dir: String) -> void:
	var size := 1024
	var grit := _seamless(size, 91, 0.25, 3)
	var grain := _seamless(size, 92, 0.05, 3)
	var pits := _seamless(size, 93, 0.12, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_DISTANCE)
	var height := PackedFloat32Array()
	height.resize(size * size)
	for i in height.size():
		height[i] = grit[i] * 0.45 + grain[i] * 0.55 - (1.0 - smoothstep(0.0, 0.12, pits[i])) * 0.6
	_save(_normals(height, size, 0.0009, 1.0 / size, true), dir + "detail_normal.png")

# --- curb stone ------------------------------------------------------------

## Dressed stone with no joints (the curb blocks are separate meshes), tiling.
func _trim(dir: String) -> void:
	var size := S / 2
	var fine := _seamless(size, 21, 0.09, 5)
	var mid := _seamless(size, 22, 0.012, 4)
	var pits := _seamless(size, 23, 0.05, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_DISTANCE)
	var stone: Color = kit.stone
	var warm: Color = kit.warm
	var count := size * size
	var height := PackedFloat32Array()
	height.resize(count)
	var albedo := PackedByteArray()
	albedo.resize(count * 3)
	var orm := PackedByteArray()
	orm.resize(count * 3)
	for i in count:
		var pit := 1.0 - smoothstep(0.0, 0.09, pits[i])
		height[i] = fine[i] * 0.5 + mid[i] * 0.3 - pit * 0.5
		var col := stone.lerp(warm, mid[i] * 0.3) * (0.95 + 0.25 * mid[i]) * (0.9 + 0.2 * fine[i]) * (1.0 - pit * 0.45)
		col = col.linear_to_srgb()
		var o := i * 3
		albedo[o] = int(clampf(col.r, 0.0, 1.0) * 255.0)
		albedo[o + 1] = int(clampf(col.g, 0.0, 1.0) * 255.0)
		albedo[o + 2] = int(clampf(col.b, 0.0, 1.0) * 255.0)
		orm[o] = int((1.0 - pit * 0.5) * 255.0)
		orm[o + 1] = int(0.85 * 255.0)
		orm[o + 2] = 0
	_save(Image.create_from_data(size, size, false, Image.FORMAT_RGB8, albedo), dir + "trim_albedo.png")
	_save(_normals(height, size, 0.004, 2.0 / size, true), dir + "trim_normal.png")
	_save(Image.create_from_data(size, size, false, Image.FORMAT_RGB8, orm), dir + "trim_orm.png")

# --- decals ----------------------------------------------------------------

const D := 512

## A soft dark stain with a ragged edge.
func _grime(dir: String, n: int) -> void:
	var noise := _seamless(D, 40 + n, 0.012, 5)
	var speck := _seamless(D, 50 + n, 0.08, 3)
	var grime: Color = kit.grime
	var bytes := PackedByteArray()
	bytes.resize(D * D * 4)
	for y in D:
		for x in D:
			var i := y * D + x
			var u := (x + 0.5) / D * 2.0 - 1.0
			var v := (y + 0.5) / D * 2.0 - 1.0
			var r := sqrt(u * u + v * v)
			var a := (1.0 - smoothstep(0.35, 0.95, r + (noise[i] - 0.5) * 0.7)) * (0.55 + 0.45 * speck[i])
			var o := i * 4
			bytes[o] = int(grime.r * 255.0)
			bytes[o + 1] = int(grime.g * 255.0)
			bytes[o + 2] = int(grime.b * 255.0)
			bytes[o + 3] = int(clampf(a * 1.15, 0.0, 1.0) * 255.0)
	_save(Image.create_from_data(D, D, false, Image.FORMAT_RGBA8, bytes), dir + "grime_%d_albedo.png" % n)

## A branching crack across the stones, fading out toward the decal edge.
func _crack(dir: String, n: int) -> void:
	var cells := _seamless(D, 60 + n, 0.012, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_DISTANCE2_SUB)
	var keep := _seamless(D, 70 + n, 0.01, 3)
	var height := PackedFloat32Array()
	height.resize(D * D)
	var bytes := PackedByteArray()
	bytes.resize(D * D * 4)
	for y in D:
		for x in D:
			var i := y * D + x
			var u := (x + 0.5) / D * 2.0 - 1.0
			var v := (y + 0.5) / D * 2.0 - 1.0
			var fade := 1.0 - smoothstep(0.45, 0.95, sqrt(u * u + v * v))
			var line := (1.0 - smoothstep(0.006, 0.03, cells[i])) * smoothstep(0.4, 0.52, keep[i]) * fade
			height[i] = -line
			var o := i * 4
			bytes[o] = 8
			bytes[o + 1] = 8
			bytes[o + 2] = 10
			bytes[o + 3] = int(clampf(line * 0.95, 0.0, 1.0) * 255.0)
	_save(Image.create_from_data(D, D, false, Image.FORMAT_RGBA8, bytes), dir + "crack_%d_albedo.png" % n)
	_save(_normals(height, D, 0.01, 1.5 / D, false), dir + "crack_%d_normal.png" % n)

## An engraved ring of glyphs around a sigil; the glyphs glow faintly.
func _rune(dir: String) -> void:
	var size := 1024
	_rng.seed = int(kit.seed) + 99
	var segs: Array[PackedVector2Array] = []  # [a, b] in -1..1 decal space
	var glow_segs: Array[PackedVector2Array] = []
	var slots := 18
	for s in slots:
		var ang := TAU * s / slots
		var tang := Vector2(-sin(ang), cos(ang))
		var rad := Vector2(cos(ang), sin(ang))
		var centre := rad * 0.705
		var strokes := _rng.randi_range(2, 3)
		for k in strokes:
			var kind := _rng.randi_range(0, 3)
			var a := Vector2.ZERO
			var b := Vector2.ZERO
			match kind:
				0:  # radial bar
					var off := _rng.randf_range(-0.035, 0.035)
					a = centre + tang * off - rad * 0.055
					b = centre + tang * off + rad * 0.055
				1:  # cross bar
					var off2 := _rng.randf_range(-0.045, 0.045)
					a = centre + rad * off2 - tang * 0.035
					b = centre + rad * off2 + tang * 0.035
				2:  # diagonal
					a = centre - rad * 0.05 - tang * 0.03
					b = centre + rad * 0.05 + tang * 0.03
				_:
					a = centre - rad * 0.05 + tang * 0.03
					b = centre + rad * 0.05 - tang * 0.03
			glow_segs.append(PackedVector2Array([a, b]))
	# Inner sigil: a triangle inside a ring, with a bar through it.
	var tri: Array[Vector2] = []
	for k in 3:
		var ang2 := TAU * k / 3.0 - PI / 2.0
		tri.append(Vector2(cos(ang2), sin(ang2)) * 0.36)
	for k in 3:
		glow_segs.append(PackedVector2Array([tri[k], tri[(k + 1) % 3]]))
	glow_segs.append(PackedVector2Array([Vector2(0, -0.36), Vector2(0, 0.18)]))
	segs.append_array(glow_segs)

	var height := PackedFloat32Array()
	height.resize(size * size)
	var bytes := PackedByteArray()
	bytes.resize(size * size * 4)
	var emit := PackedByteArray()
	emit.resize(size * size * 3)
	var glow: Color = kit.rune_glow
	var wear := _seamless(size, 80, 0.01, 4)
	var w := 0.011
	for y in size:
		for x in size:
			var i := y * size + x
			var p := Vector2((x + 0.5) / size * 2.0 - 1.0, (y + 0.5) / size * 2.0 - 1.0)
			var r := p.length()
			var d_ring := minf(absf(r - 0.9), minf(absf(r - 0.86), minf(absf(r - 0.55), absf(r - 0.48))))
			var d_glow := INF
			if r > 0.58 and r < 0.84 or r < 0.47:
				for sg in glow_segs:
					d_glow = minf(d_glow, _seg_dist(p, sg[0], sg[1]))
			var groove := 1.0 - smoothstep(w * 0.5, w, d_ring)
			var glyph := 1.0 - smoothstep(w * 0.5, w * 1.1, d_glow)
			var worn := smoothstep(0.25, 0.5, wear[i])
			var depth := maxf(groove, glyph) * (0.6 + 0.4 * worn)
			height[i] = -depth
			var inlay := (1.0 - smoothstep(0.9, 0.92, r)) * 0.12
			var a := maxf(depth * 0.9, inlay)
			var o := i * 4
			bytes[o] = int(lerpf(0.30, 0.02, depth) * 255.0)
			bytes[o + 1] = int(lerpf(0.31, 0.025, depth) * 255.0)
			bytes[o + 2] = int(lerpf(0.34, 0.04, depth) * 255.0)
			bytes[o + 3] = int(clampf(a, 0.0, 1.0) * 255.0)
			var e := glyph * (0.4 + 0.6 * worn)
			var q := i * 3
			emit[q] = int(glow.r * e * 255.0)
			emit[q + 1] = int(glow.g * e * 255.0)
			emit[q + 2] = int(glow.b * e * 255.0)
	_save(Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, bytes), dir + "rune_albedo.png")
	_save(_normals(height, size, 0.012, 4.0 / size, false), dir + "rune_normal.png")
	_save(Image.create_from_data(size, size, false, Image.FORMAT_RGB8, emit), dir + "rune_emission.png")

func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)
