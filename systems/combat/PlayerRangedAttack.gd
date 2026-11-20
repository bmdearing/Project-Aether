extends Node
class_name PlayerRangedAttack
## Ranged attack: spawns Projectile.tscn instances moving forward from
## WeaponSocket. No windup/strike states like PlayerMeleeAttack - hit
## registration is still a single instant fire-and-cooldown.
## _play_fire_animation() layers a purely cosmetic recoil clip on
## PlayerArmRig on top of that, via the same play_attack()
## PlayerMeleeAttack itself uses - it doesn't gate or delay the shot.
##
## Implementation Brief v4.2 adds magazines/reloading/fire modes/spread on
## top of that. Rules: the MAGAZINE gates firing (never the reserve - a
## loaded magazine fires until empty); reloading is what pulls from
## AmmoInventory. Arrows (Constants.AmmoType.ARROW) are infinite and bows
## have no magazine. The loaded count lives on the Weapon itself
## (Weapon.current_magazine), so swapping weapon sets neither refills nor
## loses it, and swapping never auto-reloads - it only cancels a reload in
## progress.

## Loaded at runtime: a preload here sits in a circular load with LootPickup and comes back empty.
var PROJECTILE_SCENE: PackedScene = load("res://entities/projectile/Projectile.tscn")

## Cosmetic fire reaction on the viewmodel; bows get a slower release.
const FIRE_WINDUP := 0.06
const FIRE_STRIKE := 0.06
const FIRE_RECOVERY := 0.16
const BOW_FIRE_DURATION_MULT := 1.6

const BASE_FIRE_COOLDOWN := 0.5
@export var fire_cooldown: float = BASE_FIRE_COOLDOWN
## Stands in for a "Basic Shot" skill's motion value - no skill/Tome
## system exists yet (Section 11: motion values live on skills).
@export var base_motion_value: float = 1.0
@export var projectile_speed: float = 25.0
## Bullets fly this much faster than arrows and bolts (same reach: shorter lifetime).
const BULLET_SPEED_MULTIPLIER := 2.0
## Fan spacing for a bow's additional arrows.
const EXTRA_ARROW_SPREAD_DEG := 5.0
## Arrows and bolts drop over distance (m/s^2); bullets fly straight.
const ARROW_GRAVITY := 5.0
const BOLT_GRAVITY := 2.5
## Grenade Launcher: its round lobs on a steeper arc, tipped up LAUNCHER_LIFT
## degrees so it lands near the crosshair at mid range, and bursts on impact
## over LAUNCHER_BLAST metres (increased Area of Effect widens it).
const LAUNCHER := "Grenade Launcher"
const LAUNCHER_GRAVITY := 9.0
const LAUNCHER_LIFT := 4.0
const LAUNCHER_SPEED := 28.0
const LAUNCHER_BLAST := 3.2
const LAUNCHER_SPIN := 7.0
## How far a hitscan shot reaches.
const HITSCAN_RANGE := 120.0

## Right-click-hold aim (WeaponStance) rewards firing with a flat damage
## bonus and halves the weapon's spread; the weapon's RangedStanceBehavior
## (Patch v3.4 table) adds its own mechanic on top - see _stance().
const AIMED_DAMAGE_MULTIPLIER := 1.4
const AIMED_SPREAD_MULTIPLIER := 0.5
const DRY_CLICK_COOLDOWN := 0.3

## Gun bash (gun_bash, V): a quick shove with the weapon. Low damage, a
## small knockback, and it cancels a reload in progress.
const BASH_COOLDOWN := 0.8
const BASH_REACH := 2.2
const BASH_HALF_ANGLE := 40.0
const BASH_MOTION_VALUE := 0.3
const BASH_KNOCKBACK := 4.0
const BASH_WINDUP := 0.08
const BASH_STRIKE := 0.08
const BASH_RECOVERY := 0.25

var _cooldown_remaining: float = 0.0
var _full_auto_timer: float = 0.0
var _cycle_timer: float = 0.0
var _is_cycling: bool = false
var _is_reloading: bool = false
var _reload_timer: float = 0.0
var _reload_weapon: Weapon
var _bash_cooldown: float = 0.0
var _player: Player

## Aim stance state (RangedStanceBehavior, see _stance()).
const RAIN_TARGET_RANGE := 40.0
const STAGGER_COMPOSURE_DAMAGE := 20.0
var _dump_remaining: int = 0
var _dump_timer: float = 0.0
var _aim_time: float = 0.0
var _brace_spent: bool = false
var _stagger_log: Dictionary = {}   # enemy instance id -> Array of hit msec
var _mark_bonus: float = 0.0
## Active Reload (Revolver): the timing zone of the reload in progress, as
## fractions of its duration; empty when this reload has no check.
const ACTIVE_RELOAD_ZONE_WIDTH := 0.2
const ACTIVE_RELOAD_PERFECT_WIDTH := 0.06
const ACTIVE_RELOAD_JAM := 0.5            # a miss adds this share of the reload
const ACTIVE_RELOAD_PERFECT_DAMAGE := 1.25
var _active_reload: Dictionary = {}
var _perfect_shots: int = 0
## Dual wielding (Player.is_dual_wielding): guns alternate shots, one reload
## refills both, and aiming is worse: this much extra spread (half while
## aiming), and aiming tightens spread less.
const DUAL_SPREAD_DEG := 4.0
const DUAL_AIMED_SPREAD_MULTIPLIER := 0.75
var _next_off := false

