class_name WorldRail
extends Node3D
## The aqueduct railway in the walkable world (WorldRailNet, models from
## tools/blender/build_rail.py): the viaduct and tracks near the player, the
## stations, the trains and riding them.
##
## Seen along a line, the track on the right (+side) is for the train that waits
## at every platform and takes you where you ask (DeparturesScreen). On the left
## one train shuttles between each two stations by the clock. Riding, you stand
## in the middle carriage and can walk its aisle; E skips ahead to the last
## stretch before the stop.

const DIR := RailTrain.DIR
const SIDE := 2.4                 ## a track's middle from the line's (build_rail.py's TRACK)
const TOP := 9.0                  ## bed to the top of the piers
const PIER := 24.0                ## a piece of pier; each one below is wider by BATTER (along, across)
const BATTER := Vector2(1.12, 1.05)
const HALF := 5.6
const CHUNK := 12                 ## spans built together
const LOAD_DIST := 3600.0
const DROP_DIST := 4000.0
const SOLID_DIST := 180.0
const TRACK_SEEN := 900.0
const LAMP_EVERY := 2             ## a lamp on every so many piers
const LAMP_LIGHT_DIST := 170.0
const STATION_DIST := 2600.0
const STATION_NEAR := 700.0       ## a train waits, and the way in works, this near
const TICK := 0.15
## Trains: metres a second, metres a second squared.
const SPEED := 42.0
const PULL := 3.2
const SHUTTLE_SPEED := 32.0
const SHUTTLE_REST := 35.0
const SHUTTLE_SEEN := 2400.0
## Skipping ahead leaves this much of the ride.
const LAST_STRETCH := 420.0
const COPPER_PER_KM := 2.0
const FARE_LEAST := 4
## In a station's own space (x along the line, z to its front): where you buy,
## where you get off, and where a warp into the station puts you.
const KIOSK := Vector3(-3.6, 1.15, 8.0)
const PLATFORM := Vector3(-1.5, 1.15, 6.0)
const OUTSIDE := Vector3(21.5, 0.0, 17.5)
const FOOTPRINT := Vector2(27.0, 15.5)
## The ramp over the stairs, through every step's front edge (build_rail.py's STAIR):
## (x, height over the ground).
const STAIRS := [Vector2(19.6, 0.0), Vector2(11.8, 4.575), Vector2(9.8, 4.575), Vector2(2.0, 9.15), Vector2(1.4, 9.15)]
const STAIRS_Z := Vector2(10.36, 13.4)

signal arrived(station: Dictionary)

## What fills the space from a joint to the next: a station, a whole arch, or
## half of a wide one with its pier at the near or the far joint.
enum Fill {STATION, WHOLE, NEAR, FAR}

class Chunk:
	extends RefCounted
	var line: WorldRailNet.Line
	var from: int
	var to: int
	var mid: Vector3
	var node: Node3D
	var body: StaticBody3D

class Stop:
	extends RefCounted
	var line: WorldRailNet.Line
	var index: int
	var at: Vector3
	var way: Vector3
	var node: Node3D
	var train: RailTrain
	var prompt: Label3D

class Shuttle:
	extends RefCounted
	var line: WorldRailNet.Line
	var leg: int
	var half := 0.0         ## seconds from one departure to the other end's
	var train: RailTrain

var world: WorldData
var net: WorldRailNet
var host: CampaignWorld
var offset := Vector2i.ZERO
var stops: Array[Stop] = []
var _chunks: Array[Chunk] = []
var _shuttles: Array[Shuttle] = []
var _meshes := {}
var _station_scene: PackedScene
var _timer := 0.0
var _clock := 0.0
var _here := Vector3.ZERO
var _near: Stop = null

## The ride: null when you aren't on a train.
var riding: RailTrain = null
var _ride_line: WorldRailNet.Line
var _ride_from: Stop
var _ride_to: Stop
var _ride_s := 0.0
var _ride_v := 0.0
var _ride_walk := Vector2.ZERO
var _ride_yaw := 0.0
var _skipping := false
var _braked := false
var _hud: CanvasLayer
var _hud_text: Label

