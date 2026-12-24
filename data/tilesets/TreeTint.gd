class_name TreeTint
extends RefCounted
## Recolours grove flora doodads with a TreePalette. Only materials named "tree_*"
## (build_trees.py) are touched, matched by part: leaf, frond, grass, flower, bark, moss.
## Others (tree_cap, tree_stem, tree_cactus) keep their baked colours.
## Materials are cached per palette so every tree using it shares them and still batches.

const SHADER := preload("res://shaders/tree_recolor.gdshader")
const SHADER_2S := preload("res://shaders/tree_recolor_2s.gdshader")
const SHADER_LEAVES := preload("res://shaders/tree_leaves.gdshader")

## Leaf sheet per crown material (tools/blender/leaf_textures.py). Leaves not
## listed here (lilypads) are plain solid surfaces.
const LEAVES := {"leaf_broad": "broad", "leaf_ashen": "ashen", "leaf_acacia": "acacia", "leaf_bush": "bush",
	"leaf_pine": "pine", "frond": "frond"}
const LEAF_DIR := "res://assets/textures/leaves/"

## Sway per part, metres per metre of height (grass moves most, trunks not at all).
const SWAY := {"leaf": 0.006, "frond": 0.02, "grass": 0.06, "flower": 0.06, "moss": 0.012}

## Per bark material: [sheet (tools/blender/bark_textures.py), how much moss it takes].
const BARK := {"broad": ["furrowed", 1.0], "ashen": ["gnarled", 1.0], "pine": ["plated", 0.8],
	"palm": ["palm", 0.55], "dead": ["weathered", 0.5]}
## Moss at the foot climbs this far on logs and stumps (materials ending in _log), or they turn all green.
const LOG_GROWTH_HEIGHT := 0.35
const BARK_DIR := "res://assets/textures/bark/"

static var _cache := {}

## Apply palette to every tree surface under root. Returns how many surfaces changed.
static func apply(root: Node, palette: TreePalette) -> int:
	var changed := 0
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s)
			var mat := material_for(palette, src.resource_name if src else "")
			if mat:
				mi.set_surface_override_material(s, mat)
				changed += 1
	return changed

## Put the trees back to their baked colours.
static func clear(root: Node) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh:
			for s in mi.mesh.get_surface_count():
				mi.set_surface_override_material(s, null)

static func material_for(palette: TreePalette, source_name: String) -> ShaderMaterial:
	var name := source_name.to_lower()
	if not name.begins_with("tree_"):
		return null
	var part := ""
	if name.contains("moss"):
		part = "moss"
	elif name.contains("frond"):
		part = "frond"
	elif name.contains("grass"):
		part = "grass"
	elif name.contains("flower"):
		part = "flower"
	elif name.contains("leaf"):
		part = "leaf"
	elif name.contains("bark"):
		part = "bark"
	if part == "":
		return null
	var bark_kind := ""
	if part == "bark":
		for k: String in BARK:
			if name.contains("bark_" + k):
				bark_kind = k
	var sheet_name := ""
	for k: String in LEAVES:
		if name.contains(k):
			sheet_name = LEAVES[k]
	var fallen := part == "bark" and name.contains("_log")
	var key := "%d:%s:%s%s%s" % [palette.get_instance_id(), part, bark_kind, sheet_name, ":log" if fallen else ""]
	if _cache.has(key):
		return _cache[key]
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_2S if part in ["frond", "grass", "flower"] else SHADER
	mat.set_shader_parameter("sway", SWAY.get(part, 0.0) * palette.wind)
	if part == "flower":
		var f := palette.flower_color
		_set_ramp(mat, f.darkened(0.6), f.darkened(0.15), f.lightened(0.25), 0.9)
		mat.set_shader_parameter("accent_amount", 0.0)
		mat.set_shader_parameter("rim", 0.0)
	elif part == "moss":
		_set_ramp(mat, palette.moss_shadow, palette.moss_shadow.lerp(palette.moss_light, 0.5), palette.moss_light, 0.32)
		mat.set_shader_parameter("accent_amount", 0.0)
		mat.set_shader_parameter("rim", 0.0)
	elif part == "bark":
		_set_ramp(mat, palette.bark_shadow, palette.bark_mid, palette.bark_light, palette.bark_value_top)
		mat.set_shader_parameter("accent_amount", 0.0)
		mat.set_shader_parameter("rim", 0.0)
		mat.set_shader_parameter("roughness_value", 0.95)
		if bark_kind != "":
			var sheet: Array = BARK[bark_kind]
			mat.set_shader_parameter("use_bark", true)
			mat.set_shader_parameter("bark_paint", load(BARK_DIR + sheet[0] + "_paint.png"))
			mat.set_shader_parameter("bark_normal", load(BARK_DIR + sheet[0] + "_normal.png"))
			mat.set_shader_parameter("growth", palette.bark_growth * float(sheet[1]))
			if fallen:
				mat.set_shader_parameter("growth_height", LOG_GROWTH_HEIGHT)
			mat.set_shader_parameter("growth_color", palette.moss_shadow.lerp(palette.moss_light, 0.6))
	else:
		_set_ramp(mat, palette.foliage_shadow, palette.foliage_mid, palette.foliage_light, palette.foliage_value_top)
		mat.set_shader_parameter("accent_color", palette.foliage_accent)
		mat.set_shader_parameter("accent_amount", palette.accent_amount)
		mat.set_shader_parameter("rim", palette.rim)
		mat.set_shader_parameter("rim_color", palette.rim_color)
		mat.set_shader_parameter("through_light", palette.through_light)
		mat.set_shader_parameter("roughness_value", 0.85)
		if sheet_name != "":
			mat.shader = SHADER_LEAVES
			mat.set_shader_parameter("leaf_sheet", load(LEAF_DIR + sheet_name + ".png"))
			mat.set_shader_parameter("warm_color", palette.foliage_warm)
			mat.set_shader_parameter("cool_color", palette.foliage_cool)
			mat.set_shader_parameter("hue_variety", palette.hue_variety)
			mat.set_shader_parameter("edge_fade", 0.0 if sheet_name in ["pine", "frond"] else 1.0)
			mat.set_shader_parameter("flutter", 0.03 * palette.wind)
	mat.set_shader_parameter("bands", float(palette.bands))
	mat.set_shader_parameter("instance_value_jitter", palette.instance_value_jitter)
	_cache[key] = mat
	return mat

static func _set_ramp(mat: ShaderMaterial, shadow: Color, mid: Color, light: Color, top: float) -> void:
	mat.set_shader_parameter("shadow_color", shadow)
	mat.set_shader_parameter("mid_color", mid)
	mat.set_shader_parameter("light_color", light)
	mat.set_shader_parameter("value_top", top)