## The aim stance in effect, or null when not aiming / none designed.
func _stance() -> RangedStanceBehavior:
	if not _player.weapon_stance.is_active:
		return null
	return _player.weapon_stance.current_behavior as RangedStanceBehavior

## Marksman: how much the current aim has built up (1.0 = none).
func get_aim_multiplier() -> float:
	var st := _stance()
	if st == null or st.aim_ramp_time <= 0.0:
		return 1.0
	return lerpf(1.0, st.aim_ramp_max_multiplier, clampf(_aim_time / st.aim_ramp_time, 0.0, 1.0))

func _ready() -> void:
	_player = get_parent()
	EventBus.weapon_swapped.connect(_on_weapon_swapped)

## Bows (ARROW) and any weapon with magazine_size 0 have no magazine.
func _uses_magazine(weapon: Weapon) -> bool:
	return weapon.ammo_type != Constants.AmmoType.ARROW and weapon.magazine_size > 0

## The gun to fire next. Dual guns alternate, skipping an empty one; sets
## Player.attack_hand to match.
func _pick_gun() -> Weapon:
	var main: Weapon = _player.get_active_weapon()
	_player.attack_hand = Player.Hand.MAIN
	if _player.dual_wield_kind() != "guns":
		return main
	var off := _player.get_offhand_weapon()
	var first := off if _next_off else main
	var second := main if _next_off else off
	var pick := first if not _uses_magazine(first) or first.get_current_magazine() > 0 else second
	_player.attack_hand = Player.Hand.OFF if pick == off else Player.Hand.MAIN
	return pick

## The guns in hand: one, or both when dual wielding guns.
func get_guns() -> Array[Weapon]:
	var out: Array[Weapon] = []
	var main: Weapon = _player.get_active_weapon()
	if main and main.is_ranged:
		out.append(main)
	var off := _player.get_offhand_weapon()
	if off and off.is_ranged:
		out.append(off)
	return out

## What R reloads: the main gun, or a mixed pair's offhand gun.
func _reload_gun() -> Weapon:
	var guns := get_guns()
	return guns[0] if not guns.is_empty() else null

func _guns_empty() -> bool:
	return get_guns().all(func(g: Weapon) -> bool: return not _uses_magazine(g) or g.get_current_magazine() <= 0)

func _guns_full() -> bool:
	return get_guns().all(func(g: Weapon) -> bool: return not _uses_magazine(g) or g.get_current_magazine() >= g.magazine_size)

## Mixed pair: the Offhand Attack key fires the offhand gun.
func try_offhand_fire(aimed: bool = false) -> void:
	var off := _player.get_offhand_weapon()
	if off and off.is_ranged:
		try_attack(aimed, off)

## Rounds loaded in the active weapon, for the HUD. -1 when it has no magazine.
func get_current_magazine() -> int:
	var weapon: Weapon = _player.get_active_weapon()
	if weapon == null or not weapon.is_ranged or not _uses_magazine(weapon):
		return -1
	return weapon.get_current_magazine()

func is_reloading() -> bool:
	return _is_reloading

## 0-1 through the current reload (per-shell reloads: through filling the
## magazine), or -1 when not reloading. For the crosshair ring.
func get_reload_progress() -> float:
	if not _is_reloading or _reload_weapon == null:
		return -1.0
	var total: float = _active_reload.get("total", reload_duration(_reload_weapon))
	var step := clampf(1.0 - _reload_timer / maxf(total, 0.001), 0.0, 1.0)
	if not _reload_weapon.reload_per_shell:
		return step
	var size := maxi(_reload_weapon.magazine_size, 1)
	return clampf((_reload_weapon.get_current_magazine() + step) / float(size), 0.0, 1.0)

## Half-angle (degrees, sideways; half that up/down) shots scatter in right
## now, before extra arrows fan out. Matches _fire().
func spread_degrees(weapon: Weapon, aimed: bool) -> float:
	var spread := weapon.pellet_spread_degrees * (AIMED_SPREAD_MULTIPLIER if aimed else 1.0)
	if _player.is_dual_wielding():
		spread = weapon.pellet_spread_degrees * (DUAL_AIMED_SPREAD_MULTIPLIER if aimed else 1.0) + DUAL_SPREAD_DEG * (0.5 if aimed else 1.0)
	var st := _stance() if aimed else null
	if st:
		spread = spread * st.spread_multiplier + st.spread_add_degrees
	return spread

func _on_weapon_swapped(_player_node: Node) -> void:
	if _is_reloading and _reload_weapon:
		EventBus.reload_interrupted.emit(_reload_weapon)
	_is_reloading = false
	_is_cycling = false
	_cycle_timer = 0.0
	_reload_weapon = null
	_active_reload = {}
	_perfect_shots = 0

## Stops a reload in progress on this weapon (e.g. its magazine was filled
## another way). The HUD hides its RELOADING label via reload_interrupted.
func cancel_reload(weapon: Weapon) -> void:
	if not _is_reloading or _reload_weapon != weapon:
		return
	_is_reloading = false
	_reload_weapon = null
	EventBus.reload_interrupted.emit(weapon)

