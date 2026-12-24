class_name WorldClipmap
extends Node3D
## Draws the Campaign world's ground and water as nested square grids around the
## camera (a geometry clipmap): level k has spacing BASE * 2^k and covers GRID
## cells a side, so the whole world out to the horizon costs a fixed few hundred
## thousand vertices. Heights come from the shaders (world_height.gdshaderinc);
## this node only builds the grids once and moves them as the camera moves.

const TERRAIN_SHADER := preload("res://shaders/world_terrain.gdshader")
const WATER_SHADER := preload("res://shaders/world_water.gdshader")

const LEVELS := 8
const GRID := 192          ## cells a side per terrain level (a multiple of 8)
const BASE := 1.0          ## metres between vertices in the finest level
const WATER_GRID := 96
const WATER_BASE := 2.0
const MORPH_CELLS := 24    ## outer band of each level that morphs to the next

var world: WorldData
var _terrain: Array[MeshInstance3D] = []
var _water: Array[MeshInstance3D] = []
var _centres: Array[Vector2] = []
var _wcentres: Array[Vector2] = []
var _offset := Vector2.ZERO
var _pads_from := Vector2(INF, INF)
var _town: TownGround
## Other materials that stand on this ground (WorldGrass): they get the same maps,
## offset, levelled spots, town and roads. Add them before setup().
var riders: Array[ShaderMaterial] = []

func setup(data: WorldData, albedo: Texture2DArray, normal: Texture2DArray, layer_params: Dictionary) -> void:
	world = data
	for mat in riders:
		_world_params(mat)
		mat.set_shader_parameter("world_surface", data.surface_tex)
	for k in LEVELS:
		var s := BASE * pow(2.0, k)
		var mesh := _grid_mesh(GRID, s, 0.0 if k == 0 else (GRID / 4.0 - 1.0) * s)
		var mat := ShaderMaterial.new()
		mat.shader = TERRAIN_SHADER
		_world_params(mat)
		mat.set_shader_parameter("world_surface", data.surface_tex)
		mat.set_shader_parameter("ground_albedo", albedo)
		mat.set_shader_parameter("ground_normal", normal)
		for key in layer_params:
			mat.set_shader_parameter(key, layer_params[key])
		mat.set_shader_parameter("spacing", s)
		mat.set_shader_parameter("level_half", GRID * 0.5 * s)
		var last := k == LEVELS - 1
		mat.set_shader_parameter("morph_start", GRID * 4.0 * s if last else (GRID * 0.5 - MORPH_CELLS) * s)
		mat.set_shader_parameter("has_inner", k > 0)
		mat.set_shader_parameter("inner_half", GRID * 0.5 * s * 0.5)
		_terrain.append(_instance(mesh, mat, GRID * 0.5 * s, "Terrain%d" % k, true))
		_centres.append(Vector2(INF, INF))
	for k in LEVELS:
		var s := WATER_BASE * pow(2.0, k)
		var mesh := _grid_mesh(WATER_GRID, s, 0.0 if k == 0 else (WATER_GRID / 4.0 - 1.0) * s)
		var mat := ShaderMaterial.new()
		mat.shader = WATER_SHADER
		mat.render_priority = -2   # under the mist (SwampAir), which is under everything else see-through
		_world_params(mat)
		mat.set_shader_parameter("world_surface", data.surface_tex)
		mat.set_shader_parameter("spacing", s)
		mat.set_shader_parameter("level_half", WATER_GRID * 0.5 * s)
		var last := k == LEVELS - 1
		mat.set_shader_parameter("morph_start", WATER_GRID * 4.0 * s if last else (WATER_GRID * 0.5 - MORPH_CELLS / 2.0) * s)
		mat.set_shader_parameter("has_inner", k > 0)
		mat.set_shader_parameter("inner_half", WATER_GRID * 0.5 * s * 0.5)
		_water.append(_instance(mesh, mat, WATER_GRID * 0.5 * s, "Water%d" % k, false))
		_wcentres.append(Vector2(INF, INF))

## Floating origin: what local (0, 0) is in world metres. Texture UVs use it
## wrapped to TEX_PERIOD, a whole number of every sheet size.
const TEX_PERIOD := 4000.0

