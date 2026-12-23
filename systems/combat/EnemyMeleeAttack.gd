extends Node
class_name EnemyMeleeAttack
## Telegraph + Area3D hitbox melee attack: Idle -> Telegraph -> Strike ->
## Recovery. Attach to an Enemy that should threaten the player.
##
## The hitbox is a static sphere (Enemy.tscn's AttackHitbox). Strike polls
## get_overlapping_bodies() rather than using body_entered, because the
## player is usually already inside the sphere when monitoring turns on.

enum State { IDLE, TELEGRAPH, STRIKE, RECOVERY }

@export var attack_range: float = 2.5
@export var telegraph_duration: float = 1.0
@export var strike_duration: float = 0.15
@export var recovery_duration: float = 1.2
@export var damage_amount: float = 20.0
@export var damage_type: Constants.DamageType = Constants.DamageType.KINETIC

var _state: State = State.IDLE
var _timer: float = 0.0
var _enemy: Enemy
var _player: Player
var _hitbox: Area3D
var _resolved_this_strike: bool = false

func _ready() -> void:
	_enemy = get_parent()
	_player = get_tree().get_first_node_in_group("player") as Player
	# Deferred: children ready before parents, so Enemy's @onready attack_hitbox
	# isn't assigned yet if read directly here.
	call_deferred("_setup_hitbox")

func _setup_hitbox() -> void:
	_hitbox = _enemy.attack_hitbox
	if _hitbox:
		_hitbox.monitoring = false

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
		return
	if not _enemy.health.is_alive():
		return
	if _enemy.status_effects.is_stunned():
		return  # Electrocute/Freeze pause the state machine, not reset it
	if _enemy.is_evading():
		return  # just sidestepped a hit: the attack holds (Enemy.EVADE_ATTACK_DELAY)

	match _state:
		State.IDLE:
			if _enemy.global_position.distance_to(_foe_position()) <= attack_range and _enemy.swing_reaches(_foe_position()) and not _sibling_attacking():
				_enter_telegraph()
		State.TELEGRAPH:
			_timer -= delta
			if not _told and _timer <= TELL_LEAD:
				_told = true
				_enemy.show_attack_tell()
				_enemy.lunge_at(_foe_position(), _timer)
			if _timer <= 0.0:
				_enter_strike()
		State.STRIKE:
			_timer -= delta
			_poll_hitbox()
			if _timer <= 0.0:
				_end_strike()
		State.RECOVERY:
			_timer -= delta
			if _timer <= 0.0:
				_state = State.IDLE

func _sibling_attacking() -> bool:
	var ranged := _enemy.get_node_or_null("RangedAttack") as EnemyRangedAttack
	return ranged != null and ranged.is_attacking() or _enemy.is_casting()

## The tell shows this long before the strike (Enemy.show_attack_tell()).
const TELL_LEAD := 0.35
var _told := false

func _enter_telegraph() -> void:
	_state = State.TELEGRAPH
	_told = false
	_timer = telegraph_duration / _enemy.get_attack_speed_multiplier()
	_enemy.begin_attack_telegraph(_timer)
	EventBus.enemy_attack_telegraphed.emit(_enemy)

func _enter_strike() -> void:
	_state = State.STRIKE
	_timer = strike_duration / _enemy.get_attack_speed_multiplier()
	_resolved_this_strike = false
	if _hitbox:
		_hitbox.monitoring = true
	_enemy.on_melee_strike()

func _end_strike() -> void:
	if _hitbox:
		_hitbox.monitoring = false
	_enter_recovery()

func _enter_recovery() -> void:
	_state = State.RECOVERY
	_timer = recovery_duration / _enemy.get_attack_speed_multiplier()

## The player, or the undead ally this enemy has turned on.
func _foe_position() -> Vector3:
	var ally := _enemy.ally_target()
	return ally.global_position if ally else _player.global_position

func _poll_hitbox() -> void:
	if _resolved_this_strike or not _hitbox:
		return
	var ally := _enemy.ally_target()
	if ally:
		_resolved_this_strike = true
		_hitbox.monitoring = false
		if _enemy.global_position.distance_to(ally.global_position) <= attack_range + ally.body_radius + 0.5:
			ally.take_hit(_enemy.roll_crit(damage_amount * _enemy.get_outgoing_damage_multiplier()), damage_type)
		return
	for body in _hitbox.get_overlapping_bodies():
		var player := body as Player
		if player and _enemy.swing_reaches(player.global_position):
			_resolved_this_strike = true
			_hitbox.monitoring = false
			_resolve_hit(player)
			return
	# A swing also catches a player jumping over it (GroundHit).
	if is_instance_valid(_player) and not _player.is_on_floor() and _enemy.swing_reaches(_player.global_position) and _in_swing_column(_player):
		_resolved_this_strike = true
		_hitbox.monitoring = false
		_resolve_hit(_player)

func _in_swing_column(player: Player) -> bool:
	var shape_node := _hitbox.get_node_or_null("CollisionShape3D") as CollisionShape3D
	var sphere := shape_node.shape as SphereShape3D if shape_node else null
	if sphere == null:
		return false
	var centre := shape_node.global_position
	return GroundHit.in_circle(Vector3(centre.x, _enemy.global_position.y, centre.z), sphere.radius, player.global_position, 0.3)

func interrupt() -> void:
	if _state == State.TELEGRAPH or _state == State.STRIKE:
		if _hitbox:
			_hitbox.monitoring = false
		_enter_recovery()

## The wind-up before the tell, while the attacker still steps in.
func is_closing_in() -> bool:
	return _state == State.TELEGRAPH and not _told

## Telegraph and Strike both count (used for Counter hits).
func is_attacking() -> bool:
	return _state == State.TELEGRAPH or _state == State.STRIKE

func _resolve_hit(player: Player) -> void:
	var parried: bool = player.parry_handler and player.parry_handler.attempt_parry(_enemy, player.ward)
	# A shield block, like a parry, takes no damage and triggers no retaliation.
	if not parried and player.try_block_melee_hit():
		EventBus.enemy_attack_resolved.emit(_enemy, player, false, false)
		return
	if not parried:
		var dealt := _enemy.roll_crit(damage_amount * _enemy.get_outgoing_damage_multiplier())
		player.take_damage(dealt, _enemy.convert_attack_type(damage_type), _enemy, Player.HitKind.ATTACK, true)
		if _enemy.rarity_component:
			_enemy.rarity_component.on_hit_player(player, dealt)
		# Frost Armor retaliates only against landed hits.
		if player.ability_cast:
			player.ability_cast.trigger_frost_armor_retaliation(_enemy)
	EventBus.enemy_attack_resolved.emit(_enemy, player, true, parried)
