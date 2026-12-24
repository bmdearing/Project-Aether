extends Node
## Lays the aqueduct railway (data/world/rail_lines.json) over the land into
## data/world/rail_net.bin (WorldRailNet). Run after changing the lines, moving
## a node that has a station, or exporting the world again; the slow parts run on worker threads:
##   Godot --headless --path . res://tools/lay_rail.tscn
##
## Each stop gets the best site near its settlement: level, dry, by a road and
## outside the town, with its stairs toward the settlement if it can. Between
## stops the route keeps to gentle ground, goes round settlements, Holdings and
## quest areas, and crosses water where it's short. Arches are placed so roads
## pass between the piers.

const GRADE := 0.1
## Where GRADE would leave the line in a hillside it climbs up to this.
const GRADE_MOST := 0.15
## Piers taller than this look wrong: routes are searched again, TRIES times at
## most, with the ground under the tall stretches made dearer.
const TALL := 45.0
const TRIES := 24
## The bed over the ground, and over water, away from stations.
const CLEAR := 8.5
const CLEAR_WATER := 9.0
## The line runs straight this far either side of a station.
const STRAIGHT := 200.0
const STEP := 2                 ## map pixels a search cell
const CONTROL := 260.0          ## metres between the curve's control points
const KEEP_OFF := {"settlement": 260.0, "holding": 150.0, "outpost": 150.0, "landmark": 150.0}
const SHARP := 0.5              ## radians of turn at one control point
const EMPTY_REGIONS := ["region_014"]     ## the Spine stays empty (user)

var world: WorldData
var roads: WorldRoadNet
var nodes: WorldNodes
var regions: WorldRegions
var off_limits: Array[Vector3] = []      ## x, z, radius

func _ready() -> void:
	var t := Time.get_ticks_msec()
	world = WorldData.get_world()
	nodes = WorldNodes.load_file()
	world.set_pads(nodes, [])
	roads = WorldRoadNet.get_net(world)
	regions = WorldRegions.load_file(world.width, world.height)
	var half := world.size_m() * 0.5
	for n in nodes.nodes:
		off_limits.append(Vector3(n.x - half.x, n.z - half.y, KEEP_OFF.get(n.type, 150.0)))
	for s in WorldRifts.load_sites() + WorldQuestSites.load_sites():
		off_limits.append(Vector3(float(s.x) - half.x, float(s.z) - half.y, 130.0))
	var net := WorldRailNet.new()
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WorldRailNet.LINES))
	for l: Dictionary in spec.lines:
		net.lines.append(_lay(l))
	var err := net.save(world.size_m().x)
	print("laid %d lines in %.1f s: %s" % [net.lines.size(), (Time.get_ticks_msec() - t) / 1000.0, error_string(err)])
	get_tree().quit(0 if err == OK else 1)

func _lay(spec: Dictionary) -> WorldRailNet.Line:
	var line := WorldRailNet.Line.new()
	line.name = spec.name
	var w := world.size_m().x
	var stops: Array[Dictionary] = []
	for id: String in spec.stops:
		var n := nodes.node_by_id(id)
		assert(not n.is_empty(), "rail_lines.json: no node " + id)
		var p := Vector2(n.x, n.z) - world.size_m() * 0.5
		if not stops.is_empty():
			p.x = stops[-1].node.x + wrapf(p.x - stops[-1].node.x, -w * 0.5, w * 0.5)
		stops.append({"id": id, "name": n.name, "node": p})
	_each(stops.size(), func(i: int) -> void:
		var a: Vector2 = stops[maxi(i - 1, 0)].node
		var b: Vector2 = stops[mini(i + 1, stops.size() - 1)].node
		_site(stops[i], (b - a).normalized(), a, b))
	var legs := []
	legs.resize(stops.size() - 1)
	_each(legs.size(), func(i: int) -> void: legs[i] = _route(stops[i], stops[i + 1]))
	print("  sites and routes at %.1f s" % (Time.get_ticks_msec() / 1000.0))
	# Control points of a B-spline: five in a row at each station keep it straight there.
	var ctrl := PackedVector2Array()
	for i in stops.size():
		var s: Dictionary = stops[i]
		for k in range(-2, 3):
			ctrl.append(s.at + s.dir * STRAIGHT * k)
		if i < stops.size() - 1:
			ctrl.append_array(legs[i])
	_ease(ctrl, legs)
	var path := PackedVector2Array()
	for i in range(0, ctrl.size() - 3):
		var n := maxi(1, roundi(ctrl[i + 1].distance_to(ctrl[i + 2]) / 4.0))
		for k in n:
			path.append(_spline(ctrl, i, float(k) / n))
	_joints(line, stops, path)
	return line

