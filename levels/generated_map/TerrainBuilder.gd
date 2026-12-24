extends RefCounted
class_name TerrainBuilder
## Geometry for the open MapLayouts (OPEN_FIELD, CANYON). Rooms stay in
## GeneratedMap itself. Everything is plain boxes/ellipsoids with the
## tileset's ground and wall materials, built into `map`.

const DUNE_MOUND_RADIUS := Vector2(4.0, 7.5)
const DUNE_MOUND_HEIGHT := Vector2(1.6, 3.2)   # full ellipsoid height; a quarter of it shows
const DUNE_MOUND_SINK := 0.25                   # fraction of height the centre sits below ground
const MOUNDS_PER_CELL := Vector2i(1, 3)
const RIDGE_RADIUS := 7.0
const RIDGE_HEIGHT := 10.0
const RIDGE_SPACING := 8.0
const BOUNDARY_WALL_HEIGHT := 14.0

const CLIFF_STEP := 3.2
const CLIFF_LENGTH := Vector2(4.0, 5.5)
const CLIFF_DEPTH := Vector2(2.5, 4.0)
const CLIFF_HEIGHT := Vector2(6.0, 10.0)
const CLIFF_JITTER := 0.7
const CLIFF_YAW_JITTER_DEG := 12.0
const PASS_WIDTH := Vector2(8.0, 12.0)
const PASS_END_MARGIN := 2.5
const CORNER_PILLAR_SIZE := 4.5

const DAIS_RADIUS := 5.0
const DAIS_RAMP_LENGTH := 5.5
const DAIS_RAMP_WIDTH := 3.5
const DAIS_RAMP_THICKNESS := 0.5

## Loose doodads keep this far from a cell centre (packs gather there) and
## from the player spawn.
const SCATTER_MIN_FROM_CENTRE := 6.5
const SCATTER_MIN_FROM_SPAWN := 6.0

var _map: GeneratedMap
var _floor_mat: Material
var _wall_mat: Material
var cliff_count := 0

func _init(map: GeneratedMap, floor_mat: Material, wall_mat: Material) -> void:
	_map = map
	_floor_mat = floor_mat
	_wall_mat = wall_mat

## ---- Dunes: one open field ------------------------------------------------

func build_open_field(graph: MapGraph, cell_size: float) -> void:
	if _map.organic:
		_build_organic_field(graph, cell_size)
		return
	var extent := Vector2(graph.dims) * cell_size
	var flooded := _map.water != null and _map.water.flooded
	# A floor per cell (the ground shader maps by world position, so they
	# join seamlessly). Cells outside the field's shape are high ground, or
	# open sea on a flooded map.
	for y in graph.dims.y:
		for x in graph.dims.x:
			var cell := Vector2i(x, y)
			if graph.rooms.has(cell) or not flooded:
				_map._build_floor(Vector3(x * cell_size, 0.0, y * cell_size), cell_size, cell_size, 0.0, GeneratedMap.ROOM_FLOOR_COLORS[0])
	for cell in graph.rooms:
		if _map.room_floor.has(cell):
			_map._build_terrace(_map.terrace_rect(cell), _map.room_floor[cell])
	# Banks assume a rectangular field: on other outlines the inner edges'
	# ridges would bury them, so those terraces keep plain ledges and links.
	if graph.shape == "rect":
		var field := Rect2(-cell_size / 2.0, -cell_size / 2.0, extent.x, extent.y)
		_map.embankments = EmbankmentBuilder.new(_map, _floor_mat, field)
		_map.embankments.build(_map.terraces)
	if not (_map.tileset and _map.tileset.building_boundary):
		_build_ridge_boundary(graph, cell_size)
		if not flooded:
			_fill_outside_cells(graph, cell_size)
		_build_ridge_fins(graph, cell_size)
	_map._link_terraces()
	_reserve_link_ends()
	# Islands stand on the cell centres, where the packs are.
	build_hills(graph, cell_size, 0.12 if flooded else 0.3, false)
	for cell in graph.rooms:
		var room: MapGraph.RoomData = graph.rooms[cell]
		if room.is_start or room.is_vault:
			continue
		for i in randi_range(_map.layout.mounds_per_cell.x, _map.layout.mounds_per_cell.y):
			var offset := Vector3(randf_range(-0.45, 0.45), 0.0, randf_range(-0.45, 0.45)) * cell_size
			var pos := _map._cell_to_world(cell) + offset
			pos.y = _map.terrace_top(pos)
			# Mounds stay out of rivers and streams (radius up to ~7.5 m, scaled).
			if _map.water and _map.water.is_wet(pos, DUNE_MOUND_RADIUS.y * _map.layout.mound_scale):
				continue
			if _near_hill(pos, DUNE_MOUND_RADIUS.y * _map.layout.mound_scale * 0.6):
				continue
			if _map.secret and _map.secret.blocks(pos):
				continue
			if _map.park and _map.park.blocks(pos, DUNE_MOUND_RADIUS.y * _map.layout.mound_scale):
				continue
			if _map.in_league_site(pos, DUNE_MOUND_RADIUS.y * _map.layout.mound_scale * 0.7):
				continue
			_build_mound(pos)

## A mound never reaches a terrace face: banked against one it would be a
## ramp up past the ledge, and on top it would bury the climb links.
func _build_mound(pos: Vector3) -> void:
	var radius := randf_range(DUNE_MOUND_RADIUS.x, DUNE_MOUND_RADIUS.y) * _map.layout.mound_scale
	var height := randf_range(DUNE_MOUND_HEIGHT.x, DUNE_MOUND_HEIGHT.y) * _map.layout.mound_scale
	var room := _face_clearance(pos) - 1.5
	if room < radius:
		if room < DUNE_MOUND_RADIUS.x * 0.5:
			return
		height *= room / radius
		radius = room
	# Nor sits on a bank: its sides would wall off the way up.
	while radius >= DUNE_MOUND_RADIUS.x * 0.5 and _touches_bank(pos, radius):
		height *= 0.75
		radius *= 0.75
	if radius < DUNE_MOUND_RADIUS.x * 0.5:
		return
	_add_ellipsoid(pos + Vector3(0, -height * DUNE_MOUND_SINK, 0), radius, height, _floor_mat, pos.y)

func _touches_bank(pos: Vector3, radius: float) -> bool:
	if _map.embankments == null:
		return false
	for i in 12:
		var a := TAU * i / 12.0
		if _map.embankments.height_at(Vector2(pos.x, pos.z) + Vector2(cos(a), sin(a)) * (radius + 1.0)) > -INF:
			return true
	return _map.embankments.height_at(Vector2(pos.x, pos.z)) > -INF

## Distance from pos to the nearest terrace face: the edge of the terrace
## it stands on, or of any higher one.
func _face_clearance(pos: Vector3) -> float:
	var p := Vector2(pos.x, pos.z)
	var best := INF
	for t in _map.terraces:
		var r: Rect2 = t["rect"]
		if t.has("poly"):
			var poly: PackedVector2Array = t["poly"]
			if r.grow(best).has_point(p) and (Geometry2D.is_point_in_polygon(p, poly) or float(t["top"]) > pos.y + 0.1):
				best = minf(best, OrganicField.distance_to_loop(p, poly))
		elif r.has_point(p):
			best = minf(best, minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.y - r.position.y, r.end.y - p.y)))
		elif float(t["top"]) > pos.y + 0.1:
			var closest := p.clamp(r.position, r.end)
			best = minf(best, p.distance_to(closest))
	return best

## Nothing loose lands on a climb link's ends.
func _reserve_link_ends() -> void:
	if _map._dresser == null:
		return
	for child in _map.get_children():
		if child is NavigationLink3D:
			for p in [child.start_position, child.end_position]:
				_map._dresser.reserve(Rect2(Vector2(p.x, p.z) - Vector2.ONE * 1.6, Vector2.ONE * 3.2))

