class_name WorldRoadNet
extends RefCounted
## The roads as they lie on the walkable ground: WorldRoads' map paths curved
## at STEP metres, near-parallel ones merged into one, and every river
## crossing pulled straight for a bridge. Baked by tools/lay_roads.gd (and the
## node editor's save) into data/world/road_net.bin.
##
## Holdings with buildings (WorldHoldings) keep their yards clear: the first
## road to one ends at its front, the others follow a track round the yard.
##
## Everything is in world metres. Segments may start just past the east-west
## seam; distances wrap.

const PATH := "res://data/world/road_net.bin"
const VERSION := 3
const STEP := 12.0
## Half the width of the worn track.
const HALF_WIDTH := 3.2
## Roads closer than this run together as one; up to SNAP_FAR they bend toward it.
const SNAP_NEAR := 30.0
const SNAP_FAR := 60.0
## A second crossing with both ends this close to a bridge's uses that bridge.
const SHARE := 260.0
## Water deeper than this needs a bridge, and dry gaps shorter than ISLET don't end one.
const FORD := 0.3
const ISLET := 48.0
## Bridge ends stand on ground at least this far above the water.
const BANK := 0.7
## Room for the road to swing onto a ramp.
const LEAD_IN := 26.0
## A road that would bridge the water's edge into another bridge walks round it, swinging out at most this far.
const SWING := 60.0
## The index map reaches this many map pixels from a road.
const REACH := 1.6
const HASH_CELL := 64.0
## Points this close to the straight line between their neighbours are dropped.
const SIMPLIFY := 0.3
## The track round a yard: a ring of straight pieces this far out, and where
## the road into the yard stops.
const RING := 36.0
const RING_SIDES := 8
const GATE := 28.0

## x, y: start; z, w: end minus start.
var segments := PackedVector4Array()
## {a: Vector2, b: Vector2 (the banks), start, finish: where the deck comes
## down on either side (WorldBridges.deck), joints: the whole deck, ha, hb: ground at the ends, water: highest water
## surface, bed: lowest ground, top: highest ground between}
var bridges: Array[Dictionary] = []
## Holding node id -> which way its road comes in: the angle of (x, z) from its middle.
var gates := {}
## Two per map pixel: 1 + the nearest segment within REACH and 1 + the nearest
## that isn't one of the two before it on the same road, or 0. Looking a road up
## tries those two before it as well, so a junction or tight bend needs both.
var index := PackedInt32Array()

var _width := 0
var _height := 0
var _mpp := 32.0
var _hash := {}
var _marked := PackedInt32Array()
var _yards := {}          ## node id -> middle, only while building

static var _cached: WorldRoadNet

static func get_net(world: WorldData) -> WorldRoadNet:
	if _cached == null:
		_cached = load_file(world)
	return _cached

static func load_file(world: WorldData, path := PATH) -> WorldRoadNet:
	var net := WorldRoadNet.new()
	net._size_from(world)
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD) if FileAccess.file_exists(path) else null
	var d: Variant = f.get_var() if f else null
	if d is Dictionary and d.get("version") == VERSION:
		net.segments = d.segments
		net.bridges.assign(d.bridges)
		net.gates = d.gates
	else:
		push_warning("WorldRoadNet: no road_net.bin; run tools/lay_roads.gd")
	net._build_index()
	return net

func save(path := PATH) -> Error:
	var f := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return FileAccess.get_open_error()
	f.store_var({"version": VERSION, "segments": segments, "bridges": bridges, "gates": gates})
	f.close()
	_cached = null
	return OK

func _size_from(world: WorldData) -> void:
	_width = world.width
	_height = world.height
	_mpp = world.mpp

# ---------------------------------------------------------------- building

