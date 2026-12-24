extends RefCounted
class_name OrganicField
## The walkable shape of an open field or canyon, free of the cell grid.
## The MapGraph still decides where things go (a site per cell: packs, the
## start, the Vault), but each site sits jittered off its cell centre. The
## ground is the union of a rounded clearing around every site and a corridor
## along every connection, with a noisy edge, as a signed distance field
## (negative inside). Terrace tiers are the same kind of field over the raised
## sites. Contours of those fields (marching squares) give the outline that
## ridges, cliffs and walls follow, and the plateau polygons GeneratedMap
## extrudes.

const STEP := 2.0                 # contour sampling, metres
const SMOOTH := 7.0               # blend radius where clearings meet corridors

## Per-site clearing radius, corridor width (both in cells) and the edge
## noise: amplitude (m) and feature size (m), for each layout kind.
const OPEN_SHAPE := {"site_r": Vector2(0.38, 0.52), "corridor": Vector2(0.34, 0.62), "jitter": 0.17,
	"noise_amp": 5.0, "noise_size": 22.0, "detail_amp": 1.4, "detail_size": 7.0}
const CANYON_SHAPE := {"site_r": Vector2(0.48, 0.58), "corridor": Vector2(0.32, 0.46), "jitter": 0.16,
	"noise_amp": 2.6, "noise_size": 13.0, "detail_amp": 1.1, "detail_size": 4.5}
## Terrace plateaus: radius around each raised site (cells) and edge noise.
const TIER_R := 0.47
const TIER_CORRIDOR := 0.55
const TIER_NOISE := 2.2
## The Vault's clearing is at least this wide (its dais and ramps).
const VAULT_MIN_R := 15.0

var cell_size: float
var graph: MapGraph
## cell -> Vector2 world XZ of its site.
var sites: Dictionary = {}
var site_r: Dictionary = {}
## [a: Vector2i, b: Vector2i, width: float]
var corridors: Array = []
## The grid's outer rectangle (XZ); nothing walkable reaches past it.
var bounds := Rect2()
## Outer sides (Vector2i) that stay open to the sea: the field reaches the
## bounds there in a straight shore.
var sea_sides: Array[Vector2i] = []
var sea_band := 0.0
## Hook: extra blocked areas (water ravines) for tier fields: Callable(p) -> distance.
var tier_cut: Callable
## Tier fields stop at the walkable ground's edge (highlands).
var clip_tiers := false
## Ground laid out past the Vault for its landmark (JourneyBuilder), level with the Vault.
var court := Rect2()
var cave := false

var _noise := FastNoiseLite.new()
var _detail := FastNoiseLite.new()
var _tier_noise := FastNoiseLite.new()
## Big slow bays along the grid's edge.
var _bays := FastNoiseLite.new()
var _shape: Dictionary
## cell -> [corridor indices] for quick lookups.
var _by_cell: Dictionary = {}
## Neighbouring sites with no connection get a wall of rock on the line
## halfway between them, so their clearings never merge into a way the
## graph doesn't have: [midpoint, along (unit), half length]. cell -> [index].
var _separators: Array = []
var _sep_by_cell: Dictionary = {}
const SEPARATOR_HALF := 2.5

## Caverns: rounded chambers on narrow winding tunnels.
const CAVE_SHAPE := {"site_r": Vector2(0.36, 0.5), "corridor": Vector2(0.18, 0.28), "jitter": 0.18,
	"noise_amp": 2.4, "noise_size": 10.0, "detail_amp": 1.0, "detail_size": 3.5}

