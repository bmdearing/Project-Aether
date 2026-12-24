extends Node
class_name PlayerMeleeAttack
## Player-driven melee attack: Idle -> Windup -> Strike -> Recovery.
## Hit detection sweeps a per-weapon arc in front of the camera every
## Strike frame (SWING_SHAPES) and can hit several enemies per swing. The
## visible swing is PlayerArmRig.play_attack(), timed to these phases;
## camera shake is a separate procedural Tween on camera.position.
## try_charged_thrust() (WeaponStance right-click hold) is the same state
## machine with a bigger motion value/duration and the family's charged clip.
##
## Player.gd dispatches by LMB hold: jab (tap), thrust (held 0.6s+, then
## released) and charged thrust (stance + LMB; SPECIAL_* names mean charged).
## Each type's multiplier (0.6 / 1.0 / 1.6) scales the weapon's own motion
## value. Jabs and thrusts chain into a combo (COMBO_*).

enum State { IDLE, WINDUP, STRIKE, RECOVERY }

## Baseline swing phases, scaled per weapon by WEAPON_TYPE_SWING_DURATION_MULT.
## Long anticipation and recovery around a short strike reads as punch.
const BASE_WINDUP := 0.36
const BASE_STRIKE := 0.16
const BASE_RECOVERY := 0.40
@export var windup_duration: float = BASE_WINDUP
@export var strike_duration: float = BASE_STRIKE
@export var recovery_duration: float = BASE_RECOVERY
## Floors after every speed multiplier, so fast weapons + attack speed can't
## blur a swing into a flicker.
const MIN_WINDUP := 0.22
const MIN_STRIKE := 0.1
const MIN_RECOVERY := 0.27
## Hits register only from this fraction of Strike onward, when the blade is
## actually crossing the screen (the strike tween eases in).
const STRIKE_CONTACT_START := 0.6
## Motion value for a weapon type missing from WEAPON_TYPE_MOTION_VALUE.
@export var base_motion_value: float = 1.0

## Motion value per weapon type: slow weapons hit hardest. Tuned so sustained
## melee DPS (tests/balance/probe_dps.tscn) lands near 283 for one-handers,
## 292 for blunt/polearm one-handers and 312 for two-handers, which also cleave.
const WEAPON_TYPE_MOTION_VALUE := {
	"Dagger": 2.04, "Rapier": 1.62, "Saber": 1.89, "Katana": 2.08, "Shortsword": 1.94, "Cutlass": 2.30,
	"Pressure Fist": 2.38, "Mace": 2.26, "Spear": 2.30, "War Pick": 3.11, "Whip": 3.02,
	"Shock Lance": 3.55, "Halberd": 3.09, "Greataxe": 3.77, "Maul": 3.77, "Greatsword": 3.77, "Claymore": 4.02,
	"Staff": 1.89, "Gauntlet": 0.94,
}

## Swing duration per weapon type (via _effective_duration()); two-handers
## are slowest.
const WEAPON_TYPE_SWING_DURATION_MULT := {
	"Rapier": 0.95, "Dagger": 1.0, "Athame": 1.0, "Gauntlet": 0.9, "Spell Gauntlet": 0.95,
	"Shortsword": 1.1, "Pressure Fist": 1.1, "Saber": 1.15, "Katana": 1.2, "Cutlass": 1.15,
	"Fetish": 1.2, "Talisman": 1.2, "Rod": 1.25, "Tome": 1.3, "Grimoire": 1.3, "Whip": 1.3,
	"Spear": 1.35, "Staff": 1.4, "Mace": 1.45, "War Pick": 1.5, "Shock Lance": 1.6 / 1.2,
	"Halberd": 1.8 / 1.2, "Claymore": 2.2 / 1.2, "Greataxe": 2.3 / 1.2, "Maul": 2.3 / 1.2, "Greatsword": 2.4 / 1.2,
}

## Seconds for one plain swing (windup + strike + recovery) before attack
## speed, for the item card.
static func swing_seconds(weapon: Weapon) -> float:
	return (BASE_WINDUP + BASE_STRIKE + BASE_RECOVERY) * swing_mult(weapon)

## The weapon type's swing time multiplier with its shape's.
static func swing_mult(weapon: Weapon) -> float:
	return float(WEAPON_TYPE_SWING_DURATION_MULT.get(weapon.weapon_type, 1.0)) * WeaponRecipe.swing_mult(weapon) if weapon else 1.0
const SPECIAL_MOTION_VALUE_MULTIPLIER := 1.6
const SPECIAL_DURATION_MULTIPLIER := 1.4

## Jab and thrust multipliers on the weapon's motion value (charged: SPECIAL_*).
const JAB_MOTION_VALUE_MULTIPLIER := 0.6
const THRUST_MOTION_VALUE_MULTIPLIER := 1.0
const JAB_DURATION_MULTIPLIER := 0.6

@export var hitstop_time_scale: float = 0.05
@export var hitstop_duration: float = 0.07
@export var shake_strength: float = 0.04
@export var shake_duration: float = 0.15
var _impact_tween: Tween
var _impact_origin: Vector3

## Impact scales with swing weight (see _swing_weight()).
const HITSTOP_CRIT_MULT := 1.3
const HITSTOP_KILL_MULT := 2.0
const SWING_KICK := 0.012          # radians of camera lean on every strike, hit or miss
const HIT_KICK_PITCH := 0.03       # downward camera dip on a landed hit
const HIT_KICK_YAW := 0.025
const KNOCKBACK_PER_WEIGHT := 2.6  # m/s of shove per unit of swing weight
const LUNGE_PER_WEIGHT := 1.4      # m/s forward step into the strike
const KILL_SHOVE := 6.0            # m/s the killing blow throws the body
## Aim assist: a strike turns you up to ASSIST_MAX_DEG toward the nearest
## enemy within ASSIST_CONE_DEG of the crosshair and reach + ASSIST_EXTRA_REACH.
const ASSIST_CONE_DEG := 25.0
const ASSIST_MAX_DEG := 12.0
const ASSIST_EXTRA_REACH := 0.8

## Move speed for the whole swing, windup through recovery.
const ATTACKING_MOVE_SPEED_MULTIPLIER := 0.5

## Hitting an enemy mid-attack (a Counter).
const COUNTER_DAMAGE_MULTIPLIER := 1.15