## forced: fire this weapon (the Offhand Attack key in a mixed pair).
func try_attack(aimed: bool = false, forced: Weapon = null) -> void:
	var weapon: Weapon = forced if forced else _pick_gun()
	if forced:
		_player.attack_hand = Player.Hand.OFF
	if weapon == null or not weapon.is_ranged:
		return
	if _is_cycling or _cooldown_remaining > 0.0:
		return
	if _is_reloading:
		# Pump shotgun: firing mid-reload stops the reload, if a shell is loaded.
		if weapon.fire_mode == Constants.FireMode.PUMP_ACTION and _uses_magazine(weapon) and weapon.get_current_magazine() > 0:
			interrupt_pump_reload()
		else:
			return
	if _uses_magazine(weapon) and weapon.get_current_magazine() <= 0:
		if AmmoInventory.get_reserve(weapon.ammo_type) > 0:
			_start_reload(_reload_gun() if _reload_gun() else weapon)
		else:
			_dry_click()
		return
	if weapon.fire_mode != Constants.FireMode.FULL_AUTO:
		_fire_one(weapon, aimed)  # FULL_AUTO fires from try_attack_held() instead
		var st := _stance() if aimed else null
		if st and st.dump_magazine and _uses_magazine(weapon) and _player.weapon_stance.is_ready(st):
			_player.weapon_stance.start_cooldown(st)
			_dump_remaining = weapon.get_current_magazine()
			_dump_timer = st.shot_interval

## Called every physics frame while the attack input is held.
func try_attack_held(aimed: bool = false) -> void:
	var weapon: Weapon = _pick_gun()
	if weapon == null or not weapon.is_ranged or weapon.fire_mode != Constants.FireMode.FULL_AUTO:
		return
	if _is_reloading or _is_cycling or _full_auto_timer > 0.0:
		return
	if _uses_magazine(weapon) and weapon.get_current_magazine() <= 0:
		return
	_fire_one(weapon, aimed)
	var interval := 1.0 / weapon.fire_rate if weapon.fire_rate > 0.0 else fire_cooldown
	var st := _stance() if aimed else null
	_full_auto_timer = interval / _player.get_attack_speed_multiplier(weapon) / (st.fire_rate_multiplier if st else 1.0)

func _dry_click() -> void:
	_cooldown_remaining = DRY_CLICK_COOLDOWN
	AudioManager.play_at(SoundLib.library.dry_click, _player.global_position)

func _fire_one(weapon: Weapon, aimed: bool) -> void:
	if _uses_magazine(weapon):
		weapon.current_magazine = weapon.get_current_magazine() - 1
	# Section 12: Instinct -> "+1% Attack/Cast speed per point" divides the base cooldown.
	var st := _stance() if aimed else null
	_cooldown_remaining = fire_cooldown / _player.get_attack_speed_multiplier(weapon) / (st.fire_rate_multiplier if st else 1.0)
	_fire(weapon, aimed)
	_player.ability_cast.on_ranged_shot()

	match weapon.fire_mode:
		Constants.FireMode.BOLT_ACTION, Constants.FireMode.LEVER_ACTION, \
		Constants.FireMode.SINGLE_ACTION, Constants.FireMode.PUMP_ACTION:
			if weapon.cycle_time > 0.0:
				_is_cycling = true
				_cycle_timer = weapon.cycle_time
		Constants.FireMode.SEMI_AUTO:
			var draw := weapon.get_draw_time()  # bows only - 0 for semi-auto guns
			if draw > 0.0:
				_is_cycling = true
				_cycle_timer = draw

	# Rapid Fire: a fixed shot interval replaces draw and cycling.
	if st and st.shot_interval > 0.0:
		_is_cycling = false
		_cycle_timer = 0.0
		_cooldown_remaining = st.shot_interval / _player.get_attack_speed_multiplier(weapon)
	# Revolvers fire as fast as the trigger is pulled: no cooldown or hammer cycle.
	if weapon.weapon_type == "Revolver":
		_cooldown_remaining = 0.0
		_is_cycling = false
		_cycle_timer = 0.0
	if _perfect_shots > 0:
		_perfect_shots -= 1

	_next_off = _player.attack_hand == Player.Hand.MAIN
	if _uses_magazine(weapon) and weapon.get_current_magazine() <= 0 and _guns_empty():
		_dump_remaining = 0
		_start_reload(weapon)
	EventBus.ammo_changed.emit(weapon.ammo_type, AmmoInventory.get_reserve(weapon.ammo_type))
	_player.attack_hand = Player.Hand.MAIN

func _start_reload(weapon: Weapon) -> void:
	if not _uses_magazine(weapon) or _is_reloading:
		return
	if AmmoInventory.get_reserve(weapon.ammo_type) <= 0:
		return
	_is_reloading = true
	_reload_weapon = weapon
	_reload_timer = reload_duration(weapon)
	_perfect_shots = 0
	_active_reload = {}
	if _has_active_reload(weapon):
		var start := randf_range(0.3, 0.75 - ACTIVE_RELOAD_ZONE_WIDTH)
		_active_reload = {"total": _reload_timer, "start": start, "perfect": start + ACTIVE_RELOAD_PERFECT_WIDTH, "end": start + ACTIVE_RELOAD_ZONE_WIDTH, "result": ""}
	EventBus.reload_started.emit(weapon)
	var snd: AudioStream
	match weapon.fire_mode:
		Constants.FireMode.PUMP_ACTION:
			snd = SoundLib.library.shotgun_reload_start
		Constants.FireMode.BOLT_ACTION:
			snd = SoundLib.library.bolt_cycle
		Constants.FireMode.LEVER_ACTION:
			snd = SoundLib.library.lever_cycle
		_:
			snd = SoundLib.get_reload_sound(weapon.ammo_type)
	AudioManager.play_at(snd, _player.global_position)