func _init(world_host: CampaignWorld) -> void:
	host = world_host
	world = host.world
	net = WorldRailNet.get_net()
	name = "Rail"
	_clock = fmod(Time.get_unix_time_from_system(), 1e6)
	for line in net.lines:
		var station_span := {}
		for i in line.stations.size():
			var stop := Stop.new()
			stop.line = line
			stop.index = i
			stop.at = line.station_at(i)
			stop.way = line.station_way(i)
			stops.append(stop)
			for k in WorldRailNet.STATION_SPANS:
				station_span[int(line.stations[i].first) + k] = true
		var from := 0
		for i in range(1, line.joints.size()):
			if i - from == CHUNK or i == line.joints.size() - 1:
				var c := Chunk.new()
				c.line = line
				c.from = from
				c.to = i
				c.mid = line.joints[(from + i) / 2]
				_chunks.append(c)
				from = i
		line.set_meta(&"fill", _fill(line, station_span))
		var longest := 0.0
		for i in line.stations.size() - 1:
			longest = maxf(longest, line.stop(i + 1) - line.stop(i))
		for i in line.stations.size() - 1:
			var sh := Shuttle.new()
			sh.line = line
			sh.leg = i
			# One beat for the whole line, so two shuttles never want one platform.
			sh.half = _run_time(longest, SHUTTLE_SPEED) + SHUTTLE_REST
			_shuttles.append(sh)

## Two joints to an arch between stations; a stretch of odd length ends on a single one.
static func _fill(line: WorldRailNet.Line, station_span: Dictionary) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(line.joints.size() - 1)
	var i := 0
	while i < out.size():
		if station_span.has(i):
			out[i] = Fill.STATION
		elif i + 1 < out.size() and not station_span.has(i + 1):
			out[i] = Fill.NEAR
			out[i + 1] = Fill.FAR
			i += 1
		else:
			out[i] = Fill.WHOLE
		i += 1
	return out

static func _run_time(metres: float, speed: float) -> float:
	return metres / speed + speed / PULL

func _delta(a: Vector3, b: Vector3) -> Vector2:
	var w := world.size_m().x
	return Vector2(wrapf(b.x - a.x, -w * 0.5, w * 0.5), b.z - a.z)

func _local(abs_p: Vector3) -> Vector3:
	var w := world.size_m().x
	return Vector3(wrapf(abs_p.x - offset.x, -w * 0.5, w * 0.5), abs_p.y, abs_p.z - offset.y)

func set_offset(o: Vector2i) -> void:
	offset = o
	for c in _chunks:
		if c.node:
			c.node.position = _local(Vector3(c.mid.x, 0.0, c.mid.z))
	for s in stops:
		if s.node:
			s.node.position = _local(s.at)
		if s.train and s.train != riding:
			s.train.place(s.line, s.line.stop(s.index), SIDE, _local)
	if riding:
		_place_ride()

# ---------------------------------------------------------------- streaming

## `now` builds what is close before returning (behind a warp's fade).
func update(abs_p: Vector3, now := false) -> void:
	_here = abs_p
	_timer -= get_physics_process_delta_time()
	if _timer > 0.0 and not now:
		return
	_timer = TICK
	var next: Chunk = null
	var next_d := LOAD_DIST
	for c in _chunks:
		var d := _delta(abs_p, c.mid).length()
		if c.node and d > DROP_DIST:
			c.node.queue_free()
			c.node = null
			c.body = null
		elif not c.node and d < LOAD_DIST:
			if now and d < 1200.0:
				_build(c)
			elif d < next_d:
				next = c
				next_d = d
		if c.node:
			_solidify(c, d < SOLID_DIST + CHUNK * WorldRailNet.SPAN * 0.5)
	if next:
		_build(next)
	for s in stops:
		var d := _delta(abs_p, s.at).length()
		if s.node == null and d < STATION_DIST:
			_build_station(s, now)
		elif s.node and d > STATION_DIST + 300.0:
			s.node.queue_free()
			s.node = null
		var waits := s.node != null and d < STATION_NEAR and (riding == null or s == _ride_from and s.train == riding)
		if waits and s.train == null:
			s.train = _new_train()
			s.train.place(s.line, s.line.stop(s.index), SIDE, _local)
			s.train.set_speed(0.0)
			s.train.set_solid(true)
		elif s.train and s.train != riding and (not waits and d > STATION_NEAR * 1.2 or riding):
			s.train.queue_free()
			s.train = null

