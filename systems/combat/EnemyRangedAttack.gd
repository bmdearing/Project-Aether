extends Node
class_name EnemyRangedAttack
## Telegraph + Projectile ranged attack: Idle -> Windup -> Fire -> Cooldown.
## Sibling to EnemyMeleeAttack.gd, but fires Projectile.tscn aimed at the
## player's position when Windup completes - not homing, direction is
## baked in at fire time.
##
## Chasing/kiting distance is Enemy's job; this component only decides
## *when to fire* once the player is within fire_range.

## Loaded on first use: a preload here joins a cyclic load and yields an empty scene.
static var _projectile_scene: PackedScene

static func projectile_scene() -> PackedScene:
	if _projectile_scene == null:
		_projectile_scene = load("res://entities/projectile/Projectile.tscn")
	return _projectile_scene

enum State { IDLE, WINDUP, COOLDOWN }

@export var fire_range: float = 9.0
## Holds fire while the player is closer than this (leaves close range to a melee attack).
@export var min_range: float = 0.0
@export var windup_duration: float = 0.5
@export var cooldown_duration: float = 1.3
@export var damage_amount: float = 18.0
@export var damage_type: Constants.DamageType = Constants.DamageType.KINETIC
@export var projectile_speed: float = 18.0

var _state: State = State.IDLE
var _timer: float = 0.0
var _enemy: Enemy
var _player: Player

func _ready() -> void:
	_enemy = get_parent()
	_player = get_tree().get_first_node_in_group("player") as Player

## Counter damage (see EnemyMeleeAttack.is_attacking()'s own comment) -
## Windup is this component's equivalent "committed, mid-attack" window.
func interrupt() -> void:
	if _state == State.WINDUP:
		_state = State.COOLDOWN
		_timer = cooldown_duration

func is_attacking() -> bool:
	return _state == State.WINDUP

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
			var ally := _enemy.ally_target()
			var dist := _enemy.global_position.distance_to(ally.global_position if ally else _player.global_position)
			if dist <= fire_range and dist >= min_range and not _sibling_attacking() and (ally != null or _enemy.has_clear_shot()):
				_enter_windup()
		State.WINDUP:
			_timer -= delta
			if not _told and _timer <= EnemyMeleeAttack.TELL_LEAD:
				_told = true
				_enemy.show_attack_tell()
			if _timer <= 0.0:
				_fire()
		State.COOLDOWN:
			_timer -= delta
			if _timer <= 0.0:
				_state = State.IDLE

func _sibling_attacking() -> bool:
	var melee := _enemy.get_node_or_null("MeleeAttack") as EnemyMeleeAttack
	return melee != null and melee.is_attacking() or _enemy.is_casting()

var _told := false

func _enter_windup() -> void:
	_state = State.WINDUP
	_told = false
	_timer = windup_duration / _enemy.get_attack_speed_multiplier()
	_enemy.begin_attack_telegraph(_timer)
	_enemy.on_ranged_windup(_timer)
	EventBus.enemy_attack_telegraphed.emit(_enemy)

func _fire() -> void:
	_state = State.COOLDOWN
	_timer = cooldown_duration / _enemy.get_attack_speed_multiplier()
	if not is_instance_valid(_player):
		return

	var origin: Vector3 = _enemy.get_cast_origin()
	var target_pos: Vector3 = _player.global_position + Vector3(0, 0.9, 0)
	# Shooting an undead ally: the bolt flies at it and the hit lands on
	# arrival (allies have no collision for the projectile to strike).
	var ally := _enemy.ally_target()
	if ally:
		target_pos = ally.global_position + Vector3(0, ally.body_height * 0.5, 0)
		var damage := _enemy.roll_crit(damage_amount * _enemy.get_outgoing_damage_multiplier())
		var flight := origin.distance_to(target_pos) / maxf(projectile_speed * _enemy.get_projectile_speed_multiplier(), 1.0)
		_enemy.get_tree().create_timer(flight, false).timeout.connect(func() -> void:
			if is_instance_valid(ally):
				ally.take_hit(damage, damage_type))
	var aim := (target_pos - origin).normalized()
	# Extra projectiles (Figment mod) fan out EXTRA_PROJECTILE_SPREAD apart.
	var count := 1 + _enemy.get_extra_projectiles()
	for i in count:
		var dir := aim.rotated(Vector3.UP, deg_to_rad(EXTRA_PROJECTILE_SPREAD) * (i - (count - 1) * 0.5))
		# Muzzle offset forward of the enemy's capsule - spawning at `origin`
		# would land inside the shooter's own collision shape.
		var spawn_pos := origin + dir * maxf(0.7, _enemy.body_radius + 0.35)
		var projectile: Projectile = projectile_scene().instantiate()
		projectile.damage_amount = _enemy.roll_crit(damage_amount * _enemy.get_outgoing_damage_multiplier())
		projectile.damage_type = _enemy.convert_attack_type(damage_type)
		projectile.source = _enemy
		projectile.speed = projectile_speed * _enemy.get_projectile_speed_multiplier()
		projectile.look = _enemy.projectile_look()
		_enemy.get_tree().current_scene.add_child(projectile)
		projectile.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), spawn_pos)
		_enemy.on_projectile_fired(projectile)

const EXTRA_PROJECTILE_SPREAD := 12.0
