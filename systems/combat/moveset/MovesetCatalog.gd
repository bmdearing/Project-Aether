extends RefCounted
class_name MovesetCatalog
## Builds each melee weapon type's MeleeMoveset (overhaul section P): light
## and heavy chains from the clips the weapon's viewmodel family has, and the
## RMB stance where one is built (STANCES). Numbers are unconfirmed.

static var _cache: Dictionary = {}

## Named movesets a crafting style can give its weapon (StyleDef.moveset),
## in place of the weapon type's default chains. The type keeps its stance.
const TWIRL := &"twirl"
const NAMED: Array[StringName] = [TWIRL]

## Weapon types with a built RMB stance (step 1): block or readied parry.
const STANCES := {
	"Greatsword": &"greatsword_block", "Claymore": &"greatsword_block",
	"Shortsword": &"sword_parry", "Saber": &"sword_parry", "Cutlass": &"sword_parry",
}

## Heavy attacks: harder, wider and more stagger than lights.
const HEAVY_MOTION := 1.5
const HEAVY_STANCE_DAMAGE := 1.5

## behaviors: weapon_type (or "<type>_b") -> StanceBehavior, as WeaponStance
## scans them. moveset_id: a NAMED moveset, or empty for the type's default.
static func get_moveset(weapon_type: String, behaviors: Dictionary, moveset_id: StringName = &"") -> MeleeMoveset:
	if not NAMED.has(moveset_id):
		moveset_id = &""
	var key := weapon_type + "|" + String(moveset_id)
	if _cache.has(key):
		return _cache[key]
	var moveset := MeleeMoveset.new()
	moveset.weapon_type = weapon_type
	moveset.moveset_id = moveset_id
	for guard_key in [weapon_type, weapon_type + "_b"]:
		var b := behaviors.get(guard_key) as MeleeStanceBehavior
		if b:
			moveset.guards.append(b)
	if moveset_id == TWIRL:
		_twirl(moveset)
	else:
		_chains(moveset, WeaponModelLibrary.get_family(weapon_type))
	moveset.stance = _stance(STANCES.get(weapon_type, &""))
	if weapon_type == "Greatsword" and moveset_id == &"":
		moveset.light[0].light_clip = &"right_cut"
		moveset.light[1].light_clip = &"return_cut"
		moveset.light[2].light_clip = &"down_cut"
		var pommel := moveset.stance.chain[0]
		pommel.stance_clip = &"pommel"
		var cut := _row("Diagonal cut", &"DIAGONAL")
		cut.stance_clip = &"diagonal"
		cut.motion_mult = 1.2
		cut.half_angle_max = 30.0
		cut.max_targets = 1
		var sweep := _sweep("Cleaving sweep")
		sweep.stance_clip = &"sweep"
		sweep.side = -1
		sweep.mirror = true
		sweep.glances = false
		sweep.motion_mult = 1.8
		sweep.stance_damage_mult = 2.0
		# The pommel loads; the cuts then follow from wherever the last blow left
		# the sword, so they need almost no windup of their own.
		pommel.windup_mult *= 0.75
		cut.windup_mult = 0.31
		sweep.windup_mult = 0.36
		pommel.recovery_mult = 0.55
		cut.recovery_mult = 0.5
		for move in [pommel, cut, sweep]:
			move.strike_mult *= 0.75
		pommel.impact = 1.35
		sweep.impact = 1.25
		cut.trail = true
		sweep.trail = true
		moveset.stance.chain = [pommel, cut, sweep]
	_cache[key] = moveset
	return moveset

static func _chains(ms: MeleeMoveset, family: StringName) -> void:
	match family:
		&"heavy":
			ms.light = [_side("Cut from the right", 1), _side("Cut from the left", -1), _overhead("Overhead cut")]
			ms.heavy = [_heavy(_sweep("Wide sweep")), _heavy(_overhead("Overhead slam"))]
		&"blade":
			ms.light = [_side("Cut from the right", 1), _side("Cut from the left", -1), _thrust("Thrust", &"STAB")]
			ms.heavy = [_heavy(_overhead("Overhead cut")), _heavy(_rising("Rising cut"))]
		&"thrust":
			ms.light = [_thrust("Thrust", &"STAB"), _side("Cut from the right", 1), _thrust("Thrust", &"STAB")]
			ms.heavy = [_heavy(_thrust("Lunging thrust", &"LUNGE")), _heavy(_overhead("Overhead cut"))]
		&"blunt":
			ms.light = [_row("Swing", &"DIAGONAL"), _side("Sweep from the left", -1), _side("Sweep from the right", 1)]
			ms.heavy = [_heavy(_overhead("Overhead smash")), _heavy(_rising("Upswing"))]
		&"halberd", &"staff":
			ms.light = [_side("Sweep from the right", 1), _side("Sweep from the left", -1), _thrust("Jab", &"POLE_JAB")]
			# The sword overhead twists a pole grip through a bad wrist: the pole's
			# own downward drive instead.
			var drive := _row("Downward drive", &"POLE_DRIVE")
			drive.half_angle_max = 22.0
			drive.max_targets = 2
			drive.stance_damage_mult = 1.3
			ms.heavy = [_heavy(drive), _heavy(_thrust("Driving jab", &"POLE_JAB"))]
		&"spear":
			# Both hands on the shaft: thrusts only.
			ms.light = [_thrust("Thrust", &"SPEAR_JAB")]
			ms.heavy = [_heavy(_thrust("Downward drive", &"SPEAR_DRIVE"))]
		&"fist":
			var hook := _side("Hook", 1, &"HOOK", &"HOOK")
			hook.glances = false
			ms.light = [_row("Punch", &"PUNCH"), hook, _row("Punch", &"PUNCH")]
			ms.heavy = [_heavy(_rising("Uppercut", &"UPPERCUT"))]
		_:
			# Whip and anything new: the family's own clip.
			ms.light = [_row("Strike", &"")]
			ms.heavy = [_heavy(_row("Strike", &""))]

