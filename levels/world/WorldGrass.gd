extends Node3D
## The open world's grass: a field of blades that follows the player, drawn
## wholly by world_grass.gdshader. The same few tile meshes stand in rings round
## the player and the shader finds each blade's ground, kind and colour from
## one small map of the ground near the player, which world_grass_field.gdshader
## draws from the terrain's own maps when the player crosses a tile.
##
## KINDS are the grasses (the shader has room for 20), MIXES what each ground layer grows. To add a grass,
## add a kind and name it in a mix.

const SHADER := preload("res://shaders/world_grass.gdshader")
const FIELD_SHADER := preload("res://shaders/world_grass_field.gdshader")
const TILE := 8.0
const TUFTS := 1280         ## a tile, close by
const BLADES := 6           ## a tuft
const TUFT_RADIUS := 0.2
## Rings of tiles: [tile middles this far out at most, share of the tufts, rows up
## the blade]. `standing()` in the shader thins to each share before its ring starts.
const LODS := [
	[34.0, 1.0, [0.0, 0.35, 0.75, 0.875, 1.0]],
	[64.0, 0.28, [0.0, 0.6, 0.875, 1.0]],
	[116.0, 0.087, [0.0, 0.875, 1.0]],
]
const REACH := 110.0
const FIELD := 256          ## metres and texels across the map of where grass stands
const MapAtmosphere := preload("res://levels/generated_map/MapAtmosphere.gd")
const MAX_CLEAR := 40
## Camps, dens and landmarks are bare this far from their middle at most.
const CLEAR_MOST := 14.0
const CLEAR_SEEN := 160.0

enum Head { NONE, SEED, BLOOM }

## height, width, arch (lean of the tip, of the height), spread of the tuft
## (1 = even cover, less = bunches); tip: its colour, alpha = how much of that
## over the ground's own colour; fill: share of a tuft's blades it uses.
## head: kind, width, share of blades carrying one, its two colours.
const KINDS := {
	"meadow": {"shape": [0.34, 0.018, 0.55, 1.5], "tip": Color(0.42, 0.62, 0.16, 0.45), "fill": 1.0},
	"lawn": {"shape": [0.17, 0.02, 0.5, 1.9], "tip": Color(0.36, 0.56, 0.14, 0.35), "fill": 1.0},
	"fescue": {"shape": [0.46, 0.011, 1.0, 1.0], "tip": Color(0.68, 0.7, 0.32, 0.6), "fill": 1.0},
	"timothy": {"shape": [0.62, 0.013, 0.35, 1.5], "tip": Color(0.5, 0.62, 0.22, 0.5), "fill": 0.9,
		"head": [Head.SEED, 0.010, 0.45, Color(0.74, 0.66, 0.36), Color(0.6, 0.5, 0.32)]},
	"daisies": {"shape": [0.36, 0.015, 0.4, 1.8], "tip": Color(0.4, 0.6, 0.18, 0.4), "fill": 0.9,
		"head": [Head.BLOOM, 0.032, 0.32, Color(0.95, 0.93, 0.84), Color(0.96, 0.78, 0.2)]},
	"cornflowers": {"shape": [0.42, 0.014, 0.4, 1.8], "tip": Color(0.36, 0.55, 0.22, 0.4), "fill": 0.9,
		"head": [Head.BLOOM, 0.03, 0.3, Color(0.25, 0.36, 0.86), Color(0.62, 0.4, 0.85)]},
	"clover": {"shape": [0.13, 0.034, 0.9, 1.9], "tip": Color(0.2, 0.46, 0.16, 0.6), "fill": 1.0,
		"head": [Head.BLOOM, 0.022, 0.14, Color(0.9, 0.62, 0.74), Color(0.94, 0.9, 0.88)]},
	"savannah": {"shape": [0.95, 0.017, 0.5, 1.0], "tip": Color(0.86, 0.69, 0.34, 0.65), "fill": 1.0,
		"head": [Head.SEED, 0.012, 0.35, Color(0.9, 0.76, 0.46), Color(0.72, 0.5, 0.3)]},
	"redgrass": {"shape": [0.6, 0.015, 0.7, 0.9], "tip": Color(0.72, 0.42, 0.22, 0.6), "fill": 1.0,
		"head": [Head.SEED, 0.010, 0.3, Color(0.75, 0.42, 0.3), Color(0.85, 0.65, 0.42)]},
	"bunchgrass": {"shape": [0.42, 0.014, 0.85, 0.65], "tip": Color(0.72, 0.64, 0.4, 0.6), "fill": 1.0},
	"woodsedge": {"shape": [0.36, 0.026, 1.05, 0.9], "tip": Color(0.2, 0.4, 0.13, 0.5), "fill": 0.9},
	"moonblade": {"shape": [0.5, 0.02, 0.8, 0.9], "tip": Color(0.42, 0.34, 0.72, 0.7), "fill": 0.9,
		"head": [Head.BLOOM, 0.026, 0.16, Color(0.62, 0.84, 1.0), Color(0.78, 0.6, 1.0)]},
	"tussock": {"shape": [0.3, 0.013, 0.8, 0.7], "tip": Color(0.5, 0.5, 0.3, 0.9), "fill": 1.0},
	"pinegrass": {"shape": [0.34, 0.016, 0.9, 0.7], "tip": Color(0.2, 0.34, 0.2, 0.9), "fill": 1.0},
	"broadgrass": {"shape": [0.72, 0.034, 0.85, 1.0], "tip": Color(0.2, 0.52, 0.12, 0.55), "fill": 0.8},
	"marram": {"shape": [0.62, 0.012, 0.6, 0.7], "tip": Color(0.62, 0.68, 0.42, 0.7), "fill": 1.0},
	"rushes": {"shape": [1.05, 0.016, 0.22, 1.1], "tip": Color(0.36, 0.5, 0.2, 0.6), "fill": 0.75,
		"head": [Head.SEED, 0.014, 0.16, Color(0.2, 0.13, 0.08), Color(0.28, 0.19, 0.11)]},
}
const WET_KIND := "rushes"