## One reload (or one shell, for per-shell reloads), sped up by reload_speed.
func reload_duration(weapon: Weapon) -> float:
	var base := weapon.cycle_time if weapon.reload_per_shell else weapon.reload_time
	return base / _player.get_reload_speed_multiplier()

func _finish_reload(weapon: Weapon) -> void:
	var needed := weapon.magazine_size - weapon.get_current_magazine()
	if weapon.reload_per_shell:
		# One shell per tick of cycle_time until full or the reserve runs out.
		if needed > 0 and AmmoInventory.consume(weapon.ammo_type, 1):
			weapon.current_magazine = weapon.get_current_magazine() + 1
			needed -= 1
			AudioManager.play_at(SoundLib.library.shotgun_shell_insert, _player.global_position)
		if needed <= 0 or AmmoInventory.get_reserve(weapon.ammo_type) <= 0:
			_end_reload(weapon)
			AudioManager.play_at(SoundLib.library.shotgun_reload_finish, _player.global_position)
		else:
			_reload_timer = reload_duration(weapon)
		EventBus.ammo_changed.emit(weapon.ammo_type, AmmoInventory.get_reserve(weapon.ammo_type))
		return
	var to_load := mini(needed, AmmoInventory.get_reserve(weapon.ammo_type))
	AmmoInventory.consume(weapon.ammo_type, to_load)
	weapon.current_magazine = weapon.get_current_magazine() + to_load
	# Dual guns: one reload refills both.
	for other in get_guns():
		if other != weapon and _uses_magazine(other) and not other.reload_per_shell:
			var more := mini(other.magazine_size - other.get_current_magazine(), AmmoInventory.get_reserve(other.ammo_type))
			AmmoInventory.consume(other.ammo_type, more)
			other.current_magazine = other.get_current_magazine() + more
	_end_reload(weapon)
	EventBus.ammo_changed.emit(weapon.ammo_type, AmmoInventory.get_reserve(weapon.ammo_type))

func _end_reload(weapon: Weapon) -> void:
	_is_reloading = false
	_reload_weapon = null
	_active_reload = {}
	EventBus.reload_finished.emit(weapon)

## R key.
func try_manual_reload() -> void:
	var weapon: Weapon = _reload_gun()
	if weapon == null or not weapon.is_ranged or not _uses_magazine(weapon):
		return
	if _is_reloading and not _active_reload.is_empty():
		_attempt_active_reload(weapon)
		return
	if _is_reloading or _guns_full():
		return
	_start_reload(weapon)

## Whether this weapon's reloads carry an Active Reload check.
func _has_active_reload(weapon: Weapon) -> bool:
	if weapon.reload_per_shell or _player.weapon_stance == null:
		return false
	var behavior := _player.weapon_stance._resolve_behavior(weapon) as RangedStanceBehavior
	return behavior != null and behavior.active_reload

## R during a checked reload: inside the zone finishes it now (its start is a
## Perfect, empowering the next cylinder); outside, the cylinder jams. One try.
func _attempt_active_reload(weapon: Weapon) -> void:
	if _active_reload["result"] != "":
		return
	var total: float = _active_reload["total"]
	var progress := 1.0 - _reload_timer / maxf(total, 0.001)
	if progress >= _active_reload["start"] and progress <= _active_reload["end"]:
		var perfect: bool = progress <= _active_reload["perfect"]
		_finish_reload(weapon)
		if perfect:
			_perfect_shots = 0
			for g in get_guns():
				_perfect_shots += g.magazine_size
		EventBus.active_reload_resolved.emit("perfect" if perfect else "good")
		return
	_active_reload["result"] = "jam"
	_reload_timer += total * ACTIVE_RELOAD_JAM
	_active_reload["total"] = total * (1.0 + ACTIVE_RELOAD_JAM)
	_active_reload["start"] = 2.0  # no second try
	_active_reload["end"] = 2.0
	AudioManager.play_at(SoundLib.library.dry_click, _player.global_position)
	EventBus.active_reload_resolved.emit("jam")

## The HUD's view of the current check: progress and zone as fractions of
## the reload, plus "jam" after a miss. Empty when no check is running.
func get_active_reload() -> Dictionary:
	if not _is_reloading or _active_reload.is_empty():
		return {}
	var total: float = _active_reload["total"]
	var view := _active_reload.duplicate()
	view["progress"] = clampf(1.0 - _reload_timer / maxf(total, 0.001), 0.0, 1.0)
	return view

## Rounds left that carry the Perfect reload bonus.
func get_perfect_shots() -> int:
	return _perfect_shots

## Pump shotgun only: stop a shell-by-shell reload so it can fire, if at
## least one shell is in.
func interrupt_pump_reload() -> void:
	if not _is_reloading:
		return
	var weapon: Weapon = _player.get_active_weapon()
	if weapon == null or weapon.fire_mode != Constants.FireMode.PUMP_ACTION:
		return
	if weapon.get_current_magazine() > 0:
		_is_reloading = false
		_reload_weapon = null
		EventBus.reload_interrupted.emit(weapon)

