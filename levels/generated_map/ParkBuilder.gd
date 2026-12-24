extends RefCounted
class_name ParkBuilder
## The Park's grounds (an open field with park_walks): a promenade curving from
## the gates to the palm house, over the stream by a bridge and up the last
## terrace by steps; side walks to a bandstand, carousel and the like; avenue
## trees, lamps and benches along them; railings round it all, and the street
## of houses beyond.
##
## plan() runs before anything is placed, so hills, the secret and the league
## sites leave the ways clear; build() lays it all once the ground stands.
## Pieces: tools/blender/build_park.py (fronts face local +Z here).

const BRIDGE := preload("res://assets/models/doodads/buildings/pk_bridge.glb")
const STEPS := preload("res://assets/models/doodads/buildings/pk_steps.glb")
const GATE := preload("res://assets/models/doodads/buildings/pk_gate.glb")
const RAILING := preload("res://assets/models/doodads/buildings/pk_railing.glb")
const RAILING_SHORT := preload("res://assets/models/doodads/buildings/pk_railing_short.glb")
const FOUNTAIN := preload("res://assets/models/doodads/buildings/pk_fountain.glb")
const BED := preload("res://assets/models/doodads/town/pk_bed.glb")
const LAMP := preload("res://assets/models/doodads/town/tv_lamp.glb")
const BENCH := preload("res://assets/models/doodads/town/tv_bench.glb")

const PROMENADE_W := 5.0
const WALK_W := 2.6
const EDGING_W := 0.22
const PATH_LIFT := 0.03
const BRIDGE_LENGTH := 9.0
const STEPS_RUN := 4.6
const STEPS_WIDTH := 5.0
const NOTCH := 5.0                  # half-width of terrace side kept free of banks at the steps
const COURT_RADIUS := 9.5
const FOUNTAIN_RADIUS := 3.4
const RING := 2.6                   # paving round a feature
const TREE_STEP := 3.75
const PALM_SETBACK := 2.8           # the palm house stands this far beyond the railings' line
const PALM_REACH := 26.4
const PIECE := 10.0                 # one railing or gate
const STREET := 11.0                # the road between railings and houses
const WALL_HEIGHT := 16.0

var _map: GeneratedMap
var _tileset: MapTileset
var _dresser: RoomDresser
var _graph: MapGraph
var _cell: float

var route: Array[Vector2i] = []
var promenade := PackedVector2Array()
## {"points": PackedVector2Array, "end": Vector2i}
var walks: Array[Dictionary] = []
## Paved rounds: {"at": Vector2, "r" (what stands there, 0 = nothing), "ring"}.
var features: Array[Dictionary] = []
var fountain_cell := Vector2i(-1, -1)
var bridge := {}                    # {"at", "dir"}
var steps := {}                     # {"at", "down"}
var gate_dir := Vector2i.ZERO
var palm_dir := Vector2i.ZERO
var tree_count := 0

func _init(map: GeneratedMap) -> void:
	_map = map
	_tileset = map.tileset
	_dresser = map._dresser
	_graph = map.graph
	_cell = map.cell_size

func plan() -> void:
	_raise_vault()
	_plan_route()
	_plan_fountain()

## ---- Planning -------------------------------------------------------------

func _flat(cell: Vector2i) -> Vector2:
	return Vector2(cell) * _cell