## Tall dune ridges along every outer cell edge, plus an invisible wall just
## outside so nothing walks over a ridge and off the field. Sea edges (Beach,
## islands) keep only the wall and look out over open water.
func _build_ridge_boundary(graph: MapGraph, cell_size: float) -> void:
	var half := cell_size / 2.0
	var count := int(ceil(cell_size / RIDGE_SPACING))
	for e in _map.boundary_edges():
		var out: Vector3 = e["out"]
		var along: Vector3 = e["along"]
		var mid: Vector3 = e["mid"]
		if not e["sea"]:
			for i in count:
				var t := -half + (i + randf_range(0.2, 0.8)) * RIDGE_SPACING
				var pos: Vector3 = mid + out * 1.5 + along * t
				pos.y = _map.terrace_top(pos - out * 4.5)
				_add_ellipsoid(pos, RIDGE_RADIUS * randf_range(0.85, 1.2), RIDGE_HEIGHT * randf_range(0.8, 1.15), _wall_mat if _wall_mat else _floor_mat, 0.0, true)
		var wall_size := along * (cell_size + 6.0) + Vector3.UP * BOUNDARY_WALL_HEIGHT + out.abs() * 1.0
		_add_invisible_wall(mid + out * 3.0 + Vector3(0, BOUNDARY_WALL_HEIGHT / 2.0, 0), wall_size)

## Cells inside the grid but outside the field's shape: a heap of high
## ground, so the gap in an L or a ring reads as a crag, not a hole.
func _fill_outside_cells(graph: MapGraph, cell_size: float) -> void:
	for y in graph.dims.y:
		for x in graph.dims.x:
			var cell := Vector2i(x, y)
			if graph.rooms.has(cell):
				continue
			var c := Vector3(x * cell_size, 0.0, y * cell_size)
			# Kept inside the cell, so nothing reaches into the field.
			for i in 4:
				var p := c + Vector3(randf_range(-0.14, 0.14), 0.0, randf_range(-0.14, 0.14)) * cell_size
				_add_ellipsoid(p, RIDGE_RADIUS * randf_range(1.0, 1.2), RIDGE_HEIGHT * randf_range(1.1, 1.5), _wall_mat if _wall_mat else _floor_mat, 0.0, true)

## Where a terrace face meets the boundary, the ridges either side of it
## would make a slope from one level to the other: an invisible no_climb fin
## along the face, from inside the ridges' reach out to the boundary wall,
## keeps the ledge the only way up.
const RIDGE_FIN_REACH := 8.0

func _build_ridge_fins(graph: MapGraph, cell_size: float) -> void:
	for cell in graph.rooms:
		for d in [Vector2i.RIGHT, Vector2i.DOWN]:
			var n: Vector2i = cell + d
			if not graph.rooms.has(n) or is_equal_approx(float(_map.room_floor.get(cell, 0.0)), float(_map.room_floor.get(n, 0.0))):
				continue
			var low: Vector2i = n if float(_map.room_floor.get(cell, 0.0)) > float(_map.room_floor.get(n, 0.0)) else cell
			var to_low := Vector3(low.x - (cell.x + n.x - low.x), 0, low.y - (cell.y + n.y - low.y)).normalized()
			var face := (_map._cell_to_world(cell) + _map._cell_to_world(n)) / 2.0
			face.y = 0.0
			# The boundary sides both cells share: across the face's line.
			var across := Vector2i(absi(d.y), absi(d.x))
			for s in [-1, 1]:
				if graph.rooms.has(cell + across * s) and graph.rooms.has(n + across * s):
					continue
				var out: Vector3 = Vector3(across.x, 0, across.y) * s
				var inner := cell_size / 2.0 - RIDGE_FIN_REACH
				var outer := cell_size / 2.0 + 3.0
				var mid: Vector3 = face + out * (inner + outer) / 2.0 + to_low * 0.25 + Vector3.UP * BOUNDARY_WALL_HEIGHT / 2.0
				var size := Vector3(0.5, BOUNDARY_WALL_HEIGHT, outer - inner) if across.x == 0 else Vector3(outer - inner, BOUNDARY_WALL_HEIGHT, 0.5)
				_add_invisible_wall(mid, size)

## ---- Badlands: basins, passes and cliffs ----------------------------------

## Raised basins (GeneratedMap.room_floor) stand on a plinth, so the pass
## into one ends at a ledge to mantle; cliffs grow by the higher side's lift.
func build_canyon(graph: MapGraph, cell_size: float) -> void:
	if _map.organic:
		_build_organic_canyon(graph, cell_size)
		return
	var half := cell_size / 2.0
	var corners := {}
	var done := {}
	for cell in graph.rooms:
		var origin := _map._cell_to_world(cell)
		var ground := Vector3(origin.x, 0.0, origin.z)
		if origin.y > 0.0:
			_map._build_terrace(Rect2(origin.x - half, origin.z - half, cell_size, cell_size), origin.y)
		else:
			_map._build_floor(origin, cell_size, cell_size, 0.0, GeneratedMap.ROOM_FLOOR_COLORS[0])
		for dir in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var neighbor: Vector2i = cell + dir
			var key := _map._pair_key(cell, neighbor)
			if done.has(key):
				continue
			done[key] = true
			var edge_centre := ground + Vector3(dir.x, 0, dir.y) * half
			var along := Vector3(absi(dir.y), 0, absi(dir.x))
			var lift := maxf(origin.y, _map.room_floor.get(neighbor, 0.0))
			if graph.has_connection(cell, neighbor):
				var gap := _build_pass(edge_centre, along, cell_size, lift)
				var other: float = _map.room_floor.get(neighbor, 0.0)
				if not is_equal_approx(origin.y, other):
					var out := Vector3(dir.x, 0, dir.y) * (1.0 if origin.y > other else -1.0)
					_map._add_climb_link(gap + out * 1.1 + Vector3.UP * minf(origin.y, other), gap - out * 1.1 + Vector3.UP * lift)
			else:
				_build_cliff_line(edge_centre - along * half, edge_centre + along * half, lift)
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var p := ground + Vector3(corner.x, 0, corner.y) * half
			var k := Vector2i(roundi(p.x), roundi(p.z))
			corners[k] = {"at": p, "lift": maxf(origin.y, float(corners[k]["lift"]) if corners.has(k) else 0.0)}
	for c in corners.values():
		_add_cliff_block(c["at"], Vector3(CORNER_PILLAR_SIZE, randf_range(CLIFF_HEIGHT.x, CLIFF_HEIGHT.y) * _map.layout.cliff_height_scale + float(c["lift"]), CORNER_PILLAR_SIZE), randf() * TAU)
	_reserve_link_ends()
	build_hills(graph, cell_size, 0.22, true)

## Cliffs along a connected edge, leaving one opening somewhere along it.
## Returns the opening's centre.
func _build_pass(edge_centre: Vector3, along: Vector3, cell_size: float, lift: float = 0.0) -> Vector3:
	var half := cell_size / 2.0
	var width := randf_range(PASS_WIDTH.x, PASS_WIDTH.y) * _map.layout.pass_width_scale
	var slack := half - width / 2.0 - PASS_END_MARGIN
	var offset := randf_range(-slack, slack) if slack > 0.0 else 0.0
	var gap_lo := offset - width / 2.0
	var gap_hi := offset + width / 2.0
	_build_cliff_line(edge_centre - along * half, edge_centre + along * gap_lo, lift)
	_build_cliff_line(edge_centre + along * gap_hi, edge_centre + along * half, lift)
	return edge_centre + along * offset

func _build_cliff_line(from: Vector3, to: Vector3, lift: float = 0.0) -> void:
	var length := from.distance_to(to)
	if length < 0.5:
		return
	var dir := (to - from) / length
	var normal := Vector3(dir.z, 0, -dir.x)
	var base_yaw := atan2(dir.x, dir.z)
	var t := 0.0
	while t < length:
		var block_len := minf(randf_range(CLIFF_LENGTH.x, CLIFF_LENGTH.y), length - t + 1.0)
		var pos := from + dir * (t + block_len / 2.0) + normal * randf_range(-CLIFF_JITTER, CLIFF_JITTER)
		var size := Vector3(randf_range(CLIFF_DEPTH.x, CLIFF_DEPTH.y), randf_range(CLIFF_HEIGHT.x, CLIFF_HEIGHT.y) * _map.layout.cliff_height_scale + lift, block_len)
		_add_cliff_block(pos, size, base_yaw + deg_to_rad(randf_range(-CLIFF_YAW_JITTER_DEG, CLIFF_YAW_JITTER_DEG)))
		t += CLIFF_STEP

