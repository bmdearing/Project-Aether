extends RefCounted
class_name InteriorBuilder
## What a map of built rooms is about (Cellblock, Foundry Pit, Undercroft): the
## style's vault_piece against the back wall of the boss's room, and way_strip
## laid along the floor from the entrance to it. RoomDresser stands the room_sets.
## Pieces face local +Z; strips run along X. Caverns use JourneyBuilder instead.

const WALL_GAP := 0.05
const HEADROOM := 0.45              # above the piece, where it needs a higher ceiling
const CORNER := 0.4                 # a strip runs on past a turn by this much
const LEG_RISE := 0.004             # every other leg lies this much higher, so crossings don't flicker

var _map: GeneratedMap
var _tileset: MapTileset
var _dresser: RoomDresser
var piece: Node3D
var strip_count := 0
var _depth := 0.0

static func wanted(tileset: MapTileset) -> bool:
	return tileset != null and (tileset.vault_piece != null or tileset.way_strip != null)

func _init(map: GeneratedMap) -> void:
	_map = map
	_tileset = map.tileset
	_dresser = map._dresser

## Wall height the boss's room needs for its piece.
func vault_height(usual: float) -> float:
	return usual if _tileset.vault_piece == null else maxf(usual, _dresser.measure(_tileset.vault_piece).end.y + HEADROOM)

## Stands the piece against the wall on the `back` side; true if there is one.
func place_vault_piece(origin: Vector3, back: Vector3, reach: float) -> bool:
	if _tileset.vault_piece == null:
		return false
	var box := _dresser.measure(_tileset.vault_piece)
	piece = _dresser._spawn(_tileset.vault_piece)
	piece.rotation.y = atan2(-back.x, -back.z)
	var wall := reach - GeneratedMap.WALL_THICKNESS / 2.0 - WALL_GAP
	piece.position = origin + back * (wall + box.position.z)
	_depth = box.size.z
	var along := back.cross(Vector3.UP).abs()
	var a := origin + back * wall - along * box.size.x / 2.0
	var b := origin + back * (wall - box.size.z) + along * box.size.x / 2.0
	_dresser.reserve(Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z)))
	return true

## The floor strip along the way to the Vault, broken where the floor steps up.
func lay_way() -> void:
	if _tileset.way_strip == null:
		return
	var length := _dresser.measure(_tileset.way_strip).size.x
	var path := _map._path_to_vault()
	for i in path.size() - 1:
		var a := _map._cell_to_world(path[i])
		var b := _map._cell_to_world(path[i + 1])
		var dir := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var rise := LEG_RISE * (i % 2)
		var from := a - dir * CORNER * float(i > 0)
		var to := b + dir * CORNER
		if path[i + 1] == _map.graph.vault_cell and piece:
			to = b + dir * (_reach(path[i + 1], dir) - _depth)
		if is_equal_approx(a.y, b.y):
			_run(from, to, length, rise)
			continue
		var up := b.y > a.y
		var edge := (b - dir * _reach(path[i + 1], dir)) if up else (a + dir * _reach(path[i], dir))
		var stairs := GeneratedMap.STAIR_STEPS * GeneratedMap.STAIR_RUN if _map._stairs.has(_map._pair_key(path[i], path[i + 1])) else 0.0
		var foot := GeneratedMap.WALL_THICKNESS + stairs + 0.2
		if up:
			_run(from, Vector3(edge.x, a.y, edge.z) - dir * foot, length, rise)
			_run(Vector3(edge.x, b.y, edge.z), to, length, rise)
		else:
			_run(from, Vector3(edge.x, a.y, edge.z), length, rise)
			_run(Vector3(edge.x, b.y, edge.z) + dir * foot, to, length, rise)

func _reach(cell: Vector2i, dir: Vector3) -> float:
	var half: Vector2 = _map.room_half[cell]
	return half.x if absf(dir.x) > 0.5 else half.y

func _run(from: Vector3, to: Vector3, length: float, rise: float) -> void:
	var gone := from.distance_to(to)
	if gone < 0.5:
		return
	var n := maxi(1, roundi(gone / length))
	for i in n:
		var at := from.lerp(to, (i + 0.5) / n)
		if _map.in_league_site(at, 0.5):
			continue
		var strip := _dresser._spawn(_tileset.way_strip)
		strip.scale.x = gone / n / length
		strip.rotation.y = atan2(-(to.z - from.z), to.x - from.x)
		strip.position = at + Vector3.UP * rise
		strip_count += 1