## Rounds the route off, the five points at each station held: a little everywhere,
## then more wherever it still turns sharply.
func _ease(ctrl: PackedVector2Array, legs: Array) -> void:
	var held := {}
	var at := 0
	for i in legs.size() + 1:
		for k in 5:
			held[at + k] = true
		at += 5 + (legs[i].size() if i < legs.size() else 0)
	for pass_n in 200:
		var soft := ctrl.duplicate()
		for i in range(1, ctrl.size() - 1):
			if held.has(i):
				continue
			var sharp := false
			for k in range(maxi(i - 1, 1), mini(i + 1, ctrl.size() - 2) + 1):
				sharp = sharp or absf((ctrl[k] - ctrl[k - 1]).angle_to(ctrl[k + 1] - ctrl[k])) > SHARP
			if pass_n < 4 or sharp:
				soft[i] = (ctrl[i - 1] + ctrl[i] * 2.0 + ctrl[i + 1]) * 0.25
		for i in ctrl.size():
			ctrl[i] = soft[i]

static func _each(n: int, work: Callable) -> void:
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, n))

static func _spline(p: PackedVector2Array, i: int, t: float) -> Vector2:
	var w := WorldData._bspline(t)
	return p[i] * w[0] + p[i + 1] * w[1] + p[i + 2] * w[2] + p[i + 3] * w[3]

# ---------------------------------------------------------------- stations

func _site(s: Dictionary, toward: Vector2, before: Vector2, after: Vector2) -> void:
	var c: Vector2 = s.node
	var best := INF
	for r in range(300, 1900, 80):
		for k in 24:
			var p := c + Vector2.from_angle(TAU * k / 24.0) * r
			for turn: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.5, -1.5]:
				var dir := toward.rotated(turn)
				var cost := r / 250.0 + absf(turn) * 2.0
				# Going out of its way.
				cost += (p.distance_to(before) + p.distance_to(after) - before.distance_to(c) - after.distance_to(c)) / 800.0
				if cost < best:
					cost += _judge(p, dir, c)
				if cost < best:
					best = cost
					s.at = p
					s.dir = dir
	assert(best < INF, "no site for " + str(s.name))
	s.ground = world.pad_height_for(s.at).x
	print("  %s: %d m from the middle, cost %.1f, road %.0f m" % [s.name, s.at.distance_to(c), best, roads.distance_at(s.at.x, s.at.y)])

## What a site costs; INF where a station can't stand.
func _judge(p: Vector2, dir: Vector2, town: Vector2) -> float:
	var road := roads.distance_at(p.x, p.y)
	if road < 36.0 or _taken(p, 60.0):
		return INF
	var g := world.ground_at(p.x, p.y)
	var low := g
	var high := g
	for k in 8:
		var q := p + Vector2.from_angle(TAU * k / 8.0) * 30.0
		var h := world.ground_at(q.x, q.y)
		if world.water_at(q.x, q.y) > h - 0.5:
			return INF
		low = minf(low, h)
		high = maxf(high, h)
	if high - low > 14.0:
		return INF
	var cost := (high - low) * 0.5 + (4.0 if road > 130.0 else road / 60.0)
	for side: float in [-1.0, 1.0]:
		for k in range(1, 9):
			var q := p + dir * side * k * 50.0
			if world.town_at(q.x, q.y):
				return INF
			# Ground the line couldn't climb over in time.
			cost += maxf(0.0, world.ground_at(q.x, q.y) + CLEAR - WorldRailNet.HIGH - g - k * 50.0 * GRADE) * 2.0
	# A cliff below: the line would leave it on stilts.
	var way := INF
	for turn: float in [-0.6, 0.0, 0.6]:
		var worst := 0.0
		for far: float in [500.0, 800.0, 1200.0, 1700.0]:
			for side: float in [-1.0, 1.0]:
				var q := p + (dir * side).rotated(turn) * far
				var land := maxf(world.ground_at(q.x, q.y), world.water_at(q.x, q.y))
				worst = maxf(worst, absf(g - land) - far * GRADE - TALL * 0.6)
		way = minf(way, worst)
	cost += maxf(way, 0.0) / 8.0
	for side: float in [-1.0, 1.0]:
		for far: float in [250.0, 450.0, 650.0, 850.0]:
			if _taken(p + dir * side * far, 30.0):
				cost += 2.5
	# The front, with the stairs, is on the line's +side.
	if (town - p).dot(Vector2(-dir.y, dir.x)) < 0.0:
		cost += 1.5
	return cost

