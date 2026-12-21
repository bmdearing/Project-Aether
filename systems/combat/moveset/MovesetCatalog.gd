extends RefCounted
class_name MovesetCatalog
## Builds each melee weapon type's MeleeMoveset (moveset overhaul step 2).
## Rows come from the weapon's viewmodel family, using the clips that family
## already has; guards are the type's existing stance behaviors (page A, B).
## Numbers here are proposals (Melee_Moveset_Overhaul.md D5), unconfirmed.


static var _cache: Dictionary = {}

## behaviors: weapon_type (or "<type>_b") -> StanceBehavior, as WeaponStance scans them.
static func get_moveset(weapon_type: String, behaviors: Dictionary) -> MeleeMoveset:
	if _cache.has(weapon_type):
		return _cache[weapon_type]
	var moveset := MeleeMoveset.new()
	moveset.weapon_type = weapon_type
	for key in [weapon_type, weapon_type + "_b"]:
		var b := behaviors.get(key) as MeleeStanceBehavior
		if b:
			moveset.guards.append(b)
	moveset.moves = _rows(WeaponModelLibrary.get_family(weapon_type))
	_cache[weapon_type] = moveset
	return moveset

static func _rows(family: StringName) -> Array[MeleeMove]:
	var rows: Array[MeleeMove] = []
	match family:
		&"blade", &"heavy", &"thrust":
			rows.append(_thrust("Thrust", &"STAB"))
			rows.append(_overhead("Overhead cut", &"OVERHEAD"))
			rows.append(_rising("Rising cut", &"RISING"))
			rows.append_array(_sides("Cut", &"SIDE_CUT", &"SIDE_CUT_BACK"))
		&"blunt":
			# A head-weighted weapon has no thrust: neutral is its plain swing.
			rows.append(_row("Swing", AttackDirection.Dir.NEUTRAL, &"DIAGONAL"))
			rows.append(_overhead("Overhead smash", &"OVERHEAD"))
			rows.append(_rising("Upswing", &"RISING"))
			rows.append_array(_sides("Sweep", &"SIDE_CUT", &"SIDE_CUT_BACK"))
		&"halberd", &"staff":
			rows.append(_thrust("Jab", &"POLE_JAB"))
			rows.append(_overhead("Overhead chop", &"OVERHEAD"))
			rows.append(_rising("Rising sweep", &"RISING"))
			rows.append_array(_sides("Sweep", &"SIDE_CUT", &"SIDE_CUT_BACK"))
		&"spear":
			# Both hands on the shaft: thrusts only; up drives down onto the target.
			rows.append(_thrust("Thrust", &"SPEAR_JAB"))
			rows.append(_overhead("Downward drive", &"SPEAR_DRIVE"))
		&"fist":
			rows.append(_row("Punch", AttackDirection.Dir.NEUTRAL, &"PUNCH"))
			rows.append(_rising("Uppercut", &"UPPERCUT"))
			var hooks := _sides("Hook", &"HOOK", &"HOOK")
			for h in hooks:
				h.glances = false
			rows.append_array(hooks)
		_:
			# Whip and anything new: one row, the family's own clip.
			rows.append(_row("Strike", AttackDirection.Dir.NEUTRAL, &""))
	return rows

static func _row(move_name: String, dir: AttackDirection.Dir, clip: StringName) -> MeleeMove:
	var m := MeleeMove.new()
	m.move_name = move_name
	m.direction = dir
	m.clip = clip
	return m

## D5 thrust: longest reach, narrow line, pierces one extra enemy, never glances.
static func _thrust(move_name: String, clip: StringName) -> MeleeMove:
	var m := _row(move_name, AttackDirection.Dir.NEUTRAL, clip)
	m.reach_add = 0.5
	m.half_angle_max = 15.0
	m.max_targets = 1
	m.extra_targets = 1
	return m

## D5 overhead: narrow and committed, x1.3 Stance damage.
static func _overhead(move_name: String, clip: StringName) -> MeleeMove:
	var m := _row(move_name, AttackDirection.Dir.OVERHEAD, clip)
	m.half_angle_max = 22.0
	m.max_targets = 2
	m.stance_damage_mult = 1.3
	return m

## D5 rising: lifts light enemies.
static func _rising(move_name: String, clip: StringName) -> MeleeMove:
	var m := _row(move_name, AttackDirection.Dir.RISING, clip)
	m.half_angle_max = 30.0
	m.lift = 4.5
	return m

## D5 horizontal: a wide arc, one more target, glances off walls. `clip`
## sweeps right to left; `back_clip` left to right (the same clip mirrored
## when they match).
static func _sides(move_name: String, clip: StringName, back_clip: StringName) -> Array[MeleeMove]:
	var from_right := _row(move_name + " from the right", AttackDirection.Dir.FROM_RIGHT, clip)
	var from_left := _row(move_name + " from the left", AttackDirection.Dir.FROM_LEFT, back_clip)
	from_left.mirror = back_clip == clip
	for m in [from_right, from_left]:
		m.half_angle_min = 60.0
		m.extra_targets = 1
		m.glances = true
	return [from_right, from_left]