func _new_train() -> RailTrain:
	var t := RailTrain.new()
	add_child(t)
	return t

func _build(c: Chunk) -> void:
	var line := c.line
	var origin := Vector3(c.mid.x, 0.0, c.mid.z)
	c.node = Node3D.new()
	c.node.position = _local(origin)
	add_child(c.node)
	var fill: PackedByteArray = line.get_meta(&"fill")
	var put := {}        ## model -> Array of Transform3D
	var add := func(model: String, at: Transform3D) -> void:
		if not put.has(model):
			put[model] = []
		put[model].append(at)
	for i in range(c.from, c.to):
		var a := line.joints[i] - origin
		var b := line.joints[i + 1] - origin
		var along := b - a
		var side := Vector3(along.x, 0.0, along.z).normalized().cross(Vector3.UP)
		if fill[i] != Fill.STATION:
			var stretch := along / WorldRailNet.SPAN
			# Sheared, not turned: the walls stay upright under a climbing bed.
			var frame := Basis(-stretch, Vector3.UP, -side) if fill[i] == Fill.FAR else Basis(stretch, Vector3.UP, side)
			add.call("rail_span" if fill[i] == Fill.WHOLE else "rail_half", Transform3D(frame, (a + b) * 0.5))
		var pieces := roundi(along.length() / 4.0)
		for k in pieces:
			var p := line.between(i, float(k) / pieces) - origin
			var q := line.between(i, float(k + 1) / pieces) - origin
			var out := (q - p).normalized().cross(Vector3.UP).normalized()
			for s: float in [-1.0, 1.0]:
				add.call("rail_track", Transform3D(Basis((q - p) / 4.0, Vector3.UP, out), (p + q) * 0.5 + out * s * SIDE))
	var last := line.joints.size() - 1
	for i in range(c.from, c.to + (1 if c.to == last else 0)):
		# Posts stand on the joints, squared to the bend, and hide the wedge it opens.
		if i > 0 and i < last and fill[i] == Fill.STATION and fill[i - 1] == Fill.STATION:
			continue
		var a := line.joints[i] - origin
		var x := line.way(i)
		var frame := Basis(x, Vector3.UP, x.cross(Vector3.UP))
		if i < last and fill[i] == Fill.FAR:
			var bend := (line.joints[i + 1] - line.joints[i]).angle_to(line.joints[i] - line.joints[i - 1])
			if bend > 0.008:
				add.call("rail_joint", Transform3D(frame, a))
			continue
		if i == 0 or i == last:
			add.call("rail_end", Transform3D(frame if i == last else frame.rotated(Vector3.UP, PI), a))
		else:
			var lit := (i / 2) % LAMP_EVERY == 0
			add.call("rail_post_lamp" if lit else "rail_post", Transform3D(frame, a))
			if lit:
				for s: float in [-1.0, 1.0]:
					c.node.add_child(_lamp(a + frame * Vector3(0.0, 3.9, s * (HALF - 0.95)), s))
		for size: Array in _pier(line.joints[i]):
			add.call("rail_pier", Transform3D(Basis(frame.x * size[1], Vector3.UP, frame.z * size[2]), Vector3(a.x, size[0], a.z)))
	for model: String in put:
		var list: Array = put[model]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _mesh(model)
		mm.instance_count = list.size()
		for k in list.size():
			mm.set_instance_transform(k, list[k])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		if model == "rail_track":
			mi.visibility_range_end = TRACK_SEEN
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.node.add_child(mi)