func _add_cliff_block(pos: Vector3, size: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	LedgeClimb.forbid(body)
	body.position = pos + Vector3(0, size.y / 2.0 - 0.3, 0)
	body.rotation.y = yaw
	_map.add_child(body)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	if _wall_mat:
		mesh.material_override = _wall_mat
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	cliff_count += 1

## ---- Organic layouts (OrganicField) ------------------------------------------
## The ground, the plateaus and the edge follow the field's contours instead
## of the cell grid.

## Loops of the walkable ground's edge (inside on the left), for the tree line.
var _field_loops: Array[PackedVector2Array] = []
## Below this perimeter a loop is a little island of blocked ground inside
## the field: filled with rock rather than ringed with ridges.
const ISLAND_LOOP := 70.0
## Blocked ground deeper than this past the edge gets fill (heaps or blocks)
## so the gaps between ridges don't show bare floor.
const FILL_DEPTH := 9.0
const FILL_SPACING := 11.0

func _build_organic_field(graph: MapGraph, cell_size: float) -> void:
	var org := _map.organic
	if _map.tileset and _map.tileset.highland:
		_build_highland(graph, cell_size)
		return
	var flooded := _map.water != null and _map.water.flooded
	if flooded:
		_plateau_bottom = SEA_FLOOR_Y
		_build_sea_floor(org)
	else:
		_build_organic_floor(org)
	_build_plateaus(org)
	_field_loops = OrganicField.contours(org.field_sdf, org.area().grow(2.0), 3.0)
	for loop in _field_loops:
		if OrganicField.loop_length(loop) < ISLAND_LOOP:
			_fill_island(loop, false)
			continue
		var travelled := 0.0
		var next_ridge := 0.0
		for i in loop.size():
			var p := loop[i]
			var q := loop[(i + 1) % loop.size()]
			var n := OrganicField.outward(loop, i)
			var sea := org.on_sea_line(p) and org.on_sea_line(q) or flooded
			if travelled >= next_ridge and not sea:
				var radius := RIDGE_RADIUS * randf_range(0.85, 1.2)
				# Mostly past the edge: a ridge reaches ~2 m into the field.
				var pos := Vector3(p.x + n.x * (radius - 2.0), 0.0, p.y + n.y * (radius - 2.0))
				# A ridge across a plateau's edge would be a ramp onto it: skipped,
				# and the plateau's own side meets the edge there.
				if _ground_level_varies(Vector2(pos.x, pos.z), radius + 1.0):
					next_ridge = travelled + 2.0
				else:
					pos.y = _map.terrace_top(Vector3(p.x - n.x * 4.5, 0.0, p.y - n.y * 4.5))
					_add_ellipsoid(pos, radius, RIDGE_HEIGHT * randf_range(0.8, 1.15), _wall_mat if _wall_mat else _floor_mat, 0.0, true)
					next_ridge = travelled + RIDGE_SPACING * randf_range(0.75, 1.1)
			_edge_wall(p, q, n, 1.0 if flooded else 3.0)
			travelled += p.distance_to(q)
	if not flooded:
		_fill_blocked(org, false)
	_map._link_organic_tiers()
	_reserve_link_ends()
	build_hills(graph, cell_size, 0.12 if flooded else 0.25, false)
	for cell in graph.rooms:
		var room: MapGraph.RoomData = graph.rooms[cell]
		if room.is_start or room.is_vault:
			continue
		for i in randi_range(_map.layout.mounds_per_cell.x, _map.layout.mounds_per_cell.y):
			var pos := _map._cell_to_world(cell) + Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4)) * cell_size
			pos.y = 0.0
			var radius := DUNE_MOUND_RADIUS.y * _map.layout.mound_scale
			if not _map.in_field(pos, radius * 0.8 + 6.0):
				continue
			pos.y = _map.terrace_top(pos)
			if _map.water and _map.water.is_wet(pos, radius):
				continue
			if _near_hill(pos, radius * 0.6) or (_map.secret and _map.secret.blocks(pos)) or _map.in_league_site(pos, radius * 0.7):
				continue
			if _map.corridor_clearance(Vector2(pos.x, pos.z)) < radius + 2.5:
				continue
			_build_mound(pos)

func _build_organic_canyon(graph: MapGraph, cell_size: float) -> void:
	var org := _map.organic
	_build_organic_floor(org)
	_build_plateaus(org)
	_field_loops = OrganicField.contours(org.field_sdf, org.area().grow(2.0), 2.5)
	for loop in _field_loops:
		if OrganicField.loop_length(loop) < ISLAND_LOOP * 0.6:
			_fill_island(loop, true)
			continue
		var travelled := 0.0
		var next_block := 0.0
		for i in loop.size():
			var p := loop[i]
			var q := loop[(i + 1) % loop.size()]
			var n := OrganicField.outward(loop, i)
			if travelled >= next_block:
				var tangent := (q - p).normalized()
				var depth := randf_range(CLIFF_DEPTH.x, CLIFF_DEPTH.y)
				var length := randf_range(CLIFF_LENGTH.x, CLIFF_LENGTH.y)
				var at := p + n * (depth / 2.0 - 0.3 + randf_range(-CLIFF_JITTER, CLIFF_JITTER) * 0.5)
				var lift := _map.terrace_top(Vector3(p.x - n.x * 1.5, 0.0, p.y - n.y * 1.5), false, false)
				var height := randf_range(CLIFF_HEIGHT.x, CLIFF_HEIGHT.y) * _map.layout.cliff_height_scale + lift
				var yaw := atan2(tangent.x, tangent.y) + deg_to_rad(randf_range(-CLIFF_YAW_JITTER_DEG, CLIFF_YAW_JITTER_DEG))
				_add_cliff_block(Vector3(at.x, 0.0, at.y), Vector3(depth, height, length), yaw)
				next_block = travelled + CLIFF_STEP
			_edge_wall(p, q, n, depth_of_wall())
			travelled += p.distance_to(q)
	_build_mass_cap(org)
	_map._link_organic_tiers()
	_reserve_link_ends()
	build_hills(graph, cell_size, 0.22, true)

## ---- Caverns -----------------------------------------------------------------

## Render layer of a cavern's ceiling and stalactites: the minimap's camera
## leaves it out (it sits under the ceiling on a raised ledge).
const CAVE_CEILING_LAYER := 19
## Rock faces rise in rows this far apart; each vertex is pushed into the rock
## by up to CRAG_DEPTH by 3D noise, so the wall reads as broken stone.
const CRAG_ROW := 1.1
const CRAG_DEPTH := 2.2
const CRAG_SHARE := 0.4       # of the rock behind a face that the noise may carve away
const STALACTITES_PER_CHAMBER := Vector2i(4, 9)
## Height of the cavern's ceiling over the floor (its lowest bulges hang lower).
var cavern_ceiling := 10.0
var _crag := FastNoiseLite.new()

func build_cavern(graph: MapGraph, cell_size: float) -> void:
	var org := _map.organic
	_crag.seed = randi()
	_crag.frequency = 0.28
	_crag.fractal_octaves = 3
	var highest := 0.0
	for c in _map.room_floor:
		highest = maxf(highest, float(_map.room_floor[c]))
	cavern_ceiling = maxf(maxf(_map.layout.wall_height + 5.0, 10.5), highest + 7.5)
	_build_organic_floor(org)
	_build_plateaus(org)
	_field_loops = OrganicField.contours(org.field_sdf, org.area().grow(2.0), 2.0)
	for loop in _field_loops:
		_build_rock_face(loop, cavern_ceiling + 2.0)
		for i in loop.size():
			_edge_wall(loop[i], loop[(i + 1) % loop.size()], OrganicField.outward(loop, i), 0.7)
	_build_cavern_ceiling(org)
	_build_stalactites(graph, org)
	_map._link_organic_tiers()
	_reserve_link_ends()
	reserve_lanes(_map._dresser, graph)
	_line_cavern_walls()
	_dress_cavern_walls()

## A rock face along a loop of the cavern's edge, from under the floor to
## `top`: rows of vertices pushed back into the rock by noise. Visual only
## (the edge walls stop movement).
func _build_rock_face(loop: PackedVector2Array, top: float) -> void:
	var rows := int(ceil((top + 0.5) / CRAG_ROW)) + 1
	var n := loop.size()
	var grid: Array[PackedVector3Array] = []
	for i in n:
		var p := loop[i]
		var out := OrganicField.outward(loop, i)
		var along := Vector2(out.y, -out.x)
		var col := PackedVector3Array()
		# Pillars, thin walls and sharp corners are carved less, or their
		# sides would cross.
		var room := minf(_rock_behind(p, out), minf(_meeting(loop, i, (i + 1) % n), _meeting(loop, i, (i + n - 1) % n)))
		var carve := minf(1.0, room * CRAG_SHARE / (0.25 + CRAG_DEPTH))
		for j in rows:
			var y := -0.5 + j * CRAG_ROW
			var push := 0.25 + (_crag.get_noise_3d(p.x, y * 1.3, p.y) * 0.5 + 0.5) * CRAG_DEPTH
			var slide := _crag.get_noise_3d(p.y + 50.0, y, p.x) * 0.7
			var q := p + (out * push + along * slide) * carve
			col.append(Vector3(q.x, minf(y + _crag.get_noise_3d(p.x + 9.0, y, p.y) * 0.35, top), q.y))
		grid.append(col)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a := grid[i]
		var b := grid[(i + 1) % n]
		# The loop keeps the cavern on its left, so this order always faces in.
		for j in rows - 1:
			for v: Vector3 in [a[j], b[j], b[j + 1], a[j], b[j + 1], a[j + 1]]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "RockFace"
	mi.mesh = st.commit()
	mi.material_override = _wall_mat
	_map.add_child(mi)

