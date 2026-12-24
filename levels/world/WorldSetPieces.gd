class_name WorldSetPieces
extends Node
## Stands groups of props in the open world (a camp, a den, a wreck), loading
## the models in the background. Each piece sits on the ground under it; flat
## ones lie along the slope. Groups hang under one node each, a direct child of
## the world, so the floating origin carries them along.
##
## A piece is {"model": "sites/tent" (under assets/models/doodads/, or a grove,
## props or buildings one), "at": Vector2 metres (x right, y out of the front),
## "turn": degrees, "size": 1.0}. Pieces from rocks/ (build_ruins.py, build_rocks.py)
## stand upright, take the stone of the ground style under the group, and get
## a body from their own triangles.

const DIR := "res://assets/models/doodads/"
## These stand upright whatever the slope.
const UPRIGHT := ["sites/watch_post", "sites/ruin_tower", "sites/ruin_wall", "sites/standing_stone", "sites/dig_frame", "sites/notice_board", "sites/palisade", "sites/airship_hull", "sites/beast_den", "sites/star_shrine"]
const FAR_SHOWN := 700.0
const ROCKS := "rocks/"

var host: CampaignWorld
var _groups := {}      ## key -> {node, at, turn, left: Array}
var _asked := {}
var _shapes := {}      ## rock model -> [collision shape, half its length and depth]

func _init(world_host: CampaignWorld) -> void:
	host = world_host
	name = "SetPieces"

func has(key: String) -> bool:
	return _groups.has(key)

func stand(key: String, at: Vector2, turn: float, pieces: Array) -> void:
	if _groups.has(key):
		return
	var node := Node3D.new()
	node.name = "Pieces"
	host.add_child(node)
	var w := host.world.size_m().x
	node.global_position = Vector3(wrapf(at.x - host.offset.x, -w * 0.5, w * 0.5), 0.0, at.y - host.offset.y)
	_groups[key] = {"node": node, "at": at, "turn": turn, "left": pieces.duplicate()}
	if pieces.any(func(p: Dictionary) -> bool: return str(p.model).begins_with(ROCKS)):
		var style := MapTileset.STYLE_DIR + host.world.style_at(Vector3(at.x, 0.0, at.y)) + ".tres"
		_groups[key]["style"] = style
		ResourceLoader.load_threaded_request(style)
	for p: Dictionary in pieces:
		var path := DIR + str(p.model) + ".glb"
		if not _asked.has(path):
			_asked[path] = null
			ResourceLoader.load_threaded_request(path)

func drop(key: String) -> void:
	if _groups.has(key):
		(_groups[key].node as Node3D).queue_free()
		_groups.erase(key)

func clear() -> void:
	for key: String in _groups.keys():
		drop(key)

func ready_for(key: String) -> bool:
	return _groups.has(key) and (_groups[key].left as Array).is_empty()

## One piece a frame, or everything at once.
func _process(_delta: float) -> void:
	_build(false)

func finish() -> void:
	_build(true)

func _build(all: bool) -> void:
	for key: String in _groups:
		var g: Dictionary = _groups[key]
		var left: Array = g.left
		while not left.is_empty():
			var p: Dictionary = left[0]
			if g.get("style") is String and not _style_ready(g, all):
				break
			var scene := _scene(DIR + str(p.model) + ".glb", all)
			if scene == null:
				break
			left.pop_front()
			_place(g, p, scene)
			if not all:
				return

func _scene(path: String, now: bool) -> PackedScene:
	if _asked.get(path) == null:
		if not now and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return null
		_asked[path] = ResourceLoader.load_threaded_get(path) if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE else load(path)
	return _asked[path]

## Swaps the group's style path for the style once it has loaded.
func _style_ready(g: Dictionary, now: bool) -> bool:
	var path: String = g.style
	var status := ResourceLoader.load_threaded_get_status(path)
	if not now and status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return false
	g.style = ResourceLoader.load_threaded_get(path) if status != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE else load(path)
	return true

## Stone, body and footing for a rocks/ model. Returns the lowest ground under it.
func _dress_rock(g: Dictionary, p: Dictionary, model: Node3D, at: Vector2, basis: Basis) -> float:
	RockTint.apply(model, g.style)
	var key := str(p.model)
	if not _shapes.has(key):
		var faces := PackedVector3Array()
		var box := AABB()
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			faces.append_array(mi.transform * mi.mesh.get_faces())
			box = box.merge(mi.transform * mi.get_aabb())
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(faces)
		_shapes[key] = [shape, Vector2(box.size.x, box.size.z) * 0.4]
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = _shapes[key][0]
	body.add_child(cs)
	model.add_child(body)
	var half: Vector2 = _shapes[key][1] * float(p.get("size", 1.0))
	var low := host.world.ground_at(at.x, at.y)
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var q := basis * Vector3(c.x * half.x, 0.0, c.y * half.y)
		low = minf(low, host.world.ground_at(at.x + q.x, at.y + q.z))
	return low

func _place(g: Dictionary, p: Dictionary, scene: PackedScene) -> void:
	var model := scene.instantiate() as Node3D
	var off := turned(p.at, g.turn)
	var at: Vector2 = g.at + off
	var y := host.world.ground_at(at.x, at.y)
	var basis := Basis(Vector3.UP, deg_to_rad(float(g.turn) + float(p.get("turn", 0.0))))
	if str(p.model).begins_with(ROCKS):
		y = _dress_rock(g, p, model, at, basis)
	elif not str(p.model) in UPRIGHT:
		var e := 1.0
		var n := Vector3(host.world.ground_at(at.x - e, at.y) - host.world.ground_at(at.x + e, at.y), 2.0 * e,
			host.world.ground_at(at.x, at.y - e) - host.world.ground_at(at.x, at.y + e)).normalized()
		basis = Basis(Quaternion(Vector3.UP, n)) * basis
	(g.node as Node3D).add_child(model)
	model.transform = Transform3D(basis.scaled(Vector3.ONE * float(p.get("size", 1.0))), Vector3(off.x, y - 0.03, off.y))
	for m: Node in model.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).visibility_range_end = FAR_SHOWN

## A layout offset turned with its site: x right, y out of the front.
static func turned(at: Vector2, degrees: float) -> Vector2:
	var v := Vector3(at.x, 0.0, at.y).rotated(Vector3.UP, deg_to_rad(degrees))
	return Vector2(v.x, v.z)
