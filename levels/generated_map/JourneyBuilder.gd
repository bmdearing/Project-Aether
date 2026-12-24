extends RefCounted
class_name JourneyBuilder
## What an organic open field, canyon or cavern is about: the style's boss_landmark
## stands behind the Vault on ground of its own, and the way there is marked by
## a line of posts (a pipeline, a telegraph, way-stones) and by route_stops.
## Styles without them keep the plain dais.
##
## plan() runs right after the OrganicField is made, so the ground is shaped
## for the landmark; build() places everything before the loose scatter.
## In a cavern the landmark gets a hollow of its own, its back sunk in the rock.
## Landmarks and stops face local +Z, spans run along X with their ends at y 0.

const FRONT := 13.0                 # from the boss to the landmark's front
const SIGHT_BEFORE := 8.0           # clear strip to the landmark starts this far before the boss
const SIGHT_HALF := 9.0             # half its width
const MARGIN := 2.5                 # ground kept round the landmark
const SPAN_LENGTH := 10.0           # a span as modelled, stretched between posts
const POST_OFFSETS: Array[float] = [4.6, 5.6, 3.8, 6.8]
const CAVE_SUNK := Vector2(0.3, 2.5) # share of its depth sunk in the rock, at most this deep
const CENTRE_ROOM := 3.0            # kept clear round the middle of a chamber
const WALL_TRIES := 24
const STOP_ROOM := 3.4              # way kept open beside a stop

var _map: GeneratedMap
var _tileset: MapTileset
var _dresser: RoomDresser
var _graph: MapGraph

## Unit side of the Vault the landmark stands on; zero = nowhere fits, plain dais.
var back := Vector2i.ZERO
var landmark: Node3D
var post_count := 0
var span_count := 0
var stop_count := 0
var strip_count := 0
var _sunk := 0.0
var _site := Vector2.ZERO
var _box := AABB()
var _taken: Array[Rect2] = []

static func wanted(tileset: MapTileset) -> bool:
	return tileset != null and (tileset.boss_landmark != null or tileset.route_post != null or not tileset.route_stops.is_empty())

func _init(map: GeneratedMap) -> void:
	_map = map
	_tileset = map.tileset
	_dresser = map._dresser
	_graph = map.graph

func plan() -> void:
	if _tileset.boss_landmark == null:
		return
	_site = _map.organic.sites[_graph.vault_cell]
	_box = _dresser.measure(_tileset.boss_landmark)
	if _map.organic.cave:
		_sunk = minf(_box.size.z * CAVE_SUNK.x, CAVE_SUNK.y)
	back = _pick_side()
	if back == Vector2i.ZERO:
		return
	var out := Vector2(back)
	var along := out.orthogonal().abs()
	var from := _site - along * (_box.size.x / 2.0 + MARGIN)
	var to := _site + along * (_box.size.x / 2.0 + MARGIN) + out * (FRONT + _box.size.z + (MARGIN if _sunk == 0.0 else -_sunk))
	_map.organic.court = Rect2(from, Vector2.ZERO).expand(to)
	_dresser.reserve(footprint())
	# Nothing loose between the boss and the landmark, or trees hide it.
	_dresser.reserve(Rect2(_site - out * SIGHT_BEFORE - along * SIGHT_HALF, Vector2.ZERO).expand(_site + out * FRONT + along * SIGHT_HALF))

## The landmark's ground (XZ).
func footprint() -> Rect2:
	var out := Vector2(back)
	var along := out.orthogonal().abs()
	var a := _site + out * FRONT - along * _box.size.x / 2.0
	return Rect2(a, Vector2.ZERO).expand(_site + out * (FRONT + _box.size.z - _sunk) + along * _box.size.x / 2.0)

## A side with no field beyond it, best one the way in leads straight at, and
## with the most room to the neighbours' clearings.
func _pick_side() -> Vector2i:
	var path := _map._path_to_vault()
	var ahead := path[-1] - path[-2] if path.size() > 1 else Vector2i.ZERO
	var best := Vector2i.ZERO
	var best_score := -INF
	for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if _graph.rooms.has(_graph.vault_cell + d):
			continue
		back = d
		var score := 3.0 if d == ahead else 0.0
		var rect := footprint()
		for cell in _graph.rooms:
			if cell != _graph.vault_cell:
				var room := OrganicField._box_sdf(_map.organic.sites[cell], rect)
				if room < 5.0:
					score = -INF  # it would stand in another clearing
				score -= maxf(0.0, 14.0 - room)
		if score > best_score:
			best_score = score
			best = d
	return best

