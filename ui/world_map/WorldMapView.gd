class_name WorldMapView
extends SubViewportContainer
## The World Map screen's 3D map: the campaign world's terrain built from
## data/world (heights, water, painted map colour) in its own 3D world, with
## GPU-placed forests, seen from an orbiting camera.
##
## Map space: one unit per map pixel, the map's centre at the origin, x east,
## z south, heights exaggerated (MAP_EXAG) so the relief reads from above.
## East and west wrap, so the terrain is drawn three times side by side.
##
## Controls: wheel zooms toward the cursor, left-drag pans, right-drag turns
## and tilts, WASD pans, a click without dragging is reported through `clicked`.

signal clicked(pixel: Vector2)

const MAP_TEX := "res://data/world/map.png"
## Secret land (tools/find_secret_islands.gd): drawn as sea, never warpable.
const SECRET_MASK := "res://data/world/secret_mask.bin"
const TERRAIN_SHADER := preload("res://shaders/world_map_terrain.gdshader")
const TREES_SHADER := preload("res://shaders/world_map_trees.gdshader")
const MAP_EXAG := 1.6
const MIN_DIST := 80.0
const MAX_DIST := 4200.0
const TREE_CELL := 5.0
const GIANT_CELL := 10.0
## Trees are drawn in tiles this many map pixels a side, so the ones off screen are skipped.
const FOREST_TILE := 250.0
const TREE_SIZE := 4.2
const GIANT_SIZE := 9.0
## Bridges are drawn bigger than life, like the roads.
const BRIDGE_MIN := 5.0
const BRIDGE_WIDE := 2.6
## Chance per tree cell and tree kind for each ground style (see the trees shader).
const FOREST := {
	"forest_plains": [0.3, 0], "forest_hills": [0.5, 0], "forest_river_valley": [0.12, 0],
	"forest_aspen": [0.6, 2], "snow_tundra": [0.05, 1], "snow_taiga": [0.7, 1],
	"snow_frostwood": [0.6, 1], "wilds_scrubland": [0.1, 4], "wilds_savannah": [0.07, 4],
	"desert_plateau": [0.02, 4], "desert_mesa": [0.02, 4], "desert_badlands": [0.02, 4],
	"wetland_jungle": [0.85, 3], "wetland_bayou": [0.5, 3],
}

## Greatwood forests: chance per giant cell and kind.
const GIANTS := {
	"forest_river_valley": [0.85, 5], "forest_hills": [0.12, 6], "forest_plains": [0.02, 6],
	"wetland_jungle": [0.35, 6], "wetland_bayou": [0.2, 6],
}

var world: WorldData
## Ground point the camera orbits, in map units.
var target := Vector3.ZERO
var dist := 900.0
var yaw := 0.0
## Added to the zoom-driven tilt by right-dragging up and down, in radians.
var tilt_bias := 0.0

var camera: Camera3D
var _viewport: SubViewport
var _sun: DirectionalLight3D
var _env: Environment
var _built := false
## The painted map on the CPU (RGB8), for painted_water().
var _pic: Image
## 255 on secret land and the ponds on it (L8, one byte per map pixel), or null.
var _secret: Image
var _terrain_mat: ShaderMaterial
var _tree_mats: Array[ShaderMaterial] = []
var _bridges: MultiMeshInstance3D
## Per cell size: one byte per cell, 1 where the painted map shows water.
var _wet_cells := {}
var _drag_button := MOUSE_BUTTON_NONE
var _drag_moved := 0.0
## Optional func(event) -> bool that sees mouse input first; true means it
## used the event (the node editor).
var input_hook := Callable()

func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_viewport)