## The pieces of pier under a joint, down into the ground: [top, scale along, scale across].
func _pier(joint: Vector3) -> Array:
	var out := []
	var foot := world.ground_at(joint.x, joint.z) - 1.0
	var y := joint.y - TOP
	while y > foot:
		out.append([y, pow(BATTER.x, out.size()), pow(BATTER.y, out.size())])
		y -= PIER
	return out

static func _lamp(at: Vector3, side: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(0.6, 0.35, 1.0) if side < 0.0 else Color(1.0, 0.68, 0.34)
	l.light_energy = 1.4
	l.omni_range = 11.0
	l.distance_fade_enabled = true
	l.distance_fade_begin = LAMP_LIGHT_DIST * 0.7
	l.distance_fade_length = LAMP_LIGHT_DIST * 0.3
	return l

func _solidify(c: Chunk, on: bool) -> void:
	if on == (c.body != null):
		return
	if not on:
		c.body.queue_free()
		c.body = null
		return
	c.body = StaticBody3D.new()
	c.body.set_meta(&"surface", &"gravel")
	var fill: PackedByteArray = c.line.get_meta(&"fill")
	var origin := Vector3(c.mid.x, 0.0, c.mid.z)
	for i in range(c.from, c.to):
		if fill[i] == Fill.STATION:
			continue
		var a := c.line.joints[i] - origin
		var b := c.line.joints[i + 1] - origin
		var side := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized().cross(Vector3.UP)
		WorldBridges._prism(c.body, a, b, side, -HALF, HALF, -1.6, 0.2)
		WorldBridges._prism(c.body, a, b, side, -0.45, 0.45, 0.2, 0.46)
		for s: float in [-1.0, 1.0]:
			WorldBridges._prism(c.body, a, b, side, s * (HALF - 0.55), s * HALF, 0.2, 1.2)
	for i in range(c.from, c.to):
		if fill[i] == Fill.FAR or (fill[i] == Fill.STATION and i > 0 and fill[i - 1] == Fill.STATION):
			continue
		var p := c.line.joints[i]
		var x := c.line.way(i)
		var sizes := _pier(p)
		sizes.push_front([p.y - 1.6, 1.0, 1.0])
		for k in sizes.size():
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(3.2 * sizes[k][1], TOP - 1.6 if k == 0 else PIER, 10.4 * sizes[k][2])
			cs.shape = box
			cs.transform = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(p.x - origin.x, sizes[k][0] - box.size.y * 0.5, p.z - origin.z))
			c.body.add_child(cs)
	c.node.add_child(c.body)

## One mesh from a model file, its shared materials kept.
func _mesh(file: String) -> Mesh:
	if _meshes.has(file):
		return _meshes[file]
	var scene: Node = (load(DIR + file + ".glb") as PackedScene).instantiate()
	var out := ArrayMesh.new()
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mi.mesh.surface_get_arrays(s))
			out.surface_set_material(out.get_surface_count() - 1, mi.mesh.surface_get_material(s))
	scene.free()
	_meshes[file] = out
	return out

# ---------------------------------------------------------------- stations

func _build_station(s: Stop, now: bool) -> void:
	var path := DIR + "rail_station.glb"
	if _station_scene == null:
		if now or DisplayServer.get_name() == "headless":
			_station_scene = load(path)
		else:
			match ResourceLoader.load_threaded_get_status(path):
				ResourceLoader.THREAD_LOAD_LOADED:
					_station_scene = ResourceLoader.load_threaded_get(path)
				ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
					ResourceLoader.load_threaded_request(path)
			if _station_scene == null:
				return
	s.node = Node3D.new()
	s.node.set_meta(&"surface", &"stone")
	s.node.transform = Transform3D(Basis(s.way, Vector3.UP, s.way.cross(Vector3.UP)), _local(s.at))
	var model := _station_scene.instantiate() as Node3D
	model.position.y = WorldRailNet.HIGH
	s.node.add_child(model)
	var stairs := StaticBody3D.new()
	var z := Vector3(0, 0, 1)
	for i in STAIRS.size() - 1:
		var a: Vector2 = STAIRS[i]
		var b: Vector2 = STAIRS[i + 1]
		WorldBridges._prism(stairs, Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), z, STAIRS_Z.x, STAIRS_Z.y, -0.6, 0.015)
	s.node.add_child(stairs)
	var title := str(s.line.stations[s.index].name)
	for spot: Array in [[Vector3(-12.0, 4.15, 10.62), 0.0, 0.0125], [Vector3(12.0, 13.0, 3.95), 0.0, 0.009], [Vector3(-14.0, 13.0, 3.95), 0.0, 0.009], [Vector3(0.0, 13.0, -3.95), PI, 0.009]]:
		s.node.add_child(_sign(title.to_upper(), spot[0], spot[1], spot[2]))
	s.prompt = Label3D.new()
	s.prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.prompt.font_size = 40
	s.prompt.outline_size = 8
	s.prompt.pixel_size = 0.004
	s.prompt.position = KIOSK + Vector3(-0.6, WorldRailNet.HIGH + 1.9, 0.0)
	s.prompt.text = "Press E for trains"
	s.prompt.visible = false
	s.node.add_child(s.prompt)
	add_child(s.node)

