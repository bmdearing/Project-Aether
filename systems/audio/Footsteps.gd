class_name Footsteps
extends Node
## The player's footsteps, child of the Player: one sound a stride, in time with
## the camera's walking bob, from the pool of the surface underfoot
## (GroundSurface), and a heavier one on landing. The sounds are built by
## tools/sfx_pipeline/build_footsteps.js, all equally loud, so every volume is here.
##
## Played flat, not in 3D: at your own feet the distance curve would push any
## volume to the ceiling.

const DIR := "res://assets/sfx/footsteps/"
const WALK_DB := -6.0
const SPRINT_DB := -3.0
const CROUCH_DB := -15.0
const LAND_DB := 0.0
## Trims for surfaces that carry more, or less, than the rest.
const SURFACE_DB := {&"gravel": -2.0, &"leaves": -2.5, &"snow": -2.0, &"ice": -1.5, &"metal": -1.0, &"water": -3.0, &"splash": -3.0}
const PITCH := 0.07
## Landings slower than this (m/s) are just another step.
const LAND_SPEED := 4.0
const LAND_FULL_SPEED := 14.0
const MIN_SPEED := 0.5
## Never two steps closer together than this (s).
const MIN_GAP := 0.16
const VOICES := 3

static var _pools := {}         ## surface -> Array[AudioStream]

## The surface of the last step taken.
var surface: StringName = &""

var _player: Player
var _sway: CameraSway
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _last: AudioStream
var stride_phase := 0.0
var previous_phase := 0.0
var _strides := 0
var _since := 1.0
var _was_on_floor := true
var _fall_speed := 0.0

func _ready() -> void:
	_player = get_parent() as Player
	process_physics_priority = 1  # after the player has moved
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = AudioManager.BUS_EFFECTS
		add_child(voice)
		_voices.append(voice)
	for s in GroundSurface.SURFACES:
		pool(s)
	pool(&"splash")

## The sounds of a surface ("splash" for stepping into water).
static func pool(s: StringName) -> Array[AudioStream]:
	if not _pools.has(s):
		var found: Array[AudioStream] = []
		var i := 1
		while ResourceLoader.exists("%s%s_%02d.ogg" % [DIR, s, i]):
			found.append(load("%s%s_%02d.ogg" % [DIR, s, i]))
			i += 1
		_pools[s] = found
	return _pools[s]

func _physics_process(delta: float) -> void:
	_since += delta
	var on_floor := _player.is_on_floor()
	if on_floor and not _was_on_floor and _fall_speed > LAND_SPEED:
		var hard := clampf((_fall_speed - LAND_SPEED) / (LAND_FULL_SPEED - LAND_SPEED), 0.0, 1.0)
		step(lerpf(WALK_DB, LAND_DB, hard), lerpf(0.95, 0.82, hard))
	_was_on_floor = on_floor
	_fall_speed = 0.0 if on_floor else maxf(-_player.velocity.y, 0.0)

	var speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	var walking := on_floor and speed > MIN_SPEED and not _player._is_sliding and not _player._is_dashing
	var strides := _stride_count(delta, speed, walking)
	var stepped := strides > _strides
	_strides = strides
	if stepped and walking and _since >= MIN_GAP:
		if _player._is_crouching:
			step(CROUCH_DB)
		else:
			step(lerpf(WALK_DB, SPRINT_DB, clampf((speed - _player.move_speed) / maxf(_player.sprint_speed - _player.move_speed, 0.1), 0.0, 1.0)))

## Counts the bob's low points: that is when a foot lands.
func _stride_count(delta: float, speed: float, walking: bool) -> int:
	previous_phase = stride_phase
	if _sway == null and _player.camera:
		_sway = _player.camera.get_node_or_null("CameraSway") as CameraSway
	if walking:
		stride_phase += delta * (_sway.bob_speed if _sway else 12.0) * clampf(speed / 6.0, 0.6, 1.5)
	return floori((stride_phase + PI * 0.5) / TAU)

## One footfall on whatever is underfoot.
func step(volume_db: float, pitch: float = 1.0) -> void:
	surface = GroundSurface.under(_player)
	play(surface, volume_db, pitch)

func play(s: StringName, volume_db: float, pitch: float = 1.0) -> void:
	# WaterWakes can signal entry on the same tick as a landing, in either order.
	if _since < MIN_GAP and ((s == &"water" and _last in pool(&"splash")) or (s == &"splash" and _last in pool(&"water"))):
		return
	var sounds := pool(s)
	if sounds.is_empty():
		return
	var stream: AudioStream = sounds.pick_random()
	if stream == _last and sounds.size() > 1:
		stream = sounds[(sounds.find(stream) + 1) % sounds.size()]
	_last = stream
	_since = 0.0
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = stream
	voice.volume_db = volume_db + float(SURFACE_DB.get(s, 0.0))
	voice.pitch_scale = pitch * randf_range(1.0 - PITCH, 1.0 + PITCH)
	voice.play()