## Jabs and thrusts chain into a three-hit combo. Hit 2
## swings back the other way, hit 3 is the weapon's finisher (its charged
## clip, a longer wind-up, COMBO_FINISHER_DAMAGE). Pressing attack during
## recovery queues the next hit; COMBO_WINDOW idle seconds reset the chain.
const COMBO_HITS := 3
const COMBO_WINDOW := 0.5
const COMBO_FINISHER_DAMAGE := 1.1
const COMBO_FINISHER_WINDUP := 1.2
## Dual-wielded melee: four hits, left-right-left, then both blades at once.
const DUAL_COMBO_HITS := 4
enum Strike { MAIN, OFF, BOTH }
const DUAL_COMBO_HANDS: Array[int] = [Strike.MAIN, Strike.OFF, Strike.MAIN, Strike.BOTH]
var _strike_hands: int = Strike.MAIN

enum AttackType { JAB, THRUST, CHARGED }

var _state: State = State.IDLE
var _timer: float = 0.0
var _player: Player
var _hitbox: Area3D
var _attack_type: AttackType = AttackType.THRUST
## instance id -> true for every enemy this swing already hit.
var _hit_this_swing: Dictionary = {}
## The enemy whose Composure the current swing broke, if any.
var _broke_this_swing: Enemy = null
var _strike_total: float = 0.0
var _windup_total: float = 0.0
var _swing_side: bool = false
var _active_hitstops: int = 0
## Which hit of the combo the current swing is (0-2).
var _combo_step: int = 0
var _combo_idle: float = INF
var _queued_attack: int = -1
## One charged stance release in progress (see release_stance_attack()):
## kind (PlayerArmRig.Attack clip), windup, motion_mult, recovery_mult, damage_type, plus
## optional shape (hit sweep override), on_contact (resolves the hit itself
## at Strike instead of sweeping) and on_hit(enemy, damage).
var _stance_release: Dictionary = {}

## Moveset chains (overhaul section P): tap LMB plays the light chain, hold
## LMB the heavy chain, LMB in the RMB stance the stance chain. Each plays in
## order and loops; CHAIN_WINDOW idle seconds restart it. _move is null for
## old stance/off-hand/dual-wield swings, which work as before.
enum Chain { LIGHT, HEAVY, STANCE }
const CHAIN_WINDOW := 0.8
## A remembered chain attack starts once this share of the recovery has played.
const CHAIN_CANCEL_SHARE := 0.4
var _move: MeleeMove = null
var _chain: int = Chain.LIGHT
var _step: int = 0
var _next := {Chain.LIGHT: 0, Chain.HEAVY: 0, Chain.STANCE: 0}
var _queued_chain: int = -1
## A parry opens the attacker: the next swing started within PARRY_FOLLOWUP
## seconds hits harder (V6).
const PARRY_FOLLOWUP := 1.2
const PARRY_FOLLOWUP_MULT := 1.4
var _followup_until_msec: int = 0
var _followup := false
## Horizontal cuts: scenery this close on the side the cut comes from stops it.
const GLANCE_PROBE := 1.3
const GLANCE_PROBE_DEG := 55.0
const GLANCE_RECOVERY_SHARE := 0.6
## Sideways share of the knockback from a horizontal cut (the way the blade moved).
const SIDE_PUSH_SHARE := 0.8
var _recovery_total: float = 0.0

## Swing hit volume per weapon family: reach (m from the camera), half-angle
## of the horizontal arc, damage share for every target after the first, and
## a target cap. Thrusts reach far in a narrow line; heavy weapons cleave.
const SWING_SHAPES := {
	"thrust": {"reach": 3.2, "half_angle": 18.0, "splash": 0.5, "max_targets": 3},
	"slash": {"reach": 2.7, "half_angle": 50.0, "splash": 0.6, "max_targets": 4},
	"heavy": {"reach": 3.6, "half_angle": 85.0, "splash": 0.9, "max_targets": 8},
	"whip": {"reach": 4.2, "half_angle": 30.0, "splash": 0.5, "max_targets": 3},
	"fist": {"reach": 2.1, "half_angle": 30.0, "splash": 0.4, "max_targets": 2},
}
const WEAPON_SWING_FAMILY := {
	"Dagger": "thrust", "Rapier": "thrust", "Spear": "thrust", "Shock Lance": "thrust",
	"Shortsword": "slash", "Saber": "slash", "Katana": "slash", "Cutlass": "slash",
	"Claymore": "heavy", "Greataxe": "heavy", "Maul": "heavy", "Greatsword": "heavy", "Halberd": "heavy", "Mace": "heavy", "War Pick": "heavy", "Staff": "heavy",
	"Whip": "whip",
	"Pressure Fist": "fist", "Gauntlet": "fist",
}
const DEFAULT_SWING_FAMILY := "slash"
const CHARGED_REACH_BONUS := 0.6
const CHARGED_ANGLE_BONUS := 15.0
const CHARGED_SPLASH := 1.0
const SWING_VERTICAL_HALF_ANGLE := 50.0
const ENEMY_BODY_RADIUS := 0.5
const ENEMY_AIM_HEIGHT := 1.0

func _ready() -> void:
	_player = get_parent()
	EventBus.riposte_window_opened.connect(_on_riposte_opened)

## The moveset move the current swing plays, or null.
func current_move() -> MeleeMove:
	if _state == State.IDLE:
		return null
	return _move

## Visual phase of the normal chain. Use the combat timer through hitstop
## and the same fractional step as the guarded actor.
func light_phase() -> float:
	var step := Engine.time_scale / Engine.physics_ticks_per_second
	var fraction := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	var remaining := _timer - fraction * clampf(_timer, 0.0, step)
	match _state:
		State.WINDUP: return 1.0 - remaining / _windup_total
		State.STRIKE: return 2.0 - remaining / _strike_total
		State.RECOVERY: return 3.0 - remaining / _recovery_total
	return 3.0

## The combat clock owns contact and cancel timing, even during hitstop.
## Negative values mean the action has ended or was interrupted.
func stance_clip_time(clip: StringName, commit: float, contact: float, hit_end: float, length: float, fraction := 0.0) -> float:
	if _move == null or _move.stance_clip != clip:
		return -1.0
	# Render between physics samples without advancing gameplay. The final
	# tick of a phase can be shorter than one step. Spread that remainder
	# over the tick rather than hitting the marker early and holding it.
	var step := Engine.time_scale / Engine.physics_ticks_per_second
	var remaining := _timer
	if _state == State.RECOVERY and clip != &"sweep":
		remaining -= _recovery_total * (1.0 - CHAIN_CANCEL_SHARE)
	var visual_timer := _timer - fraction * clampf(remaining, 0.0, step)
	match _state:
		State.WINDUP:
			return lerpf(0.0, commit, 1.0 - visual_timer / _windup_total)
		State.STRIKE:
			var t := 1.0 - visual_timer / _strike_total
			if t < STRIKE_CONTACT_START:
				return lerpf(commit, contact, t / STRIKE_CONTACT_START)
			return lerpf(contact, hit_end, inverse_lerp(STRIKE_CONTACT_START, 1.0, t))
		State.RECOVERY:
			var share := 1.0 if clip == &"sweep" else CHAIN_CANCEL_SHARE
			return lerpf(hit_end, length, minf(1.0, (1.0 - visual_timer / _recovery_total) / share))
	return -1.0