## The station's name on a hanging enamel board.
static func _sign(text: String, at: Vector3, turn: float, size: float) -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = turn
	var label := Label3D.new()
	label.text = text
	label.font = AetherStyle.serif()
	label.font_size = 64
	label.outline_size = 0
	label.pixel_size = size
	label.modulate = Color(0.96, 0.86, 0.62)
	label.position.z = 0.06
	label.shaded = false
	label.visibility_range_end = 220.0
	root.add_child(label)
	var width := label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * size + 0.8
	for spec: Array in [[Vector3(width + 0.14, 90.0 * size, 0.06), Color(0.55, 0.38, 0.17), 0.8, -0.01], [Vector3(width, 80.0 * size, 0.08), Color(0.05, 0.07, 0.09), 0.1, 0.0]]:
		var board := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = spec[0]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = spec[1]
		mat.metallic = spec[2]
		mat.roughness = 0.45
		box.material = mat
		board.mesh = box
		board.position.z = spec[3]
		board.visibility_range_end = 400.0
		root.add_child(board)
	return root

## The station whose building holds a spot, or null.
func station_at(p: Vector3) -> Stop:
	for s in stops:
		var d := _delta(s.at, p)
		var x := d.dot(Vector2(s.way.x, s.way.z))
		var z := d.dot(Vector2(-s.way.z, s.way.x))
		if absf(x) < FOOTPRINT.x and absf(z) < FOOTPRINT.y:
			return s
	return null

## A point given in a station's own space, in world metres.
func from_station(s: Stop, p: Vector3) -> Vector3:
	return s.at + s.way * p.x + s.way.cross(Vector3.UP) * p.z + Vector3.UP * p.y

## `p`, or the foot of the stairs if `p` is inside a station.
func clear_spot(p: Vector3) -> Vector3:
	var s := station_at(p)
	if s == null:
		return p
	var q := from_station(s, OUTSIDE)
	return Vector3(q.x, p.y, q.z)

## The foot of the stairs where the ride began: a game saved aboard resumes there.
func boarded_at() -> Vector3:
	return from_station(_ride_from, OUTSIDE)

# ---------------------------------------------------------------- shuttles

## Where a shuttle is `clock` seconds into the day: [metres along the line, speed].
static func shuttle_at(line: WorldRailNet.Line, leg: int, half: float, clock: float) -> Array:
	var t := fposmod(clock, half * 2.0)
	var back := t >= half
	if back:
		t -= half
	var a := line.stop(leg)
	var b := line.stop(leg + 1)
	var run := b - a
	# Speed up, cruise, slow down.
	var ramp := SHUTTLE_SPEED / PULL
	var slow := _run_time(run, SHUTTLE_SPEED) - ramp
	var s := 0.0
	var v := 0.0
	if t < ramp:
		s = 0.5 * PULL * t * t
		v = PULL * t
	elif t < slow:
		s = 0.5 * PULL * ramp * ramp + SHUTTLE_SPEED * (t - ramp)
		v = SHUTTLE_SPEED
	else:
		var left := maxf(slow + ramp - t, 0.0)
		s = run - 0.5 * PULL * left * left
		v = PULL * left
	return [b - s if back else a + s, v]