func _physics_process(delta: float) -> void:
	var st := _stance()
	_aim_time = _aim_time + delta if st else 0.0
	if st == null:
		_brace_spent = false
	if _dump_remaining > 0:
		_dump_timer -= delta
		var weapon: Weapon = _player.get_active_weapon()
		if weapon == null or not weapon.is_ranged or _is_reloading:
			_dump_remaining = 0
		elif _dump_timer <= 0.0:
			_dump_remaining -= 1
			_dump_timer = st.shot_interval if st else 0.1
			_fire_one(weapon, true)
	if _bash_cooldown > 0.0:
		_bash_cooldown -= delta
	if _cooldown_remaining > 0.0:
		_cooldown_remaining -= delta
	if _full_auto_timer > 0.0:
		_full_auto_timer -= delta
	if _cycle_timer > 0.0:
		_cycle_timer -= delta
		if _cycle_timer <= 0.0:
			_is_cycling = false
	if _is_reloading:
		_reload_timer -= delta
		if _reload_timer <= 0.0 and _reload_weapon:
			_finish_reload(_reload_weapon)

## Throwing weapons, per type: launch speed, drop (m/s^2), how far above the
## crosshair the throw leaves (degrees, so an arc lands near it), enemies a
## throw passes through, blast radius, and end-over-end spin (rad/s).
## Pressure javelins and Area grenades (line 2) burst wider (THROW_LINE2_BLAST).
const THROW_PROFILES := {
	"Throwing Knife": {"speed": 40.0, "gravity": 0.0, "lift": 0.0, "pierce": 0, "blast": 0.0, "spin": 24.0},
	"Throwing Axe": {"speed": 32.0, "gravity": 0.0, "lift": 0.0, "pierce": 0, "blast": 0.0, "spin": 16.0},
	"Javelin": {"speed": 30.0, "gravity": 9.0, "lift": 5.0, "pierce": 3, "blast": 0.0, "spin": 0.0},
	"Grenade": {"speed": 19.0, "gravity": 14.0, "lift": 14.0, "pierce": 0, "blast": 3.5, "spin": 9.0},
}
const THROW_LINE2_BLAST := {"Javelin": 2.2, "Grenade": 4.5}
const THROW_MODEL_SCALE := 0.8
## The hand draws back this long (at 1x attack speed) before the weapon leaves it.
const THROW_WINDUP := 0.15

## Plays the throw, and lets go at the end of its windup.
func _wind_up_throw(weapon: Weapon) -> void:
	var mult := 1.0 / _player.get_attack_speed_multiplier(weapon)
	var windup := THROW_WINDUP * mult
	if _player.arm_rig:
		_player.arm_rig.play_attack(PlayerArmRig.Attack.FIRE, windup, FIRE_STRIKE * mult, FIRE_RECOVERY * mult)
	await _player.get_tree().create_timer(windup, false).timeout
	if is_instance_valid(_player) and _player.health.is_alive() and _player.get_active_weapon() == weapon:
		_throw(weapon)

func _throw(weapon: Weapon) -> void:
	var profile: Dictionary = THROW_PROFILES[weapon.weapon_type]
	var origin := _player.arm_rig.get_muzzle_position(false, _player.weapon_socket.global_position) if _player.arm_rig else _player.weapon_socket.global_position
	var to_target := _crosshair_point() - origin
	var basis := Basis.looking_at(to_target.normalized(), Vector3.UP) if to_target.length() > MIN_CONVERGE_DISTANCE else _player.camera.global_transform.basis
	basis = Basis(basis.x, deg_to_rad(float(profile["lift"]))) * basis
	var blast: float = profile["blast"]
	if weapon.base_line_id.ends_with("_line2"):
		blast = THROW_LINE2_BLAST.get(weapon.weapon_type, blast)
	if blast > 0.0:
		blast *= 1.0 + _player.stat_sheet.get_misc_bonus("increased_aoe_radius") / 100.0
	var speed := float(profile["speed"]) * maxf(1.0 + (_player.stat_sheet.get_misc_bonus("projectile_speed") - _player.stat_sheet.get_misc_bonus("reduced_projectile_speed")) / 100.0, 0.2)
	var count := 1 + weapon.get_local_count("local_additional_arrows")
	for i in count:
		var hit := weapon.roll_damage(base_motion_value, _player.stat_sheet)
		var projectile: Projectile = PROJECTILE_SCENE.instantiate()
		projectile.damage_amount = hit["final_damage"]
		projectile.is_critical = hit["is_critical"]
		projectile.crit_multiplier = hit["crit_multiplier"]
		projectile.damage_type = weapon.get_damage_type()
		projectile.impact_sound = Projectile.ImpactSound.ARROW
		projectile.source = _player
		projectile.meter_label = weapon.display_name
		projectile.speed = speed
		projectile.drop_gravity = profile["gravity"]
		projectile.pierce = profile["pierce"]
		projectile.blast_radius = blast
		projectile.spin = profile["spin"]
		var model := WeaponModelLibrary.build(weapon)
		model.scale = Vector3.ONE * THROW_MODEL_SCALE
		# Grip space has the tip along +Y; the shot flies along -Z.
		model.basis = Basis(Vector3.RIGHT, -PI * 0.5) * model.basis
		projectile.model = model
		_player.get_tree().current_scene.add_child(projectile)
		var dir := (-basis.z).rotated(Vector3.UP, deg_to_rad(EXTRA_ARROW_SPREAD_DEG * (i - (count - 1) / 2.0)))
		if weapon.pellet_spread_degrees > 0.0:
			dir = dir.rotated(Vector3.UP, deg_to_rad(randf_range(-1.0, 1.0) * weapon.pellet_spread_degrees))
		projectile.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), origin)
	AudioManager.play_at(SoundLib.get_fire_sound(weapon.ammo_type), _player.global_position)