## Per ground layer (WorldData.layer_styles): share of the ground covered, and up
## to four kinds with their weights.
const MIXES := {
	"forest_plains": [0.95, {"meadow": 1.0, "timothy": 0.6, "daisies": 0.5, "clover": 0.55}],
	"forest_hills": [0.85, {"woodsedge": 0.8, "meadow": 0.8, "fescue": 0.7, "cornflowers": 0.45}],
	"forest_river_valley": [0.9, {"woodsedge": 1.0, "lawn": 0.7, "moonblade": 0.7, "clover": 0.4}],
	"forest_aspen": [0.9, {"fescue": 1.0, "meadow": 0.7, "timothy": 0.5, "daisies": 0.4}],
	"snow_tundra": [0.45, {"tussock": 1.0, "fescue": 0.4}],
	"snow_taiga": [0.42, {"tussock": 1.0, "pinegrass": 0.8}],
	"snow_frostwood": [0.35, {"tussock": 1.0}],
	"wilds_scrubland": [0.45, {"bunchgrass": 1.0, "fescue": 0.4, "redgrass": 0.5}],
	"wilds_savannah": [0.85, {"savannah": 1.0, "redgrass": 0.65, "bunchgrass": 0.6}],
	"desert_plateau": [0.14, {"bunchgrass": 1.0}],
	"desert_mesa": [0.12, {"bunchgrass": 1.0, "redgrass": 0.5}],
	"desert_badlands": [0.1, {"bunchgrass": 1.0, "redgrass": 0.6}],
	"wetland_jungle": [0.95, {"broadgrass": 1.0, "woodsedge": 0.7, "clover": 0.5}],
	"wetland_bayou": [0.85, {"broadgrass": 0.6, "woodsedge": 0.8, "timothy": 0.5, "rushes": 0.55}],
	"coast_beach": [0.22, {"marram": 1.0}],
}

static var _meshes := {}   ## share of the tufts -> a mesh a ring

var world: WorldData
var flora: WorldFlora
var material := ShaderMaterial.new()        ## the blades
var field_material := ShaderMaterial.new()  ## the map under them; WorldClipmap feeds it the world's maps
var _field := SubViewport.new()
var _readers: Array[ShaderMaterial] = [material, field_material]
## Settings > Graphics > Grass: share of the tufts, and how far out they stand.
const QUALITY := {
	GraphicsOptions.Level.LOW: [0.4, 64.0],
	GraphicsOptions.Level.MEDIUM: [0.65, 90.0],
	GraphicsOptions.Level.HIGH: [1.0, REACH],
}
var _quality := -1
var _tiles: Array[MeshInstance3D] = []
var _tile := Vector2i(1 << 30, 1 << 30)
var _offset := Vector2i.ZERO

