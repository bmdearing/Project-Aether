class_name WorldSim
extends Node3D
## The people of the Campaign world, simulated everywhere, not just near you.
##
## Every agent is plain data (Agent) and keeps living while far away: a slice
## of them is stepped each frame so each one moves on every TICK seconds,
## with the time that passed since. Near the player (EMBODY_RADIUS) an agent
## gets a body that moves every frame; past RELEASE_RADIUS the body goes and
## the agent is data again, where it was. State is saved with the game.
##
## For now everyone is a placeholder traveller walking between dry places a
## few kilometres apart. Towns, roads and jobs will give them real goals:
## a new behaviour is a new `kind` with its own branch in _choose_goal() and
## _arrive().

const EMBODY_RADIUS := 220.0
const RELEASE_RADIUS := 280.0
## Most bodies at once, nearest first.
const MAX_BODIES := 24
const TICK := 0.5
const POPULATION := 600
const WALK_SPEED := Vector2(1.1, 1.6)
## A goal is only taken if the straight walk there stays out of deep water.
const WADE_DEPTH := 1.0

class Agent:
	extends RefCounted
	var id: int
	var kind := "traveller"
	var pos := Vector3.ZERO      ## world metres (y unused while abstract)
	var goal := Vector3.ZERO
	var speed := 1.3
	var wait := 0.0              ## seconds left resting before the next goal
	var last_tick := 0.0
	var body: Node3D

	func to_dict() -> Dictionary:
		return {"id": id, "kind": kind, "x": pos.x, "z": pos.z, "gx": goal.x, "gz": goal.z, "speed": speed, "wait": wait}

	static func from_dict(d: Dictionary) -> Agent:
		var a := Agent.new()
		a.id = int(d.get("id", 0))
		a.kind = str(d.get("kind", "traveller"))
		a.pos = Vector3(float(d.get("x", 0.0)), 0.0, float(d.get("z", 0.0)))
		a.goal = Vector3(float(d.get("gx", 0.0)), 0.0, float(d.get("gz", 0.0)))
		a.speed = float(d.get("speed", 1.3))
		a.wait = float(d.get("wait", 0.0))
		return a

var world: WorldData
var agents: Array[Agent] = []
var offset := Vector2i.ZERO
## Seconds of world time simulated.
var clock := 0.0
var _rng := RandomNumberGenerator.new()
var _cursor := 0
var _scan := 0.0
var _player := Vector3.ZERO
var _body_mat: Array[StandardMaterial3D] = []

func _init(data: WorldData) -> void:
	world = data
	name = "WorldSim"
	for c in [Color(0.42, 0.3, 0.22), Color(0.28, 0.34, 0.4), Color(0.45, 0.42, 0.3), Color(0.32, 0.38, 0.28)]:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.9
		_body_mat.append(m)

## Fresh people scattered over dry land.
func populate(seed_value: int, count: int = POPULATION) -> void:
	_rng.seed = seed_value
	agents.clear()
	for i in count:
		var a := Agent.new()
		a.id = i
		a.pos = _random_land()
		a.speed = _rng.randf_range(WALK_SPEED.x, WALK_SPEED.y)
		a.wait = _rng.randf_range(0.0, 60.0)
		a.goal = a.pos
		agents.append(a)

func save_state() -> Dictionary:
	var list: Array = []
	for a in agents:
		list.append(a.to_dict())
	return {"clock": clock, "agents": list}

func load_state(state: Dictionary) -> bool:
	var list: Variant = state.get("agents")
	if not list is Array or (list as Array).is_empty():
		return false
	agents.clear()
	for d: Variant in list:
		if d is Dictionary:
			agents.append(Agent.from_dict(d))
	clock = float(state.get("clock", 0.0))
	for a in agents:
		a.last_tick = clock
	_rng.seed = hash(clock)
	return true

func _random_land() -> Vector3:
	var size := world.size_m()
	for attempt in 200:
		var p := Vector3(_rng.randf_range(-0.5, 0.5) * size.x, 0.0, _rng.randf_range(-0.45, 0.45) * size.y)
		if _dry(p):
			return p
	return Vector3.ZERO

func _dry(p: Vector3) -> bool:
	var g := world.ground_at(p.x, p.z)
	return g > 0.5 and world.water_at(p.x, p.z) - g <= 0.2

## The shorter way from `a` to `b` (east-west wraps).
func _delta(a: Vector3, b: Vector3) -> Vector3:
	var w := world.size_m().x
	return Vector3(wrapf(b.x - a.x, -w * 0.5, w * 0.5), 0.0, b.z - a.z)

