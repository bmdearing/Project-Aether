class_name WorldHoldings
extends Node3D
## The buildings on the world's Holdings (tools/blender/build_buildings.py and
## build_holdings.py). Each stands in the middle of its levelled yard
## (WorldData.set_pads) with its front to the road (WorldRoadNet.gates), or
## downhill where no road comes. The site's grade (NodeLedger.grade) says how
## many of its layers stand: grade 2 shows layers 1 and 2.
## Holdings of a kind without models yet stay empty yards with the road running in.
## Models load in the background, one Holding layer a tick, and carry their own
## collision and lamps (building_post_import.gd).

const DIR := "res://assets/models/doodads/buildings/"
const LOAD_DIST := 2400.0
const DROP_DIST := 2700.0
const TICK := 0.2
## Everything built stands within this many metres of the middle.
const YARD := 32.0
## Where a warp to a Holding puts you: just outside its front.
const ARRIVE := 36.0

var world: WorldData
var net: WorldRoadNet
var offset := Vector2i.ZERO
var sites: Array[Dictionary] = []    ## {id, model, at: Vector2 (world metres), dir: Vector2 (its front)}
var _built := {}                     ## site id -> Node3D, layers as children named by grade
var _asked := {}                     ## model paths being loaded
var _timer := 0.0
var _here := Vector2.ZERO

func _init(data: WorldData, road_net: WorldRoadNet, nodes: WorldNodes) -> void:
	world = data
	name = "Holdings"
	_list(road_net, nodes)

func _list(road_net: WorldRoadNet, nodes: WorldNodes) -> void:
	net = road_net
	sites.clear()
	for n in nodes.nodes:
		if WorldNodes.has_buildings(n):
			var at := Vector2(n.x, n.z) - world.size_m() * 0.5
			sites.append({"id": str(n.id), "model": WorldNodes.KIND_MODELS[n.kind], "at": at,
				"dir": Vector2.from_angle(net.gates[n.id]) if net.gates.has(n.id) else _downhill(at)})

func _downhill(at: Vector2) -> Vector2:
	var best := Vector2.DOWN
	var low := INF
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		var g := world.raw_ground_at(at.x + d.x * 60.0, at.y + d.y * 60.0)
		if g < low:
			low = g
			best = d
	return best

## Nodes moved or roads laid again: everything is built again.
func reset(road_net: WorldRoadNet, nodes: WorldNodes) -> void:
	for id: String in _built:
		(_built[id] as Node3D).queue_free()
	_built.clear()
	_list(road_net, nodes)
	_timer = 0.0

## `now` builds what is in reach before returning (behind the warp's fade).
func update(abs_p: Vector3, delta: float, now := false) -> void:
	_here = Vector2(abs_p.x, abs_p.z)
	_timer -= delta
	if _timer > 0.0 and not now:
		return
	_timer = TICK
	for s in sites:
		var d := _delta(_here, s.at).length()
		if d > DROP_DIST:
			if _built.has(s.id):
				(_built[s.id] as Node3D).queue_free()
				_built.erase(s.id)
				if _built.is_empty():
					_forget()
		elif d < LOAD_DIST and _raise(s, now) and not now:
			return

## Adds or removes one layer to match the site's grade; true if it did something.
func _raise(s: Dictionary, now: bool) -> bool:
	var root: Node3D = _built.get(s.id)
	if root == null:
		root = Node3D.new()
		var at: Vector2 = s.at
		root.set_meta("origin", Vector3(at.x, world.ground_at(at.x, at.y), at.y))
		root.position = _local(root.get_meta("origin"))
		root.rotation.y = atan2(s.dir.x, s.dir.y)
		add_child(root)
		_built[s.id] = root
	var grade := NodeLedger.grade(s.id)
	for g in range(1, NodeLedger.MAX_GRADE + 1):
		var layer := root.get_node_or_null(str(g))
		if g > grade:
			if layer:
				root.remove_child(layer)
				layer.queue_free()
			continue
		if layer:
			continue
		var scene := _scene(DIR + "%s_%d.glb" % [s.model, g], now)
		if scene == null:
			return false
		layer = scene.instantiate()
		layer.name = str(g)
		root.add_child(layer)
		if not now:
			return true
	return false

## The model, or null while it is still loading in the background.
func _scene(path: String, now: bool) -> PackedScene:
	if now:
		return load(path)
	if not _asked.has(path):
		_asked[path] = ResourceLoader.load_threaded_request(path) == OK
		return null
	if _asked[path] is PackedScene:
		return _asked[path]
	if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
		_asked[path] = ResourceLoader.load_threaded_get(path)
		return _asked[path]
	return null

## No Holding in reach: lets go of the loaded models.
func _forget() -> void:
	for path: String in _asked.keys():
		if _asked[path] is PackedScene:
			_asked.erase(path)

func built(id: String) -> Node3D:
	return _built.get(id)

## The site whose yard holds a spot (world metres), or {}.
func site_at(p: Vector2, reach := YARD) -> Dictionary:
	for s in sites:
		if _delta(p, s.at).length() < reach:
			return s
	return {}

## `p`, or the ground before the site's front if `p` is among its buildings.
func clear_spot(p: Vector3) -> Vector3:
	var s := site_at(Vector2(p.x, p.z))
	if s.is_empty() or NodeLedger.grade(s.id) == 0:
		return p
	var q: Vector2 = s.at + s.dir * ARRIVE
	return Vector3(q.x, p.y, q.y)

## Dev mode: Page Up and Page Down change the grade of the Holding you stand at.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not Dev.enabled or not key.pressed or key.echo or not key.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]:
		return
	var s := site_at(_here, 60.0)
	if not s.is_empty():
		NodeLedger.set_grade(s.id, NodeLedger.grade(s.id) + (1 if key.keycode == KEY_PAGEUP else -1))
		get_viewport().set_input_as_handled()

func set_offset(o: Vector2i) -> void:
	offset = o
	for id: String in _built:
		var node: Node3D = _built[id]
		node.position = _local(node.get_meta("origin"))

func _delta(a: Vector2, b: Vector2) -> Vector2:
	var w := world.size_m().x
	return Vector2(wrapf(b.x - a.x, -w * 0.5, w * 0.5), b.y - a.y)

func _local(abs_p: Vector3) -> Vector3:
	var w := world.size_m().x
	return Vector3(wrapf(abs_p.x - offset.x, -w * 0.5, w * 0.5), abs_p.y, abs_p.z - offset.y)