func _init(map_graph: MapGraph, size: float, canyon: bool, in_cave: bool = false) -> void:
	cave = in_cave
	graph = map_graph
	cell_size = size
	_shape = CAVE_SHAPE if cave else (CANYON_SHAPE if canyon else OPEN_SHAPE)
	_noise.seed = randi()
	_noise.frequency = 1.0 / float(_shape["noise_size"])
	_noise.fractal_octaves = 2
	_detail.seed = randi()
	_detail.frequency = 1.0 / float(_shape["detail_size"])
	_tier_noise.seed = randi()
	_tier_noise.frequency = 1.0 / 16.0
	_bays.seed = randi()
	_bays.frequency = 1.0 / 45.0
	_bays.fractal_octaves = 1
	var half := cell_size / 2.0
	bounds = Rect2(Vector2(-half, -half), Vector2(graph.dims) * cell_size)
	var cells := graph.rooms.keys()
	cells.sort()
	var jitter: float = _shape["jitter"]
	var r_range: Vector2 = _shape["site_r"]
	for cell in cells:
		var room: MapGraph.RoomData = graph.rooms[cell]
		var j := jitter * (0.5 if room.is_start or room.is_vault else 1.0)
		sites[cell] = Vector2(cell) * cell_size + Vector2(randf_range(-j, j), randf_range(-j, j)) * cell_size
		var r := randf_range(r_range.x, r_range.y) * cell_size
		if room.is_vault:
			r = maxf(r, VAULT_MIN_R)
		site_r[cell] = r
	var w_range: Vector2 = _shape["corridor"]
	for cell in cells:
		for n in graph.rooms[cell].connections:
			if cell < n:
				corridors.append([cell, n, randf_range(w_range.x, w_range.y) * cell_size])
				for c in [cell, n]:
					if not _by_cell.has(c):
						_by_cell[c] = []
					_by_cell[c].append(corridors.size() - 1)

	for cell in cells:
		for dir in [Vector2i.RIGHT, Vector2i.DOWN]:
			var n: Vector2i = cell + dir
			if not sites.has(n) or graph.has_connection(cell, n):
				continue
			var a: Vector2 = sites[cell]
			var b: Vector2 = sites[n]
			var axis := (b - a).normalized()
			_separators.append([(a + b) / 2.0, Vector2(-axis.y, axis.x), cell_size * 0.6, cell, n])
			for c in [cell, n]:
				if not _sep_by_cell.has(c):
					_sep_by_cell[c] = []
				_sep_by_cell[c].append(_separators.size() - 1)

## World offset of each site from its cell centre (GeneratedMap._cell_to_world).
func offsets() -> Dictionary:
	var out := {}
	for cell in sites:
		out[cell] = (sites[cell] as Vector2) - Vector2(cell) * cell_size
	return out

## ---- Fields ------------------------------------------------------------------

## Signed distance to the walkable ground's edge (negative inside).
func field_sdf(p: Vector2) -> float:
	var d := INF
	for cell in _near_cells(p):
		d = _smin(d, p.distance_to(sites[cell]) - float(site_r[cell]))
		for i in _by_cell.get(cell, []):
			var c: Array = corridors[i]
			d = _smin(d, _segment_distance(p, sites[c[0]], sites[c[1]]) - float(c[2]) / 2.0)
	d += _noise.get_noise_2dv(p) * float(_shape["noise_amp"]) + _detail.get_noise_2dv(p) * float(_shape["detail_amp"])
	# Shores: a straight strip along each sea side is always ground.
	for side in sea_sides:
		d = minf(d, _band_sdf(p, side))
	# The grid's edge, pushed in a wavy few metres so the field never meets it
	# in a straight line (except along a shore).
	var edge := _box_sdf(p, bounds.grow(-8.0)) + (_bays.get_noise_2dv(p) + 0.35) * 16.0 + _noise.get_noise_2dv(p * 1.7 + Vector2(311.0, 97.0)) * 3.0
	if not sea_sides.is_empty() and _near_sea_side(p):
		edge = _box_sdf(p, bounds.grow(-1.0))
	# The trim never reaches a site's core or a corridor's middle, so every
	# site stays on the ground and joined to its neighbours.
	var out := minf(maxf(d, edge), maxf(_core_sdf(p), _box_sdf(p, bounds.grow(-1.0))))
	for cell in _near_cells(p):
		for i in _sep_by_cell.get(cell, []):
			var s: Array = _separators[i]
			var m: Vector2 = s[0]
			var along: Vector2 = s[1]
			var half: float = s[2]
			# Never into the inner part of either site's clearing.
			if p.distance_to(sites[s[3]]) < float(site_r[s[3]]) * 0.7 or p.distance_to(sites[s[4]]) < float(site_r[s[4]]) * 0.7:
				continue
			out = maxf(out, SEPARATOR_HALF - _segment_distance(p, m - along * half, m + along * half))
	return minf(out, _court_sdf(p))

