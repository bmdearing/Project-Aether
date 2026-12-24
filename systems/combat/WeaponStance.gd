extends Node
class_name WeaponStance
## Holding the "stance" input (RMB) readies the weapon: melee preps special
## attacks, ranged aims. Unrelated to StanceComponent, the enemy poise bar.

enum Mode { NONE, MELEE, RANGED, CASTER }

## Per-weapon tuning comes from a StanceBehavior resource (_resolve_behavior()).
signal stance_entered
signal stance_exited

## Second stance page, toggled by holding the weapon-swap key. Page B looks
## up a "<type>_b" StanceBehavior first, falling back to page A's.
enum StancePage { A, B }
signal stance_page_changed(page: StancePage)
var active_page: StancePage = StancePage.A

func toggle_stance_page() -> void:
	set_stance_page(StancePage.B if active_page == StancePage.A else StancePage.A)

func set_stance_page(page: StancePage) -> void:
	if page == active_page:
		return
	active_page = page
	GameState.stance_page = page
	stance_page_changed.emit(active_page)
	EventBus.stance_page_changed.emit(active_page)

const STANCE_INSTANCES_DIR := "res://data/stance/instances/"
## Brief's own fallback value, used only when no StanceBehavior exists for
## the active weapon's type (e.g. every type except Rapier right now).
const DEFAULT_MOVE_SPEED_MULTIPLIER := 0.75

const AIM_FOV := 55.0
const AIM_ZOOM_DURATION := 0.2
## Scoped rifles zoom further and swap the gun model for a scope overlay once
## the zoom finishes.
const SCOPED_WEAPON_TYPES := ["Bolt Action Rifle", "Battle Rifle"]
const SCOPE_FOV := 22.0
## Lower-power scopes zoom less (FOV).
const SCOPE_FOV_BY_TYPE := {"Battle Rifle": 38.0}
var _scope_layer: CanvasLayer
var _scoped := false

func is_scoped() -> bool:
	return _scoped

## Aiming down a ranged weapon, scoped or not.
func is_aiming() -> bool:
	return is_active and _mode == Mode.RANGED

var is_active: bool = false
var current_behavior: StanceBehavior = null

var _player: Player
var _mode: Mode = Mode.NONE
var _fov_tween: Tween
## weapon_type -> StanceBehavior, lazily scanned from STANCE_INSTANCES_DIR.
var _behavior_by_weapon_type: Dictionary = {}
## StanceBehavior -> seconds until its special is ready again.
var _cooldowns: Dictionary = {}

func _ready() -> void:
	_player = get_parent()
	active_page = GameState.stance_page as StancePage

## The StanceBehavior's move speed penalty while active.
func get_move_speed_multiplier() -> float:
	if not is_active:
		return 1.0
	if current_behavior is RangedStanceBehavior and current_behavior.backpedal_full_speed and _is_backpedaling():
		return 1.0
	var stance := melee_stance()
	if stance:
		return stance.move_speed
	if current_behavior:
		return current_behavior.move_speed_multiplier
	return DEFAULT_MOVE_SPEED_MULTIPLIER

## Kiting Shot: moving away from where you aim.
func _is_backpedaling() -> bool:
	var forward := -_player.camera.global_transform.basis.z
	var flat := Vector2(forward.x, forward.z).normalized()
	return Vector2(_player.velocity.x, _player.velocity.z).dot(flat) < -0.5

## Tries the weapon's base_line_id first (ranged behaviors are authored per
## line, e.g. "service_pistol_line1"), then its weapon_type. Line ids are
## lowercase, so they never collide with Capitalized type names.
func _resolve_behavior(weapon: Weapon) -> StanceBehavior:
	if _behavior_by_weapon_type.is_empty():
		_scan_behaviors()
	if _dual_melee(weapon):
		var dual: StanceBehavior = _behavior_by_weapon_type.get(StanceInfo.DUAL_WIELD + "_b") if active_page == StancePage.B else null
		return dual if dual else _behavior_by_weapon_type.get(StanceInfo.DUAL_WIELD)
	if not weapon.is_ranged:
		# Melee guards come from the weapon type's moveset (page A, B); a
		# line's own behavior still wins on page A.
		var moveset := moveset_for(weapon)
		if moveset.stance:
			return null  # the moveset's own stance (melee_stance()) replaces it
		var line_own := weapon.base_line_id != "" and _behavior_by_weapon_type.has(weapon.base_line_id)
		if active_page == StancePage.B and moveset.guards.size() > 1:
			return moveset.guards[1]
		if not line_own and not moveset.guards.is_empty():
			return moveset.guards[0]
	if active_page == StancePage.B:
		var page_b_key := weapon.weapon_type + "_b"
		if _behavior_by_weapon_type.has(page_b_key):
			return _behavior_by_weapon_type[page_b_key]
	if weapon.base_line_id != "" and _behavior_by_weapon_type.has(weapon.base_line_id):
		return _behavior_by_weapon_type[weapon.base_line_id]
	return _behavior_by_weapon_type.get(weapon.weapon_type)

## The held RMB stance of a moveset that has one (block or readied parry),
## else null.
func melee_stance() -> MeleeStance:
	if not is_active or _mode != Mode.MELEE:
		return null
	var weapon := _player.get_attack_weapon()
	if weapon == null or not _player.melee_attack.uses_moveset():
		return null
	return moveset_for(weapon).stance

## The weapon type's melee moveset: its chains, stance and old guards.
func moveset_for(weapon: Weapon) -> MeleeMoveset:
	if _behavior_by_weapon_type.is_empty():
		_scan_behaviors()
	return MovesetCatalog.get_moveset(weapon.weapon_type, _behavior_by_weapon_type, moveset_id_for(weapon))