func _fire(weapon: Weapon, aimed: bool = false) -> void:
	if weapon.is_throwing():
		_wind_up_throw(weapon)
		return
	var damage_type := weapon.get_damage_type()
	var st := _stance() if aimed else null
	var motion_value := base_motion_value * (AIMED_DAMAGE_MULTIPLIER if aimed else 1.0)
	var pellets := maxi(weapon.pellet_count, 1)
	var spread := spread_degrees(weapon, aimed)
	if st:
		motion_value *= st.damage_multiplier * get_aim_multiplier()
	if _perfect_shots > 0:
		motion_value *= ACTIVE_RELOAD_PERFECT_DAMAGE
	_aim_time = 0.0
	var socket_transform: Transform3D = _player.weapon_socket.global_transform
	var offhand := _player.attack_hand == Player.Hand.OFF
	# The offhand gun fires from the left: the socket mirrored across the view.
	if offhand:
		var cam := _player.camera.global_transform
		var local := cam.affine_inverse() * socket_transform.origin
		local.x = -local.x
		socket_transform.origin = cam * local
	# Shots leave the gun model's barrel tip, aimed at what the crosshair is on.
	# Looking through a scope, they leave the eye instead.
	if _player.weapon_stance.is_scoped():
		socket_transform.origin = _player.camera.global_position - _player.camera.global_transform.basis.z * 0.3
	else:
		socket_transform.origin = _player.arm_rig.get_muzzle_position(offhand, socket_transform.origin)
	# Hitscan shots aim straight down the crosshair; the tracer still leaves the muzzle.
	var hitscan := weapon.is_hitscan()
	if hitscan:
		socket_transform.basis = _player.camera.global_transform.basis
	else:
		var to_target := _crosshair_point() - socket_transform.origin
		if to_target.length() > MIN_CONVERGE_DISTANCE:
			socket_transform.basis = Basis.looking_at(to_target.normalized(), Vector3.UP)
		else:
			socket_transform.basis = _player.camera.global_transform.basis

	# Steady Aim: increased crit chance for this shot only.
	var original_crit_bonus := _player.stat_sheet.finesse_crit_bonus
	if st and st.crit_chance_increase > 0.0:
		_player.stat_sheet.finesse_crit_bonus = (1.0 + original_crit_bonus) * (1.0 + st.crit_chance_increase) - 1.0
	# Charged Reflexes' Hair Trigger: the first shot after a reload always crits.
	if _player.ability_cast and _player.ability_cast.consume_hair_trigger():
		_player.stat_sheet.finesse_crit_bonus = 1000.0

	var cosmetic := false
	if st and st.rain_radius > 0.0 and _player.weapon_stance.is_ready(st):
		_player.weapon_stance.start_cooldown(st)
		_fire_rain(weapon, st, motion_value, damage_type)
		pellets = 0
	elif st and st.braced_cone_shot and not _brace_spent and _player.weapon_stance.is_ready(st):
		_brace_spent = true
		_player.weapon_stance.start_cooldown(st)
		_cone_shot(weapon, st, motion_value, weapon.pellet_spread_degrees * st.spread_multiplier, damage_type)
		cosmetic = true

	var speed := projectile_speed * maxf(1.0 + (_player.stat_sheet.get_misc_bonus("projectile_speed") - _player.stat_sheet.get_misc_bonus("reduced_projectile_speed")) / 100.0, 0.2)
	# Additional arrows fan out around the aim line, each a full shot. Hitscan guns never add projectiles.
	var arrows := 1 if cosmetic or pellets == 0 or hitscan else 1 + weapon.get_local_count("local_additional_arrows")
	var shots: Array[Transform3D] = []
	for a in arrows:
		var shot := socket_transform
		shot.basis = Basis(Vector3.UP, deg_to_rad(EXTRA_ARROW_SPREAD_DEG * (a - (arrows - 1) / 2.0))) * shot.basis
		for i in range(pellets):
			shots.append(shot)

	# One shot's damage is split across the pellets; each rolls its own crit.
	for aim_transform in shots:
		var hit := weapon.roll_damage(motion_value / pellets, _player.stat_sheet)

		var projectile: Projectile = PROJECTILE_SCENE.instantiate()
		projectile.damage_amount = hit["final_damage"]
		projectile.is_critical = hit["is_critical"]
		projectile.crit_multiplier = hit["crit_multiplier"]
		projectile.damage_type = damage_type
		var arrow := weapon.ammo_type == Constants.AmmoType.ARROW or weapon.ammo_type == Constants.AmmoType.CROSSBOW_BOLT
		projectile.impact_sound = Projectile.ImpactSound.ARROW if arrow else Projectile.ImpactSound.BULLET
		projectile.source = _player
		projectile.meter_label = weapon.display_name
		projectile.speed = speed if arrow else speed * BULLET_SPEED_MULTIPLIER
		if arrow and not hitscan:
			projectile.drop_gravity = BOLT_GRAVITY if weapon.ammo_type == Constants.AmmoType.CROSSBOW_BOLT else ARROW_GRAVITY
		if not arrow:
			projectile.lifetime /= BULLET_SPEED_MULTIPLIER
		projectile.cosmetic = cosmetic
		projectile.can_fork = not cosmetic
		if weapon.ammo_type == Constants.AmmoType.CROSSBOW_BOLT:
			projectile.look = ProjectileLook.Kind.BOLT
		else:
			projectile.look = ProjectileLook.Kind.ARROW if arrow else ProjectileLook.Kind.BULLET
		if hitscan:
			projectile.hitscan_range = HITSCAN_RANGE
			projectile.hitscan_origin = _player.camera.global_position
		projectile.damage_modifier = _damage_modifier.bind(st)
		if st:
			projectile.pierce = st.pierce
			projectile.on_hit = _on_projectile_hit.bind(st)
		var launcher := weapon.weapon_type == LAUNCHER
		if launcher:
			projectile.speed = LAUNCHER_SPEED * speed / projectile_speed
			projectile.drop_gravity = LAUNCHER_GRAVITY
			projectile.blast_radius = LAUNCHER_BLAST * (1.0 + _player.stat_sheet.get_misc_bonus("increased_aoe_radius") / 100.0)
			projectile.spin = LAUNCHER_SPIN
			var round_model := WeaponModelLibrary.build_launcher_round(Constants.DAMAGE_TYPE_COLOR.get(damage_type, Color(1.0, 0.6, 0.2)))
			round_model.basis = Basis(Vector3.RIGHT, -PI * 0.5)
			projectile.model = round_model
		_player.get_tree().current_scene.add_child(projectile)

		var spawn_transform := aim_transform
		if launcher:
			spawn_transform.basis = Basis(spawn_transform.basis.x.normalized(), deg_to_rad(LAUNCHER_LIFT)) * spawn_transform.basis
		if spread > 0.0:
			var spread_rad := deg_to_rad(spread)
			var fire_dir := (-aim_transform.basis.z).normalized()
			# Point inside an ellipse (full spread sideways, half up/down), so no
			# pellet ever lands outside the weapon's stated half-angle.
			var radius := sqrt(randf())
			var theta := randf() * TAU
			fire_dir = fire_dir.rotated(Vector3.UP, cos(theta) * radius * spread_rad)
			fire_dir = fire_dir.rotated(aim_transform.basis.x.normalized(), sin(theta) * radius * spread_rad * 0.5)
			spawn_transform.basis = Basis.looking_at(fire_dir.normalized(), Vector3.UP)
		projectile.global_transform = spawn_transform

	_player.stat_sheet.finesse_crit_bonus = original_crit_bonus
	AudioManager.play_at(SoundLib.get_fire_sound(weapon.ammo_type), _player.global_position)
	_play_fire_animation(weapon)