## Moveset chains are for one melee weapon in the main hand.
func uses_moveset() -> bool:
	var weapon := _player.get_attack_weapon()
	return weapon != null and not weapon.is_ranged and weapon.weapon_type != "Wand" \
			and _player.dual_wield_kind() != "melee"

func _moveset() -> MeleeMoveset:
	var weapon := _player.get_attack_weapon()
	return _player.weapon_stance.moveset_for(weapon) if weapon else null

func is_idle() -> bool:
	return _state == State.IDLE

## In a swing's windup or strike: too late to parry out of it.
func is_committed() -> bool:
	return _state == State.WINDUP or _state == State.STRIKE

func get_move_speed_multiplier() -> float:
	return ATTACKING_MOVE_SPEED_MULTIPLIER if _state != State.IDLE else 1.0

## LMB tap.
func try_light_jab() -> void:
	_try_combo_attack(AttackType.JAB)

## LMB held 0.6s+, then released.
func try_standard_thrust() -> void:
	_try_combo_attack(AttackType.THRUST)

func _try_combo_attack(type: AttackType) -> void:
	if _player.is_dashing():
		return
	if _state == State.RECOVERY and _stance_release.is_empty():
		_queued_attack = type
		return
	if _state != State.IDLE or _player.get_active_weapon() == null:
		return
	_combo_step = (_combo_step + 1) % _combo_hits() if _combo_idle <= COMBO_WINDOW else 0
	_strike_hands = DUAL_COMBO_HANDS[_combo_step] if _player.dual_wield_kind() == "melee" else Strike.MAIN
	_ensure_hitbox_connected()
	_attack_type = type
	_move = null
	_enter_windup()

## Tap LMB: a Riposte on a reeling enemy up close or a Backstab from behind,
## else the next light in the chain (old jab without a moveset). held: how
## long the button was down.
func try_light(held: float = 0.0) -> void:
	if _try_riposte(held) or _try_backstab():
		return
	if uses_moveset():
		_try_chain(Chain.LIGHT)
	else:
		try_light_jab()

## Hold LMB: the next heavy in the chain (old thrust without a moveset).
func try_heavy() -> void:
	if uses_moveset():
		_try_chain(Chain.HEAVY)
	else:
		try_standard_thrust()

## LMB in the RMB stance: the next attack of the stance's own chain.
func try_stance_attack() -> void:
	if not _try_riposte() and not _try_backstab():
		_try_chain(Chain.STANCE)

## The stance chain starts over each time RMB is held again.
func reset_stance_chain() -> void:
	_next[Chain.STANCE] = 0

## Called on any successful parry: opens the follow-up window.
func note_parry() -> void:
	_followup_until_msec = Time.get_ticks_msec() + int(PARRY_FOLLOWUP * 1000.0)

## Which chain (Chain) and step the current or last swing played.
func chain_step() -> Array:
	return [_chain, _step]

func _try_chain(chain: int) -> void:
	if _player.is_dashing():
		return
	# A press any time during a chain swing is remembered for the next one.
	if _state != State.IDLE and _move != null and _stance_release.is_empty():
		_queued_chain = chain
		return
	if _state != State.IDLE or _player.get_active_weapon() == null:
		return
	var moveset := _moveset()
	if moveset == null:
		return
	var list: Array[MeleeMove] = moveset.light
	match chain:
		Chain.HEAVY:
			list = moveset.heavy
		Chain.STANCE:
			if moveset.stance == null:
				return
			list = moveset.stance.chain
	if list.is_empty():
		return
	var chained := _combo_idle <= CHAIN_WINDOW
	if not chained:
		_next[Chain.LIGHT] = 0
		_next[Chain.HEAVY] = 0
	var i: int = _next[chain] % list.size()
	_next[chain] = (i + 1) % list.size()
	if chain == Chain.HEAVY:
		_next[Chain.LIGHT] = moveset.light_after_heavy % maxi(moveset.light.size(), 1)
	elif chain == Chain.LIGHT:
		_next[Chain.HEAVY] = 0
	_chain = chain
	_step = i
	_move = list[i]
	_combo_step = 0
	_strike_hands = Strike.MAIN
	_attack_type = AttackType.JAB if chain == Chain.LIGHT else AttackType.THRUST
	_followup = Time.get_ticks_msec() < _followup_until_msec
	_followup_until_msec = 0
	_ensure_hitbox_connected()
	_enter_windup()

func _combo_hits() -> int:
	return DUAL_COMBO_HITS if _player.dual_wield_kind() == "melee" else COMBO_HITS

## Which hand(s) the current swing uses (Strike).
func get_strike_hands() -> int:
	return _strike_hands

## Mixed pair with a gun in the main hand: the Offhand Attack key swings the
## offhand blade.
func try_offhand_swing() -> void:
	if _state != State.IDLE or _player.get_offhand_weapon() == null:
		return
	_ensure_hitbox_connected()
	_attack_type = AttackType.THRUST
	_combo_idle = INF
	_combo_step = 0
	_strike_hands = Strike.OFF
	_move = null
	_enter_windup()

func is_combo_finisher() -> bool:
	return _combo_step == _combo_hits() - 1 and _attack_type != AttackType.CHARGED and _stance_release.is_empty()

## Stance + LMB: the weapon family's charged clip. Dagger also lunges
## (Player.try_special_dash()) when its dash is ready.
func try_charged_thrust() -> void:
	if _state != State.IDLE:
		return
	var weapon := _player.get_attack_weapon()
	if weapon == null:
		return
	if weapon.weapon_type == "Dagger":
		var forward := -_player.camera.global_transform.basis.z
		forward.y = 0.0
		if forward.length() > 0.01:
			_player.try_special_dash(forward.normalized())
	_strike_hands = Strike.MAIN
	_ensure_hitbox_connected()
	_attack_type = AttackType.CHARGED
	_move = null
	_combo_idle = INF
	_enter_windup()