## Metres of solid rock behind a point of the cavern's edge, up to what a full
## carving needs.
func _rock_behind(p: Vector2, out: Vector2) -> float:
	var most := (0.25 + CRAG_DEPTH) / CRAG_SHARE
	var depth := _map.organic.field_sdf(p)
	var d := 0.0
	# Twice the way to the middle, where the far side starts coming nearer.
	while d * 2.0 < most:
		var deeper := _map.organic.field_sdf(p + out * (d + 0.25))
		if deeper <= depth:
			return maxf(d * 2.0, 0.5)
		depth = deeper
		d += 0.25
	return most

## How far two neighbouring points of a loop can move outward before they meet
## (INF when they move apart).
func _meeting(loop: PackedVector2Array, i: int, k: int) -> float:
	var gap := loop[k] - loop[i]
	var closing := gap.dot(OrganicField.outward(loop, i) - OrganicField.outward(loop, k))
	return gap.length_squared() / closing if closing > 0.001 else INF

## A lumpy rock ceiling over the whole cavern, bulging down in places.
func _build_cavern_ceiling(org: OrganicField) -> void:
	var step := 3.0
	var r := org.bounds.grow(8.0)
	var nx := int(ceil(r.size.x / step)) + 1
	var nz := int(ceil(r.size.y / step)) + 1
	var heights := PackedFloat32Array()
	heights.resize(nx * nz)
	for j in nz:
		for i in nx:
			var p := r.position + Vector2(i, j) * step
			var bulge := absf(_crag.get_noise_2d(p.x * 0.35, p.y * 0.35)) * 3.2 + (_crag.get_noise_2d(p.x * 1.4 + 70.0, p.y * 1.4) * 0.5 + 0.5) * 0.9
			heights[j * nx + i] = cavern_ceiling + 1.5 - bulge
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vert := func(i: int, j: int) -> Vector3:
		var p := r.position + Vector2(i, j) * step
		return Vector3(p.x, heights[j * nx + i], p.y)
	for j in nz - 1:
		for i in nx - 1:
			var v0: Vector3 = vert.call(i, j)
			var v1: Vector3 = vert.call(i + 1, j)
			var v2: Vector3 = vert.call(i + 1, j + 1)
			var v3: Vector3 = vert.call(i, j + 1)
			_tri(st, v0, v1, v2, Vector3.DOWN, true)
			_tri(st, v0, v2, v3, Vector3.DOWN, true)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Ceiling"
	mi.add_to_group("ceiling")
	mi.mesh = st.commit()
	mi.material_override = _wall_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1 << (CAVE_CEILING_LAYER - 1)
	_map.add_child(mi)

## Rock cones hanging from the ceiling over each chamber (no collision: they
## end well above head height).
func _build_stalactites(graph: MapGraph, org: OrganicField) -> void:
	for cell in graph.rooms:
		var c: Vector2 = org.sites[cell]
		var r: float = org.site_r[cell]
		var floor_y := float(_map.room_floor.get(cell, 0.0))
		for k in randi_range(STALACTITES_PER_CHAMBER.x, STALACTITES_PER_CHAMBER.y):
			var p := c + Vector2.from_angle(randf() * TAU) * randf_range(0.2, 1.1) * r
			if not org.inside(p, 0.5):
				continue
			var length := randf_range(1.2, minf(4.5, cavern_ceiling - floor_y - 4.0))
			if length < 1.0:
				continue
			var cone := CylinderMesh.new()
			cone.top_radius = randf_range(0.35, 1.1)
			cone.bottom_radius = 0.02
			cone.height = length
			cone.radial_segments = 7
			cone.rings = 2
			var mi := MeshInstance3D.new()
			mi.name = "Stalactite"
			mi.add_to_group("ceiling")
			mi.mesh = cone
			mi.material_override = _wall_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.layers = 1 << (CAVE_CEILING_LAYER - 1)
			mi.position = Vector3(p.x, cavern_ceiling - 0.4 - length / 2.0, p.y)
			mi.rotation = Vector3(randf_range(-0.12, 0.12), randf() * TAU, randf_range(-0.12, 0.12))
			_map.add_child(mi)

const LINING_SPACING := Vector2(9.0, 17.0)   # metres of wall between two props
const LINING_INSET := 1.1                    # out from the foot of the rock
const LINING_STRAIGHT := 0.93                # how closely the wall keeps its direction across a prop

## The style's wall props backed onto the rock, on stretches straight enough.
func _line_cavern_walls() -> void:
	var dresser: RoomDresser = _map._dresser
	if dresser == null or _map.tileset == null or not _map.tileset.line_cavern_walls or _map.tileset.wall_props.is_empty():
		return
	for loop in _field_loops:
		var travelled := 0.0
		var next_at := randf_range(3.0, LINING_SPACING.y)
		for i in loop.size():
			if travelled >= next_at:
				var out := OrganicField.outward(loop, i)
				var scene: PackedScene = _map.tileset.wall_props.pick_random()
				var half := dresser.measure(scene).size.z * 0.5
				if _straight(loop, i, out, half) and _line_with(dresser, scene, loop[i] - out * LINING_INSET, out):
					next_at = travelled + half + randf_range(LINING_SPACING.x, LINING_SPACING.y)
			travelled += loop[i].distance_to(loop[(i + 1) % loop.size()])

func _line_with(dresser: RoomDresser, scene: PackedScene, p: Vector2, out: Vector2) -> bool:
	var at := Vector3(p.x, 0.0, p.y)
	if not _map.in_field(at, 0.5) or _face_clearance(at) < 1.5 or _map.in_league_site(at, 3.0):
		return false
	at.y = _map.terrace_top(at)
	return dresser.place_at(at, scene, atan2(out.y, -out.x)) != null

## Whether a loop keeps its direction for `half` metres to both sides of point i.
func _straight(loop: PackedVector2Array, i: int, out: Vector2, half: float) -> bool:
	for step: int in [-1, 1]:
		var k := i
		var gone := 0.0
		while gone < half:
			var n := posmod(k + step, loop.size())
			gone += loop[k].distance_to(loop[n])
			k = n
			if OrganicField.outward(loop, k).dot(out) < LINING_STRAIGHT:
				return false
	return true

## Rocks and stalagmites (the style's clusters) along the foot of the walls.
func _dress_cavern_walls() -> void:
	var dresser: RoomDresser = _map._dresser
	if dresser == null or _map.tileset == null:
		return
	var pool := _map.tileset.clusters.filter(func(s): return s != null)
	if pool.is_empty():
		return
	for loop in _field_loops:
		var travelled := 0.0
		var next_at := randf_range(2.0, 6.0)
		for i in loop.size():
			var p := loop[i]
			if travelled >= next_at:
				var at2 := p - OrganicField.outward(loop, i) * randf_range(1.2, 2.4)
				var at := Vector3(at2.x, 0.0, at2.y)
				if _map.in_field(at, 1.0) and _face_clearance(at) > 1.5:
					at.y = _map.terrace_top(at)
					dresser.place_loose(at, pool.pick_random())
				next_at = travelled + randf_range(4.0, 9.0)
			travelled += p.distance_to(loop[(i + 1) % loop.size()])

func depth_of_wall() -> float:
	return CLIFF_DEPTH.y + 0.5

## One floor under the whole grid and a margin, so nothing past the edge
## shows the void. Sea sides stop just past the edge wall, so the deep
## water beyond (WaterBuilder ocean) shows instead of more sand.
func _build_organic_floor(org: OrganicField) -> void:
	var m := {Vector2i.LEFT: 30.0, Vector2i.UP: 30.0, Vector2i.RIGHT: 30.0, Vector2i.DOWN: 30.0}
	for side in org.sea_sides:
		m[side] = SEA_FLOOR_REACH
	var r := org.bounds.grow_individual(m[Vector2i.LEFT], m[Vector2i.UP], m[Vector2i.RIGHT], m[Vector2i.DOWN])
	_map._build_floor(Vector3(r.get_center().x, 0.0, r.get_center().y), r.size.x, r.size.y, 0.0, GeneratedMap.ROOM_FLOOR_COLORS[0])