## Builds the 3D scene once (the first time the map opens).
func build(w: WorldData) -> void:
	world = w
	if _built or world == null:
		return
	_built = true
	var px := Vector2(world.width, world.height)
	var map_tex: Texture2D = load(MAP_TEX)
	_pic = map_tex.get_image()
	if _pic.is_compressed():
		_pic.decompress()
	_pic.convert(Image.FORMAT_RGB8)
	_secret = _load_secret_mask()
	var secret_tex: Texture2D = ImageTexture.create_from_image(_secret) if _secret else null
	var terrain_mat := ShaderMaterial.new()
	_terrain_mat = terrain_mat
	terrain_mat.shader = TERRAIN_SHADER
	terrain_mat.set_shader_parameter("map_color", map_tex)
	terrain_mat.set_shader_parameter("map_paint", map_tex)
	terrain_mat.set_shader_parameter("map_secret", secret_tex)
	_share_world_params(terrain_mat)
	var plane := PlaneMesh.new()
	plane.size = px
	plane.subdivide_width = 799
	plane.subdivide_depth = 399
	plane.material = terrain_mat
	# Forests: MultiMeshes of identity transforms, one per tree shape; the shader places each tree.
	var forests: Array[Dictionary] = []
	for spec: Array in [[_cone_mesh(), TREE_CELL, TREE_SIZE, FOREST, [1]], [_round_mesh(), TREE_CELL, TREE_SIZE, FOREST, [0, 2, 3, 4]],
			[_giant_mesh(), GIANT_CELL, GIANT_SIZE, GIANTS, [5, 6]]]:
		var cell: float = spec[1]
		var tree_mat := ShaderMaterial.new()
		_tree_mats.append(tree_mat)
		tree_mat.shader = TREES_SHADER
		_share_world_params(tree_mat)
		tree_mat.set_shader_parameter("map_paint", map_tex)
		tree_mat.set_shader_parameter("map_secret", secret_tex)
		tree_mat.set_shader_parameter("cell", cell)
		tree_mat.set_shader_parameter("tree_size", spec[2])
		var density := PackedFloat32Array()
		var kinds := PackedInt32Array()
		density.resize(32)
		kinds.resize(32)
		for i in world.layer_styles.size():
			var f: Array = (spec[3] as Dictionary).get(world.layer_styles[i], [0.0, -1])
			density[i] = f[0] if (spec[4] as Array).has(f[1]) else 0.0
			kinds[i] = f[1]
		tree_mat.set_shader_parameter("layer_kind", kinds)
		forests.append(_grow(spec[0], cell, density))
	var map_box := AABB(Vector3(-px.x * 0.5, -200.0, -px.y * 0.5), Vector3(px.x, 800.0, px.y))
	for copy in [-1, 0, 1]:
		var t := MeshInstance3D.new()
		t.mesh = plane
		t.position.x = copy * px.x
		t.custom_aabb = map_box
		_viewport.add_child(t)
		for i in forests.size():
			for tile: Vector2i in forests[i]:
				var trees := MultiMeshInstance3D.new()
				trees.multimesh = forests[i][tile]
				trees.material_override = _tree_mats[i]
				trees.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				trees.position.x = copy * px.x
				trees.custom_aabb = AABB(Vector3(tile.x * FOREST_TILE - px.x * 0.5, -200.0, tile.y * FOREST_TILE - px.y * 0.5), Vector3(FOREST_TILE, 800.0, FOREST_TILE)).grow(20.0)
				_viewport.add_child(trees)
	# The sea beyond the north and south ice.
	var sea := MeshInstance3D.new()
	var sea_plane := PlaneMesh.new()
	sea_plane.size = Vector2(px.x * 4.0, px.y * 4.0)
	var sea_mat := StandardMaterial3D.new()
	sea_mat.albedo_color = Color(0.86, 0.9, 0.94)
	sea_mat.roughness = 0.9
	sea_plane.material = sea_mat
	sea.mesh = sea_plane
	sea.position.y = -2.0
	_viewport.add_child(sea)
	_sun = DirectionalLight3D.new()
	_sun.rotation = Vector3(deg_to_rad(-38.0), deg_to_rad(-135.0), 0.0)
	_sun.light_energy = 1.15
	_sun.light_color = Color(1.0, 0.96, 0.9)
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun.shadow_bias = 0.1
	_viewport.add_child(_sun)
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.45, 0.58, 0.74)
	sky_mat.sky_horizon_color = Color(0.78, 0.86, 0.92)
	sky_mat.ground_horizon_color = Color(0.78, 0.86, 0.92)
	sky_mat.ground_bottom_color = Color(0.6, 0.68, 0.76)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_energy = 0.55
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_light_color = Color(0.74, 0.83, 0.91)
	_env.fog_density = 1.0
	_env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = _env
	_viewport.add_child(we)
	camera = Camera3D.new()
	camera.fov = 45.0
	camera.near = 1.0
	camera.far = 20000.0
	_viewport.add_child(camera)
	set_road_mask(WorldRoads.load_mask(world))
	set_bridges(WorldRoadNet.get_net(world))
	_apply_camera()

