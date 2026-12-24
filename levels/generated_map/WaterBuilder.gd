extends RefCounted
class_name WaterBuilder
## Water for generated maps.
##   River  - wide and deep; runs edge to edge along the boundary between two
##            rows (or columns) of cells, meandering, so pack spots at cell
##            centres stay dry. Invisible bank walls (collision layer 2, which
##            stops characters but not projectiles or sight lines) keep you
##            out except at one shallow ford per cell it passes.
##   Stream - narrow and shallow, routed the same way; wade straight across.
##   Pool   - a shallow round pond in a cell (Bayou marsh, tide pools).
##   Sea    - a sheet of shallows: the whole field (islands: the hills stand
##            out of it), a strip along the outer sides (Beach, Shore), or a
##            flooded room. Ground is ground; the water is a surface over it,
##            so you're wading wherever your feet are below it. Open sides
##            look out over deep water.
## Wading slows anyone in the water (wading_factor()).

const WATER_SHADER := preload("res://shaders/river_water.gdshader")
const WAKES := preload("res://levels/generated_map/WaterWakes.gd")
const STEP := 5.0
const RIVER_WIDTH := 9.0
const STREAM_WIDTH := 3.5
const FORD_WIDTH := 6.0
const MEANDER := 0.14               # of cell size
const SURFACE_Y := 0.06
## Sea and pool surfaces sit a little higher, so hill feet and banks drown.
const SHEET_Y := 0.14
const BANK_WALL_HEIGHT := 3.0
const BANK_WALL_LAYER := 2
const WADE_SLOW := 0.7
const PROP_SPACING := 3.2
## Sheets fade out over this distance at a shoreline.
const SHORE_FADE := 6.0
## Deep water past the open sides: how far it reaches, and how far below
## the ground it lies (land floors hide it; the field never shows it).
const OCEAN_REACH := 420.0
const OCEAN_Y := -0.25
const SEABED_Y := -4.0

## The map being played, for wading checks; null off a map with water.
static var current: WaterBuilder

## {"points": PackedVector3Array, "half": float, "deep": bool, "fords": Array[float]}
var channels: Array[Dictionary] = []
## Shallow pools: {"centre": Vector2, "radius": float, "surface": float}.
var pools: Array[Dictionary] = []
## Sea shallows: {"rect": Rect2, "surface": float, "slow": float, "fade": Vector2}
## (fade: toward the shore, or zero).
var sheets: Array[Dictionary] = []
## Outer grid sides (Vector2i directions) that open onto deep water.
var sea_sides: Array[Vector2i] = []
var flooded := false

var _map: Node3D  # the GeneratedMap; untyped so Player/Enemy can use this class without a load cycle

## The Campaign world while you are in it (CampaignWorld): it has its own water.
static var open_world: Node3D

static func wading_factor(pos: Vector3) -> float:
	if is_instance_valid(open_world):
		return open_world.call(&"slow_at", pos)
	if current == null or not is_instance_valid(current._map):
		return 1.0
	return current.slow_at(pos)

func _init(map: Node3D) -> void:
	_map = map
	current = self

## Routes `rivers` rivers then `streams` streams on free cell boundaries.
## Called before the terrain so mounds can keep out of the channels.
func plan(graph: MapGraph, cell_size: float, rivers: int, streams: int) -> void:
	var boundaries := _free_boundaries(graph)
	if _map.tileset and _map.tileset.park_walks:  # one the promenade has to bridge
		boundaries = boundaries.filter(func(b: Dictionary) -> bool:
			var axis := 0 if b["axis"] == "x" else 1
			return (graph.start_cell[axis] <= int(b["index"])) != (graph.vault_cell[axis] <= int(b["index"])))
	boundaries.shuffle()
	for i in rivers + streams:
		if boundaries.is_empty():
			break
		channels.append(_route(boundaries.pop_back(), graph, cell_size, i < rivers))

