extends CharacterBody3D
class_name UndeadAlly
## A dead monster raised to fight for the player (Reanimate, Restless Dead).
## It wears the monster's own model and clips, hunts the nearest enemy near
## the player, and stays until it dies: it follows the player between areas
## (GameState.undead_allies holds each one, restore_all() raises them again).
## Enemies turn on it when it is the closer foe (Enemy._pick_ally_target()).
##
## Its Life and hits both grow with monster Life (AreaLevel.health_scale), so
## an ally keeps pace with enemies of its level: a reanimated monster kills
## its own kind in about RAISED_HITS_TO_KILL hits before the player's Minion
## damage. It takes enemy hits at their own (slower-growing) damage.

enum Kind { REANIMATED, ZOMBIE }

const GROUP := &"undead_ally"
const NAME_COLOR := Color(0.6, 0.95, 0.62)
const SEEK_RANGE := 18.0
## Hunts no further than this from the player; past TELEPORT it reappears beside them.
const LEASH := 24.0
const TELEPORT := 45.0
const FOLLOW_DISTANCE := 3.0
const RETARGET_SEC := 0.4
const RAISED_HITS_TO_KILL := 6.0
## Zombies (Restless Dead): slower and clumsier, but tougher.
const ZOMBIE_LIFE := 1.6
const ZOMBIE_DAMAGE := 0.6
const ZOMBIE_SPEED := 0.75
const RAISED_LIFE := 1.5
const WINDUP := 0.45
const REPATH_INTERVAL := 0.4
const REPATH_GOAL_MOVE := 1.5
const WAYPOINT_REACHED := 0.5
const RANGED_BOLT_COLOR := Color(0.55, 1.0, 0.6)

var definition: EnemyDefinition
var kind := Kind.REANIMATED
var level := 1
## The raising spell's level: +SPELL_LEVEL_MORE more damage per level above 1.
var spell_level := 1
## Web bonuses from the raising spell (Grave Vigor, Ravenous).
var life_mult := 1.0
var damage_mult := 1.0
const SPELL_LEVEL_MORE := 0.03
var display_name := ""
var life := 1.0
var max_life := 1.0
var body_height := 1.9
var body_radius := 0.45
## This ally's entry in GameState.undead_allies.
var record: Dictionary = {}

var _player: Player
var _target: Enemy
var _retarget := 0.0
var _cooldown := 0.0
var _windup := -1.0
var _anim: EnemyAnimationController
var _model: Node3D
var _yaw_offset := 0.0
var _dead := false
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _path := PackedVector3Array()
var _path_index := 0
var _path_goal := Vector3.INF
var _repath_left := 0.0

## Raises a new ally from a definition at a monster level; it joins
## GameState.undead_allies so it lasts until it dies.
static func raise(scene_root: Node, def: EnemyDefinition, at: Vector3, mob_level: int, ally_kind: Kind, raised_by_level: int, bonuses: Dictionary = {}) -> UndeadAlly:
	var entry := {"definition": def.resource_path, "level": mob_level, "kind": ally_kind, "spell_level": raised_by_level, "life": 1.0,
		"life_mult": float(bonuses.get("life_mult", 1.0)), "damage_mult": float(bonuses.get("damage_mult", 1.0))}
	GameState.undead_allies.append(entry)
	return _spawn(scene_root, entry, at)

static func _spawn(scene_root: Node, entry: Dictionary, at: Vector3) -> UndeadAlly:
	var def := load(String(entry["definition"])) as EnemyDefinition
	if def == null:
		GameState.undead_allies.erase(entry)
		return null
	var ally := UndeadAlly.new()
	ally.definition = def
	ally.level = int(entry["level"])
	ally.kind = int(entry["kind"]) as Kind
	ally.spell_level = int(entry.get("spell_level", 1))
	ally.life_mult = float(entry.get("life_mult", 1.0))
	ally.damage_mult = float(entry.get("damage_mult", 1.0))
	ally.record = entry
	scene_root.add_child(ally)
	ally.global_position = at
	ally.life = ally.max_life * clampf(float(entry.get("life", 1.0)), 0.05, 1.0)
	return ally

## On entering an area: every ally still standing rises again round the player.
static func restore_all(player: Player) -> void:
	var root := player.get_tree().current_scene
	var i := 0
	for entry: Dictionary in GameState.undead_allies.duplicate():
		var angle := TAU * i / maxf(GameState.undead_allies.size(), 1.0)
		_spawn(root, entry, player.global_position + Vector3(cos(angle), 0.2, sin(angle)) * 2.0)
		i += 1