func _share_world_params(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("map_height", world.height_tex)
	mat.set_shader_parameter("map_water", world.water_tex)
	mat.set_shader_parameter("map_surface", world.surface_tex)
	mat.set_shader_parameter("map_px", Vector2(world.width, world.height))
	mat.set_shader_parameter("map_mpp", world.mpp)
	mat.set_shader_parameter("map_exag", MAP_EXAG)

## The map's trees, 2 units tall with their base at the origin. Vertex colour:
## red = how lit the foliage is, green = 1 on the trunk.
static func _cone_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(0.7, 0.0, 0.0))
	const SIDES := 8
	for tier: Array in [[0.25, 0.62, 1.25], [0.85, 0.44, 1.95]]:
		var y0: float = tier[0]
		var r: float = tier[1]
		var apex := Vector3(0.0, tier[2], 0.0)
		for i in SIDES:
			var a0 := TAU * i / SIDES
			var a1 := TAU * (i + 1) / SIDES
			var a := Vector3(cos(a0) * r, y0, sin(a0) * r)
			var b := Vector3(cos(a1) * r, y0, sin(a1) * r)
			st.set_normal(Vector3(cos(a0), 0.7, sin(a0)).normalized())
			st.add_vertex(a)
			st.set_normal(Vector3(cos(a1), 0.7, sin(a1)).normalized())
			st.add_vertex(b)
			st.set_normal(Vector3.UP)
			st.add_vertex(apex)
	return st.commit()

static func _round_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_trunk(st, 0.09, 0.07, 0.7)
	_add_crown(st, Vector3(0.0, 1.2, 0.0), Vector3(0.68, 0.72, 0.68), 7)
	return st.commit()

## The greatwood: bare trunk, wide parasol.
static func _giant_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_trunk(st, 0.2, 0.09, 1.35)
	for k in 4:
		var a := TAU * k / 4.0
		_add_crown(st, Vector3(cos(a) * 0.52, 1.45 + 0.07 * (k % 2), sin(a) * 0.52), Vector3(0.48, 0.2, 0.48), 6)
	_add_crown(st, Vector3(0.0, 1.66, 0.0), Vector3(0.6, 0.26, 0.6), 7)
	return st.commit()

static func _add_trunk(st: SurfaceTool, r0: float, r1: float, h: float) -> void:
	st.set_color(Color(0.0, 1.0, 0.0))
	for i in 5:
		var a0 := TAU * i / 5.0
		var a1 := TAU * (i + 1) / 5.0
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		var quad := [[d0, d0 * r0], [d1, d1 * r0], [d1, d1 * r1 + Vector3.UP * h], [d0, d0 * r0], [d1, d1 * r1 + Vector3.UP * h], [d0, d0 * r1 + Vector3.UP * h]]
		for v: Array in quad:
			st.set_normal(v[0])
			st.add_vertex(v[1])

## A squashed low-poly ball.
static func _add_crown(st: SurfaceTool, c: Vector3, r: Vector3, sides: int) -> void:
	var rows := [Vector2(0.0, -0.75), Vector2(0.92, -0.35), Vector2(0.8, 0.5), Vector2(0.0, 1.0)]
	for k in rows.size() - 1:
		for i in sides:
			var quad: Array[Vector3] = []
			for v: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, k + 1), Vector2i(i, k), Vector2i(i + 1, k + 1), Vector2i(i, k + 1)]:
				var a := TAU * (v.x + 0.5 * (v.y % 2)) / sides
				quad.append(Vector3(cos(a) * rows[v.y].x, rows[v.y].y, sin(a) * rows[v.y].x))
			for t in 2:
				if quad[t * 3].is_equal_approx(quad[t * 3 + 1]) or quad[t * 3 + 1].is_equal_approx(quad[t * 3 + 2]) or quad[t * 3].is_equal_approx(quad[t * 3 + 2]):
					continue
				for m in 3:
					var q := quad[t * 3 + m]
					st.set_color(Color(clampf(0.5 + 0.5 * q.y, 0.0, 1.0), 0.0, 0.0))
					st.set_normal(Vector3(q.x, q.y + 0.35, q.z).normalized())
					st.add_vertex(c + q * r)