## Everything the ground can reach: the grid and the court.
func area() -> Rect2:
	return bounds.merge(court) if court.has_area() else bounds

func _court_sdf(p: Vector2) -> float:
	return _box_sdf(p, court) + _detail.get_noise_2dv(p) if court.has_area() else INF

func _core_sdf(p: Vector2) -> float:
	var d := INF
	for cell in _near_cells(p):
		d = minf(d, p.distance_to(sites[cell]) - float(site_r[cell]) * 0.85)
		for i in _by_cell.get(cell, []):
			var c: Array = corridors[i]
			d = minf(d, _segment_distance(p, sites[c[0]], sites[c[1]]) - float(c[2]) * 0.4)
	return d

func _near_sea_side(p: Vector2) -> bool:
	var reach := sea_band * cell_size + 12.0
	for side in sea_sides:
		match side:
			Vector2i.RIGHT: if p.x > bounds.end.x - reach: return true
			Vector2i.LEFT: if p.x < bounds.position.x + reach: return true
			Vector2i.DOWN: if p.y > bounds.end.y - reach: return true
			Vector2i.UP: if p.y < bounds.position.y + reach: return true
	return false

func inside(p: Vector2, margin: float = 0.0) -> bool:
	return field_sdf(p) < -margin

## Signed distance to the edge of everything at least `top` high: the raised
## sites (floor >= top) and the corridors between two such sites.
func tier_sdf(p: Vector2, top: float, floors: Dictionary) -> float:
	var d := INF
	for cell in _near_cells(p):
		if float(floors.get(cell, 0.0)) < top - 0.01:
			continue
		# Wider than the site's own clearing, so no ground-level ring runs
		# around a plateau (the step up stays required).
		var r := maxf(TIER_R * cell_size, float(site_r[cell]) + 4.0)
		d = _smin(d, p.distance_to(sites[cell]) - r)
		for i in _by_cell.get(cell, []):
			var c: Array = corridors[i]
			if float(floors.get(c[0], 0.0)) >= top - 0.01 and float(floors.get(c[1], 0.0)) >= top - 0.01:
				d = _smin(d, _segment_distance(p, sites[c[0]], sites[c[1]]) - TIER_CORRIDOR * cell_size / 2.0)
	d += _tier_noise.get_noise_2dv(p) * TIER_NOISE
	# Kept out of the cores of lower sites next to it (the Vault's dais and
	# ramps most of all).
	for cell in _near_cells(p):
		if float(floors.get(cell, 0.0)) < top - 0.01:
			var keep := maxf(float(site_r[cell]) * 0.75, VAULT_MIN_R - 1.0) if graph.rooms[cell].is_vault else float(site_r[cell]) * 0.75
			d = maxf(d, keep - p.distance_to(sites[cell]))
	if tier_cut.is_valid():
		d = maxf(d, -float(tier_cut.call(p)))
	# Highlands: terraces end just past the lip instead of overhanging the drop.
	if clip_tiers:
		d = maxf(d, field_sdf(p) - 1.0)
	d = maxf(d, _box_sdf(p, bounds))
	if court.has_area():
		if float(floors.get(graph.vault_cell, 0.0)) >= top - 0.01:
			return minf(d, _court_sdf(p) - 1.5)
		d = maxf(d, 1.0 - _court_sdf(p))
	return d

func _near_cells(p: Vector2) -> Array:
	var c := Vector2i(roundi(p.x / cell_size), roundi(p.y / cell_size))
	var out := []
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var n := c + Vector2i(dx, dy)
			if sites.has(n):
				out.append(n)
	return out