## The blade's own Area3D is only used for the headshot check now; swing
## hits come from _sweep_strike().
func _ensure_hitbox_connected() -> void:
	if _hitbox != null:
		return
	_hitbox = _player.attack_hitbox
	if _hitbox:
		_hitbox.monitoring = false

func _physics_process(delta: float) -> void:
	match _state:
		State.WINDUP:
			_timer -= delta
			if _timer <= 0.0:
				_enter_strike()
		State.STRIKE:
			_timer -= delta
			if _timer <= _strike_total * (1.0 - STRIKE_CONTACT_START) and not _stance_release.has("on_contact"):
				_sweep_strike()
			if _timer <= 0.0:
				_end_strike()
		State.RECOVERY:
			_timer -= delta
			if _queued_chain >= 0 and _timer > 0.0 and _timer <= _recovery_total * (1.0 - CHAIN_CANCEL_SHARE):
				_timer = 0.0
			if _timer <= 0.0:
				_state = State.IDLE
				_player.attack_hand = Player.Hand.MAIN
				_combo_idle = 0.0 if _attack_type != AttackType.CHARGED and _stance_release.is_empty() else INF
				_attack_type = AttackType.THRUST
				_stance_release = {}
				_move = null
				if _queued_chain >= 0:
					var chain := _queued_chain
					_queued_chain = -1
					if chain != Chain.HEAVY and _try_riposte():
						pass
					elif chain != Chain.STANCE or _player.weapon_stance.melee_stance() != null:
						_try_chain(chain)
				elif _queued_attack >= 0:
					var queued := _queued_attack as AttackType
					_queued_attack = -1
					if queued != AttackType.JAB or not _try_riposte():
						_try_combo_attack(queued)
		State.IDLE:
			_combo_idle += delta

## Plays a charged stance attack (StanceAttack's release). The arm is
## already wound up from the charge, so the windup is short.
func release_stance_attack(params: Dictionary) -> void:
	if _state != State.IDLE or _player.get_active_weapon() == null:
		return
	_ensure_hitbox_connected()
	_attack_type = AttackType.CHARGED
	_move = null
	_stance_release = params
	_strike_hands = params.get("hands", Strike.MAIN)
	_enter_windup()

## Every live enemy within `radius` of `center` with a clear line from it.
func enemies_in_radius(center: Vector3, radius: float) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Enemy
		if enemy == null or not enemy.health.is_alive():
			continue
		var flat := enemy.global_position - center
		flat.y = 0.0
		if flat.length() - ENEMY_BODY_RADIUS > radius:
			continue
		if _has_line_of_sight(center + Vector3.UP * 0.5, enemy.global_position + Vector3(0, ENEMY_AIM_HEIGHT, 0), enemy):
			found.append(enemy)
	return found

## One hit outside any swing (Halberd Brace), with its own motion value and type.
func deal_stance_damage(target: Enemy, motion_mult: float, damage_type: Constants.DamageType) -> void:
	var saved_release := _stance_release
	var saved_type := _attack_type
	var saved_move := _move
	_stance_release = {"motion_mult": motion_mult, "damage_type": damage_type}
	_attack_type = AttackType.CHARGED
	_move = null
	_deal_damage(target, 1.0, true)
	_stance_release = saved_release
	_attack_type = saved_type
	_move = saved_move

## Deals the current swing's damage to each target; the first is primary.
func hit_targets(targets: Array[Enemy]) -> void:
	for i in targets.size():
		_deal_damage(targets[i], 1.0, i == 0)

## Section 12: Instinct -> "+1% Attack/Cast speed per point" divides the
## base duration rather than mutating windup_duration/etc. directly.
## Also applies WEAPON_TYPE_SWING_DURATION_MULT so windup/strike/recovery
## timers and PlayerArmRig's tween durations (_play_swing() passes these
## same effective values) stay perfectly in sync regardless of weapon.
func _effective_duration(base: float, minimum: float = 0.0) -> float:
	var mult := swing_mult(_player.get_attack_weapon())
	match _attack_type:
		AttackType.JAB:
			mult *= JAB_DURATION_MULTIPLIER
		AttackType.CHARGED:
			mult *= SPECIAL_DURATION_MULTIPLIER
		AttackType.THRUST:
			pass  # x1.0 - identical timing to the old, only attack type this project had before this brief
	return maxf(base * mult / _player.get_attack_speed_multiplier(), minimum)

## Felt heaviness of the current swing: drives hitstop, knockback, lunge, kick.
func _swing_weight() -> float:
	var weight: float = clampf(swing_mult(_player.get_attack_weapon()), 0.85, 1.8)
	match _attack_type:
		AttackType.JAB:
			weight *= 0.8
		AttackType.CHARGED:
			weight *= 1.4
	if is_combo_finisher():
		weight *= 1.25
	return weight

func _windup_time() -> float:
	if _stance_release.has("windup"):
		return _stance_release["windup"]
	if _move:
		return _effective_duration(windup_duration * _move.windup_mult, MIN_WINDUP)
	return _effective_duration(windup_duration, MIN_WINDUP) * (COMBO_FINISHER_WINDUP if is_combo_finisher() else 1.0)

func _strike_time() -> float:
	if _stance_release.has("strike"):
		return _stance_release["strike"]
	if _move:
		return _effective_duration(strike_duration * _move.strike_mult, MIN_STRIKE)
	return _effective_duration(strike_duration, MIN_STRIKE)

func _recovery_time() -> float:
	if _stance_release.has("recovery"):
		return _stance_release["recovery"]
	var mult := _move.recovery_mult if _move else 1.0
	return _effective_duration(recovery_duration * mult, MIN_RECOVERY) * _stance_release.get("recovery_mult", 1.0)

func _enter_windup() -> void:
	_broke_this_swing = null
	_state = State.WINDUP
	_player.attack_hand = Player.Hand.OFF if _strike_hands == Strike.OFF else Player.Hand.MAIN
	_swing_side = not _swing_side
	_timer = _windup_time()
	_windup_total = _timer
	_play_swing()
	_play_swing_sound()

## Weapon types by swing sound family. Anything unlisted (staves, casting
## foci) stays silent rather than borrowing a mismatched sound.
const SWING_BLADE_TYPES := ["Greatsword", "Claymore", "Greataxe", "Rapier", "Dagger", "Saber", "Katana", "Cutlass", "Shortsword", "Whip"]
const SWING_BLUNT_TYPES := ["Mace", "Maul", "War Pick", "Pressure Fist", "Gauntlet"]
const SWING_PIERCE_TYPES := ["Spear", "Halberd", "Shock Lance"]