func _side_out(cell: Vector2i, preferred: Vector2i) -> Vector2i:
	for d: Vector2i in [preferred, Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if not _graph.rooms.has(cell + d):
			return d
	return Vector2i.ZERO

## Whether a stream runs between two neighbouring cells.
func _stream_between(a: Vector2i, b: Vector2i) -> bool:
	if _map.water == null:
		return false
	for c in _map.water.channels:
		var axis := 0 if c["axis"] == "x" else 1
		if a[axis] != b[axis] and mini(a[axis], b[axis]) == int(c["index"]):
			return true
	return false

## One terrace: the Vault's corner of the park, its cells beside a stream left low.
func _raise_vault() -> void:
	_map.room_floor = {}
	for cell: Vector2i in _graph.rooms:
		var d := (cell - _graph.vault_cell).abs()
		if maxi(d.x, d.y) > 1 or cell == _graph.start_cell:
			continue
		var wet := false
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			wet = wet or _stream_between(cell, cell + side)
		if not wet:
			_map.room_floor[cell] = GeneratedMap.TERRACE_STEP

## Cell by cell toward the Vault, the turns spread evenly, then rounded off:
## the curve meets every cell border square on, at its middle.
func _plan_route() -> void:
	var at := _graph.start_cell
	route = [at]
	var delta := _graph.vault_cell - at
	var total := delta.abs()
	while at != _graph.vault_cell:
		var left := (_graph.vault_cell - at).abs()
		var go_x := left.y == 0 or (left.x > 0 and float(left.x) / maxi(total.x, 1) >= float(left.y) / maxi(total.y, 1))
		at += Vector2i(signi(delta.x), 0) if go_x else Vector2i(0, signi(delta.y))
		route.append(at)
	gate_dir = _side_out(route[0], route[0] - route[1])
	palm_dir = _side_out(route[-1], route[-1] - route[-2])
	var corners := PackedVector2Array([_flat(route[0]) + Vector2(gate_dir) * _cell / 2.0])
	for cell in route:
		corners.append(_flat(cell))
	corners.append(_flat(route[-1]) + Vector2(palm_dir) * (_cell / 2.0 - 3.0))
	promenade = _resample(_round_off(corners))
	for i in route.size() - 1:
		var a := route[i]
		var b := route[i + 1]
		var mid := (_flat(a) + _flat(b)) / 2.0
		var dir := Vector2(b - a)
		if _stream_between(a, b):
			var best := INF
			for k in promenade.size() - 1:
				for c in _map.water.channels:
					var d := _map.water._distance_to_channel(c, _up(promenade[k]))
					if d < best and promenade[k].distance_to(mid) < _cell / 2.0:
						best = d
						bridge = {"at": promenade[k], "dir": (promenade[k + 1] - promenade[k]).normalized()}
		elif _tier(a) < _tier(b):
			steps = {"at": mid, "down": -dir}

func _tier(cell: Vector2i) -> float:
	return float(_map.room_floor.get(cell, 0.0))

## Corner cutting (ends kept).
static func _round_off(pts: PackedVector2Array) -> PackedVector2Array:
	for pass_i in 4:
		var out := PackedVector2Array([pts[0]])
		for i in pts.size() - 1:
			out.append(pts[i].lerp(pts[i + 1], 0.25))
			out.append(pts[i].lerp(pts[i + 1], 0.75))
		out.append(pts[-1])
		pts = out
	return pts

static func _resample(pts: PackedVector2Array, step := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array([pts[0]])
	var left := step
	for i in pts.size() - 1:
		var a := pts[i]
		var length := a.distance_to(pts[i + 1])
		var done := 0.0
		while length - done >= left:
			done += left
			left = step
			out.append(a.lerp(pts[i + 1], done / length))
		left -= length - done
	out.append(pts[-1])
	return out

func _nearest(pts: PackedVector2Array, p: Vector2) -> Vector2:
	var best := pts[0]
	for q in pts:
		if q.distance_squared_to(p) < best.distance_squared_to(p):
			best = q
	return best

## Midway along the promenade, which parts round it.
func _plan_fountain() -> void:
	var mid := route.size() / 2.0 - 0.5
	var best := INF
	for i in range(1, route.size() - 1):
		var at := _nearest(promenade, _flat(route[i]))
		if absf(i - mid) < best and not _wet(at, FOUNTAIN_RADIUS + RING + 0.5):
			best = absf(i - mid)
			fountain_cell = route[i]
	features.append({"at": _flat(_graph.vault_cell), "r": 0.0, "ring": COURT_RADIUS, "scene": null})
	if fountain_cell.x >= 0:
		features.append({"at": _nearest(promenade, _flat(fountain_cell)), "r": FOUNTAIN_RADIUS, "ring": FOUNTAIN_RADIUS + RING + 0.4, "scene": FOUNTAIN})

## Side walks from the promenade into every cell that can be reached on the
## level and dry, each ending at something worth the walk. Runs once the
## secret and the league sites have their cells.
func plan_walks() -> void:
	var from := {}
	var queue: Array[Vector2i] = route.duplicate()
	queue.shuffle()
	var order: Array[Vector2i] = []
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		var sides := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
		sides.shuffle()
		for d: Vector2i in sides:
			var n := cell + d
			if not _graph.rooms.has(n) or from.has(n) or n in route or _stream_between(cell, n) or _tier(cell) != _tier(n):
				continue
			if _map.secret and _map.secret.blocks(_up(_flat(n))):
				continue
			from[n] = cell
			order.append(n)
			queue.append(n)
	var pool := _tileset.square_centres.filter(func(s: PackedScene) -> bool: return s != null)
	pool.shuffle()
	var spots := {}
	for cell in order:
		var at := _flat(cell)
		if not _map._is_league_cell(cell):
			at += Vector2(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0))
			if not pool.is_empty():
				var scene: PackedScene = pool.pop_back()
				var size := _dresser.measure(scene).size
				var r := maxf(size.x, size.z) / 2.0
				features.append({"at": at, "r": r, "ring": r + RING, "scene": scene, "face": from[cell]})
			else:
				features.append({"at": at, "r": 1.6, "ring": 3.6, "scene": BED})
		spots[cell] = at
	for cell in order:
		var a: Vector2 = spots[from[cell]] if spots.has(from[cell]) else _nearest(promenade, _flat(from[cell]))
		walks.append({"points": _resample(_bow(a, spots[cell])), "end": cell})

## A gently bowed line from a to b.
static func _bow(a: Vector2, b: Vector2) -> PackedVector2Array:
	var side := (b - a).orthogonal() * randf_range(0.06, 0.13) * (1.0 if randf() < 0.5 else -1.0)
	return _round_off(PackedVector2Array([a, a.lerp(b, 0.33) + side, a.lerp(b, 0.67) + side, b]))

## ---- What the rest of the map asks ----------------------------------------

func _up(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)

func _wet(p: Vector2, margin: float) -> bool:
	return _map.water != null and _map.water.is_wet(_up(p), margin)

## Whether something of this radius at pos would stand on a way or a feature.
func blocks(pos: Vector3, radius: float) -> bool:
	var p := Vector2(pos.x, pos.z)
	for q in promenade:
		if q.distance_to(p) < radius + PROMENADE_W / 2.0 + 0.5:
			return true
	for w in walks:
		for q: Vector2 in w["points"]:
			if q.distance_to(p) < radius + WALK_W / 2.0 + 0.5:
				return true
	return features.any(func(f: Dictionary) -> bool: return p.distance_to(f["at"]) < radius + float(f["ring"]))

## pos moved off whatever stands there, for a pack needing `margin` round it.
func clear_of_features(pos: Vector3, margin: float) -> Vector3:
	for f in features:
		var off := Vector2(pos.x, pos.z) - (f["at"] as Vector2)
		var need := float(f["r"]) + margin
		if float(f["r"]) > 0.0 and off.length() < need:
			var dir := off.normalized() if off.length() > 0.1 else Vector2.RIGHT
			for turn in 8:  # not into the stream
				if not _wet((f["at"] as Vector2) + dir.rotated(TAU * turn / 8.0) * need, 1.0):
					dir = dir.rotated(TAU * turn / 8.0)
					break
			var q: Vector2 = (f["at"] as Vector2) + dir * need
			pos = Vector3(q.x, pos.y, q.y)
	return pos

## No bank on this stretch of a terrace's side: the steps stand there.
func notched(p: Vector2) -> bool:
	return not steps.is_empty() and p.distance_to(steps["at"]) < NOTCH

## ---- Building -------------------------------------------------------------

func build() -> void:
	_lay_ways()
	_build_bridge()
	_build_steps()
	_enclose()
	for f in features:
		_build_feature(f)
	_line_promenade()
	_line_walks()
	_reserve_ways()

func _ground(p: Vector2) -> float:
	return _map.terrace_top(_up(p))

func _lay_ways() -> void:
	var paving := _tileset.make_road_material()
	var edging := StandardMaterial3D.new()
	edging.albedo_color = Color(0.62, 0.58, 0.5)
	edging.roughness = 0.9
	var top := SurfaceTool.new()
	var rim := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	rim.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w in walks:
		_ribbon(top, rim, w["points"], WALK_W / 2.0, PATH_LIFT)
	_ribbon(top, rim, promenade, PROMENADE_W / 2.0, PATH_LIFT + 0.012)
	for f in features:
		_round(top, rim, f["at"], f["ring"], PATH_LIFT + 0.024)
	for pair: Array in [[top, paving], [rim, edging]]:
		var st: SurfaceTool = pair[0]
		st.generate_normals()
		st.generate_tangents()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = pair[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_map.add_child(mi)

## Paving and its stone edging along pts; broken where the ground steps and
## under the bridge and the flight of steps.
func _ribbon(top: SurfaceTool, rim: SurfaceTool, pts: PackedVector2Array, half: float, lift: float) -> void:
	var prev: Array = []
	for i in pts.size():
		var dir := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := dir.orthogonal()
		var row: Array = []
		for off: float in [-half - EDGING_W, -half, 0.0, half, half + EDGING_W]:
			var p := pts[i] + side * off
			row.append(_up(p, _ground(p) + lift))
		if not prev.is_empty() and not _broken(pts[i]) and not _broken(pts[i - 1]) and absf(row[2].y - prev[2].y) < 0.5:
			for k in 4:
				_quad(rim if k == 0 or k == 3 else top, prev[k], prev[k + 1], row[k + 1], row[k])
		prev = row

func _broken(p: Vector2) -> bool:
	if not bridge.is_empty() and absf((p - (bridge["at"] as Vector2)).dot(bridge["dir"])) < BRIDGE_LENGTH / 2.0 - 0.4 and p.distance_to(bridge["at"]) < BRIDGE_LENGTH:
		return true
	if not steps.is_empty():
		var along := (p - (steps["at"] as Vector2)).dot(steps["down"])
		return along > -0.5 and along < STEPS_RUN and p.distance_to(steps["at"]) < STEPS_RUN + 1.0
	return false

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var up := (b - a).cross(c - a).y > 0.0
	for v: Vector3 in ([a, c, b, a, d, c] if up else [a, b, c, a, c, d]):
		st.set_uv(Vector2(v.x, v.z))
		st.add_vertex(v)

func _round(top: SurfaceTool, rim: SurfaceTool, at: Vector2, r: float, lift: float) -> void:
	var y := _ground(at) + lift
	var n := 40
	for i in n:
		var a := Vector2.from_angle(TAU * i / n)
		var b := Vector2.from_angle(TAU * (i + 1) / n)
		for v: Vector3 in [_up(at, y), _up(at + a * r, y), _up(at + b * r, y)]:
			top.set_uv(Vector2(v.x, v.z))
			top.add_vertex(v)
		_quad(rim, _up(at + a * r, y - 0.018), _up(at + b * r, y - 0.018), _up(at + b * (r + EDGING_W), y - 0.018), _up(at + a * (r + EDGING_W), y - 0.018))

## A piece as it is modelled, its front (+Z) turned to `face`.
func _stand(scene: PackedScene, p: Vector2, y: float, face: Vector2, solid := true) -> Node3D:
	var node := _dresser._spawn(scene)
	if not solid:
		_map.streets._drop_solid(node)
	node.position = _up(p, y)
	node.rotation.y = atan2(face.x, face.y)
	return node

func _build_bridge() -> void:
	if bridge.is_empty():
		return
	var dir: Vector2 = bridge["dir"]
	_stand(BRIDGE, bridge["at"], 0.0, dir.orthogonal())
	_reserve_round(bridge["at"], BRIDGE_LENGTH / 2.0)

## Walked up as a ramp: the treads are only looks.
func _build_steps() -> void:
	if steps.is_empty():
		return
	var down: Vector2 = steps["down"]
	var node := _stand(STEPS, steps["at"], GeneratedMap.TERRACE_STEP, down, false)
	var body := StaticBody3D.new()
	node.add_child(body)
	var w := STEPS_WIDTH / 2.0
	var drop := GeneratedMap.TERRACE_STEP
	_add_prism(body, -w, w, [Vector2(0.4, 0.01), Vector2(0.0, 0.01), Vector2(-STEPS_RUN, -drop), Vector2(0.4, -drop)])
	for s: float in [-1.0, 1.0]:
		var a := minf(s * w, s * (w + 0.6))
		_add_prism(body, a, a + 0.6, [Vector2(0.8, 0.6), Vector2(-STEPS_RUN - 0.4, -drop + 0.6), Vector2(-STEPS_RUN - 0.4, -drop - 0.5), Vector2(0.8, -drop - 0.5)])
	_reserve_round((steps["at"] as Vector2) + down * STEPS_RUN / 2.0, STEPS_RUN / 2.0 + 1.6)

## profile: (uphill, height) points, drawn out from x0 to x1.
func _add_prism(body: StaticBody3D, x0: float, x1: float, profile: Array) -> void:
	var pts := PackedVector3Array()
	for p: Vector2 in profile:
		pts.append(Vector3(x0, p.y, -p.x))
		pts.append(Vector3(x1, p.y, -p.x))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)

## Railings along the field's edge (the gates behind the start, the palm
## house behind the Vault), a wall nothing passes, the road and its houses.
func _enclose() -> void:
	for e in _map.boundary_edges():
		var cell: Vector2i = e["cell"]
		var out := Vector2(e["dir"])
		var along := out.orthogonal()
		var mid := _flat(cell) + out * _cell / 2.0
		var y := _tier(cell)
		var palm := cell == _graph.vault_cell and Vector2i(out) == palm_dir
		if palm:
			_stand(_tileset.vault_landmark, mid + out * PALM_SETBACK, y, -out)
			var gap := (_cell - PALM_REACH) / 2.0
			for s: float in [-1.0, 1.0]:
				_stand(RAILING_SHORT, mid + along * s * (_cell - gap) / 2.0, y, -out, false).scale.x = gap / 2.0
			_dresser.reserve(_square(mid, 7.0))
		else:
			var n := roundi(_cell / PIECE)
			for i in n:
				var gate := cell == _graph.start_cell and Vector2i(out) == gate_dir and i == n / 2
				var piece := _stand(GATE if gate else RAILING, mid + along * ((i + 0.5) / n - 0.5) * _cell, y, -out, false)
				piece.scale.x = _cell / n / PIECE
		var body := StaticBody3D.new()
		LedgeClimb.forbid(body)
		var shape := BoxShape3D.new()
		shape.size = Vector3(_cell + 0.8, WALL_HEIGHT, 0.8)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
		body.position = _up(mid + out * 0.25, WALL_HEIGHT / 2.0)
		body.rotation.y = atan2(out.x, out.y)
		_map.add_child(body)
	var lo := Vector2.ONE * -_cell / 2.0
	var hi := lo + Vector2(_graph.dims) * _cell
	var road := (load("res://assets/materials/building/setts.tres") as StandardMaterial3D).duplicate() as StandardMaterial3D
	road.uv1_triplanar = true
	road.uv1_world_triplanar = true
	road.uv1_scale = Vector3.ONE * 0.5
	road.vertex_color_use_as_albedo = false
	var wide := STREET + 14.0
	for r: Rect2 in [Rect2(lo - Vector2.ONE * wide, Vector2(hi.x - lo.x + wide * 2.0, wide)), Rect2(lo.x - wide, hi.y, hi.x - lo.x + wide * 2.0, wide),
			Rect2(lo.x - wide, lo.y, wide, hi.y - lo.y), Rect2(hi.x, lo.y, wide, hi.y - lo.y)]:
		_map.streets._lay(r, 0.0, road)
	lo -= Vector2.ONE * STREET
	hi += Vector2.ONE * STREET
	var corners := [Vector3(lo.x, 0, lo.y), Vector3(hi.x, 0, lo.y), Vector3(hi.x, 0, hi.y), Vector3(lo.x, 0, hi.y)]
	var segments: Array[Dictionary] = []
	for i in 4:
		var from: Vector3 = corners[i]
		var to: Vector3 = corners[(i + 1) % 4]
		var along := (to - from).normalized()
		segments.append({"from": from, "to": to, "normal": Vector3(-along.z, 0, along.x), "grand": false, "water": false})
	_map.streets.line_edges(segments)

func _build_feature(f: Dictionary) -> void:
	var at: Vector2 = f["at"]
	_reserve_round(at, float(f["ring"]) + 0.3)
	if f["scene"] == null:  # the Vault's court: beds in its corners
		for i in 4:
			var p := at + Vector2.from_angle(TAU * (i + 0.5) / 4.0) * (COURT_RADIUS + 2.6)
			_stand(BED, p, _ground(p), Vector2.DOWN)
		# Nothing between the court and the palm house.
		for k in 4:
			_dresser.reserve(_square(at + Vector2(palm_dir) * k * 4.0, 12.0))
		return
	var face := Vector2.DOWN
	if f.has("face"):
		face = (_flat(f["face"]) - at).normalized()
	_stand(f["scene"], at, _ground(at), face)

func _square(p: Vector2, half: float) -> Rect2:
	return Rect2(p - Vector2.ONE * half, Vector2.ONE * half * 2.0)

## A round as strips, so its corners stay free.
func _reserve_round(at: Vector2, r: float) -> void:
	for k in 5:
		var y := r * (k * 0.4 - 0.8)
		var x := sqrt(maxf(r * r - y * y, 0.01))
		_dresser.reserve(Rect2(at.x - x, at.y + y - r * 0.2, x * 2.0, r * 0.4))

func _reserve_ways() -> void:
	for p in promenade:
		_dresser.reserve(_square(p, PROMENADE_W / 2.0 + 0.2))
	for w in walks:
		for p: Vector2 in w["points"]:
			_dresser.reserve(_square(p, WALK_W / 2.0 + 0.2))

## Whether a verge piece may stand at p, on the way's own level.
func _verge_free(p: Vector2, level: float, room: float) -> bool:
	if _wet(p, 1.2 + room) or absf(_ground(p) - level) > 0.05:
		return false
	var pos := _up(p, level)
	if blocks(pos, room):
		return false
	if _map.in_league_site(pos, room) or (_map.secret and _map.secret.blocks(pos)):
		return false
	return not _dresser._overlaps(_square(p, room))

## Trees in pairs down both sides; between them lamps, benches and beds in turn.
func _line_promenade() -> void:
	var trees := _tileset.street_trees.filter(func(s: PackedScene) -> bool: return s != null)
	var total := promenade.size()
	var i := 9  # past the gates
	var k := 0
	while i < total - 6:
		var p := promenade[i]
		var side := (promenade[i + 1] - promenade[i - 1]).normalized().orthogonal()
		for s: float in [-1.0, 1.0]:
			var face := -side * s
			if k % 2 == 0:
				var at := p + side * s * (PROMENADE_W / 2.0 + 1.5)
				if not trees.is_empty() and _verge_free(at, _ground(p), 0.7):
					_plant(trees.pick_random(), at)
			else:
				var lamp := (k % 4 == 1) == (s > 0.0)
				var near := p + side * s * (PROMENADE_W / 2.0 + (0.75 if lamp else 0.95))
				if lamp and _verge_free(near, _ground(p), 0.2):
					_stand(LAMP, near, _ground(p), face)
					_dresser.reserve(_square(near, 0.4))
				elif not lamp and k % 8 < 4 and _verge_free(near, _ground(p), 0.4):
					_stand(BENCH, near, _ground(p), face)
					_dresser.reserve(_square(near, 1.0))
				elif not lamp and k % 8 >= 4:
					var bed := near + side * s * 1.3
					if _verge_free(bed, _ground(p), 1.6):
						_stand(BED, bed, _ground(p), face)
						_dresser.reserve(_square(bed, 1.8))
		i += roundi(TREE_STEP)
		k += 1

func _plant(scene: PackedScene, p: Vector2) -> void:
	var tree := _dresser._spawn(scene)
	tree.scale = Vector3.ONE * randf_range(0.9, 1.05)
	tree.rotation.y = randf() * TAU
	tree.position = _up(p, _ground(p))
	_dresser._add_trunk_collision(tree, _dresser._local_bounds(tree))
	_dresser.reserve(_square(p, 0.8))
	tree_count += 1

## A lamp half way along each side walk, and a bench where it ends.
func _line_walks() -> void:
	for w in walks:
		var pts: PackedVector2Array = w["points"]
		var i := pts.size() / 2
		if i < 2:
			continue
		var side := (pts[i + 1] - pts[i - 1]).normalized().orthogonal() * (1.0 if randf() < 0.5 else -1.0)
		var at := pts[i] + side * (WALK_W / 2.0 + 0.7)
		if _verge_free(at, _ground(pts[i]), 0.18):
			_stand(LAMP, at, _ground(at), -side)
			_dresser.reserve(_square(at, 0.4))
		var seat := pts[i - 2] - side * (WALK_W / 2.0 + 0.9)
		if _verge_free(seat, _ground(pts[i]), 0.38):
			_stand(BENCH, seat, _ground(seat), side)
			_dresser.reserve(_square(seat, 1.0))