## Twirl moveset (reference: FPS_Melee_Reference_02, the Milady): the halo cut
## closes the light chain; the heavies are the pirouettes, the blade going
## round you twice (the view never turns), with steel smears.
static func _twirl(ms: MeleeMoveset) -> void:
	var halo := _row("Halo cut", &"HALO_CUT")
	halo.trail = true
	halo.windup_mult = 1.15
	halo.motion_mult = 1.1
	halo.half_angle_min = 40.0
	ms.light = [_side("Cut from the right", 1), _side("Cut from the left", -1), halo]
	ms.heavy = []
	for side in [1, -1]:
		var m := _side("Pirouette", side, &"PIROUETTE", &"PIROUETTE_BACK")
		m.move_name = "Pirouette from the %s" % ("right" if side > 0 else "left")
		m.trail = true
		m.strike_mult = 2.4
		m.half_angle_min = 180.0
		m.extra_targets = 2
		m.motion_mult = 0.85 * HEAVY_MOTION
		m.glances = false
		ms.heavy.append(m)

static func _stance(id: StringName) -> MeleeStance:
	match id:
		&"greatsword_block":
			# Block, then pommel smack, a rising slash bottom-left to top-right,
			# and an overhead slam to finish.
			var s := MeleeStance.new()
			s.stance_name = "High Guard"
			s.defence = MeleeStance.Defence.BLOCK
			var pommel := _row("Pommel smack", &"POMMEL")
			pommel.motion_mult = 0.5
			pommel.stance_damage_mult = 3.0
			pommel.reach_add = -0.8
			pommel.max_targets = 1
			pommel.windup_mult = 0.8
			pommel.strike_mult = 0.75
			pommel.impact = 2.0
			pommel.one_hand = true
			var rising := _rising("Rising slash")
			rising.mirror = true
			rising.motion_mult = 1.2
			var finisher := _overhead("Finishing slam")
			finisher.motion_mult = 1.8
			finisher.stance_damage_mult = 2.0
			s.chain = [pommel, rising, finisher]
			return s
		&"sword_parry":
			# Readied parry, then a riposte thrust, a cut and an overhead.
			var s := MeleeStance.new()
			s.stance_name = "Readied Parry"
			s.defence = MeleeStance.Defence.PARRY
			s.move_speed = 0.8
			var riposte := _thrust("Riposte thrust", &"STAB")
			riposte.windup_mult = 0.6
			riposte.motion_mult = 1.2
			var cut := _side("Cut from the right", 1)
			cut.motion_mult = 1.1
			var finisher := _overhead("Overhead cut")
			finisher.motion_mult = 1.5
			s.chain = [riposte, cut, finisher]
			return s
	return null

static func _row(move_name: String, clip: StringName) -> MeleeMove:
	var m := MeleeMove.new()
	m.move_name = move_name
	m.clip = clip
	return m

## A heavy: harder, more Stance damage, one more target.
static func _heavy(m: MeleeMove) -> MeleeMove:
	m.motion_mult *= HEAVY_MOTION
	m.stance_damage_mult *= HEAVY_STANCE_DAMAGE
	m.extra_targets += 1
	return m

## Thrust: longest reach, narrow line, pierces one extra enemy, never glances.
static func _thrust(move_name: String, clip: StringName) -> MeleeMove:
	var m := _row(move_name, clip)
	m.reach_add = 0.5
	m.half_angle_max = 15.0
	m.max_targets = 1
	m.extra_targets = 1
	return m

## Overhead: narrow and committed, x1.3 Stance damage.
static func _overhead(move_name: String) -> MeleeMove:
	var m := _row(move_name, &"OVERHEAD")
	m.half_angle_max = 22.0
	m.max_targets = 2
	m.stance_damage_mult = 1.3
	return m

## Rising: lifts light enemies. Low right to high left (mirror: the reverse).
static func _rising(move_name: String, clip: StringName = &"RISING") -> MeleeMove:
	var m := _row(move_name, clip)
	m.half_angle_max = 30.0
	m.lift = 4.5
	return m

## Horizontal cut from one side (1 right, -1 left): wide, one more target,
## glances off walls on its side. The left one is a true backhand clip.
static func _side(move_name: String, side: int, clip: StringName = &"SIDE_CUT", back_clip: StringName = &"SIDE_CUT_BACK") -> MeleeMove:
	var m := _row(move_name, clip if side > 0 else back_clip)
	m.side = side
	m.mirror = side < 0 and back_clip == clip
	m.half_angle_min = 60.0
	m.extra_targets = 1
	m.glances = true
	return m

## A flat sweep that cleaves the crowd.
static func _sweep(move_name: String) -> MeleeMove:
	var m := _side(move_name, 1, &"HORIZONTAL", &"HORIZONTAL")
	m.half_angle_min = 85.0
	m.extra_targets = 2
	return m