## The trees of one shape, a MultiMesh per tile: a cell grows one by its ground
## layer's chance. The shader finds the exact spot from the cell.
func _grow(mesh: Mesh, cell: float, density: PackedFloat32Array) -> Dictionary:
	var surf := world.surface.get_data()
	var bufs := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var cols := int(world.width / cell)
	for y in int(world.height / cell):
		var row := int((y + 0.5) * cell) * world.width
		var ty := int(y * cell / FOREST_TILE)
		for x in cols:
			var at := (row + int((x + 0.5) * cell)) * 4
			# Neighbouring ground may grow something else: the middle of the cell decides.
			if rng.randf() >= density[surf[at]] or surf[at + 1] > 115:
				continue
			var tile := Vector2i(int(x * cell / FOREST_TILE), ty)
			if not bufs.has(tile):
				bufs[tile] = []
			(bufs[tile] as Array).append(Vector2(x, y))
	var out := {}
	for tile: Vector2i in bufs:
		var cells: Array = bufs[tile]
		var buf := PackedFloat32Array()
		for c: Vector2 in cells:
			buf.append_array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, c.x, c.y, 0, 0])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = cells.size()
		mm.buffer = buf
		out[tile] = mm
	return out

## Centres the view on map pixel `pixel` at distance `d`.
func look_at_pixel(pixel: Vector2, d: float) -> void:
	target = Vector3(pixel.x - world.width * 0.5, 0.0, pixel.y - world.height * 0.5)
	dist = clampf(d, MIN_DIST, MAX_DIST)
	_apply_camera()

## Adds a 3D node to the map's own scene.
func add_overlay(node: Node3D) -> void:
	_viewport.add_child(node)

## Paints roads into the ground and clears trees along them (WorldRoads mask).
func set_road_mask(mask: PackedByteArray) -> void:
	if _terrain_mat == null or mask.is_empty():
		return
	var tex := ImageTexture.create_from_image(Image.create_from_data(world.width, world.height, false, Image.FORMAT_L8, mask))
	_terrain_mat.set_shader_parameter("map_roads", tex)
	for mat in _tree_mats:
		mat.set_shader_parameter("map_roads", tex)

## A bridge wherever a road crosses water.
func set_bridges(net: WorldRoadNet) -> void:
	if _terrain_mat == null:
		return
	if _bridges == null:
		_bridges = MultiMeshInstance3D.new()
		var scene: Node = (load("res://assets/models/doodads/bridges/map_bridge.glb") as PackedScene).instantiate()
		var src: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = src.mesh
		scene.free()
		_bridges.multimesh = mm
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.roughness = 0.9
		_bridges.material_override = paint
		_viewport.add_child(_bridges)
	var n := net.bridges.size()
	_bridges.multimesh.instance_count = n * 3
	for i in n:
		var b := net.bridges[i]
		var pa := world.to_pixel(Vector3(b.a.x, 0.0, b.a.y))
		var pb := world.to_pixel(Vector3(b.b.x, 0.0, b.b.y))
		var along := pb - pa
		var length := maxf(along.length() + 2.0, BRIDGE_MIN)
		var dir := along.normalized()
		var mid := (pa + pb) * 0.5
		var y := maxf(_surface_units(mid), (_surface_units(mid - dir * length * 0.5) + _surface_units(mid + dir * length * 0.5)) * 0.5)
		var x_axis := Vector3(dir.x, 0.0, dir.y)
		for copy in 3:
			_bridges.multimesh.set_instance_transform(i * 3 + copy, Transform3D(
				Basis(x_axis * length, Vector3.UP * BRIDGE_MIN * 1.1, x_axis.cross(Vector3.UP) * BRIDGE_WIDE),
				Vector3(mid.x + world.width * (copy - 1.5), y + 0.1, mid.y - world.height * 0.5)))

## Map pixel of a map-space point, and back.
func to_pixel(p: Vector3) -> Vector2:
	return Vector2(fposmod(p.x + world.width * 0.5, world.width), p.z + world.height * 0.5)

func to_map(pixel: Vector2) -> Vector3:
	var x := pixel.x - world.width * 0.5
	var z := pixel.y - world.height * 0.5
	return Vector3(x, _surface_units(pixel), z)

func _surface_units(pixel: Vector2) -> float:
	var g := world.coarse_ground_px(pixel)
	var w := world.coarse_water_px(pixel)
	if secret_at(pixel):
		return 0.0
	return maxf(g, w) / world.mpp * MAP_EXAG