func _taken(p: Vector2, room: float) -> bool:
	if world.town_at(p.x, p.y):
		return true
	var w := world.size_m().x
	for o in off_limits:
		if Vector2(wrapf(p.x - o.x, -w * 0.5, w * 0.5), p.y - o.y).length() < o.z + room:
			return true
	return false

# ---------------------------------------------------------------- the route

func _route(a: Dictionary, b: Dictionary) -> PackedVector2Array:
	var lead := minf(850.0, (a.at as Vector2).distance_to(b.at) / 3.2)
	var from: Vector2 = a.at + a.dir * lead
	var to: Vector2 = b.at - b.dir * lead
	var cell := world.mpp * STEP
	var o := world.size_m() * 0.5
	var ca := Vector2i(((from + o) / cell).floor())
	var cb := Vector2i(((to + o) / cell).floor())
	var box := Rect2i(ca, Vector2i.ZERO).expand(cb).grow(40 + roundi(Vector2(ca).distance_to(Vector2(cb)) * 0.45))
	box.position.y = maxi(box.position.y, 4)
	box.end.y = mini(box.end.y, world.height / STEP - 4)
	var grid := Grid.new()
	grid.setup(box, self)
	# Not straight back past the station it has just left.
	for s: Vector2 in [a.at, b.at]:
		grid._block(s + o, lead * 0.6)
	var best := PackedVector2Array()
	var least := INF
	for attempt in TRIES:
		var out := _smooth_route(a, b, from, to, grid.get_id_path(ca, cb), cell, o)
		var over := _heights(a, b, out)
		var cost := 0.0
		for v in over:
			cost += 32.0 * (0.12 + pow(maxf(v.z - TALL * 0.7, 0.0) / TALL, 2.0) * 2.0 + maxf(6.0 - v.z, 0.0))
		for i in range(1, out.size() - 1):          # sharp turns ease out into ground nobody looked at
			cost += 400.0 * maxf(absf((out[i] - out[i - 1]).angle_to(out[i + 1] - out[i])) - SHARP, 0.0)
		if cost < least:
			least = cost
			best = out
		var tall := false
		for i in over.size():
			if over[i].z > TALL * 0.8:
				tall = true
				grid.add_dearer(Vector2(over[i].x, over[i].y) + o, 220.0 + 40.0 * (attempt % 4), 0.35 * over[i].z / TALL)
			elif over[i].z < 4.0:
				grid.add_dearer(Vector2(over[i].x, over[i].y) + o, 260.0, 0.5)
		if not tall:
			break
	return best

## The bed's height over the ground or water every 32 m of a route: (x, z, height).
func _heights(a: Dictionary, b: Dictionary, route: PackedVector2Array) -> PackedVector3Array:
	var pts := PackedVector2Array([a.at, a.at + a.dir * STRAIGHT * 2.0])
	pts.append_array(route)
	pts.append(b.at - b.dir * STRAIGHT * 2.0)
	pts.append(b.at)
	var at := PackedVector2Array()
	for i in pts.size() - 1:
		var n := maxi(1, roundi(pts[i].distance_to(pts[i + 1]) / 32.0))
		for k in n:
			at.append(pts[i].lerp(pts[i + 1], float(k) / n))
	at.append(b.at)
	var last := at.size() - 1
	var land := PackedFloat32Array()
	for p in at:
		land.append(maxf(world.ground_at(p.x, p.y), world.water_at(p.x, p.y)))
	var h := land.duplicate()
	var most := land.duplicate()
	most.fill(INF)
	for i in at.size():
		h[i] += CLEAR
	h[0] = a.ground + WorldRailNet.HIGH
	h[last] = b.ground + WorldRailNet.HIGH
	most[0] = h[0]
	most[last] = h[last]
	for i in range(1, last):
		h[i] = maxf(h[i], h[i - 1] - 32.0 * GRADE)
		most[i] = most[i - 1] + 32.0 * GRADE_MOST
	for i in range(last - 1, 0, -1):
		h[i] = maxf(h[i], h[i + 1] - 32.0 * GRADE)
		most[i] = minf(most[i], most[i + 1] + 32.0 * GRADE_MOST)
	var out := PackedVector3Array()
	for i in at.size():
		out.append(Vector3(at[i].x, at[i].y, minf(h[i], most[i]) - land[i]))
	return out