## Flooded maps: the shallows' floor, falling away past the field's edge and
## cut by the river's channel between its fords. The flat box under it carries
## the field; edge walls keep everyone off the slope.
const SEA_FLOOR_Y := -4.4
const SEA_FLOOR_STEP := 2.0
const SEA_SLOPE := 15.0

func _build_sea_floor(org: OrganicField) -> void:
	var r := org.area().grow(SEA_SLOPE + 6.0)
	var nx := int(ceil(r.size.x / SEA_FLOOR_STEP)) + 1
	var nz := int(ceil(r.size.y / SEA_FLOOR_STEP)) + 1
	var points := PackedVector3Array()
	for j in nz:
		for i in nx:
			var p := r.position + Vector2(i, j) * SEA_FLOOR_STEP
			var y := SEA_FLOOR_Y * smoothstep(1.0, SEA_SLOPE, org.field_sdf(p))
			points.append(Vector3(p.x, minf(y, _map.water.channel_bed(p)), p.y))
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	for j in nz:
		for i in nx:
			var dx := points[j * nx + mini(i + 1, nx - 1)] - points[j * nx + maxi(i - 1, 0)]
			var dz := points[mini(j + 1, nz - 1) * nx + i] - points[maxi(j - 1, 0) * nx + i]
			normals.append(dz.cross(dx).normalized())
			uvs.append(Vector2(points[j * nx + i].x, points[j * nx + i].z) * 0.25)
			if i < nx - 1 and j < nz - 1:
				var a := j * nx + i
				index.append_array(PackedInt32Array([a, a + 1, a + nx + 1, a, a + nx + 1, a + nx]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var body := StaticBody3D.new()
	body.name = "SeaFloor"
	_map.add_child(body)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _floor_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(r.size.x, 1.0, r.size.y)
	collision.shape = shape
	collision.position = Vector3(r.get_center().x, -0.5, r.get_center().y)
	body.add_child(collision)

## How far the ground reaches past a sea side (its edge wall stands ~2 m out).
const SEA_FLOOR_REACH := 4.5

## An invisible no-climb wall `offset` metres out from the edge segment p-q.
func _edge_wall(p: Vector2, q: Vector2, n: Vector2, offset: float) -> void:
	var length := p.distance_to(q)
	if length < 0.05:
		return
	var mid := (p + q) / 2.0 + n * offset
	var body := StaticBody3D.new()
	LedgeClimb.forbid(body)
	body.position = Vector3(mid.x, BOUNDARY_WALL_HEIGHT / 2.0, mid.y)
	var dir := (q - p) / length
	body.rotation.y = atan2(dir.x, dir.y)
	_map.add_child(body)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, BOUNDARY_WALL_HEIGHT, length + 1.2)
	collision.shape = shape
	body.add_child(collision)

## A small loop of blocked ground inside the field: a boulder heap (open
## fields) or a rock spire (canyons) filling it.
func _fill_island(loop: PackedVector2Array, canyon: bool) -> void:
	var c := Vector2.ZERO
	for p in loop:
		c += p
	c /= loop.size()
	var r := 0.0
	for p in loop:
		r = maxf(r, c.distance_to(p))
	r = maxf(r, 1.5)
	if not canyon and not _ground_level_varies(c, r + 1.0):
		var ground := _map.terrace_top(Vector3(c.x, 0.0, c.y), false, false)
		_add_ellipsoid(Vector3(c.x, ground, c.y), r + 1.0, RIDGE_HEIGHT * randf_range(0.8, 1.1), _wall_mat if _wall_mat else _floor_mat, ground, true)
	else:
		# A rock outcrop the island's own shape (a heap across a ledge would be
		# a ramp onto it), standing well above the higher side.
		var outline := loop.duplicate()
		outline.reverse()  # the island is outside the field: wind it as an outer loop
		var lift := 0.0
		for p in loop:
			lift = maxf(lift, _map.terrace_top(Vector3(p.x, 0.0, p.y), false, false))
		var height := lift + (randf_range(CLIFF_HEIGHT.x, CLIFF_HEIGHT.y) * _map.layout.cliff_height_scale if canyon else RIDGE_HEIGHT * randf_range(0.5, 0.75))
		_build_plateau(_grow_loop(outline, 0.6), height, true)

## Deep blocked ground (past the edge, between arms of the field) gets heaps or
## rock blocks on a jittered grid.
func _fill_blocked(org: OrganicField, canyon: bool) -> void:
	var r := org.bounds
	var y := r.position.y
	while y <= r.end.y:
		var x := r.position.x
		while x <= r.end.x:
			var p := Vector2(x, y) + Vector2(randf_range(-2.5, 2.5), randf_range(-2.5, 2.5))
			if org.field_sdf(p) > FILL_DEPTH:
				if canyon:
					_add_cliff_block(Vector3(p.x, 0.0, p.y), Vector3(FILL_SPACING + 2.0, randf_range(CLIFF_HEIGHT.x, CLIFF_HEIGHT.y) * _map.layout.cliff_height_scale + 2.0, FILL_SPACING + 2.0), randf() * TAU)
				else:
					var radius := RIDGE_RADIUS * randf_range(1.0, 1.25)
					if not _ground_level_varies(p, radius):
						var ground := _map.terrace_top(Vector3(p.x, 0.0, p.y), false, false)
						_add_ellipsoid(Vector3(p.x, ground, p.y), radius, RIDGE_HEIGHT * randf_range(1.0, 1.4), _wall_mat if _wall_mat else _floor_mat, ground, true)
			x += FILL_SPACING
		y += FILL_SPACING

## A loop pushed out by `amount` along its outward normals.
static func _grow_loop(loop: PackedVector2Array, amount: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in loop.size():
		out.append(loop[i] + OrganicField.outward(loop, i) * amount)
	return out

## Canyons: the rock between the basins gets a flat cap just under the cliff
## tops, so from above (and the minimap) it reads as one mesa, not blocks.
## Visual only: the cliffs and edge walls already keep everyone out.
func _build_mass_cap(org: OrganicField) -> void:
	var height := CLIFF_HEIGHT.x * _map.layout.cliff_height_scale - 0.6
	var step := 3.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := org.area().grow(6.0)
	var count := 0
	var y := r.position.y
	while y < r.end.y:
		var x := r.position.x
		while x < r.end.x:
			var corners := [Vector2(x, y), Vector2(x + step, y), Vector2(x + step, y + step), Vector2(x, y + step)]
			var blocked := true
			for c in corners:
				if org.field_sdf(c) < 2.5 or _map.terrace_top(Vector3(c.x, 0.0, c.y), false, false) > height - 1.0:
					blocked = false
					break
			if blocked:
				var v: Array[Vector3] = []
				for c in corners:
					v.append(Vector3(c.x, height, c.y))
				_tri(st, v[0], v[1], v[2], Vector3.UP, true)
				_tri(st, v[0], v[2], v[3], Vector3.UP, true)
				count += 1
			x += step
		y += step
	if count == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "MesaCap"
	mi.mesh = st.commit()
	mi.material_override = _wall_mat
	_map.add_child(mi)

## Raised ground as extruded plateau polygons, one set per height.
func _build_plateaus(org: OrganicField) -> void:
	var tops: Array[float] = []
	for cell in _map.room_floor:
		var t := float(_map.room_floor[cell])
		if t > 0.0 and not tops.has(t):
			tops.append(t)
	tops.sort()
	for top in tops:
		var fn := func(p: Vector2) -> float: return org.tier_sdf(p, top, _map.room_floor)
		for loop in OrganicField.contours(fn, org.bounds, 2.5):
			# Holes (wound the other way) are filled: the outer loop's block covers them.
			if OrganicField.signed_area(loop) > 0.0 or loop.size() < 3:
				continue
			_build_plateau(loop, top, false, _plateau_bottom)

## A block from below the ground up to `top` over the loop: top paved with the
## floor material, sides with the wall material, collision from convex pieces.
## rock: an unclimbable outcrop instead (rock top, not walkable ground).
func _build_plateau(loop: PackedVector2Array, top: float, rock: bool = false, bottom: float = -0.5, collide: bool = true) -> void:
	var tris := Geometry2D.triangulate_polygon(loop)
	if tris.is_empty():
		return
	var lo := loop[0]
	var hi := loop[0]
	for p in loop:
		lo = lo.min(p)
		hi = hi.max(p)
	var pieces := Geometry2D.decompose_polygon_in_convex(loop)
	if not rock:
		_map.terraces.append({"rect": Rect2(lo, hi - lo), "top": top, "poly": loop, "pieces": pieces})
	var body := StaticBody3D.new()
	body.name = "Rock" if rock else "Plateau"
	if rock:
		LedgeClimb.forbid(body)
	_map.add_child(body)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(0, tris.size(), 3):
		var pa: Vector2 = loop[tris[k]]
		var pb: Vector2 = loop[tris[k + 1]]
		var pc: Vector2 = loop[tris[k + 2]]
		_tri(st, Vector3(pa.x, top, pa.y), Vector3(pb.x, top, pb.y), Vector3(pc.x, top, pc.y), Vector3.UP, true)
	var top_mesh := st.commit()
	var sides := SurfaceTool.new()
	sides.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in loop.size():
		var a := loop[i]
		var b := loop[(i + 1) % loop.size()]
		var d := (b - a).normalized()
		var n := Vector3(-d.y, 0.0, d.x)
		var v0 := Vector3(a.x, bottom, a.y)
		var v1 := Vector3(b.x, bottom, b.y)
		var v2 := Vector3(b.x, top, b.y)
		var v3 := Vector3(a.x, top, a.y)
		_tri(sides, v0, v1, v2, n, false)
		_tri(sides, v0, v2, v3, n, false)
	sides.commit(top_mesh)
	var mi := MeshInstance3D.new()
	mi.mesh = top_mesh
	if _floor_mat and not rock:
		mi.set_surface_override_material(0, _floor_mat)
	elif _wall_mat:
		mi.set_surface_override_material(0, _wall_mat)
	if _wall_mat:
		mi.set_surface_override_material(1, _wall_mat)
	body.add_child(mi)
	if not collide:
		return
	for piece in pieces:
		var pts := PackedVector3Array()
		for p in piece:
			pts.append(Vector3(p.x, bottom, p.y))
			pts.append(Vector3(p.x, top, p.y))
		var shape := ConvexPolygonShape3D.new()
		shape.points = pts
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)

## ---- Highland (Plateau) -------------------------------------------------------
## The field is a mesa top: past its edge a sheer rock face drops to a valley
## far below, with other mesas standing out on it. No ridges and no walls:
## a broken rim of rocks marks the lip, and a jump or a fall off it is
## death (KillBox). The other mesas are solid, so a long jump can land on one.

## Base of terrace plateaus (deeper on a highland, whose terraces end at the lip).
var _plateau_bottom := -0.5
const DISTANT_MESAS := Vector2i(10, 16)

func _build_highland(graph: MapGraph, cell_size: float) -> void:
	var org := _map.organic
	var drop: float = _map.tileset.highland_drop
	_plateau_bottom = -drop
	_field_loops = OrganicField.contours(org.field_sdf, org.area().grow(2.0), 2.5)
	for loop in _field_loops:
		if OrganicField.signed_area(loop) < 0.0:
			# The mesa: its top is the walkable ground.
			_build_plateau(loop, 0.0, false, -drop)
			_map.terraces.pop_back()  # ground level, not a terrace
		elif OrganicField.loop_length(loop) < ISLAND_LOOP:
			_fill_island(loop, false)
	_build_plateaus(org)
	_build_valley(org, drop)
	_map._link_organic_tiers()
	_reserve_link_ends()
	build_hills(graph, cell_size, 0.25, false)
	_dress_rim()

## The valley floor far below and a scatter of other mesas on it.
func _build_valley(org: OrganicField, drop: float) -> void:
	var r := org.bounds.grow(450.0)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "Valley"
	var plane := PlaneMesh.new()
	plane.size = r.size
	floor_mesh.mesh = plane
	# Darker and hazier than the mesa top, so it reads as far below.
	var valley_mat := _map.tileset.make_floor_material()
	valley_mat.set_shader_parameter("tint", _map.tileset.floor_tint * Color(0.55, 0.52, 0.5))
	floor_mesh.material_override = valley_mat
	floor_mesh.position = Vector3(r.get_center().x, -drop, r.get_center().y)
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_map.add_child(floor_mesh)
	var centre := org.bounds.get_center()
	var reach := org.bounds.size.length() / 2.0
	for k in randi_range(DISTANT_MESAS.x, DISTANT_MESAS.y) * 2:
		var dir := Vector2.from_angle(randf() * TAU)
		var radius := randf_range(14.0, 45.0)
		var at := centre + dir * (reach + radius + randf_range(8.0, 160.0))
		var loop := PackedVector2Array()
		var sides := 14
		for i in sides:
			var a := TAU * i / sides
			loop.append(at + Vector2(cos(a), sin(a)) * radius * randf_range(0.75, 1.15))
		loop.reverse()  # wound like the contour loops (inside on the left)
		_build_plateau(loop, -drop + drop * randf_range(0.35, 1.05), true, -drop - 1.0)

## Loose rocks along the lip, so the edge reads as broken stone.
func _dress_rim() -> void:
	var dresser: RoomDresser = _map._dresser
	if dresser == null:
		return
	var pool := _map.tileset.clusters.filter(func(s): return s != null)
	if pool.is_empty():
		return
	for loop in _field_loops:
		if OrganicField.signed_area(loop) > 0.0:
			continue
		var travelled := 0.0
		var next_at := randf_range(2.0, 8.0)
		for i in loop.size():
			if travelled >= next_at:
				var p := loop[i] - OrganicField.outward(loop, i) * randf_range(0.8, 1.8)
				var at := Vector3(p.x, 0.0, p.y)
				if _face_clearance(at) > 1.5:
					at.y = _map.terrace_top(at)
					dresser.place_loose(at, pool.pick_random())
				next_at = travelled + randf_range(5.0, 12.0)
			travelled += loop[i].distance_to(loop[(i + 1) % loop.size()])

## True when the ground within `radius` of p isn't all one height (it reaches
## across a plateau's edge).
func _ground_level_varies(p: Vector2, radius: float) -> bool:
	var h := _map.terrace_top(Vector3(p.x, 0.0, p.y), false, false)
	for i in 12:
		var q := p + Vector2.from_angle(TAU * i / 12.0) * radius
		if absf(_map.terrace_top(Vector3(q.x, 0.0, q.y), false, false) - h) > 0.01:
			return true
	return false

## Adds triangle a-b-c to st facing `facing` (Godot's front faces wind
## clockwise, so the order is chosen from the triangle's own normal).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, facing: Vector3, uv: bool) -> void:
	var front := (c - a).cross(b - a)
	var order := [a, b, c] if front.dot(facing) >= 0.0 else [a, c, b]
	for v in order:
		st.set_normal(facing)
		if uv:
			st.set_uv(Vector2(v.x, v.z) * 0.25)
		st.add_vertex(v)

## ---- Shared ----------------------------------------------------------------

## A raised round platform with ramps on two opposite sides, for the boss.
## Returns where the boss stands.
func build_dais(centre: Vector3, height: float, material: Material) -> Vector3:
	var body := StaticBody3D.new()
	body.position = centre + Vector3(0, height / 2.0, 0)
	_map.add_child(body)
	var mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = DAIS_RADIUS
	cylinder.bottom_radius = DAIS_RADIUS + 0.6
	cylinder.height = height
	mesh.mesh = cylinder
	mesh.material_override = material
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = DAIS_RADIUS
	shape.height = height
	collision.shape = shape
	body.add_child(collision)

	var slope := atan2(height, DAIS_RAMP_LENGTH)
	var ramp_len := sqrt(DAIS_RAMP_LENGTH * DAIS_RAMP_LENGTH + height * height) + 0.6
	var yaw0 := randf() * TAU
	if _map.organic:
		# Ramps land on the Vault's own ground, inside the field: both if any
		# turn allows it, else the turn with the roomiest one.
		var best := -INF
		var best_yaw := yaw0
		for k in 24:
			var yaw := yaw0 + PI * k / 24.0
			var score := 0.0
			for s in [0.0, PI]:
				var foot := centre + Vector3(sin(yaw + s), 0, cos(yaw + s)) * (DAIS_RADIUS + DAIS_RAMP_LENGTH + 1.5)
				var room := -_map.organic.field_sdf(Vector2(foot.x, foot.z))
				if absf(_map.terrace_top(foot, false, false) - centre.y) > 0.01:
					room = -10.0
				score += 100.0 if room > 2.0 else room
			if score > best:
				best = score
				best_yaw = yaw
		yaw0 = best_yaw
	for i in 2:
		var yaw := yaw0 + PI * i
		var out := Vector3(sin(yaw), 0, cos(yaw))
		var ramp := StaticBody3D.new()
		ramp.position = centre + out * (DAIS_RADIUS + DAIS_RAMP_LENGTH / 2.0 - 0.3) + Vector3(0, height / 2.0 - DAIS_RAMP_THICKNESS / 2.0, 0)
		ramp.rotation = Vector3(slope, yaw, 0)
		_map.add_child(ramp)
		var size := Vector3(DAIS_RAMP_WIDTH, DAIS_RAMP_THICKNESS, ramp_len)
		var rm := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = size
		rm.mesh = rb
		rm.material_override = material
		ramp.add_child(rm)
		var rc := CollisionShape3D.new()
		var rs := BoxShape3D.new()
		rs.size = size
		rc.shape = rs
		ramp.add_child(rc)
	return centre + Vector3(0, height + 0.05, 0)  # enemy origins are at the feet

## Forests: a tree line just inside the boundary ridges, so the edge reads
## as woods rather than bare mounds.
const TREE_LINE_SPACING := 5.0
const TREE_LINE_INSET := Vector2(8.5, 12.0)  # clear of the boundary ridges, which reach ~6 m in

func build_tree_line(dresser: RoomDresser, tileset: MapTileset, graph: MapGraph, cell_size: float) -> void:
	if dresser == null or tileset == null:
		return
	var trees := tileset.floor_props.filter(func(s: PackedScene): return s != null and s.resource_path.get_file().to_lower().contains("tree"))
	if trees.is_empty():
		return
	if _map.organic:
		for loop in _field_loops:
			if OrganicField.loop_length(loop) < 80.0:
				continue
			var travelled := 0.0
			var next_at := 0.0
			for i in loop.size():
				var p := loop[i]
				var seg := p.distance_to(loop[(i + 1) % loop.size()])
				if travelled >= next_at and not _map.organic.on_sea_line(p):
					var at2 := p - OrganicField.outward(loop, i) * randf_range(3.5, 6.5)
					var pos := Vector3(at2.x, 0.0, at2.y)
					if _map.organic.inside(at2, 3.0):
						pos.y = _map.terrace_top(pos)
						dresser.place_loose(pos, trees.pick_random())
					next_at = travelled + TREE_LINE_SPACING * randf_range(0.7, 1.3)
				travelled += seg
		return
	var half := cell_size / 2.0
	for e in _map.boundary_edges():
		if e["sea"]:
			continue
		var out: Vector3 = e["out"]
		var along: Vector3 = e["along"]
		var t := -half
		while t <= half:
			var inset := randf_range(TREE_LINE_INSET.x, TREE_LINE_INSET.y)
			var pos: Vector3 = (e["mid"] as Vector3) - out * inset + along * (t + randf_range(-1.5, 1.5))
			pos.y = _map.terrace_top(pos)
			dresser.place_loose(pos, trees.pick_random())
			t += TREE_LINE_SPACING * randf_range(0.7, 1.3)

## Loose props keep a lane this wide clear between joined cell centres, so a
## dense scatter (jungle, forest) can't wall a cell off.
const SCATTER_LANE := 3.2

func scatter_doodads(dresser: RoomDresser, tileset: MapTileset, graph: MapGraph, cell_size: float, count_range: Vector2i, spawn: Vector3) -> void:
	if dresser == null or tileset == null:
		return
	reserve_lanes(dresser, graph)
	_place_landmarks(dresser, tileset, graph, cell_size, spawn)
	var pool: Array = []
	pool.append_array(tileset.clusters)
	pool.append_array(tileset.floor_props)
	pool = pool.filter(func(s): return s != null)
	if pool.is_empty():
		return
	# Under the sea: coral and weed rather than trees and rocks.
	var sea_pool: Array = tileset.water_props.filter(func(s: PackedScene): return s != null and not s.resource_path.to_lower().contains("lily"))
	var sea := _map.water != null and _map.water.has_sea() and not sea_pool.is_empty()
	var max_off := cell_size / 2.0 - 2.5
	for cell in graph.rooms:
		var room: MapGraph.RoomData = graph.rooms[cell]
		if room.is_start or room.is_vault:
			continue
		var centre := _map._cell_to_world(cell)
		for i in randi_range(count_range.x, count_range.y):
			for attempt in 10:
				var offset := Vector3(randf_range(-max_off, max_off), 0, randf_range(-max_off, max_off))
				if offset.length() < SCATTER_MIN_FROM_CENTRE or (centre + offset).distance_to(spawn) < SCATTER_MIN_FROM_SPAWN:
					continue
				var at := centre + offset
				at.y = 0.0
				# Organic layouts: inside the ground and not across a ledge.
				if _map.organic and (not _map.in_field(at, 1.5) or _face_clearance(at) < 1.5):
					continue
				at.y = _map.terrace_top(at)
				var scene: PackedScene = pool.pick_random()
				if sea and _map.water.in_sea(at, at.y):
					scene = sea_pool.pick_random()
				if dresser.place_loose(at, scene):
					break

## Each of the style's landmarks once, clear of the packs, the start and the Vault.
func _place_landmarks(dresser: RoomDresser, tileset: MapTileset, graph: MapGraph, cell_size: float, spawn: Vector3) -> void:
	var cells := graph.rooms.keys().filter(func(c: Vector2i) -> bool: return not graph.rooms[c].is_start and not graph.rooms[c].is_vault)
	if cells.is_empty():
		return
	for scene in tileset.landmarks:
		if scene == null:
			continue
		var size := dresser.measure(scene).size
		var reach := maxf(size.x, size.z) * 0.5
		var max_off := cell_size / 2.0 - 1.0
		for attempt in 400:
			var offset := Vector3(randf_range(-max_off, max_off), 0, randf_range(-max_off, max_off))
			var at := _map._cell_to_world(cells.pick_random()) + offset
			at.y = 0.0
			if offset.length() < SCATTER_MIN_FROM_CENTRE + reach * 0.6 or at.distance_to(spawn) < SCATTER_MIN_FROM_SPAWN + reach:
				continue
			if _map.organic and (not _map.in_field(at, reach) or _face_clearance(at) < reach):
				continue
			at.y = _map.terrace_top(at)
			if dresser.place_loose(at, scene):
				break

## Loose props keep a lane clear between joined sites (once per map).
func reserve_lanes(dresser: RoomDresser, graph: MapGraph) -> void:
	if _lanes_reserved or dresser == null:
		return
	_lanes_reserved = true
	for cell in graph.rooms:
		for d in [Vector2i.RIGHT, Vector2i.DOWN]:
			if graph.has_connection(cell, cell + d):
				var wa := _map._cell_to_world(cell)
				var wb := _map._cell_to_world(cell + d)
				var a := Vector2(wa.x, wa.z)
				var b := Vector2(wb.x, wb.z)
				# The lane in short squares, so a slanted one stays narrow.
				var steps := maxi(1, int(a.distance_to(b) / SCATTER_LANE))
				for s in steps + 1:
					var c := a.lerp(b, float(s) / steps)
					dresser.reserve(Rect2(c - Vector2.ONE * SCATTER_LANE / 2.0, Vector2.ONE * SCATTER_LANE))
var _lanes_reserved := false

## ground: the level it stands on (a terrace top). Ridges are boundary, so no_climb.
func _add_ellipsoid(pos: Vector3, radius: float, height: float, material: Material, ground: float = 0.0, no_climb: bool = false) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = height
	sphere.radial_segments = 24
	sphere.rings = 10
	var body := StaticBody3D.new()
	body.position = pos
	if no_climb:
		LedgeClimb.forbid(body)
	_map.add_child(body)
	var mesh := MeshInstance3D.new()
	mesh.mesh = sphere
	if no_climb:
		# Rock heaps and ridges: a faceted rock (RockMesh) in the same bounds.
		var rock: Array = RockMesh.pick(height / (2.0 * radius))
		var s: float = rock[1]
		mesh.mesh = rock[0]
		mesh.scale = Vector3(radius, height / 2.0, radius) * s
		mesh.rotation = Vector3(randf_range(-0.08, 0.08), randf() * TAU, randf_range(-0.08, 0.08))
		# A sphere cap here stood well outside the carved rock (invisible
		# walls); a hull of the rock's coarse point set (~50 points) follows it.
		var points := PackedVector3Array()
		for p: Vector3 in rock[2]:
			points.append(p * mesh.scale)
		var hull := ConvexPolygonShape3D.new()
		hull.points = points
		var rock_collision := CollisionShape3D.new()
		rock_collision.shape = hull
		rock_collision.rotation = mesh.rotation
		body.add_child(rock_collision)
	if material:
		mesh.material_override = material
	body.add_child(mesh)
	if no_climb:
		return
	# Mounds collide against a sphere cap fitted to the part above the ground
	# (y = ground): a capsule sliding over a full-resolution hull cost
	# 0.5-2.5ms per move_and_slide, so packs standing on mounds dragged the
	# Dunes to single-digit fps. Sphere collisions are close to free.
	var half := height / 2.0
	var sunk := pos.y - ground
	var cap_height := half + sunk
	if cap_height <= 0.0:
		return
	var ground_t := clampf(-sunk / half, -1.0, 1.0)
	var footprint := radius * sqrt(1.0 - ground_t * ground_t)
	var shape := SphereShape3D.new()
	shape.radius = (footprint * footprint + cap_height * cap_height) / (2.0 * cap_height)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0, half - shape.radius, 0)  # tops coincide
	body.add_child(collision)