static func build(roads: WorldRoads, world: WorldData) -> WorldRoadNet:
	world.set_banks([] as Array[Dictionary])     # decks are laid on the land as it was
	var net := WorldRoadNet.new()
	net._size_from(world)
	for n in WorldNodes.load_file().nodes:
		if WorldNodes.has_buildings(n):
			net._yards[n.id] = Vector2(n.x, n.z) - world.size_m() * 0.5
	var paths: Array[PackedVector2Array] = []
	for px: PackedVector2Array in roads.land_paths():
		var pts := PackedVector2Array()
		for p in px:
			var m := world.from_pixel(p)
			pts.append(Vector2(m.x, m.z))
		paths.append(_curve(pts))
	# Longest first: the rest join them.
	paths.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool: return a.size() > b.size())
	for pts in paths:
		pts = net._snapped(pts)
		var before := net.bridges.size()
		var over := net._cross_water(pts, world)
		var ashore := net._kept_ashore(pts, before, world)
		if not ashore.is_empty():
			net.bridges.resize(before)
			over = net._cross_water(ashore, world)
		pts = over
		for id: String in net._yards:
			pts = net._round_yard(pts, id)
		net._add(pts)
	net._build_index()
	net._match_ends()
	world.set_banks(net.bridges)
	return net