func _smooth_route(a: Dictionary, b: Dictionary, from: Vector2, to: Vector2, cells: Array[Vector2i], cell: float, o: Vector2) -> PackedVector2Array:
	var fine := PackedVector2Array([a.at + a.dir * STRAIGHT * 2.0, from])
	for i in range(1, cells.size() - 1):
		fine.append((Vector2(cells[i]) + Vector2(0.5, 0.5)) * cell - o)
	fine.append(to)
	fine.append(b.at - b.dir * STRAIGHT * 2.0)
	for pass_n in 6:
		var soft := fine.duplicate()
		for i in range(1, fine.size() - 1):
			soft[i] = (fine[i - 1] + fine[i] * 2.0 + fine[i + 1]) * 0.25
		fine = soft
	var total := 0.0
	for i in fine.size() - 1:
		total += fine[i].distance_to(fine[i + 1])
	var n := maxi(2, roundi(total / CONTROL))
	var out := PackedVector2Array()
	var want := total / n
	var gone := 0.0
	for i in fine.size() - 1:
		var d := fine[i].distance_to(fine[i + 1])
		while out.size() < n - 1 and gone + d >= want * (out.size() + 1):
			out.append(fine[i].lerp(fine[i + 1], (want * (out.size() + 1) - gone) / d))
		gone += d
	return out

class Grid extends AStarGrid2D:
	var _h := PackedFloat32Array()
	var _mult := PackedFloat32Array()
	var _r: Rect2i
	var _cell_m := 64.0

	func setup(r: Rect2i, lay: Node) -> void:
		var w: WorldData = lay.world
		_r = r
		_cell_m = w.mpp * STEP
		_h.resize(r.size.x * r.size.y)
		_mult.resize(r.size.x * r.size.y)
		var i := 0
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var px := posmod(x * STEP + 1, w.width)
				var py := y * STEP + 1
				var g := w._hf(px, py)
				var depth := maxf(w._wf(px, py), 0.0) - g
				_h[i] = g + maxf(depth, 0.0)
				_mult[i] = 1.0 if depth <= 0.0 else (2.5 if depth < 12.0 else (6.0 if depth < 30.0 else 25.0))
				if str(lay.regions.region_at(Vector2(px, py)).get("id", "")) in EMPTY_REGIONS:
					_mult[i] = 400.0
				i += 1
		var o := w.size_m() * 0.5
		for k: Vector3 in lay.off_limits:
			for wrap_n: float in [-1.0, 0.0, 1.0]:
				_block(Vector2(k.x + o.x + wrap_n * w.size_m().x, k.y + o.y), k.z + 90.0)
		for town in w.towns:
			for tx in range(0, town.size.x, 48):
				for tz in range(0, town.size.y, 48):
					if town.weight(tx, tz) > 0.01:
						_block(town.origin + Vector2(tx, tz) + o, 100.0)
		region = r
		diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ALWAYS
		update()

	func _block(at: Vector2, radius: float) -> void:
		var a := Vector2i(((at - Vector2.ONE * radius) / _cell_m).floor())
		var b := Vector2i(((at + Vector2.ONE * radius) / _cell_m).floor())
		for y in range(maxi(a.y, _r.position.y), mini(b.y, _r.end.y - 1) + 1):
			for x in range(maxi(a.x, _r.position.x), mini(b.x, _r.end.x - 1) + 1):
				if ((Vector2(x, y) + Vector2(0.5, 0.5)) * _cell_m).distance_to(at) < radius:
					var i := _at(Vector2i(x, y))
					_mult[i] = maxf(_mult[i], 40.0)

	func add_dearer(at: Vector2, radius: float, by: float) -> void:
		var c := Vector2i((at / _cell_m).floor())
		var n := ceili(radius / _cell_m)
		for y in range(maxi(c.y - n, _r.position.y), mini(c.y + n, _r.end.y - 1) + 1):
			for x in range(maxi(c.x - n, _r.position.x), mini(c.x + n, _r.end.x - 1) + 1):
				var far := Vector2(x - c.x, y - c.y).length() / n
				if far < 1.0:
					_mult[_at(Vector2i(x, y))] += by * (1.0 - far)

	func _at(c: Vector2i) -> int:
		return (c.y - _r.position.y) * _r.size.x + c.x - _r.position.x

	func _compute_cost(a: Vector2i, b: Vector2i) -> float:
		var ia := _at(a)
		var ib := _at(b)
		var d := 1.4142 if a.x != b.x and a.y != b.y else 1.0
		var grade := absf(_h[ib] - _h[ia]) / (d * _cell_m)
		return d * maxf(_mult[ia], _mult[ib]) * (1.0 + 900.0 * grade * grade)

	func _estimate_cost(a: Vector2i, b: Vector2i) -> float:
		return Vector2(a).distance_to(Vector2(b))

