extends AnimatableBody3D
class_name Critter
## A small harmless animal of the open world. It grazes, wanders and bolts from
## anyone who comes close; one blow, shot or blast kills it. It is not an Enemy
## and gives nothing: no XP, no loot, no kill for perks or quests to count.
##
## WorldCritters brings them and takes them away. Movement is straight over the
## ground (WorldData), without physics; the body only stands on EnemyPart.LAYER,
## for the player's shots to hit. The legs are shaders/critter.gdshader.

signal alarmed(critter: Critter, from: Vector3)

enum State { CALM, WANDER, FLEE, FLY, DEAD }

const DIR := "res://assets/models/critters/"
## walk and run in m/s; step: metres covered in one full stride; shy: metres at
## which it bolts; graze: how far the head goes down (radians); r, h: its body;
## size: scale of the model; flat: dies on its back, not its side.
const SPECIES := {
	"deer": {"model": "deer", "walk": 0.9, "run": 10.0, "step": 1.3, "bound": 3.2, "shy": 19.0, "graze": 1.35, "r": 0.34, "h": 1.3},
	"stag": {"model": "stag", "walk": 0.9, "run": 10.0, "step": 1.3, "bound": 3.2, "shy": 17.0, "graze": 1.2, "r": 0.36, "h": 1.5},
	"hare": {"model": "hare", "walk": 0.8, "run": 8.5, "step": 0.45, "bound": 1.5, "shy": 9.0, "graze": 0.45, "r": 0.17, "h": 0.32},
	"fox": {"model": "fox", "walk": 1.3, "run": 8.0, "step": 0.75, "bound": 1.6, "shy": 14.0, "graze": 0.8, "r": 0.2, "h": 0.52},
	"crow": {"model": "crow", "walk": 0.45, "run": 8.0, "step": 0.16, "bound": 1.0, "shy": 8.0, "graze": 1.1, "r": 0.16, "h": 0.28, "flies": "crow_flying"},
	"frog": {"model": "frog", "size": 1.8, "walk": 0.6, "run": 3.2, "step": 0.5, "bound": 0.9, "shy": 3.5, "graze": 0.0, "r": 0.15, "h": 0.15, "flat": true},
	"lizard": {"model": "lizard", "size": 1.6, "walk": 0.4, "run": 4.6, "step": 0.2, "bound": 0.4, "shy": 5.0, "graze": 0.1, "r": 0.14, "h": 0.1, "flat": true},
	"crab": {"model": "crab", "size": 1.6, "walk": 0.3, "run": 2.3, "step": 0.18, "bound": 0.3, "shy": 4.5, "graze": 0.0, "r": 0.18, "h": 0.14, "sideways": true, "flat": true},
}
## A shot need not hit the animal dead on.
const EASY_AIM := 1.25
const FLEE_SECONDS := Vector2(4.0, 7.0)
const BODY_SECONDS := 14.0
## Trees and walls it steers round.
const WORLD_MASK := 1

var species := "hare"
var state := State.CALM
## Local x, z -> height of the ground; whether a local spot is dry.
var ground: Callable
var dry: Callable
## Where it lives and how far it strays (local; the floating origin moves it).
var home := Vector3.ZERO
var range_m := 14.0
var tint := Color.WHITE

var _info: Dictionary
var _mesh: MeshInstance3D
var _wings: MeshInstance3D
var _goal := Vector3.ZERO
var _left := 0.0          ## seconds left in this state
var _yaw := 0.0
var _phase := randf() * TAU
var _speed := 0.0
var _head := 0.0          ## head pitch now, and where it is going
var _head_to := 0.0
var _look := 0.0
var _look_to := 0.0
var _fidget := 0.0
var _feel := randf() * 0.25
var _climb := 0.0
var _flight := Vector3.ZERO

func _ready() -> void:
	add_to_group("critter")
	_info = SPECIES[species]
	sync_to_physics = false
	collision_layer = 1 << (EnemyPart.LAYER - 1)
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var ball := CapsuleShape3D.new()
	ball.radius = float(_info.r) * EASY_AIM
	ball.height = maxf(float(_info.h), ball.radius * 2.0)
	shape.shape = ball
	shape.position.y = float(_info.h) * 0.5
	add_child(shape)
	_mesh = _model(str(_info.model))
	if _info.has("flies"):
		_wings = _model(str(_info.flies))
		_wings.visible = false
	_yaw = randf() * TAU
	home = global_position
	_rest()
	_stand()

func _model(file: String) -> MeshInstance3D:
	var scene := (load(DIR + file + ".glb") as PackedScene).instantiate()
	var found := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	found.owner = null
	found.get_parent().remove_child(found)
	scene.free()
	add_child(found)
	found.scale = Vector3.ONE * float(_info.get("size", 1.0))
	found.set_instance_shader_parameter(&"tint", tint)
	found.visibility_range_end = 130.0
	return found