func _process(delta: float) -> void:
	_clock += delta
	for sh in _shuttles:
		var now := shuttle_at(sh.line, sh.leg, sh.half, _clock)
		var seen := _delta(_here, sh.line.at(now[0])).length() < SHUTTLE_SEEN
		if not seen:
			if sh.train:
				sh.train.queue_free()
				sh.train = null
			continue
		if sh.train == null:
			sh.train = _new_train()
		sh.train.place(sh.line, now[0], -SIDE, _local)
		sh.train.set_speed(now[1] / SPEED)
	if riding:
		_ride(delta)
	else:
		_look_for_kiosk()

# ---------------------------------------------------------------- tickets

func _look_for_kiosk() -> void:
	_near = null
	if host.player == null:
		return
	for s in stops:
		if s.node == null:
			continue
		var at := s.node.to_global(KIOSK + Vector3.UP * WorldRailNet.HIGH)
		var close := host.player.global_position.distance_to(at) < 3.4
		if close:
			_near = s
		if s.prompt.visible != close:
			s.prompt.visible = close
			if close:
				GameSettings.refresh_interact_prompt(s.prompt)

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or AetherStyle.menu_open(get_tree()):
		return
	if riding:
		get_viewport().set_input_as_handled()
		skip()
	elif _near:
		get_viewport().set_input_as_handled()
		DeparturesScreen.open_for(get_tree(), self, _near)

## Everywhere the line through `s` goes: {stop, metres, fare, level}, in line order.
func departures(s: Stop) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for other in stops:
		if other.line == s.line and other != s:
			var metres := absf(other.line.stop(other.index) - s.line.stop(s.index))
			out.append({"stop": other, "name": str(other.line.stations[other.index].name), "metres": metres, "fare": fare(metres),
				"level": host.area_level_at(Vector2(world.wrap_x(other.at.x), other.at.z)), "minutes": _run_time(metres, SPEED) / 60.0})
	return out

static func fare(metres: float) -> int:
	return maxi(FARE_LEAST, roundi(metres / 1000.0 * COPPER_PER_KM))

## Why you can't leave now, or "".
func refusal(to: Stop) -> String:
	if riding:
		return "You are already aboard."
	if _near == null or _near.train == null:
		return "No train is waiting."
	if host.player.consumables.is_in_combat():
		return "Not while you are fighting."
	if GameState.coin < fare(absf(to.line.stop(to.index) - _near.line.stop(_near.index))):
		return "You can't pay the fare."
	return ""

## Pays and boards the train waiting at the station you stand in.
func board(to: Stop) -> bool:
	if refusal(to) != "":
		return false
	GameState.coin -= fare(absf(to.line.stop(to.index) - _near.line.stop(_near.index)))
	_ride_from = _near
	_ride_to = to
	_ride_line = to.line
	_ride_s = _ride_line.stop(_near.index)
	_ride_v = 0.0
	_ride_walk = Vector2.ZERO
	_skipping = true
	await host.fade(1.0, 0.3)
	riding = _near.train
	riding.set_solid(false)
	_near.prompt.visible = false
	_near = null
	host.wilds.enabled = false
	var p := host.player
	p.riding = true
	p.velocity = Vector3.ZERO
	p.set_physics_process(false)
	_braked = false
	_place_ride()
	# Looking out of the window on the open side.
	var out := riding.saloon().global_basis.z
	p.rotation.y = atan2(-out.x, -out.z)
	_show_hud()
	AudioManager.play_2d(preload("res://assets/sfx/rail/door.ogg"), -6.0)
	await host.fade(0.0, 0.4)
	AudioManager.play_2d(preload("res://assets/sfx/rail/horn.ogg"), -9.0)
	_skipping = false
	return true

