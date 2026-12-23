class_name WorldRoads
extends RefCounted
## The road or sea lane each Connections link takes over the terrain, from
## data/world/roads.json. Roads keep to gentle slopes, cross rivers where it's
## short, and join roads already laid; sea lanes go round headlands.
## A road is only used while its link and both ends are where they were when it
## was laid; otherwise the World Map draws the link straight until the node
## editor saves, which lays the missing ones (update).

const PATH := "res://data/world/roads.json"
const VERSION := 1
## Distance to the nearest road (not sea lanes) per map pixel, one byte each,
## deflated: 255 on a road, falling to 0 at MASK_REACH pixels away. The World
## Map paints roads into its ground from it.
const MASK_PATH := "res://data/world/road_mask.bin"
const MASK_REACH := 4.25
## Extra room searched around a link: this many map pixels, plus a share of its length.
const MARGIN := 16.0
const MARGIN_SHARE := 0.3
## Map pixels per search step for sea lanes.
const SEA_STEP := 3

## Pixels already under a road, so later roads join them.
var _paved := {}
## link key -> {ends: [ax, az, bx, bz] metres, pts: PackedVector2Array of map pixels}
var _roads := {}

static func load_file(path := PATH) -> WorldRoads:
	var r := WorldRoads.new()
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			for key in parsed.get("roads", {}):
				var raw: Dictionary = parsed.roads[key]
				var pts := PackedVector2Array()
				var flat: Array = raw.pts
				for i in range(0, flat.size() - 1, 2):
					pts.append(Vector2(flat[i], flat[i + 1]))
				r._roads[key] = {"ends": raw.ends, "pts": pts}
	return r

func save(path := PATH) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	var lines := PackedStringArray()
	# Sorted, so a save only changes the lines of roads that changed.
	var keys := _roads.keys()
	keys.sort()
	for key: String in keys:
		var flat: Array = []
		for p: Vector2 in _roads[key].pts:
			flat.append(snappedf(p.x, 0.1))
			flat.append(snappedf(p.y, 0.1))
		lines.append("%s: %s" % [JSON.stringify(key), JSON.stringify({"ends": _roads[key].ends, "pts": flat})])
	f.store_string("{\"version\": %d, \"roads\": {\n%s\n}}\n" % [VERSION, ",\n".join(lines)])
	f.close()
	return OK

## Writes the World Map's ground mask of the roads as they lie (WorldRoadNet), and returns it.
static func save_mask(world: WorldData, net: WorldRoadNet, path := MASK_PATH) -> PackedByteArray:
	var w := world.width
	var h := world.height
	var out := PackedByteArray()
	out.resize(w * h)
	for s in net.segments:
		var a := world.to_pixel(Vector3(s.x, 0.0, s.y))
		var b := a + Vector2(s.z, s.w) / world.mpp
		var box := Rect2(a, Vector2.ZERO).expand(b).grow(MASK_REACH)
		for y in range(maxi(0, floori(box.position.y)), mini(h - 1, ceili(box.end.y)) + 1):
			for x in range(floori(box.position.x), ceili(box.end.x) + 1):
				var p := Vector2(x + 0.5, y + 0.5)
				var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
				var v := int(255.0 * (1.0 - d / MASK_REACH))
				var at := y * w + posmod(x, w)
				if v > out[at]:
					out[at] = v
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("WorldRoads: couldn't save %s" % path)
	else:
		f.store_buffer(out.compress(FileAccess.COMPRESSION_DEFLATE))
		f.close()
	return out

static func load_mask(world: WorldData, path := MASK_PATH) -> PackedByteArray:
	var packed := FileAccess.get_file_as_bytes(path)
	if packed.is_empty():
		return PackedByteArray()
	var raw := packed.decompress(world.width * world.height, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != world.width * world.height:
		push_warning("WorldRoads: road_mask.bin doesn't match the world; run tools/lay_roads.gd")
		return PackedByteArray()
	return raw

## Every road (not sea lanes) in map pixels.
func land_paths() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var keys := _roads.keys()
	keys.sort()
	for key: String in keys:
		if not key.ends_with("|sea") and _roads[key].pts.size() > 1:
			out.append(_roads[key].pts)
	return out

static func _key(l: Dictionary) -> String:
	return "%s|%s%s" % [l.a, l.b, "|sea" if l.sea else ""]

static func _ends(a: Dictionary, b: Dictionary) -> Array:
	return [float(a.x), float(a.z), float(b.x), float(b.z)]

## The link's points in map pixels from a to b (x can run past the map's edge
## where it crosses the east-west seam), or empty when none fits.
func path_of(l: Dictionary, a: Dictionary, b: Dictionary) -> PackedVector2Array:
	var r: Dictionary = _roads.get(_key(l), {})
	if r.is_empty() or r.ends != _ends(a, b):
		return PackedVector2Array()
	return r.pts

## Lays roads for links that have none or whose ends moved, and drops roads of
## deleted links. Returns how many were laid.
func update(data: WorldNodes, world: WorldData) -> int:
	var kept := {}
	var todo: Array[Dictionary] = []
	_paved.clear()
	for l in data.links:
		var a := data.node_by_id(l.a)
		var b := data.node_by_id(l.b)
		var pts := path_of(l, a, b)
		if pts.is_empty():
			var pa := WorldNodes.pixel_of(a, world.mpp)
			var pb := WorldNodes.pixel_of(b, world.mpp)
			pb.x += roundf((pa.x - pb.x) / world.width) * world.width
			# Roads between settlements first; the rest branch off them.
			var rank := pa.distance_to(pb)
			if a.type != "settlement" or b.type != "settlement":
				rank += 10000.0
			todo.append({"link": l, "pa": pa, "pb": pb, "ends": _ends(a, b), "rank": rank})
		else:
			kept[_key(l)] = _roads[_key(l)]
			if not l.sea:
				_pave(pts, world.width)
	_roads = kept
	todo.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.rank < y.rank)
	for t in todo:
		var pts := _lay(t.pa, t.pb, t.link.sea, world)
		_roads[_key(t.link)] = {"ends": t.ends, "pts": pts}
		if not t.link.sea:
			_pave(pts, world.width)
	return todo.size()