## The water surfaces, bank walls and bank dressing for everything planned.
func build(props: Array[PackedScene], dresser: Object) -> void:
	for channel in channels:
		_build_channel(channel, props, dresser)
	for pool in pools:
		_build_pool(pool, props, dresser)
	for sheet in sheets:
		if sheet.has("side"):
			_map.add_child(_strip_mesh(sheet))
		elif not flooded:
			_map.add_child(_sheet_mesh(sheet["rect"], float(sheet["surface"]), sheet["fade"]))
	if flooded or not sea_sides.is_empty():
		_build_ocean()
	if not (channels.is_empty() and pools.is_empty() and sheets.is_empty()):
		var wakes: Node3D = WAKES.new()
		wakes.name = "WaterWakes"
		wakes.set(&"water", self)
		_map.add_child(wakes)

## Spots spread over the pools and streams, for marsh lights.
func spots(every := 11.0) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for pool in pools:
		out.append(Vector3(pool["centre"].x, pool["surface"], pool["centre"].y))
	for c in channels:
		var gone := every * 0.5
		var pts: PackedVector3Array = c["points"]
		for i in range(1, pts.size()):
			gone += pts[i].distance_to(pts[i - 1])
			if gone >= every:
				gone = 0.0
				out.append(Vector3(pts[i].x, SURFACE_Y, pts[i].z))
	return out

## Height of the water surface over pos, or NAN on dry ground.
func surface_at(pos: Vector3) -> float:
	for c in channels:
		if _distance_to_channel(c, pos) <= float(c["half"]) and pos.y < SURFACE_Y + 0.5:
			return SURFACE_Y
	var p := Vector2(pos.x, pos.z)
	for pool in pools:
		if pos.y < float(pool["surface"]) + 0.3 and p.distance_to(pool["centre"]) <= float(pool["radius"]):
			return float(pool["surface"])
	for s in sheets:
		if pos.y < float(s["surface"]) and _in_sheet(s, p):
			return float(s["surface"])
	return NAN

## Movement multiplier at pos: rivers, streams and pools WADE_SLOW, sea
## shallows their own, dry ground 1.
func slow_at(pos: Vector3) -> float:
	if wading_at(pos):
		return WADE_SLOW
	var p := Vector2(pos.x, pos.z)
	for s in sheets:
		if pos.y < float(s["surface"]) and _in_sheet(s, p):
			return float(s["slow"])
	return 1.0

func wading_at(pos: Vector3) -> bool:
	for c in channels:
		# Not from up on a bridge.
		if pos.y < SURFACE_Y + 0.5 and _distance_to_channel(c, pos) <= float(c["half"]):
			return true
	var p := Vector2(pos.x, pos.z)
	for pool in pools:
		if pos.y < float(pool["surface"]) + 0.3 and p.distance_to(pool["centre"]) <= float(pool["radius"]):
			return true
	return false

## Inside a channel or pool (with margin), for keeping spawns and props dry.
## Sea shallows don't count: things stand in them.
func is_wet(pos: Vector3, margin: float = 1.0) -> bool:
	for c in channels:
		if _distance_to_channel(c, pos) <= float(c["half"]) + margin:
			return true
	var p := Vector2(pos.x, pos.z)
	for pool in pools:
		if p.distance_to(pool["centre"]) <= float(pool["radius"]) + margin:
			return true
	return false

## Under a sea sheet at ground height `ground` (sea props go there).
func in_sea(pos: Vector3, ground: float) -> bool:
	var p := Vector2(pos.x, pos.z)
	for s in sheets:
		if ground < float(s["surface"]) - 0.02 and _in_sheet(s, p):
			return true
	return false

func has_sea() -> bool:
	return not sheets.is_empty()

## Moves a point out of the water toward `toward` (a cell centre).
func dry_point(pos: Vector3, toward: Vector3) -> Vector3:
	var p := pos
	for i in 24:
		if not is_wet(p, 1.2):
			return p
		p = p.move_toward(toward, 1.0)
	return toward

## Boundaries between rows/columns that don't touch the vault's (its dais
## and ramp reach toward them) and have land on both sides the whole way:
## {"axis": "x"/"z", "index": i}.
func _free_boundaries(graph: MapGraph) -> Array:
	var out := []
	for i in graph.dims.y - 1:
		if i != graph.vault_cell.y and i + 1 != graph.vault_cell.y and _full_line(graph, "z", i):
			out.append({"axis": "z", "index": i})
	for i in graph.dims.x - 1:
		if i != graph.vault_cell.x and i + 1 != graph.vault_cell.x and _full_line(graph, "x", i):
			out.append({"axis": "x", "index": i})
	return out