## Catmull-Rom through the points, about STEP apart.
static func _curve(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in pts.size() - 1:
		var p0 := pts[maxi(i - 1, 0)]
		var p3 := pts[mini(i + 2, pts.size() - 1)]
		var n := maxi(1, roundi(pts[i].distance_to(pts[i + 1]) / STEP))
		for k in n:
			out.append(pts[i].cubic_interpolate(pts[i + 1], p0, p3, float(k) / n))
	out.append(pts[pts.size() - 1])
	return out

func _snapped(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		var hit := nearest(p, SNAP_FAR)
		if not hit.is_empty() and not _yards.values().any(func(c: Vector2) -> bool: return _wrapped(p - c).length() < RING):
			var q := p + (hit.point as Vector2)
			p = q.lerp(p, smoothstep(SNAP_NEAR, SNAP_FAR, hit.distance))
		if out.is_empty():
			out.append(p)
			continue
		# A jump from one road to another keeps its points, so water between them is seen.
		var last := out[-1]
		var n := ceili(last.distance_to(p) / (STEP * 1.5))
		for k in range(1, n):
			out.append(last.lerp(p, float(k) / n))
		if last.distance_to(p) > 0.5:
			out.append(p)
	return out

## Takes a path out of a Holding's yard: one that ends there comes to its front,
## one that passes goes round it.
func _round_yard(pts: PackedVector2Array, id: String) -> PackedVector2Array:
	var c: Vector2 = _yards[id]
	var n := pts.size()
	var inside := PackedByteArray()
	inside.resize(n)
	var any := false
	for i in n:
		var d := _wrapped(pts[i] - c)
		inside[i] = 1 if d.length() < _ring(d.angle()) else 0
		any = any or inside[i] == 1
	if not any:
		return pts
	var out := PackedVector2Array()
	var i := 0
	while i < n:
		if inside[i] == 0:
			out.append(pts[i])
			i += 1
			continue
		var j := i
		while j + 1 < n and inside[j + 1] == 1:
			j += 1
		# The middle on this path's side of the east-west seam.
		var mid := pts[i] - _wrapped(pts[i] - c)
		if i == 0 and j == n - 1:
			return PackedVector2Array()
		if i == 0:
			var way := _to_gate(id, mid, (pts[j + 1] - mid).angle())
			way.reverse()
			out.append_array(way)
		elif j == n - 1:
			out.append_array(_to_gate(id, mid, (pts[i - 1] - mid).angle()))
		else:
			out.append_array(_arc(mid, (pts[i - 1] - mid).angle(), (pts[j + 1] - mid).angle()))
		i = j + 1
	return out

## From the ring at angle `from` round to the front and in. The first road sets the front.
func _to_gate(id: String, mid: Vector2, from: float) -> PackedVector2Array:
	if not gates.has(id):
		gates[id] = from
	var out := _arc(mid, from, gates[id])
	out.append(mid + Vector2.from_angle(gates[id]) * GATE)
	return out

## Along the ring from one angle to another, the shorter way. Corners always lie
## at the same angles, so two roads round one yard share the track.
func _arc(mid: Vector2, from: float, to: float) -> PackedVector2Array:
	var side := TAU / RING_SIDES
	var turn := angle_difference(from, to)
	var out := PackedVector2Array([mid + Vector2.from_angle(from) * _ring(from)])
	var k := (floori(from / side) + 1) if turn > 0.0 else (ceili(from / side) - 1)
	while (turn > 0.0 and k * side < from + turn - 0.01) or (turn < 0.0 and k * side > from + turn + 0.01):
		out.append(mid + Vector2.from_angle(k * side) * RING)
		k += signi(int(signf(turn)))
	if absf(turn) > 0.01:
		out.append(mid + Vector2.from_angle(to) * _ring(to))
	return out

## How far out the ring is at an angle.
static func _ring(angle: float) -> float:
	var side := TAU / RING_SIDES
	return RING * cos(side * 0.5) / cos(fposmod(angle, side) - side * 0.5)

## Replaces every stretch over water with a straight bridge. Crossings too close for
## a road between their ramps share one bridge.
func _cross_water(pts: PackedVector2Array, world: WorldData) -> PackedVector2Array:
	var n := pts.size()
	var wet := PackedByteArray()
	wet.resize(n)
	for i in n:
		var g := world.ground_at(pts[i].x, pts[i].y)
		var w := world.water_at(pts[i].x, pts[i].y)
		wet[i] = 1 if w - g > FORD else 0
	var out := PackedVector2Array()
	var i := 0
	# The last bridge: where it left the bank, and the road and bridges before it.
	var prev := {}
	while i < n:
		if wet[i] == 0:
			out.append(pts[i])
			i += 1
			continue
		var last := i
		var j := i
		while j < n and (j - last) * STEP <= ISLET:
			if wet[j] == 1:
				last = j
			j += 1
		# Back off to firm banks.
		var a := i
		while a > 0 and not _firm(pts[a], world):
			a -= 1
		var b := last
		while b < n - 1 and not _firm(pts[b], world):
			b += 1
		var before := bridges.size()
		var br := _bridge(pts[a], pts[b], world)
		while not prev.is_empty() and (a <= prev.end or prev.finish.distance_to(br[0]) < LEAD_IN * 2.0
				or prev.finish.distance_to(pts[a]) < br[0].distance_to(pts[a]) + LEAD_IN):
			a = prev.a
			before = prev.before
			bridges.resize(before)
			out = prev.out
			prev = prev.prev
			br = _bridge(pts[a], pts[b], world)
		prev = {"a": a, "end": b, "finish": br[1], "before": before, "out": out.duplicate(), "prev": prev}
		# The road runs straight onto the ramps: drop what it did beside them.
		var gap := br[0].distance_to(pts[a]) + LEAD_IN
		while not out.is_empty() and out[-1].distance_to(pts[a]) < gap:
			out.remove_at(out.size() - 1)
		# Unless that cuts a corner through the water it went round.
		if not out.is_empty() and not _dry_between(out[-1], br[0], world):
			out = (prev.out as PackedVector2Array).duplicate()
			out.append(pts[a])
		out.append(br[0])
		out.append(br[1])
		i = maxi(b, last) + 1
		gap = br[1].distance_to(pts[b]) + LEAD_IN
		while i < n and pts[i].distance_to(pts[b]) < gap:
			i += 1
		if i < n and not _dry_between(br[1], pts[i], world):
			i = maxi(b, last) + 1
			out.append(pts[b])
	return out

## The path with a way along the shore in place of each new bridge (from `before` on)
## that runs into an older one, or nothing when there is none to replace.
func _kept_ashore(pts: PackedVector2Array, before: int, world: WorldData) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in range(before, bridges.size()):
		var br := bridges[k]
		for o in before:
			var old := bridges[o]
			var from := (br.start as Vector2) + _wrapped((old.start as Vector2) - (br.start as Vector2))
			var to := from + (old.finish as Vector2) - (old.start as Vector2)
			var near := Geometry2D.get_closest_points_between_segments(br.start, br.finish, from, to)
			if near[0].distance_to(near[1]) > LEAD_IN:
				continue
			var path := pts if out.is_empty() else out
			var a := path.find(br.a)
			var b := path.find(br.b)
			if a < 0 or b < 0:
				continue
			# Join the older bridge's road past its ramp, not at the deck's side.
			while a > 0 and _to_line(path[a], from, to) < LEAD_IN:
				a -= 1
			while b < path.size() - 1 and _to_line(path[b], from, to) < LEAD_IN:
				b += 1
			var way := _shore_way(path[a], path[b], from, to, world)
			if not way.is_empty():
				out = path.slice(0, a) + way + path.slice(b + 1)
				break
	return out

static func _to_line(p: Vector2, from: Vector2, to: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, from, to))

## The straightest curve from a to b on firm ground, clear of the deck between `from` and `to`, or nothing.
static func _shore_way(a: Vector2, b: Vector2, from: Vector2, to: Vector2, world: WorldData) -> PackedVector2Array:
	var n := maxi(2, ceili(a.distance_to(b) / 4.0))
	var side := (b - a).normalized().orthogonal()
	var clear := WorldBridges.EDGE + HALF_WIDTH + 1.0
	for k in int(SWING / 6.0) + 1:
		for way: float in [6.0, -6.0]:
			var out := PackedVector2Array()
			for j in n + 1:
				var p := a.lerp(b, float(j) / n) + side * way * k * sin(PI * j / n)
				if not _firm(p, world) or _to_line(p, from, to) < clear:
					break
				out.append(p)
			if out.size() == n + 1:
				return out
	return PackedVector2Array()

static func _firm(p: Vector2, world: WorldData) -> bool:
	return world.ground_at(p.x, p.y) > world.water_at(p.x, p.y) + BANK

## No water worth a bridge on the straight way from p to q.
static func _dry_between(p: Vector2, q: Vector2, world: WorldData) -> bool:
	var n := ceili(p.distance_to(q) / 4.0)
	for k in range(1, n):
		var at := p.lerp(q, float(k) / n)
		if world.water_at(at.x, at.y) - world.ground_at(at.x, at.y) > FORD:
			return false
	return true

## Adds a bridge from a to b, or finds the one already there; returns where its
## deck comes down, in travel order.
func _bridge(a: Vector2, b: Vector2, world: WorldData) -> Array[Vector2]:
	# The nearest match: a short bridge can be in reach both ways round.
	var best := SHARE * 2.0
	var shared: Array[Vector2] = []
	for br in bridges:
		for flip in [false, true]:
			var ba: Vector2 = br.b if flip else br.a
			var bb: Vector2 = br.a if flip else br.b
			var da := _wrapped(ba - a)
			var off := da.length()
			var end_off := _wrapped(bb - b).length()
			if off < SHARE and end_off < SHARE and off + end_off < best:
				var from: Vector2 = br.finish if flip else br.start
				var to: Vector2 = br.start if flip else br.finish
				from = a + da + (from - ba)
				to = a + da + (to - ba)
				if _dry_between(a, from, world) and _dry_between(b, to, world):
					best = off + end_off
					shared = [from, to]
	if not shared.is_empty():
		return shared
	var d := {"a": a, "b": b, "ha": world.ground_at(a.x, a.y), "hb": world.ground_at(b.x, b.y),
		"water": -INF, "bed": INF, "top": -INF}
	var steps := maxi(2, ceili(a.distance_to(b) / 4.0))
	for k in range(1, steps):
		var p := a.lerp(b, float(k) / steps)
		var g := world.ground_at(p.x, p.y)
		d.bed = minf(d.bed, g)
		d.top = maxf(d.top, g)
		var w := world.water_at(p.x, p.y)
		if w > g:
			d.water = maxf(d.water, w)
	var joints := WorldBridges.deck(world, d)
	d.start = Vector2(joints[0].x, joints[0].z)
	d.finish = Vector2(joints[-1].x, joints[-1].z)
	d.joints = joints
	bridges.append(d)
	return [d.start, d.finish]

## Bridges that come down side by side stand on one bank: the lower end is raised to the higher.
func _match_ends() -> void:
	for a in bridges:
		for b in bridges:
			if is_same(a, b):
				continue
			for i in [0, -1]:
				for k in [0, -1]:
					var p: Vector3 = a.joints[i]
					var q: Vector3 = b.joints[k]
					if q.y > p.y and _wrapped(Vector2(q.x - p.x, q.z - p.z)).length() < WorldData.BANK_FLAT * 2.0:
						a.joints[i] = Vector3(p.x, q.y, p.z)

## Adds the parts of a path that no road covers yet.
func _add(pts: PackedVector2Array) -> void:
	var first := segments.size()
	var on := PackedByteArray()
	on.resize(pts.size())
	for i in pts.size():
		on[i] = 1 if _covered(pts[i], first) else 0
	var run := PackedVector2Array()
	for i in range(1, pts.size()):
		if on[i - 1] == 1 and on[i] == 1 and _covered((pts[i - 1] + pts[i]) * 0.5, first):
			_push_run(run)
			run.clear()
			continue
		if run.is_empty():
			run.append(pts[i - 1])
		run.append(pts[i])
	_push_run(run)

func _push_run(run: PackedVector2Array) -> void:
	if run.size() < 2:
		return
	var keep := PackedInt32Array([0])
	_simplify(run, 0, run.size() - 1, keep)
	for i in range(1, keep.size()):
		if run[keep[i - 1]].distance_to(run[keep[i]]) > 0.1:
			_push(run[keep[i - 1]], run[keep[i]])

## Douglas-Peucker, at most 40 points per straight.
static func _simplify(run: PackedVector2Array, i0: int, i1: int, keep: PackedInt32Array) -> void:
	var far := -1
	var best := SIMPLIFY
	for i in range(i0 + 1, i1):
		var d := run[i].distance_to(Geometry2D.get_closest_point_to_segment(run[i], run[i0], run[i1]))
		if d > best:
			best = d
			far = i
	if far < 0 and i1 - i0 > 40:
		far = (i0 + i1) / 2
	if far < 0:
		keep.append(i1)
		return
	_simplify(run, i0, far, keep)
	_simplify(run, far, i1, keep)

func _covered(p: Vector2, before: int) -> bool:
	var hit := nearest(p, 2.0, before)
	return not hit.is_empty() and hit.distance < 1.0

func _push(a: Vector2, b: Vector2) -> void:
	var id := segments.size()
	segments.append(Vector4(a.x, a.y, b.x - a.x, b.y - a.y))
	var n := maxi(1, ceili(a.distance_to(b) / (HASH_CELL * 0.5)))
	for k in n + 1:
		var c := _cell(a.lerp(b, float(k) / n))
		if not _hash.has(c):
			_hash[c] = PackedInt32Array()
		var list: PackedInt32Array = _hash[c]
		if not list.has(id):
			list.append(id)
			_hash[c] = list

func _cell(p: Vector2) -> Vector2i:
	return Vector2i(posmod(floori(p.x / HASH_CELL), roundi(_width * _mpp / HASH_CELL)), floori(p.y / HASH_CELL))

func _wrapped(d: Vector2) -> Vector2:
	var w := _width * _mpp
	return Vector2(wrapf(d.x, -w * 0.5, w * 0.5), d.y)

## The nearest road within `reach` (at most HASH_CELL) of p: {distance, point
## (offset from p), segment}, or {}. Only segments below `before` when given.
func nearest(p: Vector2, reach: float, before := -1) -> Dictionary:
	var best := reach
	var out := {}
	var c := _cell(p)
	var cols := roundi(_width * _mpp / HASH_CELL)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var list: PackedInt32Array = _hash.get(Vector2i(posmod(c.x + dx, cols), c.y + dy), PackedInt32Array())
			for id in list:
				if before >= 0 and id >= before:
					continue
				var o := _to_segment(p, id)
				var d := o.length()
				if d < best:
					best = d
					out = {"distance": d, "point": o, "segment": id}
	return out

## Offset from p to the nearest point of a segment.
func _to_segment(p: Vector2, id: int) -> Vector2:
	var s := segments[id]
	var ab := Vector2(s.z, s.w)
	var ap := _wrapped(p - Vector2(s.x, s.y))
	return ab * clampf(ap.dot(ab) / ab.length_squared(), 0.0, 1.0) - ap

# ---------------------------------------------------------------- the index map

func _build_index() -> void:
	if segments.size() > 65535:
		push_error("WorldRoadNet: too many segments for the 16-bit index map")
	index.resize(_width * _height * 2)
	index.fill(0)
	var near := {}   ## pixel -> distances and segments by turns
	for id in segments.size():
		var s := segments[id]
		var a := Vector2(s.x / _mpp + _width * 0.5, s.y / _mpp + _height * 0.5)
		var b := a + Vector2(s.z, s.w) / _mpp
		var box := Rect2(a, Vector2.ZERO).expand(b).grow(REACH)
		for y in range(maxi(0, floori(box.position.y)), mini(_height - 1, floori(box.end.y)) + 1):
			for x in range(floori(box.position.x), floori(box.end.x) + 1):
				var c := Vector2(x + 0.5, y + 0.5)
				var d := c.distance_squared_to(Geometry2D.get_closest_point_to_segment(c, a, b))
				if d > REACH * REACH:
					continue
				var at := y * _width + posmod(x, _width)
				if near.has(at):
					(near[at] as Array).append_array([d, id])
				else:
					near[at] = [d, id]
	for at: int in near:
		var list: Array = near[at]
		var first := 0
		for k in range(2, list.size(), 2):
			if list[k] < list[first]:
				first = k
		var id: int = list[first + 1]
		index[at * 2] = id + 1
		var best := INF
		for k in range(0, list.size(), 2):
			var other: int = list[k + 1]
			if list[k] < best and (other > id or other < id - 2):
				best = list[k]
				index[at * 2 + 1] = other + 1
	_marked = PackedInt32Array(near.keys())

## Metres to the nearest road, INF when none is near (about 30 m). Safe on
## worker threads.
func distance_at(x: float, z: float) -> float:
	var ix := floori(x / _mpp + _width * 0.5 - 0.5)
	var iy := floori(z / _mpp + _height * 0.5 - 0.5)
	var best := INF
	for k in 8:
		var id := index[(clampi(iy + (k >> 2), 0, _height - 1) * _width + posmod(ix + ((k >> 1) & 1), _width)) * 2 + (k & 1)]
		if id > 0:
			# Its neighbours along the road too, as the ground shader does.
			for at in range(maxi(id - 2, 0), mini(id + 1, segments.size())):
				best = minf(best, _to_segment(Vector2(x, z), at).length())
	return best

## The ground shader's copies: segment ids per map pixel, and the segments.
func textures() -> Array[Texture2D]:
	var bytes := PackedByteArray()
	bytes.resize(_width * _height * 4)
	for at: int in _marked:
		bytes.encode_u16(at * 4, index[at * 2])
		bytes.encode_u16(at * 4 + 2, index[at * 2 + 1])
	var idx := Image.create_from_data(_width, _height, false, Image.FORMAT_RGBA8, bytes)
	const COLS := 1024
	var rows := maxi(1, ceili(segments.size() / float(COLS)))
	var raw := PackedFloat32Array()
	raw.resize(COLS * rows * 4)
	for i in segments.size():
		var s := segments[i]
		raw[i * 4] = s.x
		raw[i * 4 + 1] = s.y
		raw[i * 4 + 2] = s.z
		raw[i * 4 + 3] = s.w
	var seg := Image.create_from_data(COLS, rows, false, Image.FORMAT_RGBAF, raw.to_byte_array())
	return [ImageTexture.create_from_image(idx), ImageTexture.create_from_image(seg)]