# ---------------------------------------------------------------- joints and heights

func _joints(line: WorldRailNet.Line, stops: Array[Dictionary], path: PackedVector2Array) -> void:
	var run := PackedFloat32Array([0.0])
	for i in range(1, path.size()):
		run.append(run[i - 1] + path[i].distance_to(path[i - 1]))
	# Where each stop lies on the path.
	var stop_s: Array[float] = []
	var from := 0
	for s in stops:
		var best := from
		for i in range(from, path.size()):
			if path[i].distance_squared_to(s.at) < path[best].distance_squared_to(s.at):
				best = i
		stop_s.append(run[best])
		from = best
	var half := WorldRailNet.SPAN * WorldRailNet.STATION_SPANS * 0.5
	var cuts := PackedFloat32Array()
	for k in range(4, 0, -1):          # a few arches past the first stop
		cuts.append(stop_s[0] - half - k * WorldRailNet.SPAN)
	var firsts: Array[int] = []
	for i in stops.size():
		firsts.append(cuts.size())
		for k in WorldRailNet.STATION_SPANS + 1:
			cuts.append(stop_s[i] - half + k * WorldRailNet.SPAN)
		if i < stops.size() - 1:
			_cut(cuts, stop_s[i] + half, stop_s[i + 1] - half, path, run)
	for k in range(1, 5):
		cuts.append(stop_s[-1] + half + k * WorldRailNet.SPAN)
	var at := PackedVector2Array()
	for s in cuts:
		at.append(_along(path, run, s))
	var n := at.size()
	# Height: what the ground and water ask for, then no steeper than GRADE.
	var need := PackedFloat32Array()
	for i in n:
		var a := at[i]
		var b := at[mini(i + 1, n - 1)]
		var top := -INF
		for t: float in [0.0, 0.25, 0.5, 0.75]:
			var p := a.lerp(b, t)
			top = maxf(top, maxf(world.ground_at(p.x, p.y) + CLEAR, world.water_at(p.x, p.y) + CLEAR_WATER))
		for bridge in roads.bridges:
			if ((bridge.a + bridge.b) * 0.5 as Vector2).distance_to(a) < (bridge.a as Vector2).distance_to(bridge.b) * 0.5 + 30.0:
				top = maxf(top, float(bridge.water) + 14.0)
		need.append(top)
		if i > 0:
			need[i - 1] = maxf(need[i - 1], minf(top, need[i - 1] + 3.0))
	var ceiling := PackedFloat32Array()
	ceiling.resize(n)
	ceiling.fill(INF)
	var h := need.duplicate()
	var fixed := {}
	for i in stops.size():
		for k in WorldRailNet.STATION_SPANS + 1:
			fixed[firsts[i] + k] = float(stops[i].ground) + WorldRailNet.HIGH
	for i: int in fixed:
		h[i] = fixed[i]
		ceiling[i] = fixed[i]
	for i in range(1, n):
		var rise := GRADE * (cuts[i] - cuts[i - 1])
		h[i] = fixed.get(i, maxf(h[i], h[i - 1] - rise))
		ceiling[i] = minf(ceiling[i], ceiling[i - 1] + rise * GRADE_MOST / GRADE)
	for i in range(n - 2, -1, -1):
		var rise := GRADE * (cuts[i + 1] - cuts[i])
		h[i] = fixed.get(i, maxf(h[i], h[i + 1] - rise))
		ceiling[i] = minf(ceiling[i], ceiling[i + 1] + rise * GRADE_MOST / GRADE)
	var short := 0.0
	for i in n:
		short = maxf(short, minf(h[i], need[i]) - ceiling[i])
		h[i] = minf(h[i], ceiling[i])
	for pass_n in 40:
		var soft := h.duplicate()
		for i in range(1, n - 1):
			if not fixed.has(i):
				soft[i] = clampf((h[i - 1] + h[i] * 2.0 + h[i + 1]) * 0.25, minf(need[i], h[i]), INF)
		h = soft
	for i in n:
		line.joints.append(Vector3(at[i].x, h[i], at[i].y))
	for i in stops.size():
		line.stations.append({"id": stops[i].id, "name": stops[i].name, "first": firsts[i], "ground": stops[i].ground})
	line.measure()
	_report(line, cuts, short)