func _full_line(graph: MapGraph, axis: String, index: int) -> bool:
	var length := graph.dims.x if axis == "z" else graph.dims.y
	for t in length:
		for side in [index, index + 1]:
			var cell := Vector2i(t, side) if axis == "z" else Vector2i(side, t)
			if not graph.rooms.has(cell):
				return false
	return true

func _route(b: Dictionary, graph: MapGraph, cell_size: float, deep: bool) -> Dictionary:
	var line: float = (int(b["index"]) + 0.5) * cell_size
	var length := graph.dims.x if b["axis"] == "z" else graph.dims.y
	var start := -cell_size * 0.5
	var finish := (length - 0.5) * cell_size
	var amp := cell_size * MEANDER
	var f1 := randf_range(0.04, 0.08)
	var f2 := randf_range(0.11, 0.17)
	var p1 := randf() * TAU
	var p2 := randf() * TAU
	var points := PackedVector3Array()
	var t := start
	while t <= finish + 0.01:
		var off := amp * (0.7 * sin(t * f1 + p1) + 0.3 * sin(t * f2 + p2))
		points.append(Vector3(t, SURFACE_Y, line + off) if b["axis"] == "z" else Vector3(line + off, SURFACE_Y, t))
		t += STEP
	var fords: Array[float] = []
	if deep:
		for col in length:
			fords.append((col + randf_range(-0.25, 0.25)) * cell_size)
	return {"points": points, "half": (RIVER_WIDTH if deep else STREAM_WIDTH) / 2.0, "deep": deep, "fords": fords, "axis": b["axis"], "index": b["index"]}

## ---- Sea -------------------------------------------------------------------

## Flooded fields: shallows over every cell. Otherwise up to `side_count`
## outer sides (never the start's or the Vault's) become a strip of shallows
## `band` cells deep along every exposed cell edge facing them.
func plan_sea(graph: MapGraph, cell_size: float, flood: bool, side_count: int, band: float, slow: float) -> void:
	var half := cell_size / 2.0
	if flood:
		flooded = true
		for cell in graph.rooms:
			var c := Vector2(cell) * cell_size
			sheets.append({"rect": Rect2(c - Vector2.ONE * half, Vector2.ONE * cell_size), "surface": SHEET_Y, "slow": slow, "fade": Vector2.ZERO})
		return
	if side_count <= 0:
		return
	var sides: Array[Vector2i] = []
	for side in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if not (_on_side(graph, graph.start_cell, side) or _on_side(graph, graph.vault_cell, side)):
			sides.append(side)
	sides.shuffle()
	# Two sea sides prefer opposite ones (a spit between two shores).
	if side_count >= 2 and sides.size() >= 2:
		for i in range(1, sides.size()):
			if sides[i] == -sides[0]:
				var pair: Array[Vector2i] = [sides[0], sides[i]]
				sides = pair
				break
	sea_sides.assign(sides.slice(0, mini(side_count, sides.size())))
	# One strip of shallows along each sea side, its shore wandering in and
	# out (SHORE_AMP) instead of following the cell grid.
	var depth := clampf(band, 0.1, 0.45) * cell_size
	var bounds := Rect2(Vector2(-half, -half), Vector2(graph.dims) * cell_size)
	for side in sea_sides:
		var noise := FastNoiseLite.new()
		noise.seed = randi()
		noise.frequency = 1.0 / 26.0
		noise.fractal_octaves = 3
		var x_axis := side.x != 0
		var outer := (bounds.end.x if side.x > 0 else bounds.position.x) if x_axis else (bounds.end.y if side.y > 0 else bounds.position.y)
		var span := Vector2(bounds.position.y, bounds.end.y) if x_axis else Vector2(bounds.position.x, bounds.end.x)
		var reach := depth + SHORE_AMP + 1.0
		var rect := Rect2(Vector2(outer - reach if side.x > 0 else outer, span.x), Vector2(reach, span.y - span.x)) if x_axis \
				else Rect2(Vector2(span.x, outer - reach if side.y > 0 else outer), Vector2(span.y - span.x, reach))
		sheets.append({"rect": rect, "surface": SHEET_Y, "slow": slow, "fade": -Vector2(side),
			"side": side, "outer": outer, "span": span, "depth": depth, "noise": noise})