func _pave(pts: PackedVector2Array, width: int) -> void:
	for i in pts.size() - 1:
		var n := maxi(1, ceili(pts[i].distance_to(pts[i + 1])))
		for k in n + 1:
			var p := pts[i].lerp(pts[i + 1], float(k) / n)
			_paved[Vector2i(posmod(floori(p.x), width), floori(p.y))] = true

func _lay(pa: Vector2, pb: Vector2, sea: bool, world: WorldData) -> PackedVector2Array:
	var step := SEA_STEP if sea else 1
	var grid := Grid.new()
	var box := Rect2(pa, Vector2.ZERO).expand(pb).grow(MARGIN + MARGIN_SHARE * pa.distance_to(pb))
	var from := Vector2i((pa / step).floor())
	var to := Vector2i((pb / step).floor())
	var top := maxi(0, floori(box.position.y / step))
	var bottom := mini((world.height - 1) / step, ceili(box.end.y / step))
	var left := floori(box.position.x / step)
	grid.setup(Rect2i(left, top, ceili(box.end.x / step) - left + 1, bottom - top + 1), step, sea, world, _paved)
	var cells := grid.get_id_path(from, to)
	var pts := PackedVector2Array([pa])
	if sea:
		cells = grid.straighten(cells)
	for i in range(1, cells.size() - 1):
		# Every third cell is enough: the curve below rounds the rest.
		if sea or i % 3 == 0:
			pts.append((Vector2(cells[i]) + Vector2(0.5, 0.5)) * step)
	pts.append(pb)
	return _smooth(_smooth(pts))

## One round of corner cutting; the ends stay put.
static func _smooth(pts: PackedVector2Array) -> PackedVector2Array:
	if pts.size() < 3:
		return pts
	var out := PackedVector2Array([pts[0]])
	for i in range(1, pts.size() - 1):
		out.append(pts[i] * 0.5 + (pts[i - 1] + pts[i + 1]) * 0.25)
	out.append(pts[pts.size() - 1])
	return out

## Search grid with a cost that depends on the climb between two cells.
class Grid extends AStarGrid2D:
	const WATER_COST := 14.0
	const DEEP_COST := 45.0
	const PAVED := 0.45
	const LAND_COST := 12.0
	var _h := PackedFloat32Array()
	var _mult := PackedFloat32Array()
	var _r: Rect2i
	var _cell_m := 32.0
	var _sea := false

	func setup(r: Rect2i, step: int, sea: bool, world: WorldData, paved: Dictionary) -> void:
		_r = r
		_sea = sea
		_cell_m = world.mpp * step
		_h.resize(r.size.x * r.size.y)
		_mult.resize(r.size.x * r.size.y)
		var i := 0
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var px := posmod(x * step + step / 2, world.width)
				var py := y * step + step / 2
				var ground := world._hf(px, py)
				var depth := maxf(world._wf(px, py), 0.0) - ground
				_h[i] = ground + maxf(depth, 0.0)
				if sea:
					_mult[i] = LAND_COST if depth <= 0.0 else (2.0 if depth < 15.0 else 1.0)
				elif depth > 0.0:
					_mult[i] = DEEP_COST if depth > 3.0 else WATER_COST
				else:
					_mult[i] = 1.0
				if not sea and paved.has(Vector2i(px, py)):
					_mult[i] = PAVED
				i += 1
		region = r
		diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ALWAYS
		update()

	## The cells with needless bends taken out where open water lies between, then
	## filled in again every few cells so the curve stays close to the line.
	func straighten(cells: Array[Vector2i]) -> Array[Vector2i]:
		var out: Array[Vector2i] = []
		var i := 0
		while i < cells.size():
			out.append(cells[i])
			var j := mini(i + 1, cells.size())
			for k in range(cells.size() - 1, i + 1, -1):
				if _open(cells[i], cells[k]):
					j = k
					break
			if j < cells.size():
				var n := int(Vector2(cells[i]).distance_to(Vector2(cells[j])) / 4.0)
				for k in range(1, n):
					out.append(Vector2i(Vector2(cells[i]).lerp(Vector2(cells[j]), float(k) / n).round()))
			i = j
		return out

	func _open(a: Vector2i, b: Vector2i) -> bool:
		var n := maxi(absi(a.x - b.x), absi(a.y - b.y))
		for k in n + 1:
			if _mult[_at(Vector2i(Vector2(a).lerp(Vector2(b), float(k) / n).round()))] > 1.0:
				return false
		return true

	func _at(c: Vector2i) -> int:
		return (c.y - _r.position.y) * _r.size.x + c.x - _r.position.x

	func _compute_cost(a: Vector2i, b: Vector2i) -> float:
		var ia := _at(a)
		var ib := _at(b)
		var d := 1.4142 if a.x != b.x and a.y != b.y else 1.0
		var m := maxf(_mult[ia], _mult[ib]) if not _sea else _mult[ib]
		if _sea:
			return d * m
		var grade := absf(_h[ib] - _h[ia]) / (d * _cell_m)
		return d * m * (1.0 + 70.0 * grade * grade)

	func _estimate_cost(a: Vector2i, b: Vector2i) -> float:
		return Vector2(a).distance_to(Vector2(b)) * (1.0 if _sea else 0.6)
