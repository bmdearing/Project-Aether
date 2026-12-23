class_name WorldTowns
extends Node3D
## Stands the towns in the world: every building and street piece of a TownGround,
## nearest first, a few a frame, with models loading in the background. Models
## bring their own collision and lamps (building_post_import.gd). The ground
## under them is the terrain's work (WorldData, WorldClipmap).

const DIR := "res://assets/models/doodads/"
const LOAD_DIST := 2200.0
const DROP_DIST := 2600.0
## Microseconds a frame spent standing pieces.
const BUDGET := 2500
## A warp waits for everything this near.
const NOW_DIST := 160.0
## Metres past which a piece isn't drawn: buildings, then street pieces.
const SEEN := Vector2(2400.0, 260.0)
const TREES_SEEN := 900.0
const PALETTE := "res://data/tilesets/tree_palettes/savanna.tres"
## Where a warp to the middle of a town puts you, from the courtyard's centre.
const ARRIVE := Vector2(0.0, 19.0)
const COURTYARD := 12.0

var world: WorldData
var offset := Vector2i.ZERO
var _roots := {}      ## town id -> Node3D
var _left := {}       ## town id -> pieces still to stand, farthest first
var _asked := {}      ## model path -> true while loading, then PackedScene, or null if it failed

func _init(data: WorldData) -> void:
	world = data
	name = "Towns"

func update(abs_p: Vector3, now := false) -> void:
	var here := Vector2(abs_p.x, abs_p.z)
	for town in world.towns:
		var d := _delta(here, town.centre).length()
		if d > DROP_DIST and _roots.has(town.id):
			(_roots[town.id] as Node3D).queue_free()
			_roots.erase(town.id)
			_left.erase(town.id)
		elif d < LOAD_DIST:
			if not _roots.has(town.id):
				_begin(town, here)
			_stand(town, here, now)

func built(id: String) -> bool:
	return _roots.has(id) and (_left[id] as Array).is_empty()

func _begin(town: TownGround, here: Vector2) -> void:
	var root := Node3D.new()
	root.name = town.id
	root.set_meta("origin", Vector3(town.centre.x, 0.0, town.centre.y))
	root.position = _local(root.get_meta("origin"))
	add_child(root)
	_roots[town.id] = root
	var left := town.pieces.duplicate()
	left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _delta(here, Vector2(a.x, a.z)).length_squared() > _delta(here, Vector2(b.x, b.z)).length_squared())
	_left[town.id] = left
	for p: Dictionary in left:
		var path := DIR + str(p.model) + ".glb"
		if not _asked.has(path):
			_asked[path] = true
			ResourceLoader.load_threaded_request(path)

func _stand(town: TownGround, here: Vector2, now: bool) -> void:
	var left: Array = _left[town.id]
	var until := Time.get_ticks_usec() + BUDGET
	while not left.is_empty() and (now or Time.get_ticks_usec() < until):
		var p: Dictionary = left[-1]
		if now and _delta(here, Vector2(p.x, p.z)).length() > NOW_DIST:
			return
		var path := DIR + str(p.model) + ".glb"
		var scene := _scene(path, now)
		if scene == null and _asked[path] != null:
			return
		left.pop_back()
		if scene == null:
			continue
		var model := scene.instantiate() as Node3D
		model.position = Vector3(p.x - town.centre.x, p.y, p.z - town.centre.y)
		model.rotation.y = p.turn
		(_roots[town.id] as Node3D).add_child(model)
		var small := not str(p.model).begins_with("buildings/")
		if str(p.model).begins_with("grove/"):
			_grow(model, p.scale)
			for m: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
				m.visibility_range_end = TREES_SEEN
			continue
		for m: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
			m.visibility_range_end = SEEN.y if small else SEEN.x

## Dresses a garden tree in the towns' palette and makes its trunk solid.
func _grow(model: Node3D, size: float) -> void:
	model.scale = Vector3.ONE * size
	TreeTint.apply(model, load(PALETTE) as TreePalette)
	if model.scene_file_path.contains("bush"):
		return
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.4
	trunk.height = 4.0
	shape.shape = trunk
	shape.position.y = 2.0
	body.add_child(shape)
	model.add_child(body)

func _scene(path: String, now: bool) -> PackedScene:
	if _asked[path] == null or _asked[path] is PackedScene:
		return _asked[path]
	if not now and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return null
	_asked[path] = ResourceLoader.load_threaded_get(path)
	return _asked[path]

## `p`, or the courtyard if `p` is on the fountain or among a town's houses.
func clear_spot(p: Vector3) -> Vector3:
	var town := world.town_at(p.x, p.z)
	if town == null:
		return p
	var off := _delta(town.centre, Vector2(p.x, p.z))
	var inside := _delta(town.origin, Vector2(p.x, p.z))
	if off.length() > COURTYARD and town.paved(inside.x, inside.y) > 0.3:
		return p
	return Vector3(town.centre.x + ARRIVE.x, p.y, town.centre.y + ARRIVE.y)

func set_offset(o: Vector2i) -> void:
	offset = o
	for id: String in _roots:
		var root: Node3D = _roots[id]
		root.position = _local(root.get_meta("origin"))

func _delta(a: Vector2, b: Vector2) -> Vector2:
	var w := world.size_m().x
	return Vector2(wrapf(b.x - a.x, -w * 0.5, w * 0.5), b.y - a.y)

func _local(abs_p: Vector3) -> Vector3:
	var w := world.size_m().x
	return Vector3(wrapf(abs_p.x - offset.x, -w * 0.5, w * 0.5), abs_p.y, abs_p.z - offset.y)