## Joints between two stations: SPAN apart, moved so roads go under the middle of an arch.
func _cut(cuts: PackedFloat32Array, a: float, b: float, path: PackedVector2Array, run: PackedFloat32Array) -> void:
	var gaps: Array[Vector2] = []      ## middle, width
	var s := a + 40.0
	while s < b - 40.0:
		var p := _along(path, run, s)
		if roads.distance_at(p.x, p.y) < WorldRoadNet.HALF_WIDTH + 1.6:
			var s1 := s
			while s1 < b - 40.0 and s1 - s < 40.0:
				p = _along(path, run, s1)
				if roads.distance_at(p.x, p.y) >= WorldRoadNet.HALF_WIDTH + 1.6:
					break
				s1 += 2.0
			if s1 - s < 24.0:
				gaps.append(Vector2((s + s1) * 0.5, clampf(s1 - s + 3.4, 14.0, 21.0)))
			s = s1 + 30.0
		s += 2.0
	var here := a
	for g in gaps + [Vector2(b, 0.0)]:
		var to: float = g.x - g.y * 0.5
		if to - here < 13.0:
			continue
		var n := maxi(1, roundi((to - here) / WorldRailNet.SPAN))
		for k in range(1, n + 1):
			var c := here + (to - here) * k / n
			if c < b - 1.0:
				cuts.append(c)
		here = to
		if g.y > 0.0:
			here += g.y
			cuts.append(here)

static func _along(path: PackedVector2Array, run: PackedFloat32Array, s: float) -> Vector2:
	var i := clampi(run.bsearch(s, false) - 1, 0, path.size() - 2)
	return path[i].lerp(path[i + 1], (s - run[i]) / maxf(run[i + 1] - run[i], 0.001))

func _report(line: WorldRailNet.Line, _cuts: PackedFloat32Array, short: float) -> void:
	var tight := INF
	var steep := 0.0
	var tall := 0.0
	var buried := 0.0
	var tall_n := 0
	var wide := Vector2(INF, 0.0)
	for i in range(1, line.joints.size() - 1):
		var a := line.joints[i] - line.joints[i - 1]
		var b := line.joints[i + 1] - line.joints[i]
		var turn := absf(Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z)))
		tight = minf(tight, 16.0 / maxf(turn, 1e-5))
		steep = maxf(steep, absf(b.y) / Vector2(b.x, b.z).length())
		var over := line.joints[i].y - world.ground_at(line.joints[i].x, line.joints[i].z)
		tall = maxf(tall, over)
		tall_n += 1 if over > 60.0 else 0
		buried = maxf(buried, 2.0 - over)
		wide = Vector2(minf(wide.x, a.length()), maxf(wide.y, a.length()))
	print("%s: %.1f km, %d spans (%.1f to %.1f m), tightest curve %.0f m, steepest %.1f %%, tallest %.0f m (%d over 60 m), short of its clearance by %.1f m, buried %.1f m" % [
		line.name, line.length() / 1000.0, line.joints.size() - 1, wide.x, wide.y, tight, steep * 100.0, tall, tall_n, short, buried])
	for k in line.stations.size() - 1:
		var out := [0.0, 0.0, 0.0, 0, INF]
		for i in range(int(line.stations[k].first), int(line.stations[k + 1].first)):
			var g := world.ground_at(line.joints[i].x, line.joints[i].z)
			var over := line.joints[i].y - maxf(g, 0.0)
			out[0] = maxf(out[0], g)
			out[1] = maxf(out[1], over)
			out[2] = maxf(out[2], 2.0 - over)
			out[3] += 1 if over < 2.0 else 0
			if i > 0:
				var a := line.joints[i] - line.joints[i - 1]
				var b := line.joints[i + 1] - line.joints[i]
				out[4] = minf(out[4], 16.0 / maxf(absf(Vector2(a.x, a.z).angle_to(Vector2(b.x, b.z))), 1e-5))
		print("  %s (%.0f m) - %s (%.0f m): %.1f km, land up to %.0f m, tallest %.0f, buried %.0f m over %d spans, tightest %.0f m" % [line.stations[k].name, line.stations[k].ground,
			line.stations[k + 1].name, line.stations[k + 1].ground, (line.stop(k + 1) - line.stop(k)) / 1000.0, out[0], out[1], out[2], out[3], out[4]])