func _play_swing_sound() -> void:
	var weapon := _player.get_attack_weapon()
	if weapon == null:
		return
	var snd: AudioStream
	if SWING_BLADE_TYPES.has(weapon.weapon_type):
		snd = SoundLib.pick_random(SoundLib.library.swing_blade)
	elif SWING_BLUNT_TYPES.has(weapon.weapon_type):
		snd = SoundLib.pick_random(SoundLib.library.swing_blunt)
	elif SWING_PIERCE_TYPES.has(weapon.weapon_type):
		snd = SoundLib.pick_random(SoundLib.library.swing_pierce)
	AudioManager.play_at(snd, _player.global_position)

func _enter_strike() -> void:
	_state = State.STRIKE
	_strike_total = _strike_time()
	_timer = _strike_total
	_hit_this_swing = {}
	if _hitbox:
		_hitbox.monitoring = true
	var weight := _swing_weight()
	_assist_aim()
	if _move and _move.glances:
		var wall := _glance_point()
		if wall != Vector3.INF:
			_glance(wall)
			return
	_kick_camera(Vector3(-0.5, _swing_yaw(), 0.0) * SWING_KICK * weight)
	var forward := -_player.camera.global_transform.basis.z
	forward.y = 0.0
	if forward.length() > 0.01 and not _stance_release.has("no_step"):
		_player.apply_impulse(forward.normalized() * LUNGE_PER_WEIGHT * weight)
	if _stance_release.has("on_contact"):
		(_stance_release["on_contact"] as Callable).call()
	if _player.ability_cast:
		_player.ability_cast.on_melee_swing()
	_strike_breakables()

## Where scenery blocks a horizontal cut on the side it comes from (a ray
## GLANCE_PROBE_DEG off centre, at chest height), or Vector3.INF.
func _glance_point() -> Vector3:
	var cam := _player.camera
	var side := -1.0 if _move.side < 0 else 1.0
	var forward := -cam.global_transform.basis.z
	forward.y = 0.0
	if forward.length() < 0.01:
		return Vector3.INF
	var dir := forward.normalized().rotated(Vector3.UP, -side * deg_to_rad(GLANCE_PROBE_DEG))
	var from := cam.global_position + Vector3.DOWN * 0.25
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * GLANCE_PROBE, 1, [_player.get_rid()])
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or not (hit["collider"] is StaticBody3D):
		return Vector3.INF
	return hit["position"]

## The cut bounces off the wall: no hits, a jolt, a shorter recovery.
func _glance(point: Vector3) -> void:
	if _hitbox:
		_hitbox.monitoring = false
	AudioManager.play_at(SoundLib.pick_random(SoundLib.library.impact_stone), point, -3.0)
	if _player.arm_rig:
		_player.arm_rig.play_glance()
	_kick_camera(Vector3(0.6, -_swing_yaw(), 0.0) * SWING_KICK)
	_state = State.RECOVERY
	_timer = _recovery_time() * GLANCE_RECOVERY_SHARE
	_recovery_total = _timer

## A swing that meets a CrackedWall within reach knocks at it; one that
## sweeps a LootBarrel (in reach and inside the swing's arc) breaks it, and
## a Critter dies.
func _strike_breakables() -> void:
	var origin := _player.camera.global_position
	var forward := -_player.camera.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(origin, origin + forward * float(get_swing_shape()["reach"]), 1)
	query.exclude = [_player.get_rid()]
	var wall := _player.get_world_3d().direct_space_state.intersect_ray(query).get("collider") as CrackedWall
	if wall:
		wall.strike()
	var shape := get_swing_shape()
	Critter.harm_arc(get_tree(), origin, forward, float(shape["reach"]), float(shape["half_angle"]))
	var flat_forward := Vector3(forward.x, 0.0, forward.z).normalized()
	for node in get_tree().get_nodes_in_group("loot_barrel"):
		var barrel := node as LootBarrel
		var to := barrel.global_position - origin
		to.y = 0.0
		if to.length() - LootBarrel.RADIUS > float(shape["reach"]):
			continue
		var slack := rad_to_deg(atan2(LootBarrel.RADIUS, maxf(to.length(), 0.1)))
		if to.length() > 0.05 and rad_to_deg(flat_forward.angle_to(to.normalized())) > float(shape["half_angle"]) + slack:
			continue
		barrel.strike()

func _end_strike() -> void:
	if _hitbox:
		_hitbox.monitoring = false
	_enter_recovery()

func _enter_recovery() -> void:
	_state = State.RECOVERY
	_timer = _recovery_time()
	_recovery_total = _timer

## The viewmodel picks the clip for the weapon's family; these timings keep
## its strike pose landing exactly when the hit sweep turns on.
func _play_swing() -> void:
	var rig := _player.arm_rig
	if rig == null:
		return
	var kind: PlayerArmRig.Attack = PlayerArmRig.Attack.HEAVY
	match _attack_type:
		AttackType.JAB:
			kind = PlayerArmRig.Attack.LIGHT
		AttackType.CHARGED:
			kind = PlayerArmRig.Attack.CHARGED
	if is_combo_finisher():
		kind = PlayerArmRig.Attack.CHARGED
	if _move:
		rig.play_move(_move, kind, _windup_time(), _strike_time(), _recovery_time())
		return
	var backswing := _combo_step == 1 and _stance_release.is_empty() and _attack_type != AttackType.CHARGED and _strike_hands == Strike.MAIN
	rig.play_attack(_stance_release.get("kind", kind), _windup_time(), _strike_time(), _recovery_time(), backswing, _strike_hands)

## Which way the camera leans on a strike: alternates, so successive swings rock side to side.
func _swing_yaw() -> float:
	return 1.0 if _swing_side else -1.0

func _kick_camera(amount: Vector3) -> void:
	var sway: CameraSway = _player.camera.get_node_or_null("CameraSway") if _player.camera else null
	if sway:
		sway.kick(amount)

func _assist_aim() -> void:
	var forward := -_player.global_transform.basis.z
	var reach: float = get_swing_shape()["reach"] + ASSIST_EXTRA_REACH
	var best: Enemy = null
	var best_angle := deg_to_rad(ASSIST_CONE_DEG)
	for e in enemies_in_radius(_player.global_position, reach):
		var to := e.global_position - _player.global_position
		to.y = 0.0
		var angle := absf(forward.signed_angle_to(to, Vector3.UP))
		if to.length() > 0.01 and angle < best_angle:
			best = e
			best_angle = angle
	if best == null:
		return
	var to_best := best.global_position - _player.global_position
	var turn := clampf(forward.signed_angle_to(Vector3(to_best.x, 0.0, to_best.z), Vector3.UP), -deg_to_rad(ASSIST_MAX_DEG), deg_to_rad(ASSIST_MAX_DEG))
	create_tween().tween_property(_player, "rotation:y", _player.rotation.y + turn, 0.06)