func _add_invisible_wall(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	LedgeClimb.forbid(body)
	body.position = pos
	_map.add_child(body)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)

## ---- Hills: broad walkable slopes ----------------------------------------
## Open fields and canyon basins get a few wide, low rises so the ground isn't
## one flat plane. Each is a sphere cap, mesh and collider alike (cheap to
## collide, unlike a hull), kept clear of terrace faces, cliffs, water, the
## secret, climb links, the start and the Vault's dais. Their heights feed
## GeneratedMap.terrace_top(), so packs, chests and props stand on them.
const HILL_FOOTPRINT := Vector2(7.0, 12.5)
const HILL_HEIGHT := Vector2(1.4, 3.4)
## Height over footprint: 0.27 keeps the foot of a hill under ~30 degrees.
const HILL_MAX_RISE := 0.27
const HILL_MIN_FOOTPRINT := 5.0
const HILL_RINGS := 12
const HILL_SEGMENTS := 40
const HILL_SKIRT := 0.2  # the mesh runs this far under the ground at its foot

## spread: how far from a cell's centre a hill may sit, as a share of the cell.
func build_hills(graph: MapGraph, cell_size: float, spread: float, cliffs: bool) -> void:
	var start := _map._cell_to_world(graph.start_cell)
	var vault := _map._cell_to_world(graph.vault_cell)
	for cell in graph.rooms:
		var room: MapGraph.RoomData = graph.rooms[cell]
		if room.is_start or room.is_vault:
			continue
		var centre := _map._cell_to_world(cell)
		for i in randi_range(_map.layout.hills_per_cell.x, _map.layout.hills_per_cell.y):
			# Organic ground is tighter: a few tries per hill.
			for attempt in (4 if _map.organic else 1):
				var pos := centre + Vector3(randf_range(-spread, spread), 0.0, randf_range(-spread, spread)) * cell_size
				pos.y = _map.terrace_top(pos, false)
				# A hill's collider is a big sphere sunk under its cap: on a
				# plateau it would bulge out past the plateau's edge below.
				if _map.organic and pos.y > 0.01:
					continue
				var footprint := randf_range(HILL_FOOTPRINT.x, HILL_FOOTPRINT.y) * _map.layout.hill_scale
				var room_left := _face_clearance(pos) - 1.5
				if _map.organic:
					# Clear of the edge's ridges or cliffs (they reach ~7 m in).
					room_left = minf(room_left, -_map.organic.field_sdf(Vector2(pos.x, pos.z)) - (1.5 if cliffs or _map.water != null and _map.water.flooded else 3.5))
				elif cliffs:
					room_left = minf(room_left, cell_size / 2.0 - maxf(absf(pos.x - centre.x), absf(pos.z - centre.z)) - CLIFF_DEPTH.y - 1.0)
				footprint = minf(footprint, room_left)
				footprint = minf(footprint, Vector2(pos.x - start.x, pos.z - start.z).length() - 5.0)
				footprint = minf(footprint, Vector2(pos.x - vault.x, pos.z - vault.z).length() - DAIS_RADIUS - DAIS_RAMP_LENGTH - 1.5)
				footprint = minf(footprint, _link_clearance(pos) - 1.0)
				footprint = minf(footprint, _map.league_site_clearance(pos) - 1.0)
				if _map.secret and _map.secret.access != SecretRoomBuilder.Access.CRACKED:
					footprint = minf(footprint, Vector2(pos.x - _map.secret.centre.x, pos.z - _map.secret.centre.z).length() - SecretRoomBuilder.OUTCROP_CLEARANCE)
				for other in _map.hills:
					footprint = minf(footprint, (Vector2(pos.x, pos.z) - other["centre"]).length() - float(other["footprint"]) * 0.8)
				if footprint < HILL_MIN_FOOTPRINT * _map.layout.hill_scale:
					continue
				if _map.water and _map.water.is_wet(pos, footprint + 1.0):
					continue
				if _map.park and _map.park.blocks(pos, footprint):
					continue
				var height := minf(randf_range(HILL_HEIGHT.x, HILL_HEIGHT.y) * _map.layout.hill_scale, footprint * HILL_MAX_RISE)
				_add_hill(pos, footprint, height)
				break

