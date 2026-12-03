extends RefCounted
class_name JumpReach
## How far the player can jump, from Player's own physics: the rise under
## GRAVITY_MULTIPLIER, the fall under FALL_GRAVITY_MULTIPLIER on top. Puzzle
## builders size their gaps from this so a hop is never impossible.

static func gravity() -> float:
	return float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)) * Player.GRAVITY_MULTIPLIER

static func apex(jump_velocity: float = 9.1) -> float:
	return jump_velocity * jump_velocity / (2.0 * gravity())

## Seconds in the air for a jump landing `rise` metres higher (negative =
## lower), or -1 when the landing is above the apex.
static func air_time(rise: float, jump_velocity: float = 9.1) -> float:
	var top := apex(jump_velocity)
	if rise > top:
		return -1.0
	var up := jump_velocity / gravity()
	return up + sqrt(2.0 * (top - rise) / (gravity() * Player.FALL_GRAVITY_MULTIPLIER))

## Longest horizontal gap (edge to edge) for a landing `rise` higher, at
## `speed` m/s, before any safety margin.
static func max_gap(rise: float, speed: float, jump_velocity: float = 9.1) -> float:
	var t := air_time(rise, jump_velocity)
	return -1.0 if t < 0.0 else t * speed