func build() -> void:
	if back != Vector2i.ZERO:
		var face := -Vector2(back)
		var at := _site + Vector2(back) * (FRONT + _box.end.z)
		landmark = _dresser._spawn(_tileset.boss_landmark)
		landmark.rotation.y = atan2(face.x, face.y)
		landmark.position = Vector3(at.x, _map.room_floor.get(_graph.vault_cell, 0.0), at.y) - landmark.basis.x * _box.get_center().x
	var line := _route()
	if _map.organic.cave:
		_place_wall_stops()
	else:
		_place_stops(line)
	_place_posts(line)
	_lay_strip(line)

## The way from the start to the Vault, its turns rounded off, a point a metre.
func _route() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for cell in _map._path_to_vault():
		pts.append(_map.organic.sites[cell])
	return ParkBuilder._resample(ParkBuilder._round_off(pts)) if pts.size() > 1 else pts

## Ground level at p if something of this radius can stand there, or NAN.
func _ground(p: Vector2, r: float) -> float:
	var at := Vector3(p.x, 0.0, p.y)
	if not _map.in_field(at, r) or _map._terrain._face_clearance(at) < r:
		return NAN
	if _map.measured_site_clearance(at) < r or (_map.secret and _map.secret.blocks(at)):
		return NAN
	if _map.water and _map.water.is_wet(at, r):
		return NAN
	return _map.terrace_top(at)

func _place_stops(line: PackedVector2Array) -> void:
	var stops := _tileset.route_stops.filter(func(s: PackedScene) -> bool: return s != null)
	for i in stops.size():
		var size := _dresser.measure(stops[i]).size
		var r := maxf(size.x, size.z) / 2.0
		var mid := (i + 0.35) / stops.size() * (line.size() - 1)
		var spread := 0.5 * line.size() / stops.size()
		for attempt in 160:
			# Near its own stretch of the way first, then ever further along it.
			var k := clampi(roundi(mid + randf_range(-spread, spread) * (1.0 + attempt / 50.0)), 1, line.size() - 2)
			var side := (line[k + 1] - line[k - 1]).normalized().orthogonal() * (1.0 if randf() < 0.5 else -1.0)
			var p := line[k] + side * (STOP_ROOM + size.z / 2.0 + randf_range(0.0, 5.0))
			if _crowds_pack(p, r) or p.distance_to(line[0]) < r + 5.0 or p.distance_to(line[-1]) < r + 11.0:
				continue
			var y := _ground(p, r * 0.85)
			if is_nan(y) or absf(_map.terrace_top(Vector3(line[k].x, 0, line[k].y), false, false) - _map.terrace_top(Vector3(p.x, 0, p.y), false, false)) > 0.1:
				continue
			var stop := _dresser.place_at(Vector3(p.x, y, p.y), stops[i], atan2(-side.x, -side.y))
			if stop:
				_dresser.sets.append(stop)
				_taken.append(Rect2(p, Vector2.ZERO).grow(r))
				stop_count += 1
				break

## In a cavern the stops stand with their backs to a chamber's rock, in order
## through the chambers on the way, or in any other where those have no room.
func _place_wall_stops() -> void:
	var stops := _tileset.route_stops.filter(func(s: PackedScene) -> bool: return s != null)
	var path := _map._path_to_vault().slice(1, -1)
	var rest := _graph.rooms.keys().filter(func(c: Vector2i) -> bool: return c != _graph.start_cell and c != _graph.vault_cell and not c in path)
	for i in stops.size():
		var size := _dresser.measure(stops[i]).size
		var first := i * path.size() / stops.size()
		var order := path.slice(first) + path.slice(0, first) + rest
		for cell: Vector2i in order:
			if _stand_by_wall(stops[i], size, cell):
				stop_count += 1
				break

