extends RefCounted
class_name HeldActions
## The player's held inputs - sprint, crouch and stance (RMB) - each held down
## or switched on and off by a press, as Settings > Controls has it
## (GameState.toggles). Read these instead of Input for those three. Player
## updates it at the top of its physics frame, before its children run.
##
## Switched on, sprint lasts until you stop moving forward (a press always
## dashes, so it can't also switch it off), and crouch until the next press, a
## jump or a dash; a press that starts a slide doesn't stay crouched. RMB counts
## as "aim" with a ranged weapon and "stance" otherwise, each with its own option.

const ACTIONS: Array[StringName] = [&"sprint", &"crouch", &"stance"]

var _player: Player
var _latched := {}
var _held := {}
var _was_held := {}

func _init(player: Player) -> void:
	_player = player

func held(action: StringName) -> bool:
	return _held.get(action, false)

func just_pressed(action: StringName) -> bool:
	return _held.get(action, false) and not _was_held.get(action, false)

func just_released(action: StringName) -> bool:
	return _was_held.get(action, false) and not _held.get(action, false)

## Switches a toggled action off. Does nothing to one that is held down.
func clear(action: StringName) -> void:
	_latched[action] = false

func update() -> void:
	_was_held = _held.duplicate()
	for action in ACTIONS:
		var pressed := Input.is_action_just_pressed(action)
		if not is_toggled(action):
			_latched[action] = false
			# A tap shorter than a physics frame still counts for one.
			_held[action] = Input.is_action_pressed(action) or pressed
			continue
		if pressed:
			_latched[action] = action == &"sprint" or not _latched.get(action, false)
		if not _can_stay(action):
			_latched[action] = false
		_held[action] = _latched.get(action, false)

## A press switches this one on and off, rather than it being held down.
func is_toggled(action: StringName) -> bool:
	return GameState.toggles.get(String(_option_for(action)), false)

func _option_for(action: StringName) -> StringName:
	return &"aim" if action == &"stance" and _player.is_rmb_aim() else action

func _can_stay(action: StringName) -> bool:
	match action:
		&"sprint":
			return Input.get_axis("move_forward", "move_backward") < -Player.SPRINT_MIN_FORWARD
		&"crouch":
			return not (_player.ledge_climb.busy() or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("sprint"))
	return not _player.is_action_locked()