func is_alive() -> bool:
	return state != State.DEAD

func radius() -> float:
	return float(_info.r)

## Height of its middle, for swings and line of sight.
func middle() -> Vector3:
	return global_position + Vector3.UP * float(_info.h) * 0.5

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_left -= delta
	_feel -= delta
	if _feel <= 0.0:
		_feel = 0.25
		_sense()
	match state:
		State.CALM:
			_speed = 0.0
			_calm(delta)
			if _left <= 0.0:
				_wander()
		State.WANDER:
			if _go(delta, float(_info.walk)) or _left <= 0.0:
				_rest()
		State.FLEE:
			if _go(delta, float(_info.run)) or _left <= 0.0:
				if _left > 0.0:
					_goal = _away_goal(global_position - _flight)
				else:
					home = global_position
					_rest()
		State.FLY:
			_fly(delta)
	_animate(delta)

# ---------------------------------------------------------------- mind

func _rest() -> void:
	state = State.CALM
	_left = randf_range(3.0, 11.0)
	_fidget = 0.0

## Grazing or pecking, now and then up for a look round.
func _calm(delta: float) -> void:
	_fidget -= delta
	if _fidget > 0.0:
		return
	var down := randf() < 0.6
	_fidget = randf_range(0.5, 1.2) if species == "crow" else randf_range(1.2, 4.0)
	_head_to = float(_info.graze) if down else 0.0
	_look_to = 0.0 if down else randf_range(-0.9, 0.9)

func _wander() -> void:
	for i in 5:
		var p := home + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * range_m * sqrt(randf())
		if _open(p):
			_goal = p
			state = State.WANDER
			_left = 20.0
			_head_to = 0.0
			_look_to = 0.0
			return
	_rest()

## Bolts from a player who comes close, sooner from one who runs at it.
func _sense() -> void:
	if state == State.FLEE or state == State.FLY:
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	var shy := float(_info.shy) * clampf(0.55 + player.velocity.length() * 0.09, 0.55, 1.2)
	if player.stance_attack:
		shy *= player.stance_attack.get_detection_multiplier()
	if global_position.distance_to(player.global_position) < shy:
		alarm(player.global_position)

## Runs (or flies) from `from`, and tells its group.
func alarm(from: Vector3, spread := true) -> void:
	if state == State.DEAD or state == State.FLEE or state == State.FLY:
		return
	_head_to = 0.0
	_look_to = 0.0
	_flight = global_position - from
	_flight.y = 0.0
	_flight = _flight.normalized() if _flight.length() > 0.1 else Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	if _wings:
		state = State.FLY
		_flight = _flight.rotated(Vector3.UP, randf_range(-0.7, 0.7))
		_climb = randf_range(3.2, 4.6)
		_speed = 2.0
		_mesh.visible = false
		_wings.visible = true
	else:
		state = State.FLEE
		_left = randf_range(FLEE_SECONDS.x, FLEE_SECONDS.y)
		_goal = _away_goal(from)
	if spread:
		alarmed.emit(self, from)

## A clear run away from `from`, swerving as far as it has to.
func _away_goal(from: Vector3) -> Vector3:
	var away := global_position - from
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else _flight
	_flight = away
	for turn: float in [randf_range(-0.4, 0.4), 0.7, -0.7, 1.2, -1.2, 1.7, -1.7]:
		var p := global_position + away.rotated(Vector3.UP, turn) * randf_range(9.0, 14.0)
		if _open(p):
			return p
	return global_position + away * 6.0

## Dry ground all the way there, with no tree or wall between.
func _open(p: Vector3) -> bool:
	for k: float in [0.33, 0.66, 1.0]:
		var q := global_position.lerp(p, k)
		if not dry.call(q):
			return false
	var from := global_position + Vector3.UP * 0.4
	var to := Vector3(p.x, float(ground.call(p)) + 0.4, p.z)
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)).is_empty() \
		or absf(to.y - from.y) > 1.0

# ---------------------------------------------------------------- moving

## A step toward the goal; true once there.
func _go(delta: float, pace: float) -> bool:
	var to := _goal - global_position
	to.y = 0.0
	if to.length() < 0.3:
		return true
	_speed = move_toward(_speed, pace, delta * maxf(pace * 2.5, 2.0))
	var heading := atan2(to.x, to.z)
	_yaw = lerp_angle(_yaw, heading, minf(1.0, delta * (9.0 if state == State.FLEE else 4.0)))
	var way := Vector3(sin(_yaw), 0.0, cos(_yaw))
	var next := global_position + way * minf(_speed * delta, to.length())
	if not dry.call(next):
		return true
	global_position = next
	_stand()
	return false