func _near_hill(pos: Vector3, margin: float) -> bool:
	for h in _map.hills:
		if (Vector2(pos.x, pos.z) - h["centre"]).length() < float(h["footprint"]) + margin:
			return true
	return false

## Distance from pos to the nearest climb link end.
func _link_clearance(pos: Vector3) -> float:
	var best := INF
	for child in _map.get_children():
		if child is NavigationLink3D:
			for p in [child.start_position, child.end_position]:
				best = minf(best, Vector2(pos.x - p.x, pos.z - p.z).length())
	return best

## A sphere cap `height` tall whose foot is a circle of radius `footprint`
## on the ground at pos.y.
func _add_hill(pos: Vector3, footprint: float, height: float) -> void:
	var r := (footprint * footprint + height * height) / (2.0 * height)
	_map.hills.append({"centre": Vector2(pos.x, pos.z), "ground": pos.y, "footprint": footprint, "height": height, "r": r})
	var body := StaticBody3D.new()
	body.name = "Hill"
	body.position = pos
	_map.add_child(body)
	var mesh := MeshInstance3D.new()
	mesh.mesh = _hill_mesh(r, height, pos)
	if _floor_mat:
		mesh.material_override = _floor_mat
	body.add_child(mesh)
	var shape := SphereShape3D.new()
	shape.radius = r
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0, height - r, 0)  # its top is the hill's top
	body.add_child(collision)

