extends Node
class_name CameraSway
## First-person camera feel, child of the player's Camera3D: roll/pitch lag
## behind mouse movement, a walking bob, a landing dip, and kick() impulses
## from melee swings and hits. Kept off Camera3D.position on
## purpose - PlayerMeleeAttack's hit shake tweens that property from a value
## it captures when the shake starts, so writing it here every frame would
## fight the tween. Bob uses the camera's own v_offset/h_offset instead, and
## sway uses rotation (which nothing else touches on the Camera3D itself -
## pitch lives on the Head node).

@export var sway_amount: float = 0.003     # radians of roll per pixel of mouse movement
@export var sway_speed: float = 8.0
@export var bob_amount: float = 0.025      # meters of vertical camera offset
@export var bob_speed: float = 12.0
@export var return_speed: float = 6.0
@export var max_sway: float = 0.06         # clamp on roll/pitch, radians
@export var kick_return_speed: float = 14.0
@export var land_dip_per_speed: float = 0.012  # meters of camera dip per m/s of landing speed
@export var max_land_dip: float = 0.14

var _mouse_delta: Vector2 = Vector2.ZERO
var _target_rotation: Vector3 = Vector3.ZERO
var _current_rotation: Vector3 = Vector3.ZERO
var _bob_time: float = 0.0
var _bob_weight := 0.0
## Additive (pitch, yaw, roll) impulse from hits and swings, eased back to zero.
var _kick: Vector3 = Vector3.ZERO
var _land_dip: float = 0.0
var _was_on_floor: bool = true
var _last_fall_speed: float = 0.0
var _camera: Camera3D
var _player: Player

func _ready() -> void:
	_camera = get_parent() as Camera3D
	_player = get_tree().get_first_node_in_group("player") as Player

func kick(amount: Vector3) -> void:
	_kick += amount

## Random jolts that die away over `seconds` (explosions, slams).
var _shake := 0.0
var _shake_decay := 0.0
var _shake_phase := 0.0
var _shake_from := Vector3.ZERO
var _shake_to := Vector3.ZERO

func _shake_sample() -> Vector3:
	return Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-0.5, 0.5))

func shake(strength: float, seconds: float) -> void:
	if _shake <= 0.0:
		_shake_phase = 0.0
		_shake_from = Vector3.ZERO
		_shake_to = _shake_sample()
	_shake = maxf(_shake, strength)
	_shake_decay = _shake / maxf(seconds, 0.05)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse_delta += GameState.look_delta(event.relative)

func _response(rate: float, delta: float) -> float:
	return 1.0 - pow(clampf(1.0 - rate / 60.0, 0.0, 1.0), delta * 60.0)

func _process(delta: float) -> void:
	if _camera == null:
		return
	var md := _mouse_delta * (Engine.time_scale / maxf(60.0 * delta, 0.000001))
	_target_rotation.z = clamp(-md.x * sway_amount, -max_sway, max_sway)
	_target_rotation.x = clamp(-md.y * sway_amount * 0.5, -max_sway, max_sway)
	_mouse_delta = Vector2.ZERO
	if not GameState.camera_motion:
		_target_rotation = Vector3.ZERO
	_current_rotation = _current_rotation.lerp(_target_rotation, _response(sway_speed, delta))
	_kick = _kick.lerp(Vector3.ZERO, _response(kick_return_speed, delta))
	# Shake has its own time base. Never accumulate random offsets into recoil.
	var shake_offset := Vector3.ZERO
	if _shake > 0.0:
		_shake_phase += delta * 24.0
		while _shake_phase >= 1.0:
			_shake_phase -= 1.0
			_shake_from = _shake_to
			_shake_to = _shake_sample()
		_shake = maxf(_shake - _shake_decay * delta, 0.0)
		shake_offset = _shake_from.lerp(_shake_to, smoothstep(0.0, 1.0, _shake_phase)) * _shake
	_camera.rotation = _current_rotation + _kick + shake_offset

	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	var on_floor := _player.is_on_floor()
	if on_floor and not _was_on_floor:
		_land_dip = minf(_last_fall_speed * land_dip_per_speed, max_land_dip)
	_was_on_floor = on_floor
	_last_fall_speed = maxf(-_player.velocity.y, 0.0)
	_land_dip = lerpf(_land_dip, 0.0, _response(kick_return_speed * 0.6, delta))
	if not GameState.camera_motion:
		_land_dip = 0.0
		_bob_time = 0.0
		_bob_weight = 0.0
		_camera.v_offset = 0.0
		_camera.h_offset = 0.0
		return

	var speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	var walking := speed > 0.5 and on_floor and not _player._is_sliding and not _player._is_dashing
	if _player.footsteps:
		var feet := _player.footsteps
		_bob_time = lerpf(feet.previous_phase, feet.stride_phase, Engine.get_physics_interpolation_fraction())
	elif walking:
		_bob_time += delta * bob_speed * clampf(speed / 6.0, 0.6, 1.5)
	# Keep phase across brief stops so the horizontal offset never snaps back.
	_bob_weight = lerpf(_bob_weight, 1.0 if walking else 0.0, _response(return_speed, delta))
	_camera.v_offset = sin(_bob_time) * bob_amount * _bob_weight - _land_dip
	_camera.h_offset = cos(_bob_time * 0.5) * bob_amount * 0.5 * _bob_weight
