class_name WorldRailNet
extends RefCounted
## The aqueduct railway as it lies in the world: lines of joints about SPAN
## metres apart, one arch between each two, and the stations on them. The lines
## are listed in data/world/rail_lines.json; tools/lay_rail.gd routes them over
## the land into data/world/rail_net.bin. WorldRail builds and runs them.
##
## Everything is in world metres. A line's x runs on past the east-west seam.
## Along a line, `f` is a place in joints: 2.5 is halfway between the third
## joint and the fourth.

const PATH := "res://data/world/rail_net.bin"
const LINES := "res://data/world/rail_lines.json"
const SPAN := 16.0
## The bed over a station's levelled ground (build_rail.py's HIGH).
const HIGH := 8.0
## Spans a station stands in place of.
const STATION_SPANS := 3
const CELL := 256.0

class Line:
	extends RefCounted
	var name: String
	## x, z: the middle of the arcade; y: the bed the tracks lie on.
	var joints := PackedVector3Array()
	## {id, name (its settlement), first: joint its station starts at, ground}
	var stations: Array[Dictionary] = []
	## Metres from the line's start to each joint.
	var run := PackedFloat32Array()

	func measure() -> void:
		run.resize(joints.size())
		for i in range(1, joints.size()):
			run[i] = run[i - 1] + joints[i].distance_to(joints[i - 1])

	func length() -> float:
		return run[run.size() - 1]

	## Metres along the line of a station's middle.
	func stop(station: int) -> float:
		var first: int = stations[station].first
		return (run[first] + run[first + STATION_SPANS]) * 0.5

	## The curve through the joints, `s` metres along.
	func at(s: float) -> Vector3:
		s = clampf(s, 0.0, length())
		var i := clampi(run.bsearch(s, false) - 1, 0, joints.size() - 2)
		return between(i, (s - run[i]) / (run[i + 1] - run[i]))

	func between(i: int, t: float) -> Vector3:
		var last := joints.size() - 1
		return joints[i].cubic_interpolate(joints[i + 1], joints[maxi(i - 1, 0)], joints[mini(i + 2, last)], t)

	## Level direction of the line at a joint.
	func way(i: int) -> Vector3:
		var d := joints[mini(i + 1, joints.size() - 1)] - joints[maxi(i - 1, 0)]
		return Vector3(d.x, 0.0, d.z).normalized()

	## Middle of a station on the ground, and which way the line runs through it.
	func station_at(station: int) -> Vector3:
		var first: int = stations[station].first
		var p := (joints[first] + joints[first + STATION_SPANS]) * 0.5
		return Vector3(p.x, stations[station].ground, p.z)

	func station_way(station: int) -> Vector3:
		var first: int = stations[station].first
		var d := joints[first + STATION_SPANS] - joints[first]
		return Vector3(d.x, 0.0, d.z).normalized()

var lines: Array[Line] = []
var _cells := {}      ## Vector2i -> PackedVector2Array of joints in it
var _world_w := 128000.0

static var _cached: WorldRailNet

static func get_net() -> WorldRailNet:
	if _cached == null:
		_cached = load_file()
	return _cached

static func load_file(path := PATH) -> WorldRailNet:
	var net := WorldRailNet.new()
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD) if FileAccess.file_exists(path) else null
	var d: Variant = f.get_var() if f else null
	if d is Dictionary:
		net._world_w = d.world_w
		for raw: Dictionary in d.lines:
			var line := Line.new()
			line.name = raw.name
			line.joints = raw.joints
			line.stations.assign(raw.stations)
			line.measure()
			net.lines.append(line)
		net._index()
	return net

func save(world_w: float, path := PATH) -> Error:
	_world_w = world_w
	var f := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return FileAccess.get_open_error()
	var out: Array = []
	for line in lines:
		out.append({"name": line.name, "joints": line.joints, "stations": line.stations})
	f.store_var({"world_w": world_w, "lines": out})
	f.close()
	_cached = null
	return OK

func _index() -> void:
	for line in lines:
		for j in line.joints:
			var c := _cell(j.x, j.z)
			var list: PackedVector2Array = _cells.get(c, PackedVector2Array())
			list.append(Vector2(j.x, j.z))
			_cells[c] = list

func _cell(x: float, z: float) -> Vector2i:
	return Vector2i(floori((fposmod(x + _world_w * 0.5, _world_w) - _world_w * 0.5) / CELL), floori(z / CELL))

## Joints of any line within `half` metres of a point along x and z (safe on
## worker threads: WorldFlora keeps trees off the line with it).
func joints_near(x: float, z: float, half: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var a := Vector2((x - half) / CELL, (z - half) / CELL).floor()
	var b := Vector2((x + half) / CELL, (z + half) / CELL).floor()
	for cx in range(int(a.x), int(b.x) + 1):
		for cz in range(int(a.y), int(b.y) + 1):
			out.append_array(_cells.get(_cell((cx + 0.5) * CELL, (cz + 0.5) * CELL), PackedVector2Array()))
	return out

## Middles of the stations (x, z), for the levelled ground under them (WorldData).
func station_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for line in lines:
		for i in line.stations.size():
			var p := line.station_at(i)
			out.append(Vector2(p.x, p.z))
	return out