func _stand_by_wall(scene: PackedScene, size: Vector3, cell: Vector2i) -> bool:
	var middle: Vector2 = _map.organic.sites[cell]
	var turn := randf() * TAU
	for i in WALL_TRIES:
		var out := Vector2.from_angle(turn + TAU * i / WALL_TRIES)
		var along := out.orthogonal() * size.x * 0.42
		var reach := size.z / 2.0 + CENTRE_ROOM
		var best := NAN
		while reach < _map.cell_size * 0.75:
			var p := middle + out * reach
			var y := _ground(p, size.z / 2.0)
			if is_nan(y) or is_nan(_ground(p + along, 0.4)) or is_nan(_ground(p - along, 0.4)):
				break
			best = reach
			reach += 0.5
		if is_nan(best):
			continue
		var at := middle + out * best
		var stop := _dresser.place_at(Vector3(at.x, _ground_level(at), at.y), scene, atan2(-out.x, -out.y))
		if stop:
			_dresser.sets.append(stop)
			return true
	return false

## Packs gather at the middle of a clearing.
func _crowds_pack(p: Vector2, r: float) -> bool:
	for cell in _graph.rooms:
		if p.distance_to(_map.organic.sites[cell]) < 4.0 + r * 0.8:
			return true
	return false

func _place_posts(line: PackedVector2Array) -> void:
	if _tileset.route_post == null:
		return
	var sides := [1.0, -1.0] if _tileset.route_pair else [1.0 if randf() < 0.5 else -1.0]
	var last := line.size() - 1 - (8 if _tileset.route_span == null else 0)
	for s: float in sides:
		var prev := Vector3.INF
		var k := 5.0
		while k < last:
			var i := clampi(int(k), 1, line.size() - 2)
			var dir := (line[i + 1] - line[i - 1]).normalized()
			var top := _place_post(line[i], dir, s)
			if not top.is_finite():
				k += 1.5
				continue
			if _tileset.route_span and prev.is_finite() and prev.distance_to(top) < _tileset.route_step * 2.2 and not _over_site(prev, top):
				_string(prev, top)
			prev = top
			k += _tileset.route_step

## Where the span rests on the new post, or INF if none fits beside this point.
func _place_post(p: Vector2, dir: Vector2, s: float) -> Vector3:
	for off in POST_OFFSETS:
		var side := dir.orthogonal() * s
		var q := p + side * off
		var y := _ground(q, 1.0)
		if is_nan(y):
			continue
		var facing := dir.orthogonal() * -s if _tileset.route_span == null else dir.orthogonal()
		if _dresser.place_at(Vector3(q.x, y, q.y), _tileset.route_post, atan2(facing.x, facing.y)):
			post_count += 1
			return Vector3(q.x, y + _tileset.route_height, q.y)
	return Vector3.INF

## The span would hang across a league site.
func _over_site(a: Vector3, b: Vector3) -> bool:
	for i in 9:
		if _map.measured_site_clearance(a.lerp(b, i / 8.0)) < 0.0:
			return true
	return false

## way_strip along the middle of the way, broken where the ground steps.
func _lay_strip(line: PackedVector2Array) -> void:
	if _tileset.way_strip == null:
		return
	if back != Vector2i.ZERO:
		line = line.duplicate()
		for i in int(FRONT):
			line.append(_site + Vector2(back) * (i + 1))
	var length := _dresser.measure(_tileset.way_strip).size.x
	var step := maxi(1, roundi(length))
	var k := 2
	while k + step < line.size():
		var a := line[k]
		var b := line[k + step]
		k += step
		var y := _ground((a + b) / 2.0, 0.9)
		if is_nan(y) or absf(_ground_level(a) - y) > 0.05 or absf(_ground_level(b) - y) > 0.05:
			continue
		var strip := _dresser._spawn(_tileset.way_strip)
		strip.scale.x = a.distance_to(b) / length
		strip.rotation.y = atan2(-(b.y - a.y), b.x - a.x)
		strip.position = Vector3((a.x + b.x) / 2.0, y, (a.y + b.y) / 2.0)
		strip_count += 1

func _ground_level(p: Vector2) -> float:
	return _map.terrace_top(Vector3(p.x, 0.0, p.y))

func _string(a: Vector3, b: Vector3) -> void:
	var span := _dresser._spawn(_tileset.route_span)
	var x := (b - a).normalized()
	var z := x.cross(Vector3.UP).normalized()
	span.basis = Basis(x * (a.distance_to(b) / SPAN_LENGTH), z.cross(x), z)
	span.position = (a + b) / 2.0
	span_count += 1