func set_offset(offset: Vector2) -> void:
	_offset = offset
	var tex := Vector2(fposmod(offset.x, TEX_PERIOD), fposmod(offset.y, TEX_PERIOD))
	for mat in _all_materials():
		mat.set_shader_parameter("world_offset", offset)
		mat.set_shader_parameter("tex_offset", tex)

## Roads worn into the ground (WorldRoadNet) and the far forest tint per ground layer.
func set_roads(net: WorldRoadNet) -> void:
	_pads_from = Vector2(INF, INF)     # the banks may have moved
	var tex := net.textures()
	var sheet := MapTileset.load_style(WorldGround.ROCK_STYLE)
	for mat in _materials(_terrain) + riders:
		mat.set_shader_parameter("road_index", tex[0])
		mat.set_shader_parameter("road_segments", tex[1])
		mat.set_shader_parameter("road_albedo", sheet.patch_albedo)
		mat.set_shader_parameter("road_normal", sheet.patch_normal)
		mat.set_shader_parameter("road_half", WorldRoadNet.HALF_WIDTH)
		mat.set_shader_parameter("has_roads", not net.segments.is_empty())

func _materials(levels: Array[MeshInstance3D]) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for mi in levels:
		out.append(mi.material_override)
	return out

## Everything that stands on or in this ground.
func _all_materials() -> Array[ShaderMaterial]:
	return _materials(_terrain) + _materials(_water) + riders

func set_forest(tints: Array[Vector4], far: float) -> void:
	for mi in _terrain:
		var mat := mi.material_override as ShaderMaterial
		mat.set_shader_parameter("layer_forest", tints)
		mat.set_shader_parameter("forest_far", far)

## Cave mouths cut out of the ground: CaveSystem.hole() dictionaries in local
## coordinates (World converts them). The nearest MAX_HOLES win.
const MAX_HOLES := 8

func set_holes(holes: Array, near: Vector3) -> void:
	var sorted := holes.duplicate()
	sorted.sort_custom(func(x, y): return (x["a"] as Vector3).distance_squared_to(near) < (y["a"] as Vector3).distance_squared_to(near))
	var ha := PackedVector4Array()
	var hb := PackedVector4Array()
	var hf := PackedVector2Array()
	for i in MAX_HOLES:
		if i < sorted.size():
			var h: Dictionary = sorted[i]
			var a: Vector3 = h["a"]
			var b: Vector3 = h["b"]
			# A hair inside the cave wall, so the ground laps over its rim.
			ha.append(Vector4(a.x, a.y, a.z, float(h["r"]) - 0.15))
			hb.append(Vector4(b.x, b.y, b.z, 0.0))
			hf.append(Vector2(h["fa"], h["fb"]))
		else:
			ha.append(Vector4.ZERO)
			hb.append(Vector4(0.0, 0.0, 1.0, 0.0))
			hf.append(Vector2.ZERO)
	for mi in _terrain:
		var mat := mi.material_override as ShaderMaterial
		mat.set_shader_parameter("hole_count", mini(sorted.size(), MAX_HOLES))
		mat.set_shader_parameter("hole_a", ha)
		mat.set_shader_parameter("hole_b", hb)
		mat.set_shader_parameter("hole_floor", hf)