func get_swing_shape() -> Dictionary:
	var weapon := _player.get_attack_weapon()
	var family: String = WEAPON_SWING_FAMILY.get(weapon.weapon_type, DEFAULT_SWING_FAMILY) if weapon else DEFAULT_SWING_FAMILY
	if _stance_release.has("shape"):
		return _stance_release["shape"]
	var shape: Dictionary = SWING_SHAPES[family].duplicate()
	if _attack_type == AttackType.CHARGED:
		shape["reach"] += CHARGED_REACH_BONUS
		shape["half_angle"] += CHARGED_ANGLE_BONUS
		shape["splash"] = CHARGED_SPLASH
		shape["max_targets"] += 2
	shape["reach"] += WeaponRecipe.reach_add(weapon)
	if _move:
		shape = _move.shaped(shape)
	return shape

## Every physics frame of Strike: enemies inside the weapon's arc, in clear
## line of sight, not yet hit this swing. The one nearest the crosshair is
## the primary target; the rest take the splash share.
func _sweep_strike() -> void:
	var shape := get_swing_shape()
	if _hit_this_swing.size() >= int(shape["max_targets"]):
		return
	var origin := _player.camera.global_position
	var forward := -_player.camera.global_transform.basis.z
	var flat_forward := Vector3(forward.x, 0.0, forward.z).normalized()
	var candidates: Array = []
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Enemy
		if enemy == null or _hit_this_swing.has(enemy.get_instance_id()) or not enemy.health.is_alive():
			continue
		var mark := enemy.melee_mark(origin)
		var aim_point: Vector3 = mark["point"]
		var body_radius: float = mark["radius"]
		var to_enemy := aim_point - origin
		var flat := Vector3(to_enemy.x, 0.0, to_enemy.z)
		if flat.length() - body_radius > float(shape["reach"]):
			continue
		var yaw_angle := rad_to_deg(flat_forward.angle_to(flat.normalized())) if flat.length() > 0.05 else 0.0
		# Up close the body fills more of the view, so widen the arc by its radius.
		var radius_slack := rad_to_deg(atan2(body_radius, maxf(flat.length(), 0.1)))
		if yaw_angle > float(shape["half_angle"]) + radius_slack:
			continue
		var pitch := rad_to_deg(atan2(to_enemy.y, maxf(flat.length(), 0.1)))
		if absf(pitch) > SWING_VERTICAL_HALF_ANGLE + radius_slack:
			continue
		if not _has_line_of_sight(origin, aim_point, enemy):
			continue
		candidates.append({"enemy": enemy, "angle": yaw_angle})
	candidates.sort_custom(func(a, b): return a["angle"] < b["angle"])
	for entry in candidates:
		if _hit_this_swing.size() >= int(shape["max_targets"]):
			break
		var is_primary := _hit_this_swing.is_empty()
		_hit_this_swing[entry["enemy"].get_instance_id()] = true
		_deal_damage(entry["enemy"], 1.0 if is_primary else float(shape["splash"]), is_primary)

func _has_line_of_sight(from: Vector3, to: Vector3, target: Enemy) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	query.exclude = [_player.get_rid(), target.get_rid()]
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or not (hit["collider"] is StaticBody3D)

func _effective_motion_value(weapon: Weapon) -> float:
	return WEAPON_TYPE_MOTION_VALUE.get(weapon.weapon_type, base_motion_value)

## The attack type's multiplier on the weapon's motion value.
func _attack_type_motion_multiplier() -> float:
	match _attack_type:
		AttackType.JAB:
			return JAB_MOTION_VALUE_MULTIPLIER
		AttackType.CHARGED:
			return _stance_release.get("motion_mult", SPECIAL_MOTION_VALUE_MULTIPLIER)
		_:
			return THRUST_MOTION_VALUE_MULTIPLIER

## Both-blade strikes (the dual combo finisher, Flurry's cross-cut) hit once
## with each weapon.
func _deal_damage(target: Enemy, damage_scale: float = 1.0, is_primary: bool = true) -> void:
	_deal_damage_once(target, damage_scale, is_primary)
	if _strike_hands == Strike.BOTH and _player.is_dual_wielding() and is_instance_valid(target) and target.health.is_alive() and not _player.is_in_visceral():
		_player.attack_hand = Player.Hand.OFF
		_deal_damage_once(target, damage_scale, false)
		_player.attack_hand = Player.Hand.MAIN

