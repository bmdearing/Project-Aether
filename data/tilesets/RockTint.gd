class_name RockTint
extends RefCounted
## Dresses the map rocks (assets/models/doodads/rocks/, built by
## tools/blender/build_rocks.py) in a map style's own stone: the colour of its
## cliffs, with its ground lying on top and banked round the foot. Only
## surfaces whose material is named "rock_stone" change. Materials are cached
## per rock and style, so copies still batch.

const SHADER := preload("res://shaders/rock.gdshader")
const MATERIAL_NAME := "rock_stone"

## Ground lying on upward faces, per family: snow settles, moss creeps, sand
## drifts; indoors nothing falls.
const COVER := {"snow": 0.75, "forest": 0.5, "wetland": 0.6, "desert": 0.28, "wilds": 0.3, "coast": 0.25, "deep": 0.0, "dungeon": 0.0, "pale": 0.1, "city": 0.1}
## Styles that break from their family.
const STYLE_COVER := {"coast_volcanic_island": 0.0, "coast_ocean": 0.35, "desert_dunes": 0.42, "snow_frozen_crypt": 0.4}
## The cliff sheets are painted for big shaded walls; lone rocks need lifting.
const BRIGHTNESS := {"deep": 1.5, "dungeon": 1.35, "snow": 1.45}
const DEFAULT_BRIGHTNESS := 1.3
## Blur the cliff sheet to about this many metres a texel, past its drawn cracks.
const BLUR_METRES := 0.45

static var _cache := {}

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
			if src and src.resource_name == MATERIAL_NAME:
				mi.set_surface_override_material(s, _material(src, style))
				changed += 1
	return changed

static func _material(src: BaseMaterial3D, style: MapTileset) -> ShaderMaterial:
	var key := "%s:%d" % [style.id, src.get_instance_id()]
	if _cache.has(key):
		return _cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("paint", src.albedo_texture)
	mat.set_shader_parameter("carving", src.normal_texture)
	mat.set_shader_parameter("stone", style.wall_albedo)
	mat.set_shader_parameter("stone_metres", style.wall_sheet_metres)
	if style.wall_albedo:
		var texels := style.wall_albedo.get_width() / style.wall_sheet_metres
		mat.set_shader_parameter("stone_blur", maxf(log(texels * BLUR_METRES) / log(2.0), 0.0))
	mat.set_shader_parameter("stone_tint", style.wall_tint)
	mat.set_shader_parameter("brightness", BRIGHTNESS.get(style.family, DEFAULT_BRIGHTNESS))
	mat.set_shader_parameter("ground", style.floor_albedo)
	mat.set_shader_parameter("ground_metres", style.floor_sheet_metres)
	mat.set_shader_parameter("ground_tint", style.floor_tint)
	mat.set_shader_parameter("cover", STYLE_COVER.get(style.id, COVER.get(style.family, 0.2)))
	if style.detail_normal:
		mat.set_shader_parameter("grit", style.detail_normal)
	else:
		mat.set_shader_parameter("grit_strength", 0.0)
	_cache[key] = mat
	return mat