## The named moveset a weapon's recipe gives it, or &"" for its type's own.
static func moveset_id_for(weapon: Weapon) -> StringName:
	var id := WeaponRecipe.moveset_of(weapon)
	return id if MovesetCatalog.NAMED.has(id) else &""

## True when the weapon has a page-B behavior, i.e. toggling pages changes something.
func has_page_b(weapon: Weapon) -> bool:
	if weapon == null:
		return false
	if _dual_melee(weapon):
		return true
	if not weapon.is_ranged and moveset_for(weapon).stance:
		return false  # one moveset stance, no pages
	if _behavior_by_weapon_type.is_empty():
		_scan_behaviors()
	return _behavior_by_weapon_type.has(weapon.weapon_type + "_b")

## Dual-wielded melee uses the Dual Wield stance pages, not the main weapon's.
func _dual_melee(weapon: Weapon) -> bool:
	return _player != null and weapon == _player.get_active_weapon() and _player.dual_wield_kind() == "melee"

func _scan_behaviors() -> void:
	var dir := DirAccess.open(STANCE_INSTANCES_DIR)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name := dir.get_next().trim_suffix(".remap")
	while file_name != "":
		if file_name.ends_with(".tres"):
			var behavior: StanceBehavior = load(STANCE_INSTANCES_DIR + file_name) as StanceBehavior
			if behavior:
				_behavior_by_weapon_type[behavior.weapon_type] = behavior
		file_name = dir.get_next().trim_suffix(".remap")
	dir.list_dir_end()

func _physics_process(delta: float) -> void:
	for behavior in _cooldowns.keys():
		_cooldowns[behavior] = maxf(_cooldowns[behavior] - delta, 0.0)
	if _player.held_actions.just_pressed(&"stance") and not _player.is_action_locked() \
			and not _player.shield_block.overrides_stance():
		_enter_stance()
		if not is_active:
			_player.held_actions.clear(&"stance")
	elif _player.held_actions.just_released(&"stance"):
		_exit_stance()
	# Swapped away from the scoped rifle mid-aim.
	if _scoped and not SCOPED_WEAPON_TYPES.has(_player.get_active_weapon().weapon_type if _player.get_active_weapon() else ""):
		_exit_stance()

func _enter_stance() -> void:
	if is_active:
		return
	if _player.status_effects.is_stunned():
		return
	var weapon := _player.get_active_weapon()
	if weapon == null:
		return
	# Throwing weapons have no stance (a conduit's stance still works).
	if weapon.is_throwing() and _player.caster_stance.get_source() == null:
		return
	is_active = true
	current_behavior = _resolve_behavior(weapon)
	stance_entered.emit()
	if _player.caster_stance.get_source() != null:
		# A conduit's stance replaces the weapon's own (see CasterStance).
		_mode = Mode.CASTER
		current_behavior = null
		_player.caster_stance.on_stance_entered()
	elif weapon.is_ranged:
		_mode = Mode.RANGED
		if SCOPED_WEAPON_TYPES.has(weapon.weapon_type):
			_tween_fov(SCOPE_FOV_BY_TYPE.get(weapon.weapon_type, SCOPE_FOV))
			if _fov_tween and _fov_tween.is_valid():
				_fov_tween.tween_callback(_set_scoped.bind(true))
		else:
			_tween_fov(AIM_FOV)
	else:
		_mode = Mode.MELEE
	if _player.arm_rig:
		_player.arm_rig.set_aiming(_mode == Mode.RANGED)
		_player.arm_rig.set_guard(_mode == Mode.MELEE)

func get_cooldown_remaining(behavior: StanceBehavior) -> float:
	return _cooldowns.get(behavior, 0.0) if behavior else 0.0

func is_ready(behavior: StanceBehavior) -> bool:
	return get_cooldown_remaining(behavior) <= 0.0

func start_cooldown(behavior: StanceBehavior) -> void:
	if behavior and behavior.cooldown_seconds > 0.0:
		_cooldowns[behavior] = behavior.cooldown_seconds

## The stance RMB would enter right now (page and weapon aware), for the HUD.
func get_ready_behavior() -> StanceBehavior:
	if is_active:
		return current_behavior
	var weapon := _player.get_active_weapon() if _player else null
	return _resolve_behavior(weapon) if weapon else null

## Drops out of stance without waiting for RMB release (shield raised).
func cancel() -> void:
	_exit_stance()

func _exit_stance() -> void:
	if not is_active:
		return
	is_active = false
	current_behavior = null
	_player.held_actions.clear(&"stance")
	stance_exited.emit()
	_player.melee_attack.reset_stance_chain()
	_set_scoped(false)
	if _mode == Mode.RANGED:
		_tween_fov(GameState.field_of_view)
	if _player.arm_rig:
		_player.arm_rig.set_aiming(false)
		_player.arm_rig.set_guard(false)
	_mode = Mode.NONE

func _tween_fov(target: float) -> void:
	if _fov_tween and _fov_tween.is_valid():
		_fov_tween.kill()
	if _player.camera == null:
		return
	_fov_tween = create_tween()
	_fov_tween.tween_property(_player.camera, "fov", target, AIM_ZOOM_DURATION)

func _set_scoped(on: bool) -> void:
	_scoped = on and is_active
	if _scoped and _scope_layer == null:
		_scope_layer = CanvasLayer.new()
		_scope_layer.layer = 5
		_scope_layer.add_child(ScopeOverlay.new())
		add_child(_scope_layer)
	if _scope_layer:
		_scope_layer.visible = _scoped
	if _player.arm_rig:
		_player.arm_rig.visible = not _scoped