func _deal_damage_once(target: Enemy, damage_scale: float = 1.0, is_primary: bool = true) -> void:
	var weapon: Weapon = _player.get_attack_weapon()
	var damage_type := weapon.get_damage_type()
	damage_type = _stance_release.get("damage_type", damage_type)
	var motion_value := _effective_motion_value(weapon) * _attack_type_motion_multiplier()
	if _move:
		motion_value *= _move.motion_mult * (PARRY_FOLLOWUP_MULT if _followup else 1.0)

	# Headshot: the crosshair is on the target's head. It always crits.
	var is_critical_spot := is_primary and target.is_critical_spot_aimed(_player.camera.global_position, -_player.camera.global_transform.basis.z)
	var hit := weapon.roll_damage(motion_value, _player.stat_sheet, is_critical_spot)
	var final_damage: float = hit["final_damage"] * damage_scale
	var is_critical: bool = hit["is_critical"]

	# Counter: the target was mid-attack when this swing landed.
	var is_counter := _target_is_attacking(target)
	if is_counter:
		final_damage *= COUNTER_DAMAGE_MULTIPLIER
	if is_combo_finisher():
		final_damage *= COMBO_FINISHER_DAMAGE
	if _player.perk_effects:
		final_damage *= _player.perk_effects.melee_multiplier(_attack_type != AttackType.JAB)

	if is_critical_spot:
		var cam := _player.camera.global_transform
		final_damage *= target.weak_spot_multiplier(target.body_hit_point(cam.origin, -cam.basis.z), cam.origin, -cam.basis.z)

	if not target.take_damage(final_damage, damage_type, false, true, false, _stance_release.get("ignore_armor", false) or (_move != null and _move.ignore_armor)):
		return  # dodged - no stance damage, riders, or hit feedback
	# An ordinary hit uses the opening up, unless this very swing made it.
	var was_reeling := target.is_reeling()
	if was_reeling and target != _broke_this_swing:
		target.composure.close_riposte()
	AudioManager.play_at(SoundLib.pick_random(SoundLib.library.hit_flesh), target.global_position, -2.0)
	var eye := _player.camera.global_position
	var wound := target.body_hit_point(eye, -_player.camera.global_transform.basis.z)
	var through := wound - eye
	through.y *= 0.3
	BloodFx.hit(target, through.normalized() if through.length() > 0.01 else _blow_direction(target), _swing_weight() * damage_scale * (1.5 if is_critical or is_critical_spot else 1.0), not target.health.is_alive(), wound)
	if is_critical:
		AudioManager.play_at(SoundLib.pick_random(SoundLib.library.hit_critical), target.global_position, -4.0)
	if target.stance:
		target.stance.apply_attack_stance_damage(final_damage * (_move.stance_damage_mult if _move else 1.0), damage_type)
		if target.is_reeling() and not was_reeling:
			_broke_this_swing = target
	DamageMeter.label = (_player.get_active_weapon().display_name if _player.get_active_weapon() else "Unarmed")
	EventBus.damage_dealt.emit(_player, target, final_damage, damage_type, false, is_critical)
	target.status_effects.roll_gear_ailments(_player, final_damage, damage_type)
	if _player.gear_effects:
		_player.gear_effects.note_melee_hit()
	EventBus.melee_attack_executed.emit(_player, final_damage, damage_type, motion_value)
	if _player.perk_effects:
		_player.perk_effects.on_melee_hit(target, _attack_type != AttackType.JAB)
	EventBus.hit_landed.emit(is_critical, is_critical_spot, not target.health.is_alive())
	if is_counter:
		EventBus.counter_hit.emit(_player, target)
	if _stance_release.has("on_hit"):
		(_stance_release["on_hit"] as Callable).call(target, final_damage)

	_react_to_hit(target, damage_scale)
	if not target.health.is_alive():
		_shove_corpse(target, damage_scale)
	elif (is_combo_finisher() or _attack_type == AttackType.CHARGED) and target.is_rank_and_file():
		target.stagger()
	if is_primary:
		_trigger_hit_feedback(false, is_critical or is_critical_spot, not target.health.is_alive())

## The enemy under the crosshair, in reach and reeling, or null.
func riposte_target() -> Enemy:
	return _find_visceral(can_riposte)

func can_riposte(target: Enemy) -> bool:
	return target != null and target.health.is_alive() and _player.parry_handler.can_riposte(target) and lined_up_for_visceral(target)

## Presses that began before the enemy reeled, or this soon after (seconds),
## were meant as attacks, and stay attacks.
const RIPOSTE_PRESS_LEAD := 0.05

## Starts a Riposte if one is there to take. Only from a standstill: the
## weapon has to be free, not mid-swing.
func _try_riposte(held: float = 0.0) -> bool:
	if _state != State.IDLE or _player.is_dashing() or _player.is_in_visceral():
		return false
	var target := riposte_target()
	if target == null or target.composure.opening_age() < held + RIPOSTE_PRESS_LEAD:
		return false
	target.composure.close_riposte()
	_start_visceral_press(target)
	return true

## Starts a Backstab if one is there to take: a fresh press only, never a
## remembered one, so a combo that ends up behind an enemy stays a combo.
func _try_backstab() -> bool:
	if _state != State.IDLE or _player.is_dashing() or _player.is_in_visceral():
		return false
	var target := _find_visceral(can_backstab)
	if target == null:
		return false
	_start_visceral_press(target)
	return true

## Clears whatever swing came before and begins the visceral.
func _start_visceral_press(target: Enemy) -> void:
	_attack_type = AttackType.THRUST
	_move = null
	_stance_release = {}
	_strike_hands = Strike.MAIN
	_combo_step = 0
	_combo_idle = INF
	_followup_until_msec = 0
	_player.attack_hand = Player.Hand.MAIN
	var weapon := _player.get_active_weapon()
	_begin_visceral(target, weapon, _effective_motion_value(weapon), weapon.get_damage_type())

## An enemy starts to reel: attacks remembered from before it are dropped, so
## they neither spend the opening nor turn into the Riposte.
func _on_riposte_opened(_target: Node) -> void:
	_queued_attack = -1
	_queued_chain = -1

## Locks both into the visceral (Player.start_visceral()); the damage, blood
## and hit-stop land when the weapon rips out.
func _begin_visceral(target: Enemy, weapon: Weapon, motion_value: float, damage_type: Constants.DamageType) -> void:
	var dir := _blow_direction(target)
	_state = State.RECOVERY
	_timer = Player.VISCERAL_LOCK
	_recovery_total = _timer
	_queued_attack = -1
	_queued_chain = -1
	if _hitbox:
		_hitbox.monitoring = false
	_player.start_visceral(target, func() -> void:
		if not is_instance_valid(target) or not target.health.is_alive():
			return
		_player.parry_handler.execute_riposte(target, weapon, motion_value, damage_type)
		# Crossguard: the offhand blade follows the main one in.
		if _two_blade_riposte() and target.health.is_alive():
			var off := _player.get_offhand_weapon()
			_player.parry_handler.execute_riposte(target, off, _effective_motion_value(off) * _attack_type_motion_multiplier(), off.get_damage_type())
		var killed := not target.health.is_alive()
		BloodFx.visceral(target, dir)
		AudioManager.play_at(SoundLib.library.riposte, target.global_position)
		if killed:
			_shove_corpse(target, 1.5)
		else:
			target.interrupt_attack()  # reels from the rip-out
		_trigger_hit_feedback(true, false, killed)
		EventBus.hit_landed.emit(true, false, killed))

## Dual-wielding melee on the Crossguard page: ripostes strike with both blades.
func _two_blade_riposte() -> bool:
	if _player.dual_wield_kind() != "melee" or _player.weapon_stance.active_page != WeaponStance.StancePage.A:
		return false
	var b := StanceInfo.behavior_for(_player.get_active_weapon(), 0, true) as MeleeStanceBehavior
	return b != null and b.riposte_both_blades

func _shove_corpse(target: Enemy, scale: float) -> void:
	target.apply_knockback(_blow_direction(target) * KILL_SHOVE * clampf(scale, 0.5, 1.5) + Vector3.UP * 2.5)

