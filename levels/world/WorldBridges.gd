class_name WorldBridges
extends Node3D
## The bridges where roads cross water (WorldRoadNet.bridges): stone arches over
## rivers and lakes, timber trestles over the sea's shallows. Modules from
## tools/blender/build_bridges.py stand end to end, stretched to fit and sheared
## so the deck climbs from one bank, clears the water and comes down on the other.

const DIR := "res://assets/models/doodads/bridges/"
const SPAN := {"stone": 18.0, "timber": 12.0}
const DECK_WIDTH := 7.0
## Deck over the water at the middle of a bridge: this share of its length,
## within these limits. The deck rises to it from CLEAR_ENDS of it by the banks.
const RISE_SHARE := 0.05
const CLEARANCE := {"stone": Vector2(4.2, 6.5), "timber": Vector2(2.8, 3.4)}
const CLEAR_ENDS := 0.6
## Over dry ground the deck passes.
const OVER_GROUND := 0.4
## Tried in turn until both ends come down to the ground.
const GRADES := [0.2, 0.3, 0.42]
const MAX_APPROACH := 16
## Bridges closer than this (plus their own half length) are built.
const LOAD_DIST := 1800.0
## Sea bridges are timber.
const SEA_LEVEL := 0.5

var world: WorldData
var net: WorldRoadNet
var offset := Vector2i.ZERO
var _built := {}          ## index -> Node3D
var _timer := 0.0
var _meshes := {}

func _init(data: WorldData, road_net: WorldRoadNet) -> void:
	world = data
	net = road_net
	name = "Bridges"

func update(abs_p: Vector3, delta: float, now := false) -> void:
	_timer -= delta
	if _timer > 0.0 and not now:
		return
	_timer = 0.5
	var w := world.size_m().x
	for i in net.bridges.size():
		var b := net.bridges[i]
		var mid: Vector2 = (b.a + b.b) * 0.5
		var d := Vector2(wrapf(mid.x - abs_p.x, -w * 0.5, w * 0.5), mid.y - abs_p.z).length() - (b.a as Vector2).distance_to(b.b) * 0.5
		if d < LOAD_DIST and not _built.has(i):
			var node := build(b)
			node.set_meta("origin", Vector3(mid.x, 0.0, mid.y))
			node.position = _local(node.get_meta("origin"))
			add_child(node)
			_built[i] = node
			if not now:
				return
		elif d > LOAD_DIST + 300.0 and _built.has(i):
			(_built[i] as Node3D).queue_free()
			_built.erase(i)

## New roads: every bridge is built again.
func reset(road_net: WorldRoadNet) -> void:
	net = road_net
	for i in _built:
		(_built[i] as Node3D).queue_free()
	_built.clear()
	_timer = 0.0

func set_offset(o: Vector2i) -> void:
	offset = o
	for i in _built:
		var node: Node3D = _built[i]
		node.position = _local(node.get_meta("origin"))

func _local(abs_p: Vector3) -> Vector3:
	var w := world.size_m().x
	return Vector3(wrapf(abs_p.x - offset.x, -w * 0.5, w * 0.5), abs_p.y, abs_p.z - offset.y)