func _choose_goal(a: Agent) -> void:
	for attempt in 8:
		var ang := _rng.randf() * TAU
		var dist := _rng.randf_range(800.0, 4000.0)
		var g := a.pos + Vector3(cos(ang), 0.0, sin(ang)) * dist
		if absf(g.z) > world.size_m().y * 0.45 or not _dry(g):
			continue
		if _walkable_line(a.pos, g):
			g.x = world.wrap_x(g.x)
			a.goal = g
			return
	a.wait = _rng.randf_range(20.0, 60.0)

func _walkable_line(from: Vector3, to: Vector3) -> bool:
	var d := _delta(from, to)
	var steps := ceili(d.length() / 64.0)
	for s in range(1, steps + 1):
		var p := from + d * (float(s) / steps)
		if world.water_at(p.x, p.z) - world.ground_at(p.x, p.z) > WADE_DEPTH:
			return false
	# Not through a Holding's yard, unless that's where they stand.
	var along := Vector2(d.x, d.z)
	for pad: Vector4 in world.pads.slice(0, world.yards):
		var to_pad := _delta(from, Vector3(pad.x, 0.0, pad.y))
		var c := Vector2(to_pad.x, to_pad.z)
		if c.length() > pad.z and c.distance_to(Geometry2D.get_closest_point_to_segment(c, Vector2.ZERO, along)) < pad.z:
			return false
	# Nor through a town.
	for s in range(1, steps + 1):
		var p := from + d * (float(s) / steps)
		if world.town_at(p.x, p.z):
			return false
	return true

func _arrive(a: Agent) -> void:
	a.wait = _rng.randf_range(20.0, 120.0)

## Moves one agent on by `dt` seconds of world time.
func _step(a: Agent, dt: float) -> void:
	while dt > 0.0:
		if a.wait > 0.0:
			var rest := minf(a.wait, dt)
			a.wait -= rest
			dt -= rest
			if a.wait <= 0.0:
				_choose_goal(a)
			continue
		var d := _delta(a.pos, a.goal)
		var dist := d.length()
		if dist < 0.5:
			_arrive(a)
			continue
		var walk := a.speed * dt
		if walk >= dist:
			a.pos = a.goal
			dt -= dist / a.speed
			_arrive(a)
		else:
			a.pos += d / dist * walk
			a.pos.x = world.wrap_x(a.pos.x)
			dt = 0.0

## Called every frame by the world with the player's position in world metres.
func update(player_abs: Vector3, delta: float) -> void:
	_player = player_abs
	clock += delta
	if agents.is_empty():
		return
	var n := clampi(ceili(agents.size() * delta / TICK), 1, agents.size())
	for k in n:
		var a := agents[_cursor]
		_cursor = (_cursor + 1) % agents.size()
		if a.body == null:
			_step(a, clock - a.last_tick)
			a.last_tick = clock
	for a in agents:
		if a.body:
			_step(a, delta)
			a.last_tick = clock
			_place(a, delta)
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.25
		_update_bodies()

func _update_bodies() -> void:
	var near: Array = []
	for a in agents:
		var d := _delta(_player, a.pos).length()
		if a.body and d > RELEASE_RADIUS:
			_release(a)
		elif d < EMBODY_RADIUS:
			near.append([d, a])
	near.sort_custom(func(x, y): return x[0] < y[0])
	for i in near.size():
		var a: Agent = near[i][1]
		if i < MAX_BODIES and a.body == null:
			# Catch up on the time it spent as data before it appears.
			_step(a, clock - a.last_tick)
			a.last_tick = clock
			_embody(a)
		elif i >= MAX_BODIES and a.body:
			_release(a)

## A stand-in body: a cloaked capsule. Real NPC models come with their designs.
func _embody(a: Agent) -> void:
	var body := Node3D.new()
	body.name = "Agent%d" % a.id
	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.3
	cap.height = 1.75
	mi.mesh = cap
	mi.position.y = 0.875
	mi.material_override = _body_mat[a.id % _body_mat.size()]
	body.add_child(mi)
	add_child(body)
	a.body = body
	_place(a, 0.0)

func _release(a: Agent) -> void:
	a.body.queue_free()
	a.body = null

func _place(a: Agent, delta: float) -> void:
	var w := world.size_m().x
	var y := world.ground_at(a.pos.x, a.pos.z)
	a.body.position = Vector3(wrapf(a.pos.x - offset.x, -w * 0.5, w * 0.5), y, a.pos.z - offset.y)
	var d := _delta(a.pos, a.goal)
	if a.wait <= 0.0 and d.length() > 0.1:
		var target := atan2(-d.x, -d.z)
		a.body.rotation.y = target if delta == 0.0 else lerp_angle(a.body.rotation.y, target, minf(1.0, delta * 4.0))

func set_offset(o: Vector2i) -> void:
	offset = o
	for a in agents:
		if a.body:
			_place(a, 0.0)

func body_count() -> int:
	var n := 0
	for a in agents:
		if a.body:
			n += 1
	return n