## A dash drops the swing at any point (windup, strike or recovery): the
## hit sweep stops and remembered attacks are cleared, so a dash never carries
## a live blade along it. Stance releases (lunges, flurries) play out.
func cancel_attack() -> void:
	if _state == State.IDLE or _player.is_in_visceral() or not _stance_release.is_empty():
		cancel_recovery()
		return
	if _hitbox:
		_hitbox.monitoring = false
	_state = State.IDLE
	_timer = 0.0
	_queued_attack = -1
	_queued_chain = -1
	_move = null
	_attack_type = AttackType.THRUST
	_player.attack_hand = Player.Hand.MAIN
	_combo_idle = 0.0
	if _player.arm_rig:
		_player.arm_rig.cancel_swing()

## A dash cuts a swing's follow-through short.
func cancel_recovery() -> void:
	if _state == State.RECOVERY and not _player.is_in_visceral():
		_timer = 0.0
		_queued_attack = -1
		_queued_chain = -1

func _blow_direction(target: Enemy) -> Vector3:
	var dir := target.global_position - _player.global_position
	dir.y = 0.0
	return dir.normalized() if dir.length() > 0.01 else -_player.global_transform.basis.z

func _react_to_hit(target: Enemy, scale: float) -> void:
	target.flash_hit()
	if _stance_release.has("no_push"):
		return
	var push := target.global_position - _player.global_position
	push.y = 0.0
	if push.length() > 0.01:
		var dir := push.normalized()
		if _move and _move.side != 0:
			# The blade carries them the way it moved.
			var right := _player.camera.global_transform.basis.x
			right.y = 0.0
			var sweep := right.normalized() * (1.0 if _move.side < 0 else -1.0)
			dir = (dir + sweep * SIDE_PUSH_SHARE).normalized()
		target.apply_knockback(dir * KNOCKBACK_PER_WEIGHT * _swing_weight() * scale)
	if _move and _move.lift > 0.0 and target.is_rank_and_file() and target.health.is_alive():
		target.apply_knockback(Vector3.UP * _move.lift * clampf(scale, 0.5, 1.0))

## A Riposte needs the target reeling (parried or Composure-broken); a
## Backstab, a rank-and-file enemy with its back to you. Both
## need the target lined up (lined_up_for_visceral()).
func can_visceral(target: Enemy) -> bool:
	return can_riposte(target) or can_backstab(target)

## Never on a reeling enemy: there a tap ripostes and anything else is a hit.
func can_backstab(target: Enemy) -> bool:
	return target != null and target.health.is_alive() and target.is_rank_and_file() and not target.is_reeling() \
			and target.is_behind(_player.global_position) and lined_up_for_visceral(target)

## Close (VISCERAL_REACH past the body) and with the crosshair on the body
## (VISCERAL_AIM_DEG either side of it).
const VISCERAL_REACH := 1.5
const VISCERAL_AIM_DEG := 6.0

func lined_up_for_visceral(target: Enemy) -> bool:
	var origin := _player.camera.global_position
	var forward := -_player.camera.global_transform.basis.z
	var to := target.global_position + Vector3(0, ENEMY_AIM_HEIGHT, 0) - origin
	var flat := Vector3(to.x, 0.0, to.z)
	if flat.length() - ENEMY_BODY_RADIUS > VISCERAL_REACH:
		return false
	var flat_forward := Vector3(forward.x, 0.0, forward.z).normalized()
	if flat.length() < 0.05:
		return true
	var body_deg := rad_to_deg(atan2(ENEMY_BODY_RADIUS * 0.6, flat.length()))
	return rad_to_deg(flat_forward.angle_to(flat.normalized())) <= VISCERAL_AIM_DEG + body_deg

## The enemy a visceral would land on right now, for the crosshair's cue.
func visceral_target() -> Enemy:
	return _find_visceral(can_visceral)

func _find_visceral(test: Callable) -> Enemy:
	var weapon := _player.get_active_weapon()
	if _player.parry_handler == null or weapon == null or weapon.is_ranged or weapon.is_conduit:
		return null
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Enemy
		if enemy and test.call(enemy):
			return enemy
	return null

## True if target's own melee or ranged attack component is mid-swing
## (Windup/Telegraph through Strike) - "mid attack animation" per the
## user's own wording, not just the instant its hitbox is live.
func _target_is_attacking(target: Enemy) -> bool:
	var melee: Node = target.get_node_or_null("MeleeAttack")
	if melee and melee.has_method("is_attacking") and melee.is_attacking():
		return true
	var ranged: Node = target.get_node_or_null("RangedAttack")
	return ranged != null and ranged.has_method("is_attacking") and ranged.is_attacking()

func _trigger_hit_feedback(big: bool = false, critical: bool = false, killed: bool = false) -> void:
	var weight := _swing_weight() * (_move.impact if _move else 1.0)
	var duration := hitstop_duration * weight
	if critical:
		duration *= HITSTOP_CRIT_MULT
	if killed:
		duration *= HITSTOP_KILL_MULT
	if big:
		duration = hitstop_duration * 3.0
	hitstop(duration, hitstop_time_scale * 0.5 if big else hitstop_time_scale)

	_kick_camera(Vector3(-HIT_KICK_PITCH, _swing_yaw() * HIT_KICK_YAW, randf_range(-0.5, 0.5) * HIT_KICK_YAW) * weight * (2.0 if big else 1.0))

	var camera := _player.camera
	if camera == null:
		return
	var strength := shake_strength * (3.0 if big else weight)
	var offset := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), 0.0) * strength
	_camera_impact(camera, offset)

func _camera_impact(camera: Camera3D, offset: Vector3) -> void:
	# A cleave can hit several targets while the previous kick is returning.
	# Retarget from the current position and keep the original rest point.
	if _impact_tween and _impact_tween.is_valid():
		_impact_tween.kill()
	else:
		_impact_origin = camera.position
	_impact_tween = create_tween()
	_impact_tween.tween_property(camera, "position", _impact_origin + offset, shake_duration * 0.3).set_trans(Tween.TRANS_SINE)
	_impact_tween.tween_property(camera, "position", _impact_origin, shake_duration * 0.7).set_trans(Tween.TRANS_SINE)

func hitstop(duration: float, time_scale: float = hitstop_time_scale) -> void:
	Engine.time_scale = time_scale
	_active_hitstops += 1
	get_tree().create_timer(duration, true, false, true).timeout.connect(_end_hitstop)

## Overlapping hitstops (a kill right after a hit) end with the last one.
func _end_hitstop() -> void:
	_active_hitstops -= 1
	if _active_hitstops <= 0:
		_active_hitstops = 0
		Engine.time_scale = 1.0

