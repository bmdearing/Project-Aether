extends RefCounted
class_name AttackDirection
## Reads a melee swing's direction from mouse movement (moveset overhaul D1-D2):
## the movement summed over WINDOW_BEFORE s before LMB was pressed and up to
## WINDOW_AFTER s after. Up = overhead, down = rising, right = a cut from the
## left (sweeping right), left = a cut from the right; too little movement is
## the neutral move (a thrust for most weapons).

enum Dir { NEUTRAL, OVERHEAD, RISING, FROM_LEFT, FROM_RIGHT }

const WINDOW_BEFORE := 0.12
const WINDOW_AFTER := 0.08
## Summed mouse movement (px) below this is NEUTRAL.
const THRESHOLD_PX := 14.0
const KEEP := 0.4

var _samples: Array = []   # [msec, Vector2]
var _press_msec: int = -1

func add_motion(relative: Vector2) -> void:
	var now := Time.get_ticks_msec()
	_samples.append([now, relative])
	while not _samples.is_empty() and now - int(_samples[0][0]) > int(KEEP * 1000.0):
		_samples.pop_front()

func note_press() -> void:
	_press_msec = Time.get_ticks_msec()

## The direction for an attack starting now: around the last press if it was
## recent, else the movement just before now.
func resolve() -> Dir:
	var now := Time.get_ticks_msec()
	var end := now
	if _press_msec >= 0 and now - _press_msec <= int((WINDOW_AFTER + 1.0) * 1000.0):
		end = mini(now, _press_msec + int(WINDOW_AFTER * 1000.0))
	return classify(_sum(end - int((WINDOW_BEFORE + WINDOW_AFTER) * 1000.0), end))

## What a swing would be if it started now (for the crosshair arrow).
func live() -> Dir:
	var now := Time.get_ticks_msec()
	return classify(_sum(now - int(WINDOW_BEFORE * 1000.0), now))

func _sum(from_msec: int, to_msec: int) -> Vector2:
	var total := Vector2.ZERO
	for s in _samples:
		var t := int(s[0])
		if t >= from_msec and t <= to_msec:
			total += s[1] as Vector2
	return total

static func classify(moved: Vector2) -> Dir:
	if moved.length() < THRESHOLD_PX:
		return Dir.NEUTRAL
	if absf(moved.y) > absf(moved.x):
		return Dir.OVERHEAD if moved.y < 0.0 else Dir.RISING
	return Dir.FROM_LEFT if moved.x > 0.0 else Dir.FROM_RIGHT

## Screen-space arrow for `dir` (the way the mouse moved), ZERO for NEUTRAL.
static func arrow(dir: Dir) -> Vector2:
	match dir:
		Dir.OVERHEAD:
			return Vector2.UP
		Dir.RISING:
			return Vector2.DOWN
		Dir.FROM_LEFT:
			return Vector2.RIGHT
		Dir.FROM_RIGHT:
			return Vector2.LEFT
	return Vector2.ZERO