func setup(data: WorldData, near: WorldFlora, ground: Dictionary) -> void:
	world = data
	flora = near
	name = "Grass"
	material.shader = SHADER
	field_material.shader = FIELD_SHADER
	_field.size = Vector2i(FIELD, FIELD)
	_field.disable_3d = true
	_field.use_hdr_2d = true
	_field.transparent_bg = true
	_field.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var sheet := ColorRect.new()
	sheet.size = Vector2(FIELD, FIELD)
	sheet.material = field_material
	_field.add_child(sheet)
	add_child(_field)
	material.set_shader_parameter("field", _field.get_texture())
	material.set_shader_parameter("ground_albedo", ground["albedo"])
	for key in ["layer_slot", "layer_tint", "layer_metres"]:
		material.set_shader_parameter(key, ground["params"][key])
	_send_kinds()
	_plant()
	EventBus.settings_changed.connect(_plant)

## Stands the tiles as thick and as far out as the options ask.
func _plant() -> void:
	var level := GraphicsOptions.level("grass")
	if level == _quality:
		return
	_quality = level
	for mi in _tiles:
		mi.queue_free()
	_tiles.clear()
	if not QUALITY.has(level):
		return
	var density: float = QUALITY[level][0]
	var reach: float = QUALITY[level][1]
	material.set_shader_parameter("density", density)
	material.set_shader_parameter("reach", reach)
	if not _meshes.has(density):
		_meshes[density] = LODS.map(func(lod: Array) -> ArrayMesh: return _tile_mesh(lod[1] * density, lod[2]))
	var n := ceili(LODS[-1][0] / TILE)
	for z in range(-n, n + 1):
		for x in range(-n, n + 1):
			var d := Vector2(x, z).length() * TILE
			if d > reach + 6.0:
				continue
			for k in LODS.size():
				if d <= LODS[k][0]:
					_stand_tile(Vector3(x, 0, z) * TILE, _meshes[density][k])
					break

func _stand_tile(at: Vector3, mesh: Mesh) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = at
	mi.custom_aabb = AABB(Vector3(-1.5, -400.0, -1.5), Vector3(TILE + 3.0, 3000.0, TILE + 3.0))
	mi.layers = 1 << (MapAtmosphere.WEATHER_LAYER - 1)   # not on the minimap
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_tiles.append(mi)

func _send_kinds() -> void:
	var ids: Array = KINDS.keys()
	var sent := {"kind_shape": [], "kind_head": [], "kind_tip": [], "kind_head_a": [], "kind_head_b": []}
	for id: String in ids:
		var k: Dictionary = KINDS[id]
		var head: Array = k.get("head", [Head.NONE, 0.0, 0.0, Color.WHITE, Color.WHITE])
		sent.kind_shape.append(Vector4(k.shape[0], k.shape[1], k.shape[2], k.shape[3]))
		sent.kind_head.append(Vector4(head[0], head[1], head[2], k.fill))
		sent.kind_tip.append(_linear(k.tip))
		sent.kind_head_a.append(_linear(head[3]))
		sent.kind_head_b.append(_linear(head[4]))
	for key: String in sent:
		material.set_shader_parameter(key, PackedVector4Array(sent[key]))
	material.set_shader_parameter("wet_kind", ids.find(WET_KIND))
	var kinds := PackedVector4Array()
	var shares := PackedVector4Array()
	var covers := PackedFloat32Array()
	for i in WorldGround.MAX_LAYERS:
		var mix: Array = MIXES.get(world.layer_styles[i] if i < world.layer_styles.size() else "", [0.0, {}])
		var kv := Vector4.ZERO
		var sv := Vector4.ZERO
		var at := 0
		for id: String in mix[1]:
			kv[at] = ids.find(id)
			sv[at] = mix[1][id]
			at += 1
		kinds.append(kv)
		shares.append(sv)
		covers.append(mix[0])
	material.set_shader_parameter("layer_kinds", kinds)
	material.set_shader_parameter("layer_share", shares)
	field_material.set_shader_parameter("layer_cover", covers)

static func _linear(c: Color) -> Vector4:
	var l := c.srgb_to_linear()
	return Vector4(l.r, l.g, l.b, c.a)