func _ride(delta: float) -> void:
	var goal := _ride_line.stop(_ride_to.index)
	var way := signf(goal - _ride_s)
	var left := absf(goal - _ride_s)
	if not _skipping:
		# As fast as still lets it stop at the platform.
		_ride_v = minf(minf(_ride_v + PULL * delta, SPEED), sqrt(2.0 * PULL * left) + 0.05)
	if not _braked and _ride_v > 5.0 and left < 150.0:
		_braked = true
		AudioManager.play_2d(preload("res://assets/sfx/rail/brake.ogg"), -14.0)
	_ride_s += way * minf(_ride_v * delta, left)
	riding.set_speed(_ride_v / SPEED)
	if not host.player.is_input_blocked():
		var push := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
		var by := riding.saloon().global_basis.inverse() * (host.player.global_basis * Vector3(push.x, 0.0, push.y))
		_ride_walk += Vector2(by.x, by.z) * 2.6 * delta
		_ride_walk = _ride_walk.clamp(-RailTrain.AISLE, RailTrain.AISLE)
	_place_ride()
	_hud_text.text = "%s   ·   %.1f km" % [str(_ride_to.line.stations[_ride_to.index].name), left / 1000.0]
	if left < 0.05 and not _skipping:
		_alight()

## Moves the train to where the ride has got to, and you with it.
func _place_ride() -> void:
	riding.place(_ride_line, _ride_s, SIDE, _local)
	var car := riding.saloon().global_transform
	var yaw := car.basis.get_euler().y
	if _ride_yaw != 0.0 and absf(angle_difference(_ride_yaw, yaw)) < 0.5:
		host.player.rotation.y += angle_difference(_ride_yaw, yaw)
	_ride_yaw = yaw
	host.player.global_position = car * Vector3(_ride_walk.x, RailTrain.FLOOR, _ride_walk.y)

## Straight to the last stretch before the stop.
func skip() -> void:
	var goal := _ride_line.stop(_ride_to.index)
	if _skipping or absf(goal - _ride_s) < LAST_STRETCH + 200.0:
		return
	_skipping = true
	await host.fade(1.0, 0.35)
	_ride_s = goal - signf(goal - _ride_s) * LAST_STRETCH
	_ride_yaw = 0.0
	var turned := host.player.rotation.y - riding.saloon().global_rotation.y
	host.stand_at(_ride_line.at(_ride_s))
	_place_ride()
	host.player.rotation.y = riding.saloon().global_rotation.y + turned
	await host.fade(0.0, 0.4)
	_skipping = false

func _alight() -> void:
	_skipping = true
	AudioManager.play_2d(preload("res://assets/sfx/rail/door.ogg"), -6.0)
	await host.fade(1.0, 0.3)
	var p := host.player
	var s := _ride_to
	if s.train and s.train != riding:
		s.train.queue_free()
	if _ride_from.train == riding:
		_ride_from.train = null
	s.train = riding
	s.train.set_speed(0.0)
	riding = null
	_ride_yaw = 0.0
	s.train.place(s.line, s.line.stop(s.index), SIDE, _local)
	s.train.set_solid(true)
	host.stand_at(from_station(s, PLATFORM + Vector3.UP * (WorldRailNet.HIGH + 0.05)))
	var out := s.way.cross(Vector3.UP)
	p.rotation.y = atan2(-out.x, -out.z)
	p.riding = false
	p.set_physics_process(true)
	host.wilds.enabled = true
	_hud.queue_free()
	SaveManager.save_game()
	arrived.emit(s.line.stations[s.index])
	await host.fade(0.0, 0.4)
	_skipping = false

func _show_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 5
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	box.offset_left = -260
	box.offset_right = 260
	box.offset_top = -210
	box.offset_bottom = -150
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_text = Label.new()
	var hint := Label.new()
	hint.text = "%s   skip ahead" % GameSettings.key_name("interact")
	for l: Label in [_hud_text, hint]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", TerminalStyle.font())
		l.add_theme_color_override("font_color", TerminalStyle.AMBER if l == _hud_text else TerminalStyle.TEXT_DIM)
		l.add_theme_font_size_override("font_size", 22 if l == _hud_text else 16)
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		box.add_child(l)
	_hud.add_child(box)
	add_child(_hud)