## Shore strips: how far the water reaches in from the outer edge at `along`.
const SHORE_AMP := 6.0

static func _strip_depth(s: Dictionary, along: float) -> float:
	return float(s["depth"]) + (s["noise"] as FastNoiseLite).get_noise_1d(along) * SHORE_AMP

## Inside a sheet: its rect, and for a shore strip, seaward of its wavy shore.
static func _in_sheet(s: Dictionary, p: Vector2) -> bool:
	if not (s["rect"] as Rect2).has_point(p):
		return false
	if not s.has("side"):
		return true
	var side: Vector2i = s["side"]
	var along := p.y if side.x != 0 else p.x
	var from_outer := absf((p.x if side.x != 0 else p.y) - float(s["outer"]))
	return from_outer <= _strip_depth(s, along)

func _on_side(graph: MapGraph, cell: Vector2i, side: Vector2i) -> bool:
	return not graph.rooms.has(cell + side) and not graph.in_grid(cell + side)

## Sea sides are boundary edges with no ridge.
func is_sea_edge(cell: Vector2i, dir: Vector2i, graph: MapGraph) -> bool:
	if flooded:
		return true
	return dir in sea_sides and not graph.rooms.has(cell + dir)

## Deep water past the open sides, over a dark seabed. It lies under the
## ground, so the field's own floors hide it.
func _build_ocean() -> void:
	var graph: MapGraph = _map.get(&"graph")
	var cs: float = _map.get(&"cell_size")
	var lo := Vector2(-cs / 2.0, -cs / 2.0)
	var hi := lo + Vector2(graph.dims) * cs
	var rects: Array[Rect2] = []
	if flooded:
		rects.append(Rect2(lo - Vector2.ONE * OCEAN_REACH, hi - lo + Vector2.ONE * OCEAN_REACH * 2.0))
	else:
		for side in sea_sides:
			var r := Rect2(lo - Vector2.ONE * OCEAN_REACH, hi - lo + Vector2.ONE * OCEAN_REACH * 2.0)
			match side:
				Vector2i.RIGHT: r = Rect2(Vector2(hi.x, r.position.y), Vector2(OCEAN_REACH, r.size.y))
				Vector2i.LEFT: r = Rect2(Vector2(lo.x - OCEAN_REACH, r.position.y), Vector2(OCEAN_REACH, r.size.y))
				Vector2i.DOWN: r = Rect2(Vector2(r.position.x, hi.y), Vector2(r.size.x, OCEAN_REACH))
				Vector2i.UP: r = Rect2(Vector2(r.position.x, lo.y - OCEAN_REACH), Vector2(r.size.x, OCEAN_REACH))
			rects.append(r)
	for i in rects.size():
		var r: Rect2 = rects[i]
		# Flooded: one sheet over the shallows and the deep, tinted like ankle-deep
		# lagoon water where the floor is close.
		var mat := _water_material(0.0, 0.05, {"profile": 2, "depth_m": 0.55, "floor_gap": SHEET_Y}) if flooded \
				else _water_material(1.0, 0.02, {"profile": 2, "depth_m": 0.0, "floor_gap": 0.3})
		var surface := _plane(r, SHEET_Y if flooded else OCEAN_Y - i * 0.02, mat)
		surface.name = "Ocean"
		_map.add_child(surface)
		var bed_mat := StandardMaterial3D.new()
		bed_mat.albedo_color = Color(0.02, 0.07, 0.09)
		bed_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var bed := _plane(r, SEABED_Y - i * 0.02, bed_mat)
		bed.name = "Seabed"
		_map.add_child(bed)

## Flooded maps: how deep the sea floor is cut at p by a river, 0 at its fords.
const CHANNEL_BED := -2.4