## How many allies of a kind are standing.
static func count(tree: SceneTree, of_kind: Kind) -> int:
	var n := 0
	for node in tree.get_nodes_in_group(GROUP):
		var ally := node as UndeadAlly
		if ally and ally.kind == of_kind and ally.is_alive():
			n += 1
	return n

## The longest-standing ally of a kind, for a new raise past the limit to replace.
static func oldest(tree: SceneTree, of_kind: Kind) -> UndeadAlly:
	for entry: Dictionary in GameState.undead_allies:
		for node in tree.get_nodes_in_group(GROUP):
			var ally := node as UndeadAlly
			if ally and is_same(ally.record, entry) and ally.kind == of_kind and ally.is_alive():
				return ally
	return null

func _ready() -> void:
	add_to_group(GROUP)
	_player = get_tree().get_first_node_in_group("player") as Player
	collision_layer = 0
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.6
	shape.shape = capsule
	shape.position.y = 0.8
	add_child(shape)
	display_name = ("Restless " if kind == Kind.ZOMBIE else "Risen ") + definition.display_name
	var base_h: float = Constants.MOB_BASE_HEALTH.get(definition.archetype_category, 55.0)
	max_life = base_h * definition.health_multiplier * AreaLevel.health_scale(level) * (ZOMBIE_LIFE if kind == Kind.ZOMBIE else RAISED_LIFE) * life_mult
	life = max_life
	_install_model()
	SmokePuff.spawn(get_parent(), global_position, 1.2, Color(0.4, 0.9, 0.5))

func is_alive() -> bool:
	return not _dead and life > 0.0

func _install_model() -> void:
	if definition.model_scene == null:
		return
	_model = definition.model_scene.instantiate() as Node3D
	add_child(_model)
	_model.scale = Vector3.ONE * definition.scale_modifier
	_model.rotation.y = definition.model_yaw_offset
	_model.position.y = definition.model_hover
	_yaw_offset = definition.model_yaw_offset
	DrawDistance.apply(_model, DrawDistance.ACTOR_RANGE)
	body_height = maxf(_model_top(), 1.0)
	if definition.body_height_override > 0.0:
		body_height = definition.body_height_override * definition.scale_modifier
	var anim_tree := _model.get_node_or_null("AnimationTree") as AnimationTree
	if anim_tree and definition.animation_set:
		_anim = EnemyAnimationController.new()
		add_child(_anim)
		_anim.setup(anim_tree, definition.animation_set)
	var overlay := StandardMaterial3D.new()
	overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay.albedo_color = Color(0.3, 0.45, 0.18, 0.42) if kind == Kind.ZOMBIE else Color(0.45, 1.0, 0.6, 0.16)
	for node in _model.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).material_overlay = overlay

