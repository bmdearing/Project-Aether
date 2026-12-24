class_name RockTint
extends RefCounted
## Dresses the map rocks (assets/models/doodads/rocks/, built by
## tools/blender/build_rocks.py; ruins by build_ruins.py) in a map style's own stone: the colour of its
## cliffs, with its ground lying on top and banked round the foot. Only
## surfaces whose material is named "rock_stone" change. Materials are cached
## per rock and style, so copies still batch.
## Also dresses "rock_bone" (tools/blender/build_bones.py) in ivory, and the sheets
## in craters, geysers and cracks (rock_lava, rock_water, rock_aether, rock_pit), and
## "rock_ice" (tools/blender/build_ice.py), which is ice everywhere and only borrows the ground.

const SHADER := preload("res://shaders/rock.gdshader")
const MATERIAL_NAME := "rock_stone"
const BONE_NAME := "rock_bone"
const ICE_NAME := "rock_ice"
const ICE_SHADER := preload("res://shaders/ice.gdshader")
const POOL_SHADER := preload("res://shaders/rock_pool.gdshader")
const POOLS := {
	"rock_lava": {},
	"rock_water": {"deep_color": Color(0.02, 0.16, 0.2), "mid_color": Color(0.08, 0.42, 0.44), "hot_color": Color(0.14, 0.52, 0.52),
		"glow": 0.12, "crust": 0.2, "scale": 2.6, "speed": 0.12, "roughness_value": 0.12},
	"rock_aether": {"deep_color": Color(0.1, 0.03, 0.22), "mid_color": Color(0.42, 0.16, 0.95), "hot_color": Color(0.56, 0.32, 1.0),
		"glow": 0.95, "crust": 0.25, "scale": 3.0, "speed": 0.06, "rim_from_uv": false},
}

## Bone colour per family; sun-bleached where nothing else is said.
const BONE := {"snow": Color(0.6, 0.55, 0.46), "coast": Color(0.66, 0.6, 0.5), "dungeon": Color(0.6, 0.54, 0.44)}
## Bones hold less snow or sand than a rock does, or they vanish into it.
const BONE_COVER := 0.5
const DEFAULT_BONE := Color(0.78, 0.68, 0.52)

## Ground lying on upward faces, per family: snow settles, moss creeps, sand
## drifts; indoors nothing falls.
const COVER := {"snow": 0.75, "forest": 0.5, "wetland": 0.6, "desert": 0.28, "wilds": 0.3, "coast": 0.25, "deep": 0.0, "dungeon": 0.0, "pale": 0.1, "city": 0.1}
## Styles that break from their family.
const STYLE_COVER := {"coast_volcanic_island": 0.0, "coast_ocean": 0.35, "desert_dunes": 0.42, "snow_frozen_crypt": 0.4}
## The cliff sheets are painted for big shaded walls; lone rocks need lifting.
const BRIGHTNESS := {"deep": 1.5, "dungeon": 1.35, "snow": 1.45}
const DEFAULT_BRIGHTNESS := 1.3
## How much of the cliff sheet's fine drawing shows; dungeon sheets are brickwork, wrong on a boulder or a cut block.
const FINE := {"dungeon": 0.12}
const DEFAULT_FINE := 0.6
## Blur the cliff sheet to about this many metres a texel, past its drawn cracks.
const BLUR_METRES := 0.45

static var _cache := {}

## Forgets the materials (and the style sheets they hold); models in use keep theirs.
static func release() -> void:
	_cache.clear()

## Returns how many surfaces changed.
static func apply(root: Node, style: MapTileset) -> int:
	if style == null:
		return 0
	var changed := 0
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if src == null:
				continue
			var mat: Material = null
			if src.resource_name in [MATERIAL_NAME, BONE_NAME, ICE_NAME]:
				mat = _material(src, style)
			elif src.resource_name == "rock_pit" or POOLS.has(src.resource_name):
				mat = _pool(src.resource_name)
			if mat:
				mi.set_surface_override_material(s, mat)
				changed += 1
	return changed

static func _pool(kind: String) -> Material:
	if _cache.has(kind):
		return _cache[kind]
	if kind == "rock_pit":
		var dark := StandardMaterial3D.new()
		dark.albedo_color = Color(0.02, 0.015, 0.012)
		dark.roughness = 1.0
		dark.metallic_specular = 0.0
		_cache[kind] = dark
		return dark
	var mat := ShaderMaterial.new()
	mat.shader = POOL_SHADER
	var values: Dictionary = POOLS[kind]
	for key: String in values:
		mat.set_shader_parameter(key, values[key])
	_cache[kind] = mat
	return mat

static func _material(src: BaseMaterial3D, style: MapTileset) -> ShaderMaterial:
	var key := "%s:%d" % [style.id, src.get_instance_id()]
	if _cache.has(key):
		return _cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = ICE_SHADER if src.resource_name == ICE_NAME else SHADER
	mat.set_shader_parameter("paint", src.albedo_texture)
	mat.set_shader_parameter("carving", src.normal_texture)
	mat.set_shader_parameter("ground", style.floor_albedo)
	mat.set_shader_parameter("ground_metres", style.floor_sheet_metres)
	mat.set_shader_parameter("ground_tint", style.floor_tint)
	mat.set_shader_parameter("cover", STYLE_COVER.get(style.id, COVER.get(style.family, 0.2)))
	if src.resource_name == ICE_NAME:
		_cache[key] = mat
		return mat
	mat.set_shader_parameter("stone", style.wall_albedo)
	mat.set_shader_parameter("stone_metres", style.wall_sheet_metres)
	if style.wall_albedo:
		var texels := style.wall_albedo.get_width() / style.wall_sheet_metres
		mat.set_shader_parameter("stone_blur", maxf(log(texels * BLUR_METRES) / log(2.0), 0.0))
	mat.set_shader_parameter("stone_tint", style.wall_tint)
	mat.set_shader_parameter("brightness", BRIGHTNESS.get(style.family, DEFAULT_BRIGHTNESS))
	mat.set_shader_parameter("fine_amount", FINE.get(style.family, DEFAULT_FINE))
	if src.resource_name == BONE_NAME:
		var ivory: Color = BONE.get(style.family, DEFAULT_BONE)
		mat.set_shader_parameter("own_color", Color(ivory, 0.94))
		mat.set_shader_parameter("fine_amount", 0.0)
		mat.set_shader_parameter("cover", BONE_COVER * float(STYLE_COVER.get(style.id, COVER.get(style.family, 0.2))))
	if style.detail_normal:
		mat.set_shader_parameter("grit", style.detail_normal)
	else:
		mat.set_shader_parameter("grit_strength", 0.0)
	_cache[key] = mat
	return mat