## Closer than this, a shot flies straight down the view instead of
## converging (it would turn sideways right at the barrel).
const MIN_CONVERGE_DISTANCE := 1.5
const CROSSHAIR_RANGE := 200.0

## Where the crosshair ray first hits world or enemy, or a far point along it.
func _crosshair_point() -> Vector3:
	var cam := _player.camera.global_transform
	var to := cam.origin - cam.basis.z * CROSSHAIR_RANGE
	var query := PhysicsRayQueryParameters3D.create(cam.origin, to)
	query.exclude = [_player.get_rid()]
	var hit := _player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return to
	return hit["position"]

## Point Blank by distance, plus Tracer Round's bonus on a marked enemy.
func _damage_modifier(enemy: Enemy, st: RangedStanceBehavior) -> float:
	var multiplier := 1.0
	if st and st.point_blank_max_multiplier > 1.0:
		var distance := enemy.global_position.distance_to(_player.global_position)
		var closeness := clampf((st.point_blank_far - distance) / maxf(st.point_blank_far - st.point_blank_near, 0.01), 0.0, 1.0)
		multiplier *= lerpf(1.0, st.point_blank_max_multiplier, closeness)
	if enemy.status_effects and enemy.status_effects.has_effect("marked"):
		multiplier *= 1.0 + _mark_bonus
	return multiplier

## Suppression stacks, Full Auto Burst stagger, Tracer Round marking.
func _on_projectile_hit(enemy: Enemy, _damage: float, st: RangedStanceBehavior) -> void:
	if not is_instance_valid(enemy) or enemy.status_effects == null:
		return
	for i in st.slow_stacks_per_hit:
		enemy.status_effects.apply_effect("suppressed", _player)
	if st.stagger_hits > 0:
		var id := enemy.get_instance_id()
		var now := Time.get_ticks_msec()
		var recent: Array = _stagger_log.get(id, []).filter(func(t): return now - t <= st.stagger_window * 1000.0)
		recent.append(now)
		if recent.size() >= st.stagger_hits:
			recent.clear()
			enemy.interrupt_attack()
			if enemy.stance:
				enemy.stance.apply_parry_damage(STAGGER_COMPOSURE_DAMAGE)
		_stagger_log[id] = recent
	if st.mark_duration > 0.0 and not _has_live_mark():
		enemy.status_effects.apply_timed_effect("marked", st.mark_duration)
		_mark_bonus = st.mark_damage_bonus

func _has_live_mark() -> bool:
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Enemy
		if enemy and enemy.health.is_alive() and enemy.status_effects and enemy.status_effects.has_effect("marked"):
			return true
	return false

## Pump Brace: the braced shot hits every enemy in its cone (spread_multiplier
## times the hip-fire spread - "double spread width") for full damage.
func _cone_shot(weapon: Weapon, st: RangedStanceBehavior, motion_value: float, half_angle: float, damage_type: Constants.DamageType) -> void:
	var origin := _player.camera.global_position
	var forward := -_player.camera.global_transform.basis.z
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Enemy
		if enemy == null or not enemy.health.is_alive():
			continue
		var to_enemy := enemy.global_position + Vector3.UP - origin
		if to_enemy.length() > st.cone_range or rad_to_deg(forward.angle_to(to_enemy.normalized())) > half_angle + 5.0:
			continue
		if not _player.melee_attack._has_line_of_sight(origin, enemy.global_position + Vector3.UP, enemy):
			continue
		var hit := weapon.roll_damage(motion_value, _player.stat_sheet)
		_direct_hit(enemy, hit["final_damage"], damage_type, hit["is_critical"])