func _model_top() -> float:
	var top := 0.0
	for node in _model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh:
			var box: AABB = (global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
			top = maxf(top, box.end.y)
	return top

func _physics_process(delta: float) -> void:
	if _dead:
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player == null:
			return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	if global_position.distance_to(_player.global_position) > TELEPORT:
		global_position = _player.global_position + _flat(-_player.global_transform.basis.z).normalized() * -2.0 + Vector3.UP * 0.3
		_target = null
	_retarget -= delta
	if _retarget <= 0.0 or not _valid(_target):
		_retarget = RETARGET_SEC
		_target = _nearest_enemy()
	_cooldown -= delta
	var goal := _player.global_position
	var stop := FOLLOW_DISTANCE
	if _target:
		goal = _target.global_position
		stop = _reach() + _target.body_radius
	var to_goal := _flat(goal - global_position)
	var speed := definition.move_speed * (ZOMBIE_SPEED if kind == Kind.ZOMBIE else 1.0)
	if _windup >= 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
		_windup -= delta
		if _windup < 0.0:
			_strike()
	elif to_goal.length() > stop:
		var dir := _path_direction(goal, to_goal.normalized())
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		if _target and _cooldown <= 0.0:
			_begin_attack()
	move_and_slide()
	_face(to_goal if to_goal.length() > 0.1 else Vector3.ZERO, delta)
	if _anim:
		_anim.set_speed(Vector2(velocity.x, velocity.z).length())
	if record:
		record["life"] = life / max_life

func _reach() -> float:
	return definition.attack_range if definition.is_ranged and kind == Kind.REANIMATED else minf(definition.attack_range, 2.2)

func _face(dir: Vector3, delta: float) -> void:
	if _model == null or dir == Vector3.ZERO:
		return
	var yaw := atan2(dir.x, dir.z) + _yaw_offset - global_rotation.y
	_model.rotation.y = lerp_angle(_model.rotation.y, yaw, clampf(8.0 * delta, 0.0, 1.0))

func _attack_speed() -> float:
	return 1.0 + (_player.stat_sheet.get_misc_bonus("minion_attack_speed") / 100.0 if _player.stat_sheet else 0.0)

func _begin_attack() -> void:
	_windup = WINDUP / _attack_speed()
	if _anim:
		_anim.play_attack(_windup)

func _strike() -> void:
	_cooldown = maxf(definition.attack_cooldown, 0.6) / _attack_speed()
	if not _valid(_target):
		return
	if _target.global_position.distance_to(global_position) > _reach() + _target.body_radius + 0.8:
		return
	var target := _target
	if definition.is_ranged and kind == Kind.REANIMATED:
		var from := global_position + Vector3.UP * body_height * 0.7
		var to := target.global_position + Vector3.UP * target.body_height * 0.5
		SpellFx.flash(get_parent(), from, Color(RANGED_BOLT_COLOR * 2.0, 0.7), 0.5, 0.12)
		SpellFx.burst(get_parent(), to, RANGED_BOLT_COLOR, 12, Vector2(2.0, 4.0), 0.35, Vector2(0.04, 0.1))
	_deal(target)

## One hit, sized to kill a same-level monster of its own kind in
## RAISED_HITS_TO_KILL, then the raising spell's level and Minion damage.
func _hit_damage() -> float:
	var base_h: float = Constants.MOB_BASE_HEALTH.get(definition.archetype_category, 55.0)
	var hit := base_h * definition.health_multiplier * AreaLevel.health_scale(level) / RAISED_HITS_TO_KILL
	hit *= (1.0 + SPELL_LEVEL_MORE * (spell_level - 1)) * (ZOMBIE_DAMAGE if kind == Kind.ZOMBIE else 1.0) * damage_mult
	if _player.stat_sheet:
		hit *= 1.0 + _player.stat_sheet.get_misc_bonus("minion_damage") / 100.0
	return hit * randf_range(0.85, 1.15)

func _deal(target: Enemy) -> void:
	var damage := _hit_damage()
	var damage_type := definition.damage_type
	if target.take_damage(damage, damage_type, true):
		DamageMeter.label = display_name
		EventBus.damage_dealt.emit(_player, target, damage, damage_type, false, false)

## An enemy's hit on this ally.
func take_hit(amount: float, _damage_type: int = 0) -> void:
	if not is_alive():
		return
	life -= amount
	if _model:
		_flash()
	if life <= 0.0:
		_die()

func _flash() -> void:
	var tween := create_tween()
	_model.scale = Vector3.ONE * definition.scale_modifier * 1.04
	tween.tween_property(_model, "scale", Vector3.ONE * definition.scale_modifier, 0.12)

func _die() -> void:
	_dead = true
	life = 0.0
	GameState.undead_allies.erase(record)
	remove_from_group(GROUP)
	velocity = Vector3.ZERO
	for node in get_tree().get_nodes_in_group("enemy"):
		var enemy := node as Enemy
		if enemy and enemy.move_target == self:
			enemy.move_target = null
	SmokePuff.spawn(get_parent(), global_position, 1.0, Color(0.3, 0.5, 0.3))
	var linger := 0.6
	if _anim:
		_anim.play_death()
		linger = _anim.get_death_duration()
	get_tree().create_timer(linger + 0.4, false).timeout.connect(queue_free)

## Untyped: a freed target can't be passed as an Enemy.
func _valid(e) -> bool:
	return is_instance_valid(e) and e.is_in_group("enemy") and e.health.is_alive() \
		and e.global_position.distance_to(_player.global_position) <= LEASH

func _nearest_enemy() -> Enemy:
	var best: Enemy = null
	var best_d := SEEK_RANGE
	for node in get_tree().get_nodes_in_group("enemy"):
		var e := node as Enemy
		if e == null or not e.health.is_alive() or e.invulnerable:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < best_d and e.global_position.distance_to(_player.global_position) <= LEASH:
			best_d = d
			best = e
	return best

## Along the navigation path when the scene has one, else straight at the goal.
func _path_direction(goal: Vector3, fallback: Vector3) -> Vector3:
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) == 0 or NavigationServer3D.map_get_regions(map).is_empty():
		return fallback
	_repath_left -= get_physics_process_delta_time()
	if _repath_left <= 0.0 or goal.distance_to(_path_goal) > REPATH_GOAL_MOVE:
		_repath_left = REPATH_INTERVAL
		_path_goal = goal
		_path = NavigationServer3D.map_get_path(map, global_position, goal, true, 1)
		_path_index = 1
	while _path_index < _path.size() and _flat(_path[_path_index] - global_position).length() < WAYPOINT_REACHED:
		_path_index += 1
	if _path_index < _path.size():
		var to_next := _flat(_path[_path_index] - global_position)
		if to_next.length() > 0.01:
			return to_next.normalized()
	return fallback

static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