func _load_secret_mask() -> Image:
	var packed := FileAccess.get_file_as_bytes(SECRET_MASK)
	if packed.is_empty():
		return null
	var raw := packed.decompress(world.width * world.height, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != world.width * world.height:
		push_warning("WorldMapView: secret_mask.bin doesn't match the world; run tools/find_secret_islands.gd")
		return null
	return Image.create_from_data(world.width, world.height, false, Image.FORMAT_L8, raw)

## Secret land (dry in the height data, painted as sea; listed in
## data/world/secret_islands.json) and the ponds on secret islands.
func secret_at(pixel: Vector2) -> bool:
	if _secret == null:
		return false
	return _secret.get_pixel(posmod(int(pixel.x), world.width), clampi(int(pixel.y), 0, world.height - 1)).r > 0.5

## True where this map shows water: the painted map's water, which includes
## secret land. Hover reads it as deep water and clicks there don't warp.
## Keep in step with map_painted_water() in shaders/world_map_common.gdshaderinc.
func painted_water(pixel: Vector2) -> bool:
	if secret_at(pixel):
		return true
	if _pic == null:
		return false
	var x := posmod(int(pixel.x * _pic.get_width() / world.width), _pic.get_width())
	var y := clampi(int(pixel.y * _pic.get_height() / world.height), 0, _pic.get_height() - 1)
	var c := _pic.get_pixel(x, y)
	return painted_water_rgb(c.r8, c.g8, c.b8)

static func painted_water_rgb(r: int, g: int, b: int) -> bool:
	return b > r + 51 and b > g + 13

## Region tint on the terrain: the mask (R8, one byte per cell), colours by
## index (256 x 1) and how strongly to tint (0 hides it).
func set_regions(mask: Texture2D, palette: Texture2D, tint: float) -> void:
	if _terrain_mat == null:
		return
	_terrain_mat.set_shader_parameter("map_region", mask)
	_terrain_mat.set_shader_parameter("region_palette", palette)
	_terrain_mat.set_shader_parameter("region_tint", tint)

## painted_water() per `cell` x `cell` block (sampled at its middle), for
## region fills and faction territory. Built once per cell size.
func wet_cells(cell: int, cw: int, ch: int) -> PackedByteArray:
	var have: PackedByteArray = _wet_cells.get(cell, PackedByteArray())
	if have.size() == cw * ch:
		return have
	var out := PackedByteArray()
	out.resize(cw * ch)
	for y in ch:
		for x in cw:
			out[y * cw + x] = 1 if painted_water(Vector2((x + 0.5) * cell, (y + 0.5) * cell)) else 0
	_wet_cells[cell] = out
	return out

## Tilt from straight ahead: shallow up close, steeper zoomed out.
func pitch() -> float:
	var t := inverse_lerp(log(MIN_DIST), log(MAX_DIST), log(dist))
	return clampf(lerpf(deg_to_rad(34.0), deg_to_rad(68.0), t) + tilt_bias, deg_to_rad(20.0), deg_to_rad(85.0))

func _apply_camera() -> void:
	if camera == null:
		return
	target.x = wrapf(target.x, -world.width * 0.5, world.width * 0.5)
	# Keep everything on screen between the poles: zoom in if the view is taller
	# than the map, otherwise slide the target until no edge shows past the ice.
	var half := world.height * 0.5
	target.z = clampf(target.z, -half, half)
	_place()
	var span := _footprint_z()
	if span.y - span.x > half * 2.0:
		var lo := MIN_DIST
		var hi := dist
		for i in 12:
			dist = (lo + hi) * 0.5
			_place()
			span = _footprint_z()
			if span.y - span.x <= half * 2.0:
				lo = dist
			else:
				hi = dist
		dist = lo
	for i in 4:
		_place()
		var fz := _footprint_z()
		var shift := 0.0
		if fz.x < -half:
			shift = -half - fz.x
		elif fz.y > half:
			shift = half - fz.y
		if absf(shift) < 0.05:
			break
		target.z += shift
	_place()
	_sun.directional_shadow_max_distance = dist * 2.2
	_env.fog_depth_begin = dist * 1.4
	_env.fog_depth_end = dist * 5.0

func _place() -> void:
	target.y = _surface_units(to_pixel(target))
	var p := pitch()
	var back := Vector3(sin(yaw) * cos(p), sin(p), cos(yaw) * cos(p))
	camera.position = target + back * dist
	camera.look_at(target, Vector3.UP)

## North-south extent (min z, max z) of the ground the camera sees: screen-edge
## rays hit against sea level, capped where a ray runs out toward the horizon.
func _footprint_z() -> Vector2:
	var vs := Vector2(_viewport.size)
	var cap := dist * 6.0
	var lo := INF
	var hi := -INF
	for k in 12:
		var f := k / 12.0 * 4.0
		var side := int(f)
		var u := f - side
		var pt: Vector2 = [Vector2(u, 0.0), Vector2(1.0, u), Vector2(1.0 - u, 1.0), Vector2(0.0, 1.0 - u)][side] * vs
		var o := camera.project_ray_origin(pt)
		var d := camera.project_ray_normal(pt)
		var t := cap
		if d.y < -0.0001:
			t = minf(o.y / -d.y, cap)
		var hit := o + d * t
		lo = minf(lo, hit.z)
		hi = maxf(hi, hit.z)
	return Vector2(lo, hi)

## The map pixel under a point of this control, or Vector2.INF for none (sky).
func pick(local: Vector2) -> Vector2:
	if camera == null:
		return Vector2.INF
	var o := camera.project_ray_origin(local)
	var d := camera.project_ray_normal(local)
	if d.y >= -0.001:
		return Vector2.INF
	# March down from the highest the ground can be to sea level, then refine.
	var top := 9000.0 / world.mpp * MAP_EXAG
	var t0 := maxf(0.0, (o.y - top) / -d.y)
	var t1 := (o.y + 5.0) / -d.y
	var step := maxf(0.5, dist * 0.003)
	var prev := t0
	var t := t0
	while t <= t1:
		var q := o + d * t
		if q.z < -world.height * 0.5 or q.z > world.height * 0.5:
			prev = t
			t += step
			continue
		if q.y <= _surface_units(to_pixel(q)):
			var lo := prev
			var hi := t
			for i in 12:
				var mid := (lo + hi) * 0.5
				var m := o + d * mid
				if m.y <= _surface_units(to_pixel(m)):
					hi = mid
				else:
					lo = mid
			return to_pixel(o + d * hi)
		prev = t
		t += step
	return Vector2.INF

## Screen position of map pixel `pixel` in this control, or Vector2.INF when behind the camera.
func screen_of(pixel: Vector2) -> Vector2:
	if camera == null:
		return Vector2.INF
	var p := to_map(pixel)
	# The copy of the point nearest the camera (east-west wrap).
	p.x += roundf((camera.position.x - p.x) / world.width) * world.width
	if camera.is_position_behind(p):
		return Vector2.INF
	return camera.unproject_position(p)

func _process(delta: float) -> void:
	if not is_visible_in_tree() or camera == null:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return
	var move := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W): move.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S): move.y += 1.0
	if Input.is_physical_key_pressed(KEY_A): move.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D): move.x += 1.0
	if move != Vector2.ZERO:
		_pan(move.normalized() * delta * dist * 0.9)