## Longbow Rain of Arrows: volleys on the spot under the crosshair.
func _fire_rain(weapon: Weapon, st: RangedStanceBehavior, motion_value: float, damage_type: Constants.DamageType) -> void:
	var origin := _player.camera.global_position
	var forward := -_player.camera.global_transform.basis.z
	var space := _player.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(origin, origin + forward * RAIN_TARGET_RANGE, 1)
	query.exclude = [_player.get_rid()]
	var hit := space.intersect_ray(query)
	var target: Vector3 = hit["position"] if not hit.is_empty() else origin + forward * RAIN_TARGET_RANGE
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(target + Vector3.UP, target + Vector3.DOWN * 30.0, 1))
	if not ground.is_empty():
		target = ground["position"]
	var rain := ArrowRain.new()
	_player.get_tree().current_scene.add_child(rain)
	rain.global_position = target
	rain.launch(st.rain_radius, st.rain_waves, _on_rain_hit.bind(weapon, motion_value, damage_type))

func _on_rain_hit(enemy: Enemy, weapon: Weapon, motion_value: float, damage_type: Constants.DamageType) -> void:
	if not is_instance_valid(_player):
		return
	var hit := weapon.roll_damage(motion_value, _player.stat_sheet)
	_direct_hit(enemy, hit["final_damage"], damage_type, hit["is_critical"])

func _direct_hit(enemy: Enemy, amount: float, damage_type: Constants.DamageType, is_critical: bool) -> void:
	if not enemy.take_damage(amount, damage_type, false, true):
		return
	AudioManager.play_at(SoundLib.get_impact_sound("flesh"), enemy.global_position, -3.0)
	if enemy.stance:
		enemy.stance.apply_attack_stance_damage(amount, damage_type)
	enemy.flash_hit()
	DamageMeter.label = (_player.get_active_weapon().display_name if _player.get_active_weapon() else "Ranged")
	EventBus.damage_dealt.emit(_player, enemy, amount, damage_type, false, is_critical)
	enemy.status_effects.roll_gear_ailments(_player, amount, damage_type)
	EventBus.hit_landed.emit(is_critical, false, not enemy.health.is_alive())

func try_bash() -> void:
	var weapon: Weapon = _player.get_active_weapon()
	if weapon == null or not weapon.is_ranged or _bash_cooldown > 0.0:
		return
	var speed := _player.get_action_speed_multiplier()
	_bash_cooldown = BASH_COOLDOWN / speed
	_cooldown_remaining = maxf(_cooldown_remaining, (BASH_WINDUP + BASH_STRIKE + BASH_RECOVERY) / speed)
	cancel_reload(weapon)
	if _player.arm_rig:
		_player.arm_rig.play_bash(BASH_WINDUP / speed, BASH_STRIKE / speed, BASH_RECOVERY / speed)
	AudioManager.play_at(SoundLib.pick_random(SoundLib.library.swing_blunt), _player.global_position, -4.0)
	get_tree().create_timer(BASH_WINDUP / speed, false).timeout.connect(_bash_strike.bind(weapon))

## Hits the enemy nearest the crosshair inside the bash cone.
func _bash_strike(weapon: Weapon) -> void:
	if not is_instance_valid(_player) or _player.get_active_weapon() != weapon:
		return
	var origin := _player.camera.global_position
	var forward := -_player.camera.global_transform.basis.z
	var flat_forward := Vector3(forward.x, 0.0, forward.z).normalized()
	var best: Enemy = null
	var best_angle := BASH_HALF_ANGLE
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Enemy
		if enemy == null or not enemy.health.is_alive():
			continue
		var flat := Vector3(enemy.global_position.x - origin.x, 0.0, enemy.global_position.z - origin.z)
		if flat.length() - PlayerMeleeAttack.ENEMY_BODY_RADIUS > BASH_REACH:
			continue
		var angle := rad_to_deg(flat_forward.angle_to(flat.normalized())) if flat.length() > 0.05 else 0.0
		if angle <= best_angle:
			best_angle = angle
			best = enemy
	if best == null or not _player.melee_attack._has_line_of_sight(origin, best.global_position + Vector3(0, PlayerMeleeAttack.ENEMY_AIM_HEIGHT, 0), best):
		return
	var hit := weapon.roll_damage(BASH_MOTION_VALUE, _player.stat_sheet)
	_direct_hit(best, hit["final_damage"], weapon.get_damage_type(), hit["is_critical"])
	var push := Vector3(best.global_position.x - _player.global_position.x, 0.0, best.global_position.z - _player.global_position.z)
	best.apply_knockback((push.normalized() if push.length() > 0.05 else flat_forward) * BASH_KNOCKBACK)

func _play_fire_animation(_weapon: Weapon) -> void:
	var rig := _player.arm_rig
	if rig == null:
		return
	var mult := (BOW_FIRE_DURATION_MULT if rig.get_family() == &"bow" else 1.0) / _player.get_attack_speed_multiplier(_weapon)
	rig.play_attack(PlayerArmRig.Attack.FIRE, FIRE_WINDUP * mult, FIRE_STRIKE * mult, FIRE_RECOVERY * mult, false, 1 if _player.attack_hand == Player.Hand.OFF else 0)