## Rings from the top down to just under the ground; UVs in world XZ so
## the ground texture runs on across the hill.
func _hill_mesh(r: float, height: float, origin: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot := acos(clampf((r - height - HILL_SKIRT) / r, -1.0, 1.0))
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(origin.x, origin.z) * 0.25)
	st.add_vertex(Vector3(0, height, 0))
	for i in range(1, HILL_RINGS + 1):
		var theta := foot * i / HILL_RINGS
		for j in HILL_SEGMENTS:
			var phi := TAU * j / HILL_SEGMENTS
			var n := Vector3(sin(theta) * cos(phi), cos(theta), sin(theta) * sin(phi))
			var v := n * r - Vector3(0, r - height, 0)
			st.set_normal(n)
			st.set_uv(Vector2(origin.x + v.x, origin.z + v.z) * 0.25)
			st.add_vertex(v)
	for j in HILL_SEGMENTS:
		st.add_index(0)
		st.add_index(1 + j)
		st.add_index(1 + (j + 1) % HILL_SEGMENTS)
	for i in range(HILL_RINGS - 1):
		var inner := 1 + i * HILL_SEGMENTS
		var outer := inner + HILL_SEGMENTS
		for j in HILL_SEGMENTS:
			var k := (j + 1) % HILL_SEGMENTS
			st.add_index(inner + j)
			st.add_index(outer + j)
			st.add_index(outer + k)
			st.add_index(inner + j)
			st.add_index(outer + k)
			st.add_index(inner + k)
	st.generate_tangents()
	return st.commit()