static func _smin(a: float, b: float) -> float:
	if a == INF:
		return b
	var h := clampf(0.5 + 0.5 * (b - a) / SMOOTH, 0.0, 1.0)
	return lerpf(b, a, h) - SMOOTH * h * (1.0 - h)

static func _segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)

## Distance to a rectangle's edge, negative inside.
static func _box_sdf(p: Vector2, r: Rect2) -> float:
	var c := r.get_center()
	var q := (p - c).abs() - r.size / 2.0
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)

func _band_sdf(p: Vector2, side: Vector2i) -> float:
	var depth := sea_band * cell_size + 4.0
	var r := bounds
	match side:
		Vector2i.RIGHT: r = Rect2(Vector2(bounds.end.x - depth, bounds.position.y), Vector2(depth, bounds.size.y))
		Vector2i.LEFT: r = Rect2(bounds.position, Vector2(depth, bounds.size.y))
		Vector2i.DOWN: r = Rect2(Vector2(bounds.position.x, bounds.end.y - depth), Vector2(bounds.size.x, depth))
		Vector2i.UP: r = Rect2(bounds.position, Vector2(bounds.size.x, depth))
	return _box_sdf(p, r)

## Outward direction of a field at p (up its distance gradient).
static func normal(fn: Callable, p: Vector2) -> Vector2:
	var e := 0.75
	var g := Vector2(float(fn.call(p + Vector2(e, 0))) - float(fn.call(p - Vector2(e, 0))), float(fn.call(p + Vector2(0, e))) - float(fn.call(p - Vector2(0, e))))
	return g.normalized() if g.length() > 0.0001 else Vector2.RIGHT

## On one of the sea sides' straight shore lines.
func on_sea_line(p: Vector2) -> bool:
	for side in sea_sides:
		match side:
			Vector2i.RIGHT: if absf(p.x - (bounds.end.x - 1.0)) < 1.5: return true
			Vector2i.LEFT: if absf(p.x - (bounds.position.x + 1.0)) < 1.5: return true
			Vector2i.DOWN: if absf(p.y - (bounds.end.y - 1.0)) < 1.5: return true
			Vector2i.UP: if absf(p.y - (bounds.position.y + 1.0)) < 1.5: return true
	return false

## ---- Contours -----------------------------------------------------------------

