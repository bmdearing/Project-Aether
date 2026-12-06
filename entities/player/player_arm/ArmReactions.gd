extends RefCounted
class_name ArmReactions
## Authored first-person reactions layered on the arm rig's sway: getting hit,
## dodging, a blow glancing off a guard, dashing, plus held stun and knock-up
## poses. Each shape is a few keys of (time, position offset, rotation offset)
## in sway space (x right, y up, z toward the camera; rotation pitch/yaw/roll,
## +pitch lifts the weapon tip). `side` mirrors a shape: +1 = the cause is on
## the right.

## [seconds, pos, rot]; the first key is the start, the last returns to zero.
const SHAPES := {
	# Shoved back and away from the blow, a short hold, then back to guard.
	&"hit": [
		[0.0, Vector3.ZERO, Vector3.ZERO],
		[0.06, Vector3(-0.035, -0.07, 0.08), Vector3(0.2, 0.14, -0.16)],
		[0.17, Vector3(-0.03, -0.06, 0.065), Vector3(0.16, 0.12, -0.13)],
		[0.45, Vector3.ZERO, Vector3.ZERO],
	],
	# A big hit: knocked further, holds longer, settles with a small overshoot.
	&"hit_heavy": [
		[0.0, Vector3.ZERO, Vector3.ZERO],
		[0.07, Vector3(-0.06, -0.14, 0.13), Vector3(0.38, 0.24, -0.3)],
		[0.3, Vector3(-0.05, -0.12, 0.1), Vector3(0.3, 0.2, -0.24)],
		[0.58, Vector3(0.01, 0.012, -0.01), Vector3(-0.04, -0.02, 0.03)],
		[0.78, Vector3.ZERO, Vector3.ZERO],
	],
	# Slip away from the attack: a fast lean out to the far side and back.
	&"dodge": [
		[0.0, Vector3.ZERO, Vector3.ZERO],
		[0.08, Vector3(-0.15, -0.07, 0.03), Vector3(0.0, 0.14, 0.45)],
		[0.2, Vector3(-0.13, -0.06, 0.03), Vector3(0.0, 0.12, 0.4)],
		[0.44, Vector3.ZERO, Vector3.ZERO],
	],
	# Our blow hits a raised guard: the weapon bounces back up toward us.
	&"glance": [
		[0.0, Vector3.ZERO, Vector3.ZERO],
		[0.05, Vector3(0.025, 0.035, 0.1), Vector3(0.42, -0.1, 0.14)],
		[0.2, Vector3(0.02, 0.025, 0.07), Vector3(0.3, -0.08, 0.1)],
		[0.48, Vector3.ZERO, Vector3.ZERO],
	],
	# Dash: the arms trail the body (shape built for a dash to the right).
	&"dash": [
		[0.0, Vector3.ZERO, Vector3.ZERO],
		[0.06, Vector3(-0.13, -0.06, 0.07), Vector3(-0.12, 0.12, -0.38)],
		[0.18, Vector3(-0.1, -0.05, 0.05), Vector3(-0.1, 0.1, -0.3)],
		[0.42, Vector3.ZERO, Vector3.ZERO],
	],
}

## Held poses while stunned (arms sag, the weapon droops) and knocked up
## (arms thrown up).
const STUN_POS := Vector3(0.01, -0.14, 0.08)
const STUN_ROT := Vector3(-0.5, 0.12, -0.22)
const KNOCK_POS := Vector3(0.0, 0.05, 0.05)
const KNOCK_ROT := Vector3(0.4, 0.0, 0.08)

## A new hit replaces a running one of the same kind unless it is weaker.
const RETRIGGER_SEC := 0.12
const MIN_SIDE := 0.35

class Play:
	var keys: Array
	var t: float = 0.0
	var side: float = 1.0
	var scale: float = 1.0
	var kind: StringName
	func done() -> bool:
		return t >= float(keys[-1][0])

var _plays: Array[Play] = []
var _stun_w: float = 0.0
var _knock_w: float = 0.0
var _time: float = 0.0

func play(kind: StringName, side: float = 1.0, scale: float = 1.0) -> void:
	for p in _plays:
		if p.kind == kind or (kind.begins_with("hit") and p.kind.begins_with("hit")):
			if p.t < RETRIGGER_SEC or p.scale > scale * 1.2:
				return
			_plays.erase(p)
			break
	var p := Play.new()
	p.keys = SHAPES[kind]
	# A blow from straight ahead still leans a little to one side.
	p.side = clampf(side, -1.0, 1.0) if absf(side) >= MIN_SIDE else (MIN_SIDE if side >= 0.0 else -MIN_SIDE)
	p.scale = scale
	p.kind = kind
	_plays.append(p)

func active(kind: StringName) -> bool:
	for p in _plays:
		if p.kind == kind:
			return true
	return false

## Advances and returns [pos, rot] to add to the sway node.
func update(delta: float, stunned: bool, knocked: bool) -> Array:
	_time += delta
	_stun_w = move_toward(_stun_w, 1.0 if stunned else 0.0, delta * (5.0 if stunned else 3.0))
	_knock_w = move_toward(_knock_w, 1.0 if knocked else 0.0, delta * 6.0)
	var pos := Vector3.ZERO
	var rot := Vector3.ZERO
	for p in _plays.duplicate():
		p.t += delta
		if p.done():
			_plays.erase(p)
			continue
		var s := _sample(p)
		pos += s[0]
		rot += s[1]
	if _stun_w > 0.0:
		var w := _stun_w * _stun_w * (3.0 - 2.0 * _stun_w)
		var wobble := Vector3(sin(_time * 2.3) * 0.012, sin(_time * 1.7) * 0.01, 0.0)
		pos += (STUN_POS + wobble) * w
		rot += (STUN_ROT + Vector3(0.0, 0.0, sin(_time * 1.9) * 0.08)) * w
	if _knock_w > 0.0:
		var flail := Vector3(sin(_time * 9.0) * 0.06, 0.0, cos(_time * 7.0) * 0.08)
		pos += KNOCK_POS * _knock_w
		rot += (KNOCK_ROT + flail) * _knock_w
	return [pos, rot]

func _sample(p: Play) -> Array:
	var keys := p.keys
	var i := 0
	while i < keys.size() - 2 and p.t >= float(keys[i + 1][0]):
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var span := float(b[0]) - float(a[0])
	var w := clampf((p.t - float(a[0])) / span, 0.0, 1.0) if span > 0.0 else 1.0
	# The first segment snaps out (the impact); later ones ease in and out.
	w = 1.0 - (1.0 - w) * (1.0 - w) if i == 0 else w * w * (3.0 - 2.0 * w)
	var pos: Vector3 = (a[1] as Vector3).lerp(b[1], w) * p.scale
	var rot: Vector3 = (a[2] as Vector3).lerp(b[2], w) * p.scale
	return [Vector3(pos.x * p.side, pos.y, pos.z), Vector3(rot.x, rot.y * p.side, rot.z * p.side)]