func _fly(delta: float) -> void:
	_speed = move_toward(_speed, float(_info.run), delta * 6.0)
	_climb = move_toward(_climb, 1.2, delta * 0.6)
	global_position += (_flight * _speed + Vector3.UP * _climb) * delta
	global_position.y = maxf(global_position.y, float(ground.call(global_position)) + 0.6)
	_yaw = lerp_angle(_yaw, atan2(_flight.x, _flight.z), minf(1.0, delta * 8.0))
	basis = Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, -atan2(_climb, _speed) * 0.7)

## Feet on the ground, body along the slope.
func _stand() -> void:
	global_position.y = float(ground.call(global_position))
	var reach := maxf(float(_info.r), 0.15)
	var way := Vector3(sin(_yaw), 0.0, cos(_yaw)) * reach
	var slope := atan2(float(ground.call(global_position + way)) - float(ground.call(global_position - way)), reach * 2.0)
	# A crab goes where its side points.
	basis = Basis(Vector3.UP, _yaw + (PI * 0.5 if _info.has("sideways") else 0.0)) * Basis(Vector3.RIGHT, 0.0 if _info.has("sideways") else -clampf(slope, -0.6, 0.6))

func _animate(delta: float) -> void:
	_head = lerpf(_head, _head_to, minf(1.0, delta * (9.0 if species == "crow" else 3.0)))
	_look = lerpf(_look, _look_to, minf(1.0, delta * 4.0))
	if state == State.FLY:
		_phase += delta * 21.0
		_wings.set_instance_shader_parameter(&"motion", Vector4(_phase, 0.0, 0.0, 0.0))
		_wings.set_instance_shader_parameter(&"pose", Vector4(0.0, 0.0, 0.85, 0.0))
		return
	var fast := state == State.FLEE
	_phase = fmod(_phase + delta * _speed / float(_info.bound if fast else _info.step) * TAU, TAU * 64.0)
	var stride := clampf(_speed / float(_info.walk), 0.0, 1.0)
	_mesh.set_instance_shader_parameter(&"motion", Vector4(_phase, stride, 1.0 if fast else 0.0, _head))
	_mesh.set_instance_shader_parameter(&"pose", Vector4(_look, sin(Time.get_ticks_msec() * 0.004 + _yaw) * 0.25, 0.0, 0.0))

# ---------------------------------------------------------------- dying

## One blow is enough. `dir`: the way it travelled.
func strike(dir: Vector3 = Vector3.ZERO) -> void:
	if state == State.DEAD:
		return
	alarmed.emit(self, global_position - dir)
	var falling := state == State.FLY
	state = State.DEAD
	collision_layer = 0
	remove_from_group("critter")
	BloodFx.small(get_parent(), middle(), dir if dir.length() > 0.1 else Vector3.UP, clampf(float(_info.h), 0.25, 1.0))
	if _wings:
		_wings.visible = false
		_mesh.visible = true
	_mesh.set_instance_shader_parameter(&"motion", Vector4(1.1, 0.7, 0.0, 0.3))
	var down := float(ground.call(global_position))
	var side := 1.0 if randf() < 0.5 else -1.0
	var tw := create_tween()
	if falling:
		tw.tween_property(self, "global_position:y", down, sqrt(maxf(global_position.y - down, 0.0) * 0.2)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	basis = Basis(Vector3.UP, _yaw)
	# Over on its side, which lies half a body's width above the feet.
	var over := PI * (0.95 if _info.has("flat") else 0.48)
	var lie := float(_info.h) * 0.9 if _info.has("flat") else float(_info.r) * 0.45
	tw.tween_property(_mesh, "rotation:z", over * side, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_mesh, "position:y", lie, 0.35)
	tw.tween_interval(BODY_SECONDS)
	tw.tween_property(_mesh, "position:y", -float(_info.r) * 2.5, 2.0)
	tw.tween_callback(queue_free)

## Kills every critter within `reach` of a blast or a spell.
static func harm_area(tree: SceneTree, at: Vector3, reach: float) -> void:
	for node in tree.get_nodes_in_group("critter"):
		var c := node as Critter
		if c.middle().distance_to(at) <= reach + c.radius():
			c.strike(c.global_position - at)

## Kills those a swing passes through: within `reach` and `half_angle` degrees of `forward`.
static func harm_arc(tree: SceneTree, from: Vector3, forward: Vector3, reach: float, half_angle: float) -> void:
	var flat_forward := Vector3(forward.x, 0.0, forward.z).normalized()
	for node in tree.get_nodes_in_group("critter"):
		var c := node as Critter
		var to := c.global_position - from
		if absf(to.y) > reach + 0.8:
			continue
		to.y = 0.0
		if to.length() - c.radius() > reach:
			continue
		var slack := rad_to_deg(atan2(c.radius(), maxf(to.length(), 0.1)))
		if to.length() < 0.05 or rad_to_deg(flat_forward.angle_to(to.normalized())) <= half_angle + slack:
			c.strike(forward)