## Closed loops where fn crosses zero, sampled every STEP over the area (one
## step past it, so every loop closes). Each loop runs with the inside (fn < 0)
## on its left (left of direction d is Vector2(d.y, -d.x); see outward());
## points are thinned to about `spacing` metres.
static func contours(fn: Callable, area: Rect2, spacing: float = 3.0) -> Array[PackedVector2Array]:
	var lo := area.position - Vector2.ONE * STEP
	var nx := int(ceil((area.size.x + STEP * 2.0) / STEP)) + 1
	var ny := int(ceil((area.size.y + STEP * 2.0) / STEP)) + 1
	var v := PackedFloat32Array()
	v.resize(nx * ny)
	for j in ny:
		for i in nx:
			var on_edge := i == 0 or j == 0 or i == nx - 1 or j == ny - 1
			v[j * nx + i] = 1.0 if on_edge else float(fn.call(lo + Vector2(i, j) * STEP))
	# Edge keys: "i,j,0" runs +x from grid point (i, j), "i,j,1" runs +z.
	var links := {}
	var add := func(k1: String, k2: String) -> void:
		if not links.has(k1):
			links[k1] = []
		if not links.has(k2):
			links[k2] = []
		links[k1].append(k2)
		links[k2].append(k1)
	for j in ny - 1:
		for i in nx - 1:
			var s0: bool = v[j * nx + i] < 0.0
			var s1: bool = v[j * nx + i + 1] < 0.0
			var s2: bool = v[(j + 1) * nx + i + 1] < 0.0
			var s3: bool = v[(j + 1) * nx + i] < 0.0
			# Cell edges: 0 bottom (s0-s1), 1 right (s1-s2), 2 top (s3-s2), 3 left (s0-s3).
			var keys := ["%d,%d,0" % [i, j], "%d,%d,1" % [i + 1, j], "%d,%d,0" % [i, j + 1], "%d,%d,1" % [i, j]]
			var cut := [s0 != s1, s1 != s2, s3 != s2, s0 != s3]
			var hits: Array[int] = []
			for k in 4:
				if cut[k]:
					hits.append(k)
			if hits.size() == 2:
				add.call(keys[hits[0]], keys[hits[1]])
			elif hits.size() == 4:
				var centre := (v[j * nx + i] + v[j * nx + i + 1] + v[(j + 1) * nx + i + 1] + v[(j + 1) * nx + i]) / 4.0
				if (centre < 0.0) == s0:
					add.call(keys[0], keys[1])
					add.call(keys[2], keys[3])
				else:
					add.call(keys[3], keys[0])
					add.call(keys[1], keys[2])
	var point := func(key: String) -> Vector2:
		var parts := key.split(",")
		var i := int(parts[0])
		var j := int(parts[1])
		var along_x := parts[2] == "0"
		var a: float = v[j * nx + i]
		var b: float = v[(j + (0 if along_x else 1)) * nx + i + (1 if along_x else 0)]
		var t := clampf(a / (a - b), 0.0, 1.0) if absf(a - b) > 0.000001 else 0.5
		return lo + (Vector2(i, j) + (Vector2(t, 0) if along_x else Vector2(0, t))) * STEP
	var loops: Array[PackedVector2Array] = []
	var used := {}
	for start in links:
		if used.has(start):
			continue
		var loop := PackedVector2Array()
		var prev := ""
		var key: String = start
		while not used.has(key):
			used[key] = true
			loop.append(point.call(key))
			var nexts: Array = links[key]
			var nk: String = nexts[0] if nexts[0] != prev or nexts.size() == 1 else nexts[1]
			if used.has(nk) and nexts.size() > 1 and not used.has(nexts[1] if nk == nexts[0] else nexts[0]):
				nk = nexts[1] if nk == nexts[0] else nexts[0]
			prev = key
			key = nk
		if loop.size() < 3:
			continue
		loop = _thin(loop, spacing)
		# Inside on the left: step off the first segment's middle to its left.
		var m := (loop[0] + loop[1]) / 2.0
		var dir := (loop[1] - loop[0]).normalized()
		var left := Vector2(dir.y, -dir.x)
		if float(fn.call(m + left * 0.6)) > float(fn.call(m - left * 0.6)):
			loop.reverse()
		loops.append(loop)
	return loops

## Keeps points about `spacing` apart along a closed loop.
static func _thin(loop: PackedVector2Array, spacing: float) -> PackedVector2Array:
	var out := PackedVector2Array([loop[0]])
	for i in range(1, loop.size()):
		if loop[i].distance_to(out[out.size() - 1]) >= spacing:
			out.append(loop[i])
	if out.size() < 3:
		return loop
	return out

static func loop_length(loop: PackedVector2Array) -> float:
	var total := 0.0
	for i in loop.size():
		total += loop[i].distance_to(loop[(i + 1) % loop.size()])
	return total

## Signed area: positive for one winding, negative for the other.
static func signed_area(loop: PackedVector2Array) -> float:
	var a := 0.0
	for i in loop.size():
		var p := loop[i]
		var q := loop[(i + 1) % loop.size()]
		a += p.x * q.y - q.x * p.y
	return a / 2.0

## The outward normal at a loop's point i (away from the inside).
static func outward(loop: PackedVector2Array, i: int) -> Vector2:
	var n := loop.size()
	var dir := (loop[(i + 1) % n] - loop[(i - 1 + n) % n]).normalized()
	return Vector2(-dir.y, dir.x)

## Distance from p to a loop's edges.
static func distance_to_loop(p: Vector2, loop: PackedVector2Array) -> float:
	var best := INF
	for i in loop.size():
		best = minf(best, _segment_distance(p, loop[i], loop[(i + 1) % loop.size()]))
	return best