## Joints along a bridge: x, z in world metres and deck height (y). The ends sit
## on the ground; the deck runs past the banks where it needs room to come down.
## WorldRoadNet leads the road straight onto both ends.
static func deck(world_data: WorldData, b: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	for grade: float in GRADES:
		out = _deck(world_data, b, grade)
		if out[0].y - _rest(world_data, Vector2(out[0].x, out[0].z)) < 0.3 and out[-1].y - _rest(world_data, Vector2(out[-1].x, out[-1].z)) < 0.3:
			break
	return out

static func kind_of(b: Dictionary) -> String:
	return "timber" if float(b.water) < SEA_LEVEL else "stone"

static func _deck(world_data: WorldData, b: Dictionary, grade: float) -> PackedVector3Array:
	var kind := kind_of(b)
	var a: Vector2 = b.a
	var along: Vector2 = (b.b as Vector2) - a
	var n := maxi(2, roundi(along.length() / SPAN[kind]))
	var limits: Vector2 = CLEARANCE[kind]
	var crown := clampf(along.length() * RISE_SHARE, limits.x, limits.y)
	var step := along / n
	var at: Array[Vector2] = []
	var h: Array[float] = []
	for i in n + 1:
		at.append(a + step * i)
		var need := -INF
		for k in range(-2, 3):
			var t := i + k * 0.25
			if t < 0.0 or t > n:
				continue
			need = maxf(need, _need(world_data, a + step * t, crown * lerpf(CLEAR_ENDS, 1.0, sin(PI * t / n))))
		h.append(need if i > 0 and i < n else _rest(world_data, at[i]))
	var rise := grade * step.length()
	for i in range(1, h.size()):
		h[i] = maxf(h[i], h[i - 1] - rise)
	for i in range(h.size() - 2, -1, -1):
		h[i] = maxf(h[i], h[i + 1] - rise)
	# Round off the kinks where the climb meets the crown.
	for pass_n in 2:
		var soft := h.duplicate()
		for i in range(1, h.size() - 1):
			soft[i] = maxf(h[i], (h[i - 1] + h[i] * 2.0 + h[i + 1]) * 0.25)
		h.assign(soft)
	for end in 2:
		for k in MAX_APPROACH:
			var i := 0 if end == 0 else at.size() - 1
			if h[i] - _rest(world_data, at[i]) < 0.15:
				break
			var p := at[i] + (-step if end == 0 else step)
			var y := maxf(_rest(world_data, p), h[i] - rise)
			if end == 0:
				at.push_front(p)
				h.push_front(y)
			else:
				at.append(p)
				h.append(y)
	var out := PackedVector3Array()
	for i in at.size():
		out.append(Vector3(at[i].x, h[i], at[i].y))
	return out

static func _need(world_data: WorldData, p: Vector2, clearance: float) -> float:
	var g := world_data.ground_at(p.x, p.y)
	var w := world_data.water_at(p.x, p.y)
	return maxf(g + OVER_GROUND, w + clearance if w > g else -INF)

## Deck height where it meets the bank.
static func _rest(world_data: WorldData, p: Vector2) -> float:
	return maxf(world_data.ground_at(p.x, p.y) + 0.05, world_data.water_at(p.x, p.y) + 0.3)

func build(b: Dictionary) -> Node3D:
	var joints := deck(world, b)
	var mid2: Vector2 = (b.a + b.b) * 0.5
	var origin := Vector3(mid2.x, 0.0, mid2.y)
	var kind := kind_of(b)
	var root := Node3D.new()
	var dir := (joints[1] - joints[0]) * Vector3(1, 0, 1)
	var module := dir.length()
	dir /= module
	var side := dir.cross(Vector3.UP)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _mesh(kind + "_span")
	mm.instance_count = joints.size() - 1
	var body := StaticBody3D.new()
	body.set_meta(&"surface", &"stone" if kind == "stone" else &"wood")
	for i in joints.size() - 1:
		var j0 := joints[i] - origin
		var j1 := joints[i + 1] - origin
		# Sheared, not turned: piers stay upright under a climbing deck.
		mm.set_instance_transform(i, Transform3D(Basis((j1 - j0) / float(SPAN[kind]), Vector3.UP, side), (j0 + j1) * 0.5))
		_prism(body, j0, j1, side, -DECK_WIDTH * 0.5 - 0.5, DECK_WIDTH * 0.5 + 0.5, -1.0, 0.0)
		for s: float in [-1.0, 1.0]:
			_prism(body, j0, j1, side, s * DECK_WIDTH * 0.5, s * (DECK_WIDTH * 0.5 + 0.55), 0.0, 1.08)
	var spans := MultiMeshInstance3D.new()
	spans.multimesh = mm
	root.add_child(spans)
	for e in 2:
		var end := MeshInstance3D.new()
		end.mesh = _mesh(kind + "_end")
		var out := dir if e == 0 else -dir
		end.transform = Transform3D(Basis(out, Vector3.UP, out.cross(Vector3.UP)), joints[0 if e == 0 else joints.size() - 1] - origin)
		root.add_child(end)
		for s: float in [-1.0, 1.0]:
			var post := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(1.5, 3.0, 1.5) if kind == "stone" else Vector3(0.55, 2.8, 0.55)
			post.shape = box
			post.transform = end.transform * Transform3D(Basis(), Vector3(-0.8 if kind == "stone" else -0.28, 1.4, s * (4.3 if kind == "stone" else 3.85)))
			body.add_child(post)
			var lamp := OmniLight3D.new()
			lamp.light_color = Color(1.0, 0.72, 0.38)
			lamp.light_energy = 1.6
			lamp.omni_range = 14.0
			lamp.distance_fade_enabled = true
			lamp.distance_fade_begin = 120.0
			lamp.transform.origin = end.transform * Vector3(-0.7 if kind == "stone" else -0.28, 3.8, s * 4.0)
			root.add_child(lamp)
	root.add_child(body)
	return root

## A solid slab following the deck from joint to joint.
static func _prism(body: StaticBody3D, j0: Vector3, j1: Vector3, side: Vector3, s0: float, s1: float, y0: float, y1: float) -> void:
	var shape := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for j: Vector3 in [j0, j1]:
		for s: float in [s0, s1]:
			for y: float in [y0, y1]:
				pts.append(j + side * s + Vector3.UP * y)
	shape.points = pts
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)

func _mesh(file: String) -> Mesh:
	if _meshes.has(file):
		return _meshes[file]
	var scene: Node = (load(DIR + file + ".glb") as PackedScene).instantiate()
	var out := ArrayMesh.new()
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(s))
			var src := mi.mesh.surface_get_material(s)
			out.surface_set_material(out.get_surface_count() - 1, material_for(src.resource_name if src else ""))
	scene.free()
	_meshes[file] = out
	return out

static func material_for(source: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	if source.contains("glow"):
		m.emission_enabled = true
		m.emission = Color(1.0, 0.68, 0.32)
		m.emission_energy_multiplier = 2.2
	elif source.contains("iron"):
		m.roughness = 0.5
		m.metallic = 0.6
	elif source.contains("stone") or source.contains("paving"):
		if source.contains("stone"):
			m.albedo_color = Color(1.8, 1.72, 1.6)   # the baked colours read black against the sun
		m.normal_enabled = true
		m.normal_texture = load("res://assets/textures/floor_kit/meadow/wall_normal.png")
		m.normal_scale = 0.6
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.4
	return m