func _world_params(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("world_height", world.height_tex)
	mat.set_shader_parameter("world_water", world.water_tex)
	mat.set_shader_parameter("world_px", Vector2(world.width, world.height))
	mat.set_shader_parameter("world_mpp", world.mpp)

func _instance(mesh: ArrayMesh, mat: ShaderMaterial, half: float, node_name: String, shadows: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-half, -400.0, -half), Vector3(half * 2.0, 3000.0, half * 2.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## A flat n x n grid of cells `s` apart centred on the origin, without the cells
## that lie entirely inside the square of half-size `hole`.
static func _grid_mesh(n: int, s: float, hole: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	verts.resize((n + 1) * (n + 1))
	var half := n * 0.5
	for j in n + 1:
		for i in n + 1:
			verts[j * (n + 1) + i] = Vector3((i - half) * s, 0.0, (j - half) * s)
	var idx := PackedInt32Array()
	for j in n:
		for i in n:
			var x0 := (i - half) * s
			var z0 := (j - half) * s
			if hole > 0.0 and x0 >= -hole and x0 + s <= hole and z0 >= -hole and z0 + s <= hole:
				continue
			var a := j * (n + 1) + i
			var b := a + 1
			var c := a + n + 1
			var d := c + 1
			idx.append_array([a, b, c, b, d, c])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = idx
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or world == null:
		return
	follow(cam.global_position)

## Re-centres every level on `p` (each snapped to twice its own spacing).
func follow(p: Vector3) -> void:
	_pick_pads(Vector2(p.x, p.z) + _offset)
	_place(_terrain, _centres, BASE, GRID, p)
	_place(_water, _wcentres, WATER_BASE, WATER_GRID, p)

## Hands the shaders the levelled ground nearest `at` (world metres).
const MAX_PADS := 16
const PADS_STEP := 200.0
const TOWN_SEEN := 6000.0

func _pick_pads(at: Vector2) -> void:
	if at.distance_to(_pads_from) < PADS_STEP:
		return
	_pads_from = at
	var w := world.size_m().x
	_pick_town(at, w)
	var ids := range(world.pads.size())
	var far := func(i: int) -> float: return Vector2(wrapf(world.pads[i].x - at.x, -w * 0.5, w * 0.5), world.pads[i].y - at.y).length_squared()
	ids.sort_custom(func(a: int, b: int) -> bool: return far.call(a) < far.call(b))
	ids = ids.slice(0, MAX_PADS)
	ids.sort()     # the order WorldData.ground_at() lays them in
	var spots := PackedVector4Array()
	var tops := PackedFloat32Array()
	var slopes := PackedVector2Array()
	for i: int in ids:
		spots.append(world.pads[i])
		tops.append(world.pad_heights[i])
		slopes.append(world.pad_slopes[i])
	var n := ids.size()
	spots.resize(MAX_PADS)
	tops.resize(MAX_PADS)
	slopes.resize(MAX_PADS)
	for mat in _all_materials():
		mat.set_shader_parameter("pad_count", n)
		mat.set_shader_parameter("pad_at", spots)
		mat.set_shader_parameter("pad_height", tops)
		mat.set_shader_parameter("pad_slope", slopes)

## Hands the shaders the nearest town's ground, if it is near enough to see.
func _pick_town(at: Vector2, w: float) -> void:
	var best: TownGround = null
	var best_d := TOWN_SEEN
	for town in world.towns:
		var c := town.origin + Vector2(town.size) * 0.5
		var d := Vector2(wrapf(c.x - at.x, -w * 0.5, w * 0.5), c.y - at.y).length()
		if d < best_d:
			best_d = d
			best = town
	if best == _town:
		return
	_town = best
	for mat in _all_materials():
		mat.set_shader_parameter("farm_layer", world.layer_styles.find("wilds_savannah"))
		mat.set_shader_parameter("town_size", best.size if best else Vector2i.ZERO)
		if best:
			mat.set_shader_parameter("town_at", best.origin)
			mat.set_shader_parameter("town_ground", best.texture())
	if best:
		for mi in _terrain:
			var mat := mi.material_override as ShaderMaterial
			mat.set_shader_parameter("town_style", best.style_texture())
			for kind: String in ["albedo", "normal", "orm"]:
				mat.set_shader_parameter("paving_" + kind, load("res://assets/textures/paving/paving_%s.png" % kind))

func _place(levels: Array[MeshInstance3D], centres: Array[Vector2], base: float, grid: int, p: Vector3) -> void:
	for k in levels.size():
		var s := base * pow(2.0, k)
		var snap := s * 2.0
		var c := Vector2(floorf(p.x / snap) * snap, floorf(p.z / snap) * snap)
		if c == centres[k]:
			continue
		centres[k] = c
		levels[k].position = Vector3(c.x, 0.0, c.y)
		levels[k].material_override.set_shader_parameter("level_center", c)
	for k in range(1, levels.size()):
		var mat := levels[k].material_override as ShaderMaterial
		mat.set_shader_parameter("inner_center", centres[k - 1])
