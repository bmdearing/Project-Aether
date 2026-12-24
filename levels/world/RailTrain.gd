class_name RailTrain
extends Node3D
## One train of the aqueduct railway: an engine at each end, so it runs either
## way, and three carriages between them. It has no life of its own: WorldRail
## puts it on the line with place().

const DIR := "res://assets/models/doodads/rail/"
## Metres between the middles of neighbouring cars, and from a car's middle to its bogies.
const CAR := 14.5
const BOGIE := 4.4
const COACHES := 3
## The floor you stand on over the bed, and how far you can walk along the
## middle carriage (build_rail.py's COACH_FLOOR).
const FLOOR := 1.3
const AISLE := Vector2(5.6, 0.36)
const LENGTH := CAR * (COACHES + 2)
const ROLL := preload("res://assets/sfx/rail/roll.ogg")

var cars: Array[Node3D] = []
var _body: StaticBody3D
var _roll: AudioStreamPlayer3D

func _init() -> void:
	for i in COACHES + 2:
		var engine := i == 0 or i == COACHES + 1
		var car := Node3D.new()
		var model := (load(DIR + ("rail_engine.glb" if engine else "rail_coach.glb")) as PackedScene).instantiate() as Node3D
		if i == 0:
			model.rotation.y = PI
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			part.visibility_range_end = 2600.0
		for lamp: Light3D in model.find_children("*", "Light3D", true, false):
			lamp.distance_fade_begin = 70.0
		car.add_child(model)
		add_child(car)
		cars.append(car)
	_roll = AudioStreamPlayer3D.new()
	_roll.stream = ROLL
	_roll.unit_size = 14.0
	_roll.max_distance = 420.0
	_roll.volume_db = -80.0
	cars[2].add_child(_roll)

func _ready() -> void:
	_roll.play(randf() * ROLL.get_length())

## Solid while it stands at a platform; a moving train isn't.
func set_solid(on: bool) -> void:
	if on == (_body != null):
		return
	if not on:
		_body.queue_free()
		_body = null
		return
	_body = StaticBody3D.new()
	_body.set_meta(&"surface", &"metal")
	add_child(_body)
	for car in cars:
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(CAR, 3.6, 3.0)
		cs.shape = box
		cs.transform = car.transform * Transform3D(Basis(), Vector3(0, 2.2, 0))
		_body.add_child(cs)

## Puts the train's middle `s` metres along a line, on the track `side` metres
## right of its middle. `local` turns world metres into scene metres. The train
## itself stays at the origin of its middle car's place.
func place(line: WorldRailNet.Line, s: float, side: float, local: Callable) -> void:
	for i in cars.size():
		var m := s + (i - (cars.size() - 1) * 0.5) * CAR
		var a := line.at(m - BOGIE)
		var b := line.at(m + BOGIE)
		var x := (b - a).normalized()
		var z := x.cross(Vector3.UP).normalized()
		var at: Vector3 = local.call((a + b) * 0.5 + z * side)
		if i == 0:
			position = at
		cars[i].position = at - position
		cars[i].basis = Basis(x, z.cross(x), z)

## How loud it rolls: 0 standing, 1 at full speed.
func set_speed(share: float) -> void:
	_roll.volume_db = linear_to_db(clampf(share, 0.0001, 1.0)) + 2.0
	_roll.pitch_scale = lerpf(0.7, 1.0, share)

## The carriage you ride in.
func saloon() -> Node3D:
	return cars[2]