## Moves the target along the ground by `by` (x right, y toward the camera's back).
func _pan(by: Vector2) -> void:
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	target += right * by.x + fwd * by.y
	_apply_camera()

func _units_per_pixel() -> float:
	return 2.0 * dist * tan(deg_to_rad(camera.fov) * 0.5) / maxf(size.y, 1.0)

func _gui_input(event: InputEvent) -> void:
	if camera == null:
		return
	if input_hook.is_valid() and input_hook.call(event):
		accept_event()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mb.pressed:
				var nd := clampf(dist * (1.0 / 1.18 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.18), MIN_DIST, MAX_DIST)
				# Zoom toward the point under the cursor.
				var under := pick(mb.position)
				if under != Vector2.INF and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
					var aim := to_map(under)
					aim.x += roundf((target.x - aim.x) / world.width) * world.width
					target = target.lerp(aim, 1.0 - nd / dist)
				dist = nd
				_apply_camera()
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				_drag_button = mb.button_index
				_drag_moved = 0.0
			elif mb.button_index == _drag_button:
				if _drag_button == MOUSE_BUTTON_LEFT and _drag_moved < 6.0:
					var px := pick(mb.position)
					if px != Vector2.INF:
						clicked.emit(px)
				_drag_button = MOUSE_BUTTON_NONE
			accept_event()
	elif event is InputEventMouseMotion and _drag_button != MOUSE_BUTTON_NONE:
		var mm := event as InputEventMouseMotion
		_drag_moved += mm.relative.length()
		if _drag_button == MOUSE_BUTTON_LEFT:
			var k := _units_per_pixel()
			_pan(Vector2(-mm.relative.x * k, -mm.relative.y * k / maxf(sin(pitch()), 0.3)))
		else:
			yaw -= mm.relative.x * 0.006
			tilt_bias = clampf(tilt_bias + mm.relative.y * 0.004, deg_to_rad(-20.0), deg_to_rad(25.0))
			_apply_camera()
		accept_event()