func channel_bed(p: Vector2) -> float:
	var y := 0.0
	for c in channels:
		var at := Vector3(p.x, 0.0, p.y)
		var half: float = c["half"]
		var d := _distance_to_channel(c, at)
		if d >= half:
			continue
		var ford := INF
		for f in c["fords"]:
			ford = minf(ford, absf(_along(c, at) - float(f)))
		y = minf(y, CHANNEL_BED * smoothstep(half, half * 0.35, d) * smoothstep(FORD_WIDTH / 2.0, FORD_WIDTH / 2.0 + 3.0, ford))
	return y

func _plane(r: Rect2, y: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = r.size
	mi.mesh = plane
	mi.position = Vector3(r.get_center().x, y, r.get_center().y)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## A flooded room (rooms layouts): shallows over its floor, no shore fade.
func add_room_sheet(rect: Rect2, floor_y: float, slow: float) -> void:
	sheets.append({"rect": rect, "surface": floor_y + SHEET_Y, "slow": slow, "fade": Vector2.ZERO})

## A flat sheet over `rect`. UV.x runs in metres (ripples), UV.y is 0.5
## (open water) except toward `fade`, where it falls to 0 over SHORE_FADE so
## the shoreline softens.
func _sheet_mesh(rect: Rect2, y: float, fade: Vector2) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Rows across the fade axis (or one quad when there's no fade).
	var stops: Array[float] = [0.0, 1.0]
	if fade != Vector2.ZERO:
		var span := absf(rect.size.x if fade.x != 0.0 else rect.size.y)
		stops = [0.0]
		for d in [SHORE_FADE * 0.3, SHORE_FADE * 0.65, SHORE_FADE]:
			if d < span:
				stops.append(d / span)
		stops.append(1.0)
	var corner := func(t: float, u: float) -> Vector3:
		# t: 0..1 from the shore edge inward-to-sea; u: 0..1 along it.
		var p: Vector2
		if fade.x != 0.0:
			var x := rect.end.x - t * rect.size.x if fade.x > 0.0 else rect.position.x + t * rect.size.x
			p = Vector2(x, rect.position.y + u * rect.size.y)
		elif fade.y != 0.0:
			var z := rect.end.y - t * rect.size.y if fade.y > 0.0 else rect.position.y + t * rect.size.y
			p = Vector2(rect.position.x + u * rect.size.x, z)
		else:
			p = rect.position + Vector2(t, u) * rect.size
		return Vector3(p.x, y, p.y)
	var span_len := absf(rect.size.x if fade.x != 0.0 else rect.size.y)
	for i in stops.size() - 1:
		var t0: float = stops[i]
		var t1: float = stops[i + 1]
		var v := [corner.call(t0, 0.0), corner.call(t1, 0.0), corner.call(t1, 1.0), corner.call(t0, 1.0)]
		var uv_y := func(t: float) -> float:
			return 0.5 if fade == Vector2.ZERO else 0.5 * clampf(t * span_len / SHORE_FADE, 0.0, 1.0)
		var ys := [uv_y.call(t0), uv_y.call(t1), uv_y.call(t1), uv_y.call(t0)]
		for k in [0, 1, 2, 0, 2, 3]:
			var p: Vector3 = v[k]
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(p.x + p.z, ys[k]))
			st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.name = "Shallows"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _water_material(0.0, 0.05, {"profile": 1, "depth_m": 0.55 if fade == Vector2.ZERO else 0.8, "floor_gap": SHEET_Y})
	return mi

## A shore strip's surface: from its wavy shore (faded, foamy) out to the
## grid's edge, where the deep water starts.
func _strip_mesh(s: Dictionary) -> MeshInstance3D:
	var side: Vector2i = s["side"]
	var x_axis := side.x != 0
	var span: Vector2 = s["span"]
	var outer: float = s["outer"]
	var inward := -float(side.x if x_axis else side.y)
	var y: float = s["surface"]
	# Across the strip: shore, a few steps of fade, then out to the edge.
	var steps: Array[float] = [0.0, SHORE_FADE * 0.25, SHORE_FADE * 0.6, SHORE_FADE, -1.0]
	var at := func(along: float, from_shore: float) -> Vector3:
		var d := _strip_depth(s, along)
		var reach := maxf(d - from_shore, 0.0) if from_shore >= 0.0 else -7.0  # -1: past the ground's edge, over the deep water
		var across := outer + inward * reach
		return Vector3(across, y, along) if x_axis else Vector3(along, y, across)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var t := span.x - 2.0
	while t < span.y + 2.0:
		var t2 := minf(t + 2.0, span.y + 2.0)
		for k in steps.size() - 1:
			var a0: Vector3 = at.call(t, steps[k])
			var a1: Vector3 = at.call(t, steps[k + 1])
			var b0: Vector3 = at.call(t2, steps[k])
			var b1: Vector3 = at.call(t2, steps[k + 1])
			var u0 := 0.5 * clampf(steps[k] / SHORE_FADE, 0.0, 1.0) if steps[k] >= 0.0 else 0.5
			var u1 := 0.5 * clampf(steps[k + 1] / SHORE_FADE, 0.0, 1.0) if steps[k + 1] >= 0.0 else 0.5
			var quad := [[a0, u0], [b0, u0], [b1, u1], [a1, u1]]
			var tri := func(i: int, j: int, l: int) -> void:
				var v := [quad[i], quad[j], quad[l]]
				var front: Vector3 = ((v[2][0] as Vector3) - (v[0][0] as Vector3)).cross((v[1][0] as Vector3) - (v[0][0] as Vector3))
				if front.y < 0.0:
					v = [v[0], v[2], v[1]]
				for e in v:
					var p: Vector3 = e[0]
					st.set_normal(Vector3.UP)
					st.set_uv(Vector2(p.x + p.z, e[1]))
					st.add_vertex(p)
			tri.call(0, 1, 2)
			tri.call(0, 2, 3)
		t = t2
	var mi := MeshInstance3D.new()
	mi.name = "Shallows"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := _water_material(0.0, 0.05, {"profile": 1, "depth_m": 0.9, "floor_gap": SHEET_Y, "foam": 1.0})
	mi.material_override = mat
	return mi

## ---- Pools -----------------------------------------------------------------

## `count` pools inside `cell` (on its own ground level), clear of the cell
## centre (packs, league sites), the start, the Vault and channels.
func plan_pools(graph: MapGraph, cell_size: float, per_cell: Vector2i, radius: Vector2, ground_of: Callable, fits: Callable = Callable()) -> void:
	if per_cell.y <= 0:
		return
	var cells := graph.rooms.keys()
	cells.sort()
	for cell in cells:
		var room: MapGraph.RoomData = graph.rooms[cell]
		if room.is_start or room.is_vault:
			continue
		var site: Vector3 = _map.call(&"_cell_to_world", cell)
		var centre := Vector2(site.x, site.z)
		for i in randi_range(per_cell.x, per_cell.y):
			var r := randf_range(radius.x, radius.y)
			var reach := cell_size / 2.0 - r - 2.0
			if reach <= 4.0:
				continue
			for attempt in 6:
				var p := centre + Vector2(randf_range(-reach, reach), randf_range(-reach, reach))
				if p.distance_to(centre) < r + 6.0:
					continue
				var at := Vector3(p.x, 0.0, p.y)
				if is_wet(at, r + 1.5):
					continue
				if fits.is_valid() and not fits.call(p, r):
					continue
				pools.append({"centre": p, "radius": r, "surface": float(ground_of.call(cell)) + SHEET_Y})
				break

func _build_pool(pool: Dictionary, props: Array[PackedScene], dresser: Object) -> void:
	var c: Vector2 = pool["centre"]
	var r: float = pool["radius"]
	var y: float = pool["surface"]
	_map.add_child(_disc(c, r, y))
	if dresser:
		dresser.reserve(Rect2(c - Vector2.ONE * (r + 0.5), Vector2.ONE * (r + 0.5) * 2.0))
	var usable := props.filter(func(s): return s != null)
	var lily := usable.filter(func(s: PackedScene): return s.resource_path.to_lower().contains("lily"))
	var reeds := usable.filter(func(s: PackedScene): return not s.resource_path.to_lower().contains("lily"))
	var ground := y - SHEET_Y
	var steps := maxi(6, int(TAU * r / PROP_SPACING))
	for i in steps:
		var a := TAU * i / steps + randf_range(-0.2, 0.2)
		var dir := Vector2(cos(a), sin(a))
		if not reeds.is_empty() and randf() < 0.5:
			var p := c + dir * (r + randf_range(-0.6, 0.5))
			_prop(reeds.pick_random(), Vector3(p.x, ground, p.y), ground)
		if not lily.is_empty() and randf() < 0.25:
			var p2 := c + dir * r * randf_range(0.2, 0.7)
			_prop(lily.pick_random(), Vector3(p2.x, ground, p2.y), ground)

## A round pool surface: UV.y 0.5 in the middle falling to 0 at the rim.
func _disc(c: Vector2, r: float, y: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 28
	var rings: Array[float] = [0.0, 0.55, 0.85, 1.0]
	var pt := func(ring: float, a: float) -> Vector3:
		return Vector3(c.x + cos(a) * r * ring, y, c.y + sin(a) * r * ring)
	for k in rings.size() - 1:
		for j in segments:
			var a0 := TAU * j / segments
			var a1 := TAU * (j + 1) / segments
			var quad := [[rings[k], a0], [rings[k + 1], a0], [rings[k + 1], a1], [rings[k], a1]]
			for idx in [0, 1, 2, 0, 2, 3]:
				var ring: float = quad[idx][0]
				var p: Vector3 = pt.call(ring, quad[idx][1])
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(p.x + p.z, 0.5 * (1.0 - ring)))
				st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.name = "Pool"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _water_material(0.0, 0.03, {"profile": 1, "depth_m": 0.9, "floor_gap": SHEET_Y})
	return mi

## ---- Channels ----------------------------------------------------------------

func _along(c: Dictionary, p: Vector3) -> float:
	return p.x if c["axis"] == "z" else p.z

func _at_ford(c: Dictionary, along: float) -> bool:
	for f in c["fords"]:
		if absf(along - float(f)) <= FORD_WIDTH / 2.0:
			return true
	return false

func _distance_to_channel(c: Dictionary, pos: Vector3) -> float:
	var pts: PackedVector3Array = c["points"]
	var flat := Vector2(pos.x, pos.z)
	var best := INF
	for i in pts.size() - 1:
		var a := Vector2(pts[i].x, pts[i].z)
		var b := Vector2(pts[i + 1].x, pts[i + 1].z)
		var ab := b - a
		var t := clampf((flat - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		best = minf(best, flat.distance_to(a + ab * t))
	return best

func _build_channel(c: Dictionary, props: Array[PackedScene], dresser: Object) -> void:
	var pts: PackedVector3Array = c["points"]
	var half: float = c["half"]
	if not flooded:  # a channel in the sea is cut into its floor instead
		_map.add_child(_ribbon(pts, half, 1.0 if c["deep"] else 0.0))
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var mid := (a + b) * 0.5
		var dir := (b - a).normalized()
		var side := dir.cross(Vector3.UP).normalized()
		# Nothing loose (doodads, chests) is placed in the channel.
		if dresser:
			var lo := Vector2(minf(a.x, b.x), minf(a.z, b.z)) - Vector2.ONE * (half + 0.8)
			var hi := Vector2(maxf(a.x, b.x), maxf(a.z, b.z)) + Vector2.ONE * (half + 0.8)
			dresser.reserve(Rect2(lo, hi - lo))
		if c["deep"] and not _at_ford(c, _along(c, mid)):
			for s in [-1.0, 1.0]:
				_bank_wall(mid + side * s * (half + 0.3), a.distance_to(b) + 0.4, dir)
	_dress_banks(c, props)

## Bank walls: characters only. Projectiles and line-of-sight rays use
## layer 1, so they cross the river.
func _bank_wall(pos: Vector3, length: float, dir: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1 << (BANK_WALL_LAYER - 1)
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, BANK_WALL_HEIGHT, length)
	shape.shape = box
	body.add_child(shape)
	_map.add_child(body)
	body.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), pos + Vector3(0, BANK_WALL_HEIGHT / 2.0, 0))

## Rushes and cattails along the banks; lilypads on deep water.
func _dress_banks(c: Dictionary, props: Array[PackedScene]) -> void:
	var usable := props.filter(func(s): return s != null)
	if usable.is_empty():
		return
	var lily := usable.filter(func(s: PackedScene): return s.resource_path.to_lower().contains("lily"))
	var reeds := usable.filter(func(s: PackedScene): return not s.resource_path.to_lower().contains("lily"))
	var pts: PackedVector3Array = c["points"]
	var half: float = c["half"]
	var travelled := 0.0
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var seg := a.distance_to(b)
		var dir := (b - a) / maxf(seg, 0.001)
		var side := dir.cross(Vector3.UP).normalized()
		var t := fmod(travelled, PROP_SPACING)
		while t < seg:
			var p := a + dir * t
			# Fords are left clear of reeds, so crossings read as gaps.
			if not reeds.is_empty() and randf() < 0.55 and not (c["deep"] and _at_ford(c, _along(c, p))):
				var s := -1.0 if randf() < 0.5 else 1.0
				_prop(reeds.pick_random(), p + side * s * (half + randf_range(-0.4, 0.6)))
			if c["deep"] and not lily.is_empty() and randf() < 0.3 and not _at_ford(c, _along(c, p)):
				_prop(lily.pick_random(), p + side * randf_range(-half * 0.7, half * 0.7))
			t += PROP_SPACING
		travelled += seg

func _prop(scene: PackedScene, at: Vector3, ground: float = 0.0) -> void:
	var park: ParkBuilder = _map.get(&"park")
	if park and park.blocks(at, 0.0):
		return
	var node := scene.instantiate() as Node3D
	_map.add_child(node)
	var tileset: MapTileset = _map.get(&"tileset")
	if tileset and tileset.flora_palette:
		TreeTint.apply(node, tileset.flora_palette)
	node.global_position = Vector3(at.x, ground, at.z)
	node.rotation.y = randf() * TAU
	node.scale = Vector3.ONE * randf_range(0.8, 1.2)
	DrawDistance.apply(node, DrawDistance.range_for_size(2.0))

## The water surface: a strip along the points, UV.x in metres downstream,
## UV.y across.
func _ribbon(pts: PackedVector3Array, half: float, depth: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_u := 0.0
	for i in pts.size():
		var dir := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := dir.cross(Vector3.UP).normalized() * half
		var l := pts[i] - side
		var r := pts[i] + side
		if i > 0:
			along += pts[i].distance_to(pts[i - 1])
			# COLOR.rg: the flow direction, for the shader's ripples.
			var flow := Color(dir.x * 0.5 + 0.5, dir.z * 0.5 + 0.5, 0.0)
			for v in [[prev_l, prev_u, 0.0], [r, along, 1.0], [prev_r, prev_u, 1.0], [prev_l, prev_u, 0.0], [l, along, 0.0], [r, along, 1.0]]:
				st.set_color(flow)
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(v[1], v[2]))
				st.add_vertex(v[0])
		prev_l = l
		prev_r = r
		prev_u = along
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = _water_material(depth, -1.0, {"profile": 0, "width_m": half * 2.0, "depth_m": 1.6, "floor_gap": SURFACE_Y})
	return mi

## The water shader with the style's colours (when it sets them) and, for
## still water, a slow drift instead of a current (flow < 0 keeps the default).
## `extra`: more shader parameters (profile, depth_m, floor_gap, ...).
func _water_material(depth: float, flow: float, extra: Dictionary = {}) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = WATER_SHADER
	mat.render_priority = -2   # under the mist (SwampAir), which is under everything else see-through
	mat.set_shader_parameter("depth", depth)
	for key in extra:
		mat.set_shader_parameter(key, extra[key])
	if flow >= 0.0:
		mat.set_shader_parameter("flow_speed", flow)
		mat.set_shader_parameter("world_ripples", true)
	var tileset: MapTileset = _map.get(&"tileset") if _map else null
	if tileset:
		if tileset.shallow_water_color.a > 0.0:
			mat.set_shader_parameter("shallow_color", tileset.shallow_water_color)
		if tileset.deep_water_color.a > 0.0:
			mat.set_shader_parameter("deep_color", tileset.deep_water_color)
	return mat