## One tile's blades. Tufts follow a low-discrepancy sequence, so any first part of
## them covers the tile evenly.
static func _tile_mesh(share: float, rows: Array) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 0x6EA55
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var middles := PackedVector2Array()
	var rolls := PackedColorArray()
	var ranks := PackedFloat32Array()
	var idx := PackedInt32Array()
	for i in TUFTS:
		var mid := Vector2(fposmod(0.5 + i * 0.7548776662, 1.0), fposmod(0.5 + i * 0.5698402910, 1.0)) * TILE
		for b in BLADES:
			# Rolled for every tuft, so each ring's mesh holds the same blades.
			var a := rng.randf() * TAU
			var root := mid + Vector2(cos(a), sin(a)) * TUFT_RADIUS * sqrt(rng.randf())
			var roll := Color(rng.randf(), rng.randf(), rng.randf(), (b + 0.5) / BLADES)
			if i >= TUFTS * share:
				continue
			var first := verts.size()
			for r in rows.size():
				var tip := r == rows.size() - 1
				for s: float in ([0.0] if tip else [-1.0, 1.0]):
					verts.append(Vector3(root.x, rows[r], root.y))
					uvs.append(Vector2(s, rows[r]))
					middles.append(mid)
					rolls.append(roll)
					ranks.append(float(i) / TUFTS)
				if tip:
					idx.append_array([first + r * 2 - 2, first + r * 2 - 1, first + r * 2])
				elif r > 0:
					var q := first + r * 2
					idx.append_array([q - 2, q - 1, q, q - 1, q + 1, q])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = middles
	arrays[Mesh.ARRAY_COLOR] = rolls
	arrays[Mesh.ARRAY_CUSTOM0] = ranks
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh

func set_offset(o: Vector2i) -> void:
	_offset = o
	refresh()

## Another material that reads the map of the ground (SwampAir's mist).
func lend_field(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("field", _field.get_texture())
	_readers.append(mat)
	refresh()

## Draws the map again: the origin moved, or what stands on the ground changed.
func refresh() -> void:
	_tile = Vector2i(1 << 30, 1 << 30)

## `feet`: the player, in the scene. After WorldClipmap.follow(), whose levelled spots it draws.
func follow(feet: Vector3) -> void:
	material.set_shader_parameter("feet", feet)
	var tile := Vector2i(floori(feet.x / TILE), floori(feet.z / TILE))
	if tile == _tile:
		return
	_tile = tile
	position = Vector3(tile.x, 0.0, tile.y) * TILE
	var at := Vector2(tile) * TILE - Vector2.ONE * (FIELD - TILE) * 0.5
	var base := roundf(world.ground_at(feet.x + _offset.x, feet.z + _offset.y))
	for mat in _readers:
		mat.set_shader_parameter("field_at", at)
		mat.set_shader_parameter("base_height", base)
	material.set_shader_parameter("world_offset", Vector2(_offset))
	material.set_shader_parameter("tex_offset", Vector2(fposmod(_offset.x, WorldClipmap.TEX_PERIOD), fposmod(_offset.y, WorldClipmap.TEX_PERIOD)))
	_send_clearings(Vector2(feet.x, feet.z))
	_field.render_target_update_mode = SubViewport.UPDATE_ONCE

func _send_clearings(here: Vector2) -> void:
	var near: Array[Vector4] = []
	var w := world.size_m().x
	var all := flora._clearings
	if flora.wilds:
		all = all + flora.wilds.clearings(here + Vector2(_offset), CLEAR_SEEN)
	if flora.ruins:
		all = all + flora.ruins.bare_spots(here + Vector2(_offset), CLEAR_SEEN)
	all = all + flora.pools_near(here + Vector2(_offset), REACH)
	for c in all:
		var at := Vector2(wrapf(c.x - _offset.x, -w * 0.5, w * 0.5), c.y - _offset.y)
		if at.distance_to(here) < CLEAR_SEEN:
			near.append(Vector4(at.x, at.y, minf(c.z, CLEAR_MOST), 0.0))
	near.sort_custom(func(a: Vector4, b: Vector4) -> bool: return Vector2(a.x, a.y).distance_squared_to(here) < Vector2(b.x, b.y).distance_squared_to(here))
	field_material.set_shader_parameter("clear_count", mini(near.size(), MAX_CLEAR))
	near.resize(MAX_CLEAR)
	field_material.set_shader_parameter("clear_at", PackedVector4Array(near))
