extends CharacterBody3D
class_name Enemy
## Base enemy. Regular units are MeleeUnit/RangedUnit scenes driven by an
## EnemyDefinition (see EnemyRoster); bosses subclass this and tune values
## directly. Chase movement lives here; attacking is an optional child
## component (EnemyMeleeAttack/EnemyRangedAttack) that drives the telegraph
## calls below - chasing and attacking are decoupled.

## Rolled in _ready() unless a scene sets BOSS. Offsets drop item level.
@export var rank: Constants.EnemyRank = Constants.EnemyRank.NORMAL
@export var move_speed: float = 3.0
@export var chase_range: float = 15.0
## Distance to close to and hold - melee archetypes keep this inside
## their attack range; ranged archetypes use it as a stand-off distance.
@export var stop_distance: float = 2.3
## >0 backs away once the player is closer than this (kiting).
@export var retreat_distance: float = 0.0
## Tuned to clear the Vault's gap (3m) + platform rise (1.2m) at faster
## move speeds - slow units are walled off by their own slowness.
@export var jump_velocity: float = 7.0
## Invented placeholder; definitions override it.
@export var xp_reward: float = 10.0
## Copper dropped on death.
@export var gold_reward: int = 5
## Copper per point of a coin pile placed in map data.
const COPPER_PER_DROP_POINT := 10
## Monster level: the Area Level, or the definition's own outside one.
var level: int = 1
## Set before add_child(): a level that beats the Area Level (Dredge's corpses).
var level_override: int = 0
## Set before add_child(): never joins the fight, lies down dead at once as
## a corpse for corpse spells (Dredge). No rewards, no death events.
var spawn_as_corpse := false

## Name on the hover health bar; falls back to the node's own name.
@export var display_name: String = ""

## Overrides the stats/visuals above at the start of _ready(); null keeps
## the scene/subclass values.
@export var definition: EnemyDefinition = null

var faction: String = ""
var armor_value: float = 0.0    # Physical mitigation in take_damage(), same curve as the player's (DamageCalculator.physical_mitigation)
## Elemental and Esoteric Resistance (percent), lowered by Penetration and Shred.
var resistance: float = 0.0
var evasion_value: float = 0.0  # dodge chance vs player weapon attacks only (take_damage()'s can_evade)
# Flat damage-absorb pool set at spawn from definition.ward_percent; no regen.
var _ward_pool: float = 0.0
var _ward_current: float = 0.0

func get_display_name() -> String:
	return display_name if display_name != "" else name

func get_ward() -> float:
	return _ward_current

func get_ward_max() -> float:
	return _ward_pool

## Removes up to `amount` Ward (drain-on-hit modifiers); returns what it took.
func drain_ward(amount: float) -> float:
	var drained := minf(amount, _ward_current)
	_ward_current -= drained
	return drained

## Body size, fitted to the installed model by _fit_body_to_model(); the
## defaults match Enemy.tscn's placeholder capsule.
var body_height: float = 1.9
var body_radius: float = 0.45


@onready var health: HealthComponent = $HealthComponent
@onready var stance: StanceComponent = $StanceComponent
@onready var composure: ComposureComponent = $ComposureComponent
@onready var status_effects: StatusEffectComponent = $StatusEffectComponent
@onready var attack_hitbox: Area3D = $AttackHitbox

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _player: Player
var _gap_jumping: bool = false

## Set by _apply_model() when the definition supplies a real model.
var _anim_controller: EnemyAnimationController
var _model_root: Node3D
## Ailments drawn on the body and the corpse's look (AilmentVisuals).
var ailment_visuals: AilmentVisuals
## The type of the last hit that got through to Life: the killing blow's, at death.
var last_damage_type: int = Constants.DamageType.KINETIC
var _last_hit_react_msec: int = 0
const HIT_REACT_MIN_INTERVAL_MSEC := 600   # a flinch on every hit would keep a fast attacker locked in HitReact
const MODEL_TURN_SPEED := 8.0
const DEATH_LINGER_SEC := 1.5              # corpse stays after the death clip ends
const DEATH_FADE_SEC := 0.8
const DEATH_SINK := 0.3
const DEATH_ASH_COLOR := Color(0.35, 0.3, 0.28, 0.8)
## Yaw (radians) added when turning the model toward the player. 0.0 =
## the model's local +Z is its front (glTF/UAL convention, so rotating by
## atan2(dir.x, dir.z) points it at the player); a model whose front is
## another axis sets the difference (Arator's front is +X: -PI/2).
var model_forward_yaw_offset: float = 0.0

## In combat while the player is within detection range or for this long
## after the last hit; drives the hover health bar.
const OUT_OF_COMBAT_GRACE_MSEC := 5000
var _last_combat_msec: int = -OUT_OF_COMBAT_GRACE_MSEC - 1

func is_in_combat() -> bool:
	return Time.get_ticks_msec() - _last_combat_msec < OUT_OF_COMBAT_GRACE_MSEC

func mark_in_combat() -> void:
	_last_combat_msec = Time.get_ticks_msec()

## The other members of this enemy's spawn pack (shared Array, set by
## GeneratedMap._spawn_pack()). Hitting one pulls the whole pack in.
var pack: Array = []
## Enemies this close to one that's first hit join in too (no pack needed).
const ALERT_RADIUS := 10.0

## Puts this enemy in combat, as if hit, so it chases the player.
func alert() -> void:
	_last_combat_msec = Time.get_ticks_msec()

func _alert_pack(newly_aware: bool) -> void:
	for member in pack:
		if is_instance_valid(member) and member != self:
			member.alert()
	if not newly_aware:
		return
	for node in get_tree().get_nodes_in_group("enemy"):
		var other := node as Enemy
		if other and other != self and not other.is_in_combat() and other.global_position.distance_squared_to(global_position) <= ALERT_RADIUS * ALERT_RADIUS:
			other.alert()

func _ready() -> void:
	_apply_definition()
	health.died.connect(_on_died)
	# Separate from _on_died() so it fires at the moment of death even when a
	# subclass override (FigmentBoss) awaits a death animation before super.
	health.died.connect(func(): EventBus.enemy_died.emit(self))
	health.died.connect(_clear_corpse_dots, CONNECT_DEFERRED)
	EventBus.damage_dealt.connect(_on_damage_dealt_mark_crit)
	if not spawn_as_corpse:
		add_to_group("enemy")
	collision_mask |= 1 << (WaterBuilder.BANK_WALL_LAYER - 1)  # river banks
	var head_zone := get_node_or_null("HeadZone")
	if head_zone:
		head_zone.add_to_group("critical_spots")
	_player = get_tree().get_first_node_in_group("player") as Player
	composure.riposte_opened.connect(_on_riposte_opened)
	status_effects.effect_applied.connect(_on_status_effect_changed)
	status_effects.effect_expired.connect(_on_status_effect_changed)
	_apply_model()
	ailment_visuals = AilmentVisuals.attach(self)
	# Deferred so archetype subclasses' own health.max_health (set after
	# super._ready()) isn't overwritten by this.
	call_deferred("_apply_map_modifiers")
	if spawn_as_corpse:
		_lie_as_corpse()

## Dredge: falls straight into its death pose and lies as a corpse.
func _lie_as_corpse() -> void:
	collision_layer = 0
	velocity = Vector3.ZERO
	set_physics_process(false)
	for child in get_children():
		child.set_physics_process(false)
	var head_zone := get_node_or_null("HeadZone") as Area3D
	if head_zone:
		head_zone.set_deferred("monitorable", false)
	if _anim_controller:
		_anim_controller.play_death()
		await get_tree().create_timer(_anim_controller.get_death_duration(), false).timeout
		if not is_instance_valid(_anim_controller):
			return
		_anim_controller.hold_pose()
	Corpses.register(self)

## Copies an EnemyDefinition's stats onto this enemy and its attack
## component (if any). Runs first in _ready(), so anything a subclass sets
## after super._ready() still wins - a definition-driven subclass simply
## doesn't set those values itself.
func _apply_definition() -> void:
	if definition == null:
		level = maxi(AreaLevel.current(), 1)
		return
	display_name = definition.display_name
	faction = definition.faction
	move_speed = definition.move_speed
	chase_range = definition.chase_range
	stop_distance = definition.stop_distance
	# A melee unit stops inside its swing range: one that parked at
	# stop_distance >= attack_range (the 2.3 m default against a 2.2 m reach)
	# never swung at a player standing still.
	if not definition.is_ranged and definition.attack_range > 0.0 and definition.archetype_category != "boss":
		stop_distance = minf(stop_distance, definition.attack_range * MELEE_STOP_SHARE)
	retreat_distance = definition.retreat_distance
	armor_value = definition.armor_value
	evasion_value = definition.evasion_value
	# Area Level (AreaLevel.current()) sets every monster's level; outside
	# a Figment or Pinnacle the definition's own level stands.
	level = AreaLevel.current() if AreaLevel.current() > 0 else definition.mob_level
	if level_override > 0:
		level = level_override
	evasion_value = DamageCalculator.enemy_evasion_at_level(definition.evasion_value, level)
	armor_value = DamageCalculator.enemy_armour_at_level(definition.armor_value, level)
	var scaled_health := _level_scaled_health(level)
	var scaled_damage := _level_scaled_damage(level)
	health.max_health = scaled_health
	health.current_health = scaled_health
	_reset_ward()
	xp_reward = definition.xp_reward
	gold_reward = AreaLevel.coin_drop(randi_range(definition.gold_reward_min, definition.gold_reward_max), level, definition.archetype_category == "boss")

	var melee := get_node_or_null("MeleeAttack") as EnemyMeleeAttack
	if melee:
		melee.damage_amount = scaled_damage
		melee.damage_type = definition.damage_type
		melee.attack_range = definition.attack_range
		melee.recovery_duration = definition.attack_cooldown
		_fit_hitbox_reach(definition.attack_range)
	var ranged := get_node_or_null("RangedAttack") as EnemyRangedAttack
	if ranged:
		ranged.damage_amount = scaled_damage
		ranged.damage_type = definition.damage_type
		ranged.fire_range = definition.attack_range
		ranged.cooldown_duration = definition.attack_cooldown

## The strike sphere round the body reaches as far as a swing starts from;
## a long-reach unit (the Herald, Ataras) used to swing from out of reach
## and never connect.
func _fit_hitbox_reach(reach: float) -> void:
	var shape_node := attack_hitbox.get_node_or_null("CollisionShape3D") as CollisionShape3D
	var sphere := shape_node.shape as SphereShape3D if shape_node else null
	if sphere == null or sphere.radius >= reach:
		return
	sphere = sphere.duplicate() as SphereShape3D
	sphere.radius = reach
	shape_node.shape = sphere

## Level curve: Constants.MOB_BASE_* at level 1 for the definition's
## archetype_category, compounding per level and Figment Tier (AreaLevel).
func _level_scaled_health(at_level: int) -> float:
	var base_h: float = Constants.MOB_BASE_HEALTH.get(definition.archetype_category, 55.0)
	return base_h * definition.health_multiplier * AreaLevel.health_scale(at_level, AreaLevel.current_tier())

func _level_scaled_damage(at_level: int) -> float:
	var base_d: float = Constants.MOB_BASE_DAMAGE.get(definition.archetype_category, 10.0)
	return base_d * definition.damage_multiplier * AreaLevel.damage_scale(at_level, AreaLevel.current_tier())

## Refills the Ward pool to definition.ward_percent of current max health.
## Called whenever max health is (re)derived, so it tracks tier/rarity scaling.
func _reset_ward() -> void:
	var percent := (definition.ward_percent if definition else 0.0) + (rarity_component.get_ward_percent() if rarity_component else 0.0)
	if percent <= 0.0:
		return
	_ward_pool = health.max_health * percent
	_ward_current = _ward_pool

## Refills Ward once delay seconds have passed since the last hit taken.
func recharge_ward_if_idle(delay: float) -> void:
	if _ward_current < _ward_pool and Time.get_ticks_msec() - _last_damaged_msec >= int(delay * 1000.0):
		_ward_current = _ward_pool

## Regains percent_per_second of the Ward pool once delay seconds have
## passed since the last hit taken.
func regen_ward_if_idle(delay: float, percent_per_second: float, delta: float) -> void:
	if _ward_current < _ward_pool and Time.get_ticks_msec() - _last_damaged_msec >= int(delay * 1000.0):
		_ward_current = minf(_ward_pool, _ward_current + _ward_pool * percent_per_second * delta)

var _last_damaged_msec: int = -100000

## The EnemyRarityComponent added at spawn, or null (looked up lazily: it's
## attached after the enemy is created).
var rarity_component: EnemyRarityComponent:
	get:
		if _rarity_component == null or not is_instance_valid(_rarity_component):
			_rarity_component = get_node_or_null("EnemyRarityComponent") as EnemyRarityComponent
		return _rarity_component
var _rarity_component: EnemyRarityComponent

## Rarity affixes and Champion auras on top of Map scaling.
func get_attack_speed_multiplier() -> float:
	var mult := rarity_component.get_attack_speed_multiplier() if rarity_component else 1.0
	mult *= (1.0 + map_mod("monster_attack_speed")) * (1.0 + _boss_mod("boss_speed")) * _hellscape_speed()
	return maxf(mult * (status_effects.get_action_speed_multiplier() if status_effects else 1.0), 0.1)

## ---- Figment mods (FigmentMods) ----------------------------------------

## The Figment boss and Ascendants also take the boss_* mods.
func is_map_boss_target() -> bool:
	return rarity_component != null and rarity_component.rarity == Constants.EnemyRarity.ASCENDANT

## The active Figment's mod as a fraction (25% -> 0.25); 0 outside a Figment.
func map_mod(key: String) -> float:
	return GameState.active_map.mod_value(key) / 100.0 if GameState.active_map else 0.0

func _boss_mod(key: String) -> float:
	return map_mod(key) if is_map_boss_target() else 0.0

func _hellscape_speed() -> float:
	return GameState.active_map.monster_speed_mult() if GameState.active_map else 1.0

func get_map_move_speed_multiplier() -> float:
	return (1.0 + map_mod("monster_move_speed")) * (1.0 + _boss_mod("boss_speed")) * _hellscape_speed()

## Radius scale for this enemy's area abilities (BossBrain, novas, explosions).
func get_area_multiplier() -> float:
	return (1.0 + map_mod("monster_area")) * (1.0 + _boss_mod("boss_area"))

## Speeds up ability telegraphs (BossBrain), never below MIN_TELEGRAPH_SHARE.
func get_cast_speed_multiplier() -> float:
	return (1.0 + map_mod("monster_cast_speed")) * (1.0 + _boss_mod("boss_speed")) * _hellscape_speed()

func get_projectile_speed_multiplier() -> float:
	return (1.0 + map_mod("monster_projectile_speed")) * (1.0 + _boss_mod("boss_projectile_speed"))

func get_extra_projectiles() -> int:
	return roundi(map_mod("monster_projectiles") * 100.0)

## Every monster's crit chance before the Figment's crit mod adds to it.
const BASE_CRIT_CHANCE := 0.05

## A hit's damage after a crit roll: BASE_CRIT_CHANCE plus the Figment's crit
## mod, which alone raises crit damage. A crit is announced so the player's
## take_damage() can tell it apart (HurtDistortion).
func roll_crit(amount: float) -> float:
	var mod := map_mod("monster_crit")
	if randf() < BASE_CRIT_CHANCE + mod:
		var crit := amount * (FigmentMods.MONSTER_BASE_CRIT_MULTIPLIER + mod * FigmentMods.CRIT_DAMAGE_PER_CHANCE)
		EventBus.enemy_crit_rolled.emit(self, crit)
		return crit
	return amount

## [fraction, damage type] of each hit the Figment's conversion mod turns
## into another type (Player.take_damage() splits it), or [] for none.
func get_map_conversion() -> Array:
	var affix: ItemAffix = GameState.active_map.get_mod("monster_conversion") if GameState.active_map else null
	if affix == null or affix.damage_type < 0:
		return []
	return [clampf(affix.value / 100.0, 0.0, 1.0), affix.damage_type]

## The type an attack deals: a damage-conversion affix (Dreamer) overrides it.
func convert_attack_type(damage_type: int) -> int:
	var converted := rarity_component.get_damage_conversion() if rarity_component else -1
	return converted if converted != -1 else damage_type

## Replaces the placeholder capsule with the definition's model and, if the
## model carries an "AnimationTree" node and the definition an AnimationSet,
## drives it through an EnemyAnimationController.
func _apply_model() -> void:
	if definition == null or definition.model_scene == null:
		return
	_install_model(definition.model_scene, definition.animation_set, definition.scale_modifier, definition.model_yaw_offset, definition.model_hover)

func _install_model(model_scene: PackedScene, anim_set: AnimationSet, model_scale: float, yaw_offset: float, hover: float = 0.0) -> void:
	var placeholder := get_node_or_null("MeshInstance3D")
	if placeholder:
		placeholder.queue_free()
	var model := model_scene.instantiate() as Node3D
	add_child(model)
	model.scale = Vector3.ONE * model_scale
	model.rotation.y = yaw_offset
	model.position.y = hover
	model_forward_yaw_offset = yaw_offset
	_model_root = model
	_fit_body_to_model(model)
	DrawDistance.apply(model, DrawDistance.ACTOR_RANGE)
	var anim_tree := model.get_node_or_null("AnimationTree") as AnimationTree
	if anim_tree and anim_set:
		var controller := EnemyAnimationController.new()
		add_child(controller)
		controller.setup(anim_tree, anim_set)
		_anim_controller = controller

const MIN_BODY_HEIGHT := 1.0
const MAX_BODY_RADIUS := 0.9
const BODY_RADIUS_PER_WIDTH := 0.22
const HEAD_RADIUS_PER_HEIGHT := 0.09

## Sizes the collision capsule, HeadZone and overhead markers to the model's
## rest-pose bounds, so tall units are hittable all the way up. Radius is
## capped so big models still fit through doorways.
func _fit_body_to_model(model: Node3D) -> void:
	var bounds := _model_bounds(model)
	if bounds.size == Vector3.ZERO:
		return
	body_height = maxf(bounds.end.y, MIN_BODY_HEIGHT)
	body_radius = clampf(maxf(bounds.size.x, bounds.size.z) * BODY_RADIUS_PER_WIDTH, 0.35, minf(MAX_BODY_RADIUS, body_height * 0.45))
	if definition and definition.body_height_override > 0.0:
		body_height = definition.body_height_override * model.scale.y
	if definition and definition.body_radius_override > 0.0:
		body_radius = definition.body_radius_override * model.scale.y
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision and collision.shape is CapsuleShape3D:
		var capsule := collision.shape.duplicate() as CapsuleShape3D
		capsule.radius = body_radius
		capsule.height = body_height
		collision.shape = capsule
		collision.position.y = body_height / 2.0
	var head_zone := get_node_or_null("HeadZone") as Area3D
	if head_zone:
		var head_radius := clampf(body_height * HEAD_RADIUS_PER_HEIGHT, 0.18, 0.45)
		head_zone.position.y = body_height - head_radius
		var head_shape := head_zone.get_node("CollisionShape3D") as CollisionShape3D
		var sphere := head_shape.shape.duplicate() as SphereShape3D
		sphere.radius = head_radius
		head_shape.shape = sphere
		_find_head_bone(model)
	attack_hitbox.position.y = body_height / 2.0

func _model_bounds(model: Node3D) -> AABB:
	var bounds := AABB()
	var to_local := global_transform.affine_inverse()
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var box: AABB = (to_local * mesh.global_transform) * mesh.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	return bounds

## Distance from point to the surface of the body capsule (0 when inside),
## so area effects reach big units by their edge, not their centre.
func distance_to_body(point: Vector3) -> float:
	var axis_y := clampf(point.y, global_position.y, global_position.y + body_height)
	return maxf(point.distance_to(Vector3(global_position.x, axis_y, global_position.z)) - body_radius, 0.0)

## The model's head bone, when it has one: the crit spot follows it
## through animations. Otherwise the HeadZone at the top of the body.
var _head_skeleton: Skeleton3D
var _head_bone := -1
## Centre of the head's vertices in the head bone's space.
var _head_local := Vector3.ZERO
## Per model scene: [bone name, head centre in bone space], or [] for none.
static var _head_cache := {}

func _find_head_bone(model: Node3D) -> void:
	_head_skeleton = null
	_head_bone = -1
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skeleton := skeletons[0] as Skeleton3D
	var key := model.scene_file_path
	if not _head_cache.has(key) or key == "":
		_head_cache[key] = _measure_head(model, skeleton)
	var entry: Array = _head_cache[key]
	if entry.is_empty():
		return
	_head_bone = skeleton.find_bone(entry[0])
	if _head_bone >= 0:
		_head_skeleton = skeleton
		_head_local = entry[1]

## Picks the head bone (a rider's over its mount's) and averages the mesh
## vertices mostly weighted to it or the bones under it (WC3 heads hang off
## child bones), in the head bone's rest space.
static func _measure_head(model: Node3D, skeleton: Skeleton3D) -> Array:
	var best := -1
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i).to_lower()
		if not bone.contains("head") or bone.contains("end") or bone.contains("top"):
			continue
		if best < 0 or (skeleton.get_bone_name(best).to_lower().contains("mount") and not bone.contains("mount")):
			best = i
	if best < 0:
		return []
	var bone_name := skeleton.get_bone_name(best)
	var head_bones := {best: true}
	var stack: Array[int] = [best]
	while not stack.is_empty():
		for child in skeleton.get_bone_children(stack.pop_back()):
			head_bones[child] = true
			stack.append(child)
	var to_head := skeleton.get_bone_global_rest(best).affine_inverse()
	var sum := Vector3.ZERO
	var count := 0
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		var binds := {}
		for b in mi.skin.get_bind_count():
			var bone_index := mi.skin.get_bind_bone(b)
			if bone_index < 0:
				bone_index = skeleton.find_bone(mi.skin.get_bind_name(b))
			if head_bones.has(bone_index):
				binds[b] = true
		if binds.is_empty():
			continue
		for s in mi.mesh.get_surface_count():
			var arrays := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if arrays[Mesh.ARRAY_BONES] == null or arrays[Mesh.ARRAY_WEIGHTS] == null or verts.is_empty():
				continue
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var per: int = bones.size() / verts.size()
			for v in verts.size():
				var w := 0.0
				for k in per:
					if binds.has(bones[v * per + k]):
						w += weights[v * per + k]
				if w >= 0.5:
					sum += to_head * verts[v]
					count += 1
	if count == 0:
		return []
	return [bone_name, sum / count]

## Head centre and radius in world space; radius 0 when there's no live HeadZone.
func get_critical_spot() -> Dictionary:
	var head_zone := get_node_or_null("HeadZone") as Area3D
	if head_zone == null or not head_zone.monitorable:
		return {"centre": Vector3.ZERO, "radius": 0.0}
	var sphere := (head_zone.get_node("CollisionShape3D") as CollisionShape3D).shape as SphereShape3D
	var radius := sphere.radius if sphere else 0.0
	if is_instance_valid(_head_skeleton) and _head_bone >= 0:
		var pose := _head_skeleton.global_transform * _head_skeleton.get_bone_global_pose(_head_bone)
		return {"centre": pose * _head_local, "radius": radius}
	return {"centre": head_zone.global_position, "radius": radius}

## Headshot test for a projectile: was it inside the head (plus margin)
## when it struck the body?
func is_critical_spot_point(point: Vector3, margin: float = 0.1) -> bool:
	var spot := get_critical_spot()
	return spot["radius"] > 0.0 and point.distance_to(spot["centre"]) <= spot["radius"] + margin

## Headshot test for melee: does the aim ray pass through the head?
func is_critical_spot_aimed(origin: Vector3, direction: Vector3) -> bool:
	var spot := get_critical_spot()
	if spot["radius"] <= 0.0:
		return false
	var dir := direction.normalized()
	var to_centre: Vector3 = spot["centre"] - origin
	var along := to_centre.dot(dir)
	return along >= 0.0 and (to_centre - dir * along).length() <= spot["radius"]

## Where a blow along the aim ray meets the body: the head when the ray passes
## through it, else the point of the body capsule nearest the ray (height
## kept on the torso and legs) on the side facing `origin`. Melee picks
## targets in a cone, so the ray need not touch the body at all.
func body_hit_point(origin: Vector3, direction: Vector3) -> Vector3:
	if is_critical_spot_aimed(origin, direction):
		var spot := get_critical_spot()
		return (spot["centre"] as Vector3) - direction.normalized() * float(spot["radius"]) * 0.8
	var dir := direction.normalized()
	var base := global_position
	# Closest approach between the aim ray and the body's vertical axis.
	var w := origin - base
	var b := dir.dot(Vector3.UP)
	var d := dir.dot(w)
	var e := w.y
	var denom := 1.0 - b * b
	var axis_t := (e - b * d) / denom if denom > 0.0001 else e
	var y := clampf(axis_t, body_height * 0.25, body_height * 0.9)
	var on_axis := base + Vector3.UP * y
	var out := origin - on_axis
	out.y = 0.0
	return on_axis + (out.normalized() * body_radius if out.length() > 0.01 else Vector3.ZERO)

## Turns the model (not the body - collision/hitboxes stay symmetric) toward
## the player, and feeds ground speed to the animation tree.
func _update_model(delta: float) -> void:
	if _model_root == null or not health.is_alive():
		return
	if is_instance_valid(_player):
		var heading_for_target := is_instance_valid(move_target)
		var to_player := (move_target.global_position if heading_for_target else _player.global_position) - global_position
		to_player.y = 0.0
		if not is_planted() and not is_reeling() and to_player.length() > 0.1 and ((to_player.length() <= chase_range and not dormant) or is_in_combat() or heading_for_target):
			var target_yaw := atan2(to_player.x, to_player.z) + model_forward_yaw_offset - global_rotation.y
			var turn := definition.turn_speed if definition and definition.turn_speed > 0.0 else MODEL_TURN_SPEED
			_model_root.rotation.y = lerp_angle(_model_root.rotation.y, target_yaw, clamp(turn * delta, 0.0, 1.0))
	if _anim_controller:
		_anim_controller.set_speed(Vector2(velocity.x, velocity.z).length())

func is_reeling() -> bool:
	return composure != null and composure.is_riposte_open()

## A front-guarded unit plants its feet mid-swing and mid-cast, which is
## when the player gets round it.
func is_planted() -> bool:
	return definition != null and definition.front_guard > 0.0 and is_attack_locked()

## Whether its melee swing can catch someone at `point`, inside its reach.
func swing_reaches(_point: Vector3) -> bool:
	return true

## Extra damage for hitting a weak spot (a dragon's heart), asked right before
## the hit's take_damage(). `direction` is zero for a shot that isn't aimed by ray.
func weak_spot_multiplier(_point: Vector3, _origin: Vector3, _direction: Vector3) -> float:
	return 1.0

## Where the player's swings measure to: {"point", "radius"}.
func melee_mark(_eye: Vector3) -> Dictionary:
	return {"point": global_position + Vector3(0, PlayerMeleeAttack.ENEMY_AIM_HEIGHT, 0), "radius": PlayerMeleeAttack.ENEMY_BODY_RADIUS}

## Status icons and the riposte window show on the health bars (StatusIconRow,
## BarShatter); this stays for subclasses that react to a status change.
func _on_status_effect_changed(_effect_id: String) -> void:
	pass

## Parried or Composure-broken: whatever it was doing is cancelled and it
## reels for `seconds`, open to a Riposte. Even unstoppable enemies do.
func _on_riposte_opened(seconds: float) -> void:
	_staggered_until_msec = Time.get_ticks_msec() + int(seconds * 1000.0)
	_lunge_left = 0.0
	for path in ["MeleeAttack", "RangedAttack"]:
		var attack := get_node_or_null(path)
		if attack and attack.has_method("interrupt"):
			attack.interrupt()
	status_effects.apply_timed_effect("stun", seconds)
	if health.is_alive():
		_play_reeling(seconds, not composure.is_broken)

## Bosses and unstoppable enemies reel only when their Composure breaks.
func opens_on_parry() -> bool:
	if not health.is_alive() or rank == Constants.EnemyRank.BOSS or immovable:
		return false
	if definition and definition.archetype_category == "boss":
		return false
	return rarity_component == null or not rarity_component.is_unstoppable()

## The reeling clip stretched over `seconds`; a model without one long enough
## is thrown back on its heels and sways there instead.
const REEL_LEAN_DEG := 20.0
const REEL_SWAY_DEG := 5.0
var _reel_tween: Tween
var _reel_rest := Vector3.ZERO

func _play_reeling(seconds: float, parried: bool) -> void:
	if _anim_controller and _anim_controller.play_reeling(seconds, parried):
		return
	if _model_root == null:
		return
	if _anim_controller:
		_anim_controller.stop_attack()
	if _evade_tween and _evade_tween.is_valid():
		_evade_tween.kill()
		_model_root.position = _evade_rest
		_model_root.rotation.z = 0.0
	if _reel_tween and _reel_tween.is_valid():
		_reel_tween.kill()
	else:
		_reel_rest = _model_root.rotation
	# Backwards for the model, whichever way its mesh faces.
	var back := Vector2(-cos(model_forward_yaw_offset), -sin(model_forward_yaw_offset))
	var lean := deg_to_rad(REEL_LEAN_DEG)
	var sway := deg_to_rad(REEL_SWAY_DEG)
	var sway_step := maxf(seconds - 0.4, 0.2) / 4.0
	_reel_tween = create_tween()
	_reel_step(back * lean, 0.12, Tween.EASE_OUT)
	for i in 4:
		_reel_step(back * (lean - sway * (1.0 if i % 2 == 0 else 0.0)), sway_step, Tween.EASE_IN_OUT)
	_reel_step(Vector2.ZERO, 0.28, Tween.EASE_IN_OUT)

## One tween step to `tilt` (x and z radians off the rest rotation).
func _reel_step(tilt: Vector2, seconds: float, ease_type: Tween.EaseType) -> void:
	_reel_tween.tween_property(_model_root, "rotation:x", _reel_rest.x + tilt.x, seconds).set_trans(Tween.TRANS_SINE).set_ease(ease_type)
	_reel_tween.parallel().tween_property(_model_root, "rotation:z", _reel_rest.z + tilt.y, seconds).set_trans(Tween.TRANS_SINE).set_ease(ease_type)

## Applies the Figment's monster mods and the rarity health multiplier (which
## applies even without an active Map). Level scaling already happened in
## _apply_definition().
func _apply_map_modifiers() -> void:
	var rarity_mult := rarity_component.get_health_multiplier() if rarity_component else 1.0
	if GameState.active_map == null:
		if rarity_mult != 1.0:
			health.max_health *= rarity_mult
			health.current_health = health.max_health
			_reset_ward()
		return
	var base_health: float = _level_scaled_health(level) if definition else health.max_health
	health.max_health = base_health * GameState.active_map.monster_life_mult() * rarity_mult * (1.0 + _boss_mod("boss_life"))
	health.current_health = health.max_health
	_reset_ward()

func get_outgoing_damage_multiplier() -> float:
	var mult := status_effects.get_outgoing_damage_multiplier() if status_effects else 1.0
	if status_effects and status_effects.has_effect("unraveling"):
		mult *= 1.0 - minf(GearEffects.player_bonus(get_tree(), "unraveled_damage_reduction") / 100.0, 0.9)
	if rarity_component:
		mult *= rarity_component.get_damage_multiplier()
	if GameState.active_map == null:
		return mult
	mult *= (1.0 + map_mod("monster_damage")) * (1.0 + _boss_mod("boss_damage"))
	return GameState.active_map.monster_damage_mult() * mult

## Horizontal velocity added on top of chase movement for one physics frame
## (Black Hole's pull). Goes through move_and_slide(), so it can't push an
## enemy through walls.
var _pull := Vector3.ZERO
## When set, the enemy walks to and faces this node instead of the player
## (a Herald's Maw-touched soldier heading for an Anchor pylon).
var move_target: Node3D = null
## Calm life in the open world (CreatureBand): above 0 it strolls to move_target
## at this share of its speed without counting as in combat.
var wander_pace := 0.0
## Stands where it is and notices nobody by itself; a hit still wakes it.
var dormant := false

func apply_pull(pull_velocity: Vector3) -> void:
	if rarity_component and rarity_component.is_unstoppable():
		return
	_pull += Vector3(pull_velocity.x, 0.0, pull_velocity.z)

## Melee hit shove: horizontal velocity that bleeds off over a few frames.
var _knockback := Vector3.ZERO
const KNOCKBACK_FRICTION := 22.0
const BOSS_KNOCKBACK_SCALE := 0.25

func apply_knockback(impulse: Vector3) -> void:
	if immovable or (rarity_component and rarity_component.is_unstoppable()):
		return
	if rank == Constants.EnemyRank.BOSS:
		impulse *= BOSS_KNOCKBACK_SCALE
	_knockback += Vector3(impulse.x, 0.0, impulse.z)
	if impulse.y > 0.0:
		velocity.y = maxf(velocity.y, impulse.y)

## A melee swing takes a small step in over the last moment of its wind-up,
## so it reaches a little further than it stands. Kept short: a long lunge
## read as the model sliding along the ground.
const LUNGE_MAX := 1.0
## Share of move speed a melee wind-up keeps walking in at before the step.
const WINDUP_CREEP := 0.3
## Ends the lunge this far from the target, well inside the strike sphere.
const LUNGE_STOP := 1.3
var _lunge_speed := 0.0
var _lunge_left := 0.0

## Lunges at the player for `seconds`, tracking them, LUNGE_MAX at most.
func lunge_at(target: Vector3, seconds: float) -> void:
	if rank == Constants.EnemyRank.BOSS or immovable or seconds <= 0.0 or not is_on_floor():
		return
	var to := _flat(target - global_position)
	if to.length() <= LUNGE_STOP:
		return
	# No lunging off a ledge.
	if is_nan(_floor_below(global_position + to.normalized() * minf(to.length() - LUNGE_STOP, LUNGE_MAX), 1.0)):
		return
	_lunge_speed = LUNGE_MAX / seconds
	_lunge_left = seconds

func _lunge_velocity() -> Vector3:
	if not is_instance_valid(_player):
		return Vector3.ZERO
	var to := _flat(_player.global_position - global_position)
	return to.normalized() * _lunge_speed if to.length() > LUNGE_STOP else Vector3.ZERO

## A corrupted item's "nearby enemies have reduced Resistances" aura.
const SHRED_AURA_RADIUS := 8.0

func _aura_shred() -> float:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or player.global_position.distance_to(global_position) > SHRED_AURA_RADIUS:
		return 0.0
	return GearEffects.player_bonus(get_tree(), "resistance_shred_aura")

## Staggered: interrupted in the last STAGGER_SECONDS, or Broken (Composure).
const STAGGER_SECONDS := 1.5
var _staggered_until_msec: int = 0

func is_staggered() -> bool:
	return Time.get_ticks_msec() < _staggered_until_msec or (composure != null and composure.is_broken)

## Cancels a wind-up or strike in progress and plays the stagger reaction.
func interrupt_attack() -> void:
	if rarity_component and rarity_component.is_unstoppable():
		return
	_staggered_until_msec = Time.get_ticks_msec() + int(STAGGER_SECONDS * 1000.0)
	_lunge_left = 0.0
	for path in ["MeleeAttack", "RangedAttack"]:
		var attack := get_node_or_null(path)
		if attack and attack.has_method("interrupt"):
			attack.interrupt()
	if _anim_controller and health.is_alive():
		_anim_controller.play_stagger()

const HIT_FLASH_SEC := 0.09
## Hit stop on the struck enemy only: its animation and movement pause for
## HIT_HOLD_MIN-HIT_HOLD_MAX seconds (bigger hits, relative to its Life, hold
## longer), at most once per HIT_HOLD_COOLDOWN_MSEC so rapid fire can't lock it.
const HIT_HOLD_MIN := 0.05
const HIT_HOLD_MAX := 0.12
const HIT_HOLD_COOLDOWN_MSEC := 200
var _hit_hold := 0.0
var _last_hit_hold_msec := -100000

func _start_hit_hold(amount: float) -> void:
	var now := Time.get_ticks_msec()
	if not health.is_alive() or now - _last_hit_hold_msec < HIT_HOLD_COOLDOWN_MSEC:
		return
	_last_hit_hold_msec = now
	_hit_hold = lerpf(HIT_HOLD_MIN, HIT_HOLD_MAX, clampf(amount / maxf(health.max_health, 1.0) * 5.0, 0.0, 1.0))
	if _anim_controller:
		_anim_controller.hold(_hit_hold)
static var _hit_flash_material: StandardMaterial3D

## The way the model faces, flat.
func facing() -> Vector3:
	var yaw := (_model_root.global_rotation.y if _model_root else global_rotation.y) - model_forward_yaw_offset
	return Vector3(sin(yaw), 0.0, cos(yaw))

## Rank-and-file only: bosses, elites, Champions, Ascendants and unstoppable
## units shrug off staggers and backstabs.
func is_rank_and_file() -> bool:
	if rank == Constants.EnemyRank.BOSS or immovable:
		return false
	if definition and ["elite", "boss"].has(definition.archetype_category):
		return false
	var rc := rarity_component
	return rc == null or (rc.rarity in [Constants.EnemyRarity.NORMAL, Constants.EnemyRarity.ELITE] and not rc.is_unstoppable())

## A heavy blow breaks the attack it was winding up and rocks it briefly.
const HEAVY_STAGGER_STUN := 0.6

func stagger() -> void:
	interrupt_attack()
	status_effects.apply_timed_effect("stun", HEAVY_STAGGER_STUN)

## Behind it: within 60 degrees of straight behind.
func is_behind(from: Vector3) -> bool:
	var to := from - global_position
	to.y = 0.0
	return to.length() > 0.01 and facing().dot(to.normalized()) < -0.5

## Held still through a visceral attack.
func hold_for_visceral(seconds: float) -> void:
	stagger()
	status_effects.apply_timed_effect("stun", seconds)
	_play_reeling(seconds, false)

const TELL_COLOR := Color(1.0, 0.85, 0.55)

## The glint just before a blow lands: the moment to dodge or parry (silent).
func show_attack_tell() -> void:
	if not is_inside_tree() or not is_instance_valid(_player):
		return
	var to := _player.global_position - global_position
	to.y = 0.0
	var at := global_position + Vector3.UP * body_height * 0.8 + to.normalized() * body_radius
	SpellFx.flash(get_parent(), at, TELL_COLOR, 1.1, 0.18)
	SpellFx.light_pop(get_parent(), at, TELL_COLOR, 2.0, 3.0, 0.2)

## Constructs throw sparks and grit when hit instead of blood (BloodFx).
const BLOODLESS := ["golem", "element_orb", "sand_globe"]

func bleeds() -> bool:
	var id := definition.resource_path.get_file() if definition else ""
	return not BLOODLESS.any(func(word: String) -> bool: return id.contains(word))

## Brief white overlay on every mesh of the model; runs on real time so hitstop doesn't stretch it.
func flash_hit() -> void:
	var root: Node = _model_root if _model_root else get_node_or_null("MeshInstance3D")
	if root == null:
		return
	if _hit_flash_material == null:
		_hit_flash_material = StandardMaterial3D.new()
		_hit_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_hit_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_hit_flash_material.albedo_color = Color(1.0, 1.0, 1.0, 0.55)
	var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		meshes.append(root)
	for mesh: MeshInstance3D in meshes:
		mesh.material_overlay = _hit_flash_material
	get_tree().create_timer(HIT_FLASH_SEC, true, false, true).timeout.connect(func():
		for mesh in meshes:
			if is_instance_valid(mesh) and mesh.material_overlay == _hit_flash_material:
				mesh.material_overlay = ailment_visuals.overlay() if is_instance_valid(ailment_visuals) else null)

func _physics_process(delta: float) -> void:
	if _hit_hold > 0.0:
		_hit_hold -= delta
		return
	if immovable:
		# Hovering in place (the Lord of the Elements over the Pinnacle bay).
		velocity = Vector3.ZERO
		_pull = Vector3.ZERO
		_knockback = Vector3.ZERO
		_update_model(delta)
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	_update_chase()
	velocity.x += _pull.x + _knockback.x
	velocity.z += _pull.z + _knockback.z
	_pull = Vector3.ZERO
	_knockback = _knockback.move_toward(Vector3.ZERO, KNOCKBACK_FRICTION * delta)
	if _lunge_left > 0.0:
		_lunge_left -= delta
		if not status_effects.is_stunned():
			var lunge := _lunge_velocity()
			velocity.x += lunge.x
			velocity.z += lunge.z
	# Standing still on the ground: nothing to resolve, so skip the physics
	# query (most of a large pack is idle at any moment).
	if not (is_on_floor() and velocity.is_zero_approx()):
		move_and_slide()
	_update_model(delta)

## Shrinks while the player hides in Dagger's Stealth stance.
func _detection_range() -> float:
	return chase_range * _player.stance_attack.get_detection_multiplier() if _player.stance_attack else chase_range

## A melee unit's stop distance as a share of its attack range at most.
const MELEE_STOP_SHARE := 0.85

func _update_chase() -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	if not is_instance_valid(_player) or not health.is_alive():
		velocity.x = 0.0
		velocity.z = 0.0
		return

	# Mid-air from a gap jump: don't let chase/kite logic re-steer
	# horizontal velocity until landing, or a retreating kiter can get
	# steered back over the gap mid-flight and fall through.
	if _gap_jumping:
		if is_on_floor():
			_gap_jumping = false
		else:
			return

	_pick_ally_target()
	var heading_for_target := is_instance_valid(move_target)
	var goal: Vector3 = move_target.global_position if heading_for_target else _player.global_position
	var to_player: Vector3 = goal - global_position
	to_player.y = 0.0
	var dist := to_player.length()

	var speed := move_speed * status_effects.get_move_speed_multiplier() * (rarity_component.get_move_speed_multiplier() if rarity_component else 1.0) * get_map_move_speed_multiplier() * WaterBuilder.wading_factor(global_position)
	var strolling := heading_for_target and wander_pace > 0.0
	if strolling:
		speed *= wander_pace
	if is_attack_locked():
		velocity.x = 0.0
		velocity.z = 0.0
		_last_combat_msec = Time.get_ticks_msec()
		# A melee wind-up creeps in slowly; full speed slid the swinging model.
		var melee := get_node_or_null("MeleeAttack") as EnemyMeleeAttack
		if melee and melee.is_closing_in() and rank != Constants.EnemyRank.BOSS and dist > LUNGE_STOP and not heading_for_target:
			velocity.x = to_player.x / dist * speed * WINDUP_CREEP
			velocity.z = to_player.z / dist * speed * WINDUP_CREEP
		return

	if dist <= _detection_range() and not strolling and not dormant:
		_last_combat_msec = Time.get_ticks_msec()

	# A hit from outside chase_range (landed or dodged - take_damage() marks
	# combat before its dodge roll) still pulls the enemy in, for the same
	# grace window the health bar uses.
	if ((dormant or dist > _detection_range()) and not is_in_combat() and not heading_for_target) or dist < 0.001:
		velocity.x = 0.0
		velocity.z = 0.0
		return

	var dir := to_player / dist
	if not heading_for_target:
		EnemyTactics.update(_player, get_tree())
	# A shooter without a clear shot keeps closing in (around the wall)
	# instead of standing at range.
	var blocked_shot := is_ranged_unit() and not heading_for_target and not can_see_player()
	if is_ranged_unit() and not heading_for_target and not blocked_shot and _ranged_reposition(goal, dist, dir, speed):
		pass
	elif retreat_distance > 0.0 and dist < retreat_distance and not blocked_shot:
		var away := _nav_direction(global_position - dir * 4.0, -dir)
		velocity.x = away.x * speed
		velocity.z = away.z * speed
	elif dist > stop_distance or blocked_shot or _off_ring_slot(goal, dist, heading_for_target):
		var step := _nav_direction(_approach_point(goal, dist, heading_for_target), dir)
		velocity.x = step.x * speed
		velocity.z = step.z * speed
	else:
		velocity.x = 0.0
		velocity.z = 0.0
	_check_stuck()

	if not _climb_link():
		_check_gap_jump()

## Undead allies (UndeadAlly): a rank-and-file enemy turns on the nearest
## ally standing closer to it than the player, walking to it as move_target;
## its MeleeAttack/RangedAttack then strike the ally. Bosses ignore them.
const ALLY_RETARGET_MSEC := 500
var _ally_check_msec := 0

func _pick_ally_target() -> void:
	if rank == Constants.EnemyRank.BOSS:
		return
	var current := move_target as UndeadAlly
	if is_instance_valid(move_target) and current == null:
		return  # a boss channel or other scripted goal
	if current and not current.is_alive():
		move_target = null
	var now := Time.get_ticks_msec()
	if now < _ally_check_msec:
		return
	_ally_check_msec = now + ALLY_RETARGET_MSEC + randi_range(0, 120)
	var best: UndeadAlly = null
	var best_d := minf(global_position.distance_to(_player.global_position), chase_range)
	for node in get_tree().get_nodes_in_group(UndeadAlly.GROUP):
		var ally := node as UndeadAlly
		if ally == null or not ally.is_alive():
			continue
		var d := global_position.distance_to(ally.global_position)
		if d < best_d:
			best_d = d
			best = ally
	move_target = best
	if best:
		_last_combat_msec = now

## The ally this enemy is fighting, if it is fighting one.
func ally_target() -> UndeadAlly:
	var ally := move_target as UndeadAlly
	return ally if ally and ally.is_alive() else null

## ---- Navigation ----------------------------------------------------------
## Paths come from the map's navigation mesh (GeneratedMap bakes one at
## load); without one, or when the goal is off the mesh (across a gap), the
## enemy heads straight at it as before.
const REPATH_INTERVAL := 0.5
const REPATH_GOAL_MOVE := 1.5
const WAYPOINT_REACHED := 0.7
## A path ending further than this from its goal can't reach it.
const UNREACHABLE_SLACK := 2.5
const STUCK_CHECK_SEC := 0.8
const STUCK_MIN_MOVE := 0.35
const UNSTICK_SEC := 0.45
## Melee enemies spread around the player within this range.
const SURROUND_RANGE := 10.0
const LONE_SURROUND_RANGE := 6.0
const SIGHT_CACHE_MSEC := 250
## Ring/fan slot error (radians) that still counts as in place.
const RING_SLOT_TOLERANCE := 0.3
const RANGED_SLOT_TOLERANCE := 0.08
## Furthest the approach point leads round the player per waypoint.
const RING_STEP_MAX := 0.9
const RANGED_STEP_MAX := 0.5
## Gap a shot needs past an ally's body.
const SHOT_CLEARANCE := 0.25

## Set by EnemyTactics: this enemy's slot angle round the player (NAN when
## not in a formation) and the bulky ally it is standing behind, if any.
var tactic_angle: float = NAN
var tactic_cover: Enemy = null
var _blocker: Enemy = null
var _blocker_msec: int = -SIGHT_CACHE_MSEC

var _path := PackedVector3Array()
var _path_index: int = 0
var _path_goal := Vector3.INF
var _repath_left: float = 0.0
var _stuck_anchor := Vector3.ZERO
var _stuck_timer: float = 0.0
var _unstick_dir := Vector3.ZERO
var _unstick_left: float = 0.0
var _surround_angle: float = randf_range(-0.9, 0.9)
var _sight_msec: int = -SIGHT_CACHE_MSEC
var _sight: bool = true

func is_ranged_unit() -> bool:
	return get_node_or_null("RangedAttack") != null

## Clear line from this enemy's cast origin to the player's chest (other
## enemies don't block). Cached for a quarter second.
func can_see_player() -> bool:
	if not is_instance_valid(_player):
		return false
	var now := Time.get_ticks_msec()
	if now - _sight_msec < SIGHT_CACHE_MSEC:
		return _sight
	_sight_msec = now
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [get_rid()]
	var target := _player.global_position + Vector3(0, 1.0, 0)
	_sight = false
	for i in 4:
		var query := PhysicsRayQueryParameters3D.create(get_cast_origin(), target, 1)
		query.exclude = exclude
		var hit := space.intersect_ray(query)
		if hit.is_empty() or hit.get("collider") == _player:
			_sight = true
			break
		if not hit.get("collider") is Enemy:
			break
		exclude.append((hit["collider"] as Enemy).get_rid())
	return _sight

## Close to the player, melee enemies aim at a spot beside them rather
## than all at the same point. In a pack the spot walks round toward this
## enemy's ring slot (EnemyTactics), so the pack surrounds the player.
func _approach_point(goal: Vector3, dist: float, heading_for_target: bool) -> Vector3:
	if heading_for_target or is_ranged_unit() or dist > SURROUND_RANGE:
		return goal
	var from_goal := global_position - goal
	from_goal.y = 0.0
	if from_goal.length() < 0.01:
		return goal
	if is_nan(tactic_angle):
		if dist > LONE_SURROUND_RANGE:
			return goal
		return goal + from_goal.normalized().rotated(Vector3.UP, _surround_angle) * stop_distance * 0.8
	var here := EnemyTactics.angle_of(global_position, goal)
	var err := wrapf(tactic_angle - here, -PI, PI)
	# Big swings round the player keep a wider radius so the path curves
	# round them instead of cutting through.
	var radius := maxf(stop_distance * 0.8, dist - 1.5)
	if absf(err) > RING_SLOT_TOLERANCE * 2.0:
		radius = maxf(radius, stop_distance + 0.6)
	return goal + EnemyTactics.direction(here + clampf(err, -RING_STEP_MAX, RING_STEP_MAX)) * radius

## Melee units inside stop range still sidestep to their ring slot.
func _off_ring_slot(goal: Vector3, dist: float, heading_for_target: bool) -> bool:
	if heading_for_target or is_ranged_unit() or is_nan(tactic_angle) or dist > SURROUND_RANGE:
		return false
	return absf(wrapf(tactic_angle - EnemyTactics.angle_of(global_position, goal), -PI, PI)) > RING_SLOT_TOLERANCE

## Shooters walk round to their fan / cover slot (EnemyTactics) at their
## preferred range, and sidestep out from behind an ally standing in the
## line of fire. Returns false when the plain range-keeping logic should run.
func _ranged_reposition(goal: Vector3, dist: float, dir: Vector3, speed: float) -> bool:
	if move_speed <= 0.0:
		return false
	var here := EnemyTactics.angle_of(global_position, goal)
	var err := 0.0 if is_nan(tactic_angle) else wrapf(tactic_angle - here, -PI, PI)
	var blocker := shot_blocker()
	if blocker:
		# Step to whichever side of the blocker this shooter already leans.
		var lean := wrapf(here - EnemyTactics.angle_of(blocker.global_position, goal), -PI, PI)
		var away := 1.0 if lean >= 0.0 else -1.0
		if absf(err) < 0.2 or signf(err) != away:
			err = away * 0.6
	if absf(err) <= RANGED_SLOT_TOLERANCE:
		return false
	var stand := clampf(dist, retreat_distance + 0.5, maxf(stop_distance, retreat_distance + 0.5))
	var target := goal + EnemyTactics.direction(here + clampf(err, -RANGED_STEP_MAX, RANGED_STEP_MAX)) * stand
	var to_target := _flat(target - global_position)
	var step := _nav_direction(target, to_target.normalized() if to_target.length() > 0.01 else dir)
	velocity.x = step.x * speed
	velocity.z = step.z * speed
	return true

## Another enemy standing between this shooter and the player (a shot would
## hit it and stop). Bosses fire regardless. Cached with the sight check.
func shot_blocker() -> Enemy:
	if rank == Constants.EnemyRank.BOSS or not is_instance_valid(_player) or not uses_tactics():
		return null
	var now := Time.get_ticks_msec()
	if now - _blocker_msec < SIGHT_CACHE_MSEC:
		return _blocker if is_instance_valid(_blocker) else null
	_blocker_msec = now
	_blocker = null
	var from := _flat(get_cast_origin())
	var to := _flat(_player.global_position)
	var line := to - from
	var length := line.length()
	if length < 0.5:
		return null
	var along_dir := line / length
	for node in get_tree().get_nodes_in_group("enemy"):
		var e := node as Enemy
		if e == null or e == self or not e.health.is_alive():
			continue
		var rel := _flat(e.global_position) - from
		var along := rel.dot(along_dir)
		if along <= 0.3 or along >= length - 0.3:
			continue
		if (rel - along_dir * along).length() < e.body_radius + SHOT_CLEARANCE:
			_blocker = e
			break
	return _blocker

## Clear sight past walls and allies alike: what the ranged attack fires on.
func has_clear_shot() -> bool:
	return can_see_player() and shot_blocker() == null

## Joins EnemyTactics' pack positioning.
func takes_formation() -> bool:
	return rank != Constants.EnemyRank.BOSS and not immovable and move_speed > 0.0 and health.is_alive() \
		and is_in_combat() and not is_instance_valid(move_target) and uses_tactics()

## Military factions fight as a unit; mindless ones (the Hollowed) just rush in.
func uses_tactics() -> bool:
	if definition == null or definition.tactics == 0:
		return faction in EnemyTactics.TACTICAL_FACTIONS
	return definition.tactics == 2

## Direction to walk toward goal: along the navigation path when there is
## one, else fallback.
func _nav_direction(goal: Vector3, fallback: Vector3) -> Vector3:
	var dir := fallback
	var map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(map) > 0 and not NavigationServer3D.map_get_regions(map).is_empty():
		_repath_left -= get_physics_process_delta_time()
		if _repath_left <= 0.0 or goal.distance_to(_path_goal) > REPATH_GOAL_MOVE:
			_repath_left = REPATH_INTERVAL * randf_range(0.8, 1.2)
			_path_goal = goal
			_path = NavigationServer3D.map_get_path(map, global_position, goal, true, nav_layers())
			_path_index = 1
			if _path.is_empty() or _flat(_path[_path.size() - 1] - goal).length() > UNREACHABLE_SLACK:
				_path = PackedVector3Array()
		while _path_index < _path.size() and _flat(_path[_path_index] - global_position).length() < WAYPOINT_REACHED:
			_path_index += 1
		if _path_index < _path.size():
			var to_next := _flat(_path[_path_index] - global_position)
			if to_next.length() > 0.01:
				dir = to_next.normalized()
	if _unstick_left > 0.0:
		_unstick_left -= get_physics_process_delta_time()
		dir = (dir + _unstick_dir).normalized()
	return dir

## Navigation layers this enemy paths on: the ground plus climb links
## (GeneratedMap.CLIMB_LINK_LAYER), except bosses, which stay on their level.
func nav_layers() -> int:
	return 1 if rank == Constants.EnemyRank.BOSS else 1 | (1 << 1)

## Trying to move but hardly moving (wedged on a corner or another enemy):
## repath and sidestep for a moment.
func _check_stuck() -> void:
	var moving := Vector2(velocity.x, velocity.z).length() > 0.5
	if not moving:
		_stuck_timer = 0.0
		_stuck_anchor = global_position
		return
	_stuck_timer += get_physics_process_delta_time()
	if _stuck_timer < STUCK_CHECK_SEC:
		return
	if _flat(global_position - _stuck_anchor).length() < STUCK_MIN_MOVE:
		_repath_left = 0.0
		var heading := _flat(velocity).normalized()
		_unstick_dir = heading.rotated(Vector3.UP, PI / 2.0 * (1.0 if randf() < 0.5 else -1.0))
		_unstick_left = UNSTICK_SEC
	_stuck_timer = 0.0
	_stuck_anchor = global_position

static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)

## Crossing a raised room's step (GeneratedMap._add_climb_link()): a path point
## well above and close means jump up to it; well below means walk off the
## edge, which the gap check would refuse at that depth.
const CLIMB_LINK_RISE := 1.2
const CLIMB_LINK_REACH := 2.6

func _climb_link() -> bool:
	if _path_index >= _path.size():
		return false
	var next := _path[_path_index]
	var rise := next.y - global_position.y
	if absf(rise) < CLIMB_LINK_RISE or _flat(next - global_position).length() > CLIMB_LINK_REACH:
		return false
	if rise > 0.0 and is_on_floor():
		velocity.y = sqrt(2.0 * _gravity * (rise + 0.6))
	return true

const GAP_CHECK_AHEAD := 1.0
const GAP_PROBE_UP := 3.0       # probe ray starts this far above - must clear a raised landing like the Vault's platform
const GAP_CHECK_DROP := 2.0
const GAP_MAX_SEARCH := 6.0
const GAP_SEARCH_STEP := 0.5
const GAP_SAFETY_MARGIN := 1.0
const GAP_LANDING_MARGIN := 0.2

## Raycasts the gap ahead and jumps only if this unit's speed/jump arc can
## clear both its width and the landing height; otherwise stops at the edge.
func _check_gap_jump() -> void:
	if not is_on_floor():
		return
	var horizontal_vel := Vector3(velocity.x, 0.0, velocity.z)
	var move_speed_h := horizontal_vel.length()
	if move_speed_h < 0.1:
		return
	var dir := horizontal_vel / move_speed_h
	var space_state := get_world_3d().direct_space_state
	var launch_y := global_position.y

	if _floor_height_at(space_state, global_position + dir * GAP_CHECK_AHEAD) != null:
		return  # solid ground ahead, nothing to do
	# A wall ahead can read as a gap (no floor under it); jumping there rode
	# enemies up and over walls.
	if _wall_between(space_state, global_position, global_position + dir * (GAP_CHECK_AHEAD + body_radius), launch_y + GAP_WALL_PROBE_HEIGHT):
		return

	var far_floor_y = null
	var far_t := 0.0
	var t := GAP_CHECK_AHEAD + GAP_SEARCH_STEP
	while t <= GAP_CHECK_AHEAD + GAP_MAX_SEARCH:
		var h = _floor_height_at(space_state, global_position + dir * t)
		if h != null:
			far_floor_y = h
			far_t = t
			break
		t += GAP_SEARCH_STEP

	if far_floor_y == null:
		velocity.x = 0.0
		velocity.z = 0.0
		return

	# Nothing solid across the gap at head height over the landing either.
	if _wall_between(space_state, global_position, global_position + dir * far_t, maxf(launch_y, far_floor_y) + GAP_WALL_PROBE_HEIGHT):
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var required_distance: float = far_t + GAP_SAFETY_MARGIN
	var required_rise: float = far_floor_y - launch_y
	var flight_time := required_distance / move_speed_h
	var height_at_landing := jump_velocity * flight_time - 0.5 * _gravity * flight_time * flight_time

	if height_at_landing >= required_rise + GAP_LANDING_MARGIN:
		velocity.y = jump_velocity
		_gap_jumping = true
	else:
		velocity.x = 0.0
		velocity.z = 0.0

const GAP_WALL_PROBE_HEIGHT := 1.2

## True when level geometry crosses the flat line from `from` to `to` at height y.
func _wall_between(space_state: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, y: float) -> bool:
	var query := PhysicsRayQueryParameters3D.create(Vector3(from.x, y, from.z), Vector3(to.x, y, to.z), 1)
	query.exclude = [get_rid()]
	var hit := space_state.intersect_ray(query)
	return not hit.is_empty() and not hit["collider"] is Enemy and not hit["collider"] is Player

## World Y of the floor/platform below pos, or null if none. Probes from
## well above pos so a raised landing is actually visible.
func _floor_height_at(space_state: PhysicsDirectSpaceState3D, pos: Vector3):
	var query := PhysicsRayQueryParameters3D.create(pos + Vector3(0, GAP_PROBE_UP, 0), pos + Vector3(0, -GAP_CHECK_DROP, 0), 1)
	query.collision_mask = 1
	query.exclude = [get_rid()]
	var result := space_state.intersect_ray(query)
	if result.is_empty():
		return null
	return result["position"].y

## Invented drop rates - no doc-sourced table exists.
const BASE_LOOT_DROP_CHANCE := 0.35
## Skill Tomes are a rare find; the Gear Shop sells the basic ones (GearShop.TOME_ABILITY_IDS).
const TOME_DROP_CHANCE := 0.03  # flat, independent of the gear roll below
## Spell upgrade material: its own roll, on top of whatever else drops.
const AETHER_DROP_CHANCE := 0.18
const AETHER_DROP_COUNT := Vector2i(1, 3)
## Tempering and the Stone of Vharos (Constants.roll_currency_drop()).
const CRAFTING_CONSUMABLE_DROP_CHANCE := 0.05
const SLATE_DROP_CHANCE := 0.10
const FIGMENT_DROP_CHANCE := 0.06
const LOOT_PICKUP_SCENE := preload("res://entities/pickups/loot_pickup/LootPickup.tscn")
const GOLD_PICKUP_SCENE := preload("res://entities/pickups/gold_pickup/GoldPickup.tscn")

## XP for this kill: xp_reward is the level-1 value; it's credited at the
## player's level and adjusted by the level gap (AreaLevel.xp_multiplier()).
func earned_xp(player_level: int) -> float:
	return xp_reward * AreaLevel.xp_scale(player_level) * AreaLevel.xp_multiplier(level, player_level)

## Deferred past enemy_died, so proliferation can still read the ailments.
func _clear_corpse_dots() -> void:
	if status_effects:
		status_effects.clear_damage_over_time()

func _on_died() -> void:
	AudioManager.play_at(SoundLib.pick_random(SoundLib.library.enemy_death), global_position)
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and player.experience:
		player.experience.add_xp(earned_xp(GameState.player_level) * (1.0 + Consumables.bonus("experience_gain") / 100.0))
	if player and player.ward:
		player.ward.restore_on_kill()
	_drop_gold()
	_maybe_drop_loot()
	_kill_burst()
	if is_instance_valid(ailment_visuals):
		ailment_visuals.on_death(last_damage_type)
	if _anim_controller:
		_play_death_then_free()
		return
	_dissolve_then_free()

## A Cold kill stands frozen this far into its death clip.
const FROZEN_POSE_AT := 0.22

## Definition-driven enemies with a death clip linger on it instead of
## vanishing. Leaves the "enemy" group and drops collision immediately so
## the corpse can't be targeted, hit, or counted as alive meanwhile. Normal
## kills then lie as corpses (Corpses) for corpse spells; bosses fade.
func _play_death_then_free() -> void:
	remove_from_group("enemy")
	collision_layer = 0
	velocity = Vector3.ZERO
	var head_zone := get_node_or_null("HeadZone") as Area3D
	if head_zone:
		head_zone.set_deferred("monitorable", false)
	_anim_controller.play_death()
	var statue := is_instance_valid(ailment_visuals) and ailment_visuals.freezes_pose(last_damage_type)
	if statue:
		await get_tree().create_timer(FROZEN_POSE_AT).timeout
		if not is_instance_valid(_anim_controller):
			return
		_anim_controller.hold_pose()
		await get_tree().create_timer(DEATH_LINGER_SEC).timeout
	else:
		await get_tree().create_timer(_anim_controller.get_death_duration()).timeout
	if rank != Constants.EnemyRank.BOSS and Corpses.accepts(self):
		_anim_controller.hold_pose()
		set_physics_process(false)
		Corpses.register(self)
		return
	await get_tree().create_timer(DEATH_LINGER_SEC).timeout
	_dissolve_then_free()

## Corpses: this corpse's time is up (or it was the oldest past the cap).
func release_corpse() -> void:
	Corpses.forget(self)
	_dissolve_then_free()

## Corpses: a corpse spell used this body. It bursts apart and is gone.
func consume_corpse() -> void:
	Corpses.forget(self)
	var at := global_position + Vector3.UP * body_height * 0.5
	if bleeds():
		BloodFx.visceral(self, Vector3.UP)
		SpellFx.burst(get_parent(), at, Color(0.4, 0.02, 0.03), 40, Vector2(3.0, 7.0), 0.6, Vector2(0.06, 0.16), 160.0, -10.0)
	SpellFx.shards(get_parent(), at, Color(0.82, 0.78, 0.7), 16, Vector2(3.0, 6.0), Vector2(0.05, 0.12), 0.8, 140.0, false)
	# Hidden now, freed once the blood that reads this body has landed.
	var root: Node3D = _model_root if _model_root else self
	root.visible = false
	if is_instance_valid(ailment_visuals):
		ailment_visuals.visible = false
	get_tree().create_timer(1.0, false).timeout.connect(queue_free)

## Rarer kills pop in their rarity colour; Normal mobs just fall.
func _kill_burst() -> void:
	if rarity_component == null or rarity_component.rarity == Constants.EnemyRarity.NORMAL:
		return
	var color := rarity_component.get_name_color()
	var at := global_position + Vector3.UP * 1.0
	SpellFx.burst(get_parent(), at, Color(color * 3.0, 1.0), 40, Vector2(3.0, 6.0), 0.7, Vector2(0.1, 0.22), 180.0, -6.0)
	SpellFx.flash(get_parent(), at, Color(color * 2.0, 0.6), 1.4, 0.2)
	SpellFx.light_pop(get_parent(), at, color, 2.5, 5.0, 0.3)

## The corpse fades and sinks while ash drifts up off it, instead of popping out.
func _dissolve_then_free() -> void:
	remove_from_group("enemy")
	collision_layer = 0
	velocity = Vector3.ZERO
	set_physics_process(false)
	for child in get_children():
		child.set_physics_process(false)
	var root: Node = _model_root if _model_root else self
	var meshes: Array[Node] = root.find_children("*", "GeometryInstance3D", true, false)
	SpellFx.burst(get_parent(), global_position + Vector3.UP * 0.6, DEATH_ASH_COLOR, 18, Vector2(0.4, 1.2), 1.2, Vector2(0.04, 0.1), 50.0, 1.2)
	var tween := create_tween().set_parallel(true)
	for g: GeometryInstance3D in meshes:
		tween.tween_property(g, "transparency", 1.0, DEATH_FADE_SEC).set_ease(Tween.EASE_IN)
	tween.tween_property(root, "position:y", root.position.y - DEATH_SINK, DEATH_FADE_SEC).set_ease(Tween.EASE_IN)
	# A solid shadow under a see-through body reads wrong; drop it partway in.
	tween.tween_callback(func():
		for g: GeometryInstance3D in meshes:
			if is_instance_valid(g):
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF).set_delay(DEATH_FADE_SEC * 0.4)
	await tween.finished
	queue_free()

func _drop_gold() -> void:
	if gold_reward <= 0:
		return
	var pickup: GoldPickup = GOLD_PICKUP_SCENE.instantiate()
	pickup.amount = gold_reward
	get_parent().add_child(pickup)
	pickup.global_position = _drop_position()

## A drop-conversion rarity affix replaces all drops with its category.
## Otherwise Item Quantity scales the number of drop rolls and Item Rarity
## the quality of each.
func _maybe_drop_loot() -> void:
	if rarity_component:
		var conversion_affix := rarity_component.get_drop_conversion_affix()
		if conversion_affix:
			_drop_converted(conversion_affix)
			return

	_maybe_drop_aether()
	_maybe_drop_trophy()
	var mods := Loot.multipliers(rarity_component)
	_maybe_drop_monster_loot(mods["rarity"])
	_maybe_drop_consumable()
	var dust := Constants.roll_dust_count(mods["rarity"] * _reward_mult("currency"))
	if dust > 0:
		_spawn_currency_pickup(&"dust_of_dreams", dust)
	for i in Loot.roll_count(Loot.base_drop_rolls(rank, rarity_component) + extra_drop_rolls()):
		_roll_drop(mods["rarity"])
	_maybe_drop_monster_infrequent(mods["rarity"])

## Monster Infrequents: this enemy's own perk items, rolled apart from gear.
func _maybe_drop_monster_infrequent(rarity_mult: float) -> void:
	var enemy_rarity: int = rarity_component.rarity if rarity_component else Constants.EnemyRarity.NORMAL
	if randf() >= MonsterInfrequent.drop_chance(definition, enemy_rarity, _reward_mult("gear")):
		return
	var mi := MonsterInfrequent.roll_from(self, rarity_mult)
	if mi:
		_spawn_pickup(mi)

## Drop rolls on top of rank and rarity (Figment Tree: Ascendancy; the
## Figment boss overrides it).
func extra_drop_rolls() -> float:
	if rarity_component and rarity_component.rarity == Constants.EnemyRarity.ASCENDANT:
		return FigmentTree.effect("ascendant_extra_rolls")
	return 0.0

## A drop category's chance scale from the Figment Tree's Rewards sector.
func _reward_mult(category: String) -> float:
	return 1.0 + FigmentTree.effect("reward:" + category) / 100.0

## One drop roll: at most one drop, from the first category that hits.
func _roll_drop(rarity_mult: float) -> void:
	if randf() <= TOME_DROP_CHANCE:
		var tome := TomeRoller.roll_for_unowned(GameState.owned_ability_ids)
		if tome:
			_spawn_pickup(tome)
			return  # one drop per roll

	if randf() <= Constants.STYLE_RECIPE_DROP_CHANCE:
		var recipe := StyleCatalog.roll_recipe(_compute_item_level())
		if recipe:
			_spawn_pickup(recipe)
			return

	var plans_chance := Constants.MASTER_PLANS_DROP_CHANCE * (Constants.MASTER_PLANS_BOSS_MULT if rank == Constants.EnemyRank.BOSS else 1.0)
	if drop_area_level() >= Constants.MASTER_PLANS_MIN_LEVEL and randf() <= plans_chance:
		var plans := MasterPlans.roll()
		if plans:
			_spawn_pickup(plans)
			return

	if randf() <= CRAFTING_CONSUMABLE_DROP_CHANCE * _reward_mult("currency"):
		_spawn_currency_pickup(Constants.roll_currency_drop())
		return

	if randf() <= SLATE_DROP_CHANCE * _reward_mult("slates"):
		var slate := SlateRoller.roll(drop_area_level(), rarity_mult)
		if slate:
			_spawn_slate_pickup(slate)
			return

	if randf() <= FIGMENT_DROP_CHANCE * (1.0 + FigmentTree.effect("figment_drop") / 100.0):
		var figment := FigmentRoller.roll_for_drop()
		if figment:
			_spawn_pickup(figment)
			return

	if randf() <= LENS_DROP_CHANCE * _reward_mult("jewels"):
		_spawn_pickup(LensRoller.roll(_compute_item_level(), rarity_mult))
		return


	if randf() > BASE_LOOT_DROP_CHANCE * _reward_mult("gear"):
		return
	var item := _gear_drop(rarity_mult)
	if item == null or Loot.is_culled(item, drop_area_level()):
		return
	_spawn_pickup(item)

## A Unique or Mythic when the rarity roll reaches one, else a carried item
## (with Item Rarity's quality roll).
func _gear_drop(rarity_mult: float) -> Item:
	var rarity := Loot.roll_rarity(rarity_mult)
	if rarity >= Constants.ItemRarity.UNIQUE:
		var unique := UniqueRoller.roll(rarity, _compute_item_level())
		if unique:
			return unique
	var item := take_carried_gear()
	if item and (item is Weapon or item is Armor or item is Shield):
		item.quality = maxi(item.quality, Loot.roll_quality(rarity_mult))
	return item

## Lenses (LensRoller), for Slate sockets.
const LENS_DROP_CHANCE := 0.025

## Stub: only "figments" conversion exists so far.
func _drop_converted(affix: EnemyAffix) -> void:
	match affix.drop_conversion_type:
		"figments":
			var figment := FigmentRoller.roll_for_drop()
			if figment:
				_spawn_pickup(figment)
		_:
			pass  # other conversion types ("brands", etc.) have no seeded affix yet to reach this

func _spawn_pickup(item: Item) -> void:
	var pickup: LootPickup = LOOT_PICKUP_SCENE.instantiate()
	pickup.item = item
	get_parent().add_child(pickup)
	pickup.global_position = _drop_position()
	EventBus.loot_dropped.emit(item, global_position)

## Monster loot (MonsterLoot): faction junk to sell or salvage.
func _maybe_drop_monster_loot(rarity_mult: float) -> void:
	var count := Constants.LOOT_BOSS_COUNT if rank == Constants.EnemyRank.BOSS else (1 if randf() < Constants.LOOT_DROP_CHANCE * _reward_mult("currency") else 0)
	for i in count:
		var key := MonsterLoot.roll_for(definition, drop_area_level(), rarity_mult)
		if key != &"":
			_spawn_currency_pickup(key)

## Potions, oils and elixirs (Consumables); bosses always leave a couple of potions.
func _maybe_drop_consumable() -> void:
	if rank == Constants.EnemyRank.BOSS:
		for i in 2:
			_spawn_currency_pickup(&"potion_health" if i == 0 else &"potion_mana")
	var id := Consumables.roll_drop(_reward_mult("currency"))
	if id != &"":
		_spawn_currency_pickup(id)

## Trophies (overhaul Phase C): one of this enemy's Trophy types, graded by level.
func _maybe_drop_trophy() -> void:
	if definition == null or definition.trophies.is_empty():
		return
	if rank != Constants.EnemyRank.BOSS and randf() > Constants.TROPHY_DROP_CHANCE:
		return
	var key := Trophies.roll_for(definition, level, null, Loot.multipliers(rarity_component)["rarity"])
	if key != &"":
		_spawn_currency_pickup(key)

## ---- Carried gear (overhaul Phase E) ------------------------------------------

var _carried: Array[Item] = []
var _carried_ready := false

## The gear this enemy carries, generated on first ask (usually at death,
## with the killer's Item Rarity).
func carried_gear() -> Array[Item]:
	if not _carried_ready:
		_carried_ready = true
		var enemy_rarity: int = rarity_component.rarity if rarity_component else Constants.EnemyRarity.NORMAL
		var quality: int = Constants.ENEMY_GEAR_QUALITY.get(enemy_rarity, 0) + (Constants.ENEMY_GEAR_BOSS_QUALITY if rank == Constants.EnemyRank.BOSS else 0)
		var second: float = 1.0 if rank == Constants.EnemyRank.BOSS else float(Constants.ENEMY_GEAR_SECOND_CHANCE.get(enemy_rarity, 0.25))
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		_carried = EnemyLoadout.generate(definition, _compute_item_level(), quality, second, Loot.multipliers(rarity_component)["rarity"], rng)
	return _carried

## The next carried item to drop (removed from the loadout), or null.
func take_carried_gear(filter: Callable = Callable()) -> Item:
	for item in carried_gear():
		if not filter.is_valid() or filter.call(item):
			_carried.erase(item)
			return item
	return null

func _maybe_drop_aether() -> void:
	var rank_bonus: int = 5 if rank == Constants.EnemyRank.BOSS else item_level_offset()
	if randf() > AETHER_DROP_CHANCE * (1.0 + rank_bonus * 0.5):
		return
	# One more Crystallized Aether per 4 Area Levels.
	_spawn_currency_pickup(Ability.AETHER_CURRENCY, randi_range(AETHER_DROP_COUNT.x, AETHER_DROP_COUNT.y) + rank_bonus + floori((drop_area_level() - 1) / 4.0))

func _spawn_currency_pickup(currency_id: StringName, count: int = 1) -> void:
	var pickup: LootPickup = LOOT_PICKUP_SCENE.instantiate()
	pickup.currency_id = currency_id
	pickup.currency_count = count
	get_parent().add_child(pickup)
	pickup.global_position = _drop_position()

func _spawn_slate_pickup(slate: Slate) -> void:
	var pickup: LootPickup = LOOT_PICKUP_SCENE.instantiate()
	pickup.slate = slate
	get_parent().add_child(pickup)
	pickup.global_position = _drop_position()
	EventBus.slate_dropped.emit(slate, global_position)

## Enemies have 0% base Resistance, so Resistance Shred makes it negative.
## can_evade: true only for player weapon attack hits (melee swing, ranged
## projectile). Spells, DoT ticks, riders and ripostes leave it false.
## Returns false if the hit was dodged (caller should skip its on-hit
## follow-ups), true otherwise - including a hit fully absorbed by Ward.
## is_dot: a damage-over-time tick - smaller floating number.
## ignore_armor: War Pick's Armor Pierce.
func take_damage(amount: float, damage_type: Constants.DamageType, is_spell: bool = false, can_evade: bool = false, is_dot: bool = false, ignore_armor: bool = false) -> bool:
	var newly_aware := not is_in_combat()
	_last_combat_msec = Time.get_ticks_msec()
	_alert_pack(newly_aware)
	if invulnerable:
		return false
	var show_number := health.is_alive()
	if can_evade and not is_spell and evasion_value > 0.0:
		var evasion := evasion_value * (status_effects.get_evasion_multiplier() if status_effects else 1.0)
		var accuracy := _player.stat_sheet.get_accuracy(GameState.player_level) if is_instance_valid(_player) else DamageCalculator.PLAYER_BASE_ACCURACY
		if randf() < DamageCalculator.enemy_evade_chance(evasion, accuracy):
			EventBus.enemy_hit_dodged.emit(self)
			_show_defence_callout("EVADED", EVADE_CALLOUT_COLOR, SoundLib.library.evade_swish, -7.0, 1.0)
			_play_evade()
			return false
	var multiplier := composure.get_damage_multiplier(is_spell) if composure else 1.0
	var status_multiplier := status_effects.get_damage_taken_multiplier(damage_type) if status_effects else 1.0
	if status_effects and status_effects.has_effect("pallid"):
		status_multiplier *= 1.0 + GearEffects.player_bonus(get_tree(), "pallid_damage_taken") / 100.0
	if rarity_component:
		status_multiplier *= rarity_component.get_damage_taken_multiplier()
	if not is_dot and is_guarding_front():
		status_multiplier *= 1.0 - definition.front_guard
		EventBus.enemy_hit_guarded.emit(self)
		_show_defence_callout("BLOCKED", BLOCK_CALLOUT_COLOR, SoundLib.library.shield_block, -3.0, 1.0)
	_last_damaged_msec = Time.get_ticks_msec()
	var attacker := _player.stat_sheet if is_instance_valid(_player) else null
	if attacker:
		status_multiplier *= CreatureType.damage_multiplier(attacker, definition)
		if not is_dot and attacker.pairing_effects:
			status_multiplier *= attacker.pairing_effects.hit_multiplier(self)
	# The player's damage conversion splits a hit; each part is mitigated as
	# its own type and the largest part labels the hit.
	var split: Dictionary = attacker.get_damage_conversion(damage_type) if attacker and not is_dot else {}
	# A weapon hit's typed flat damage (FlatDamage) is its own part, by its
	# share of the weapon's average hit.
	if attacker and not is_dot and can_evade and not is_spell:
		split = _with_typed_flat(split, damage_type, attacker)
	# Gained-as-extra damage is worked out from the converted hit only, then
	# added as more parts, so it never feeds itself.
	if attacker and not is_dot:
		var base_split: Dictionary = split if not split.is_empty() else {damage_type: 1.0}
		var perk_pcts: Dictionary = attacker.perk_effects.extra_damage_gain(self, is_spell, can_evade) if attacker.perk_effects else {}
		var extra := attacker.get_extra_damage_gain(base_split, perk_pcts)
		if not extra.is_empty():
			split = base_split.duplicate()
			for t: int in extra:
				split[t] = float(split.get(t, 0.0)) + float(extra[t])
	var mitigated := 0.0
	if split.is_empty():
		mitigated = _mitigate_part(amount * multiplier * status_multiplier, damage_type, is_dot, ignore_armor, attacker)
	else:
		var hit_type := damage_type
		var largest := 0.0
		for t: int in split:
			var share: float = split[t]
			var part_status := status_multiplier
			if status_effects and t != damage_type:
				part_status *= status_effects.get_damage_taken_multiplier(t) / maxf(status_effects.get_damage_taken_multiplier(damage_type), 0.001)
			mitigated += _mitigate_part(amount * multiplier * share * part_status, t as Constants.DamageType, is_dot, ignore_armor, attacker)
			if share > largest:
				largest = share
				hit_type = t as Constants.DamageType
		damage_type = hit_type
	# Killing blows skip it, so the body is thrown at once.
	if not is_dot and mitigated > 0.0 and mitigated < health.current_health + _ward_current:
		_start_hit_hold(mitigated)
	if ability_shield > 0.0:
		var soaked := minf(ability_shield, mitigated)
		ability_shield -= soaked
		mitigated -= soaked
		if show_number:
			_spawn_damage_number(soaked, damage_type, DamageNumber.WARD_ALPHA, WARD_NUMBER_EXTRA_HEIGHT, is_dot)
		if mitigated <= 0.0:
			return true
	if _ward_current > 0.0:
		var absorbed: float = min(_ward_current, mitigated)
		_ward_current -= absorbed
		mitigated -= absorbed
		if show_number:
			_spawn_damage_number(absorbed, damage_type, DamageNumber.WARD_ALPHA, WARD_NUMBER_EXTRA_HEIGHT, is_dot)
		if mitigated <= 0.0:
			return true
	last_damage_type = damage_type
	health.apply_damage(mitigated)
	if show_number:
		_spawn_damage_number(mitigated, damage_type, 1.0, 0.0, is_dot)
	if _anim_controller and health.is_alive() and Time.get_ticks_msec() - _last_hit_react_msec >= HIT_REACT_MIN_INTERVAL_MSEC:
		_last_hit_react_msec = Time.get_ticks_msec()
		_anim_controller.play_hit_react()
	return true

## An evaded hit: the model sways aside and back (a quick sidestep with a
## lean), and its attacks hold for EVADE_ATTACK_DELAY so it can't dodge and
## strike in the same instant.
const EVADE_ATTACK_DELAY := 0.25
const EVADE_SWAY := 0.35
const EVADE_LEAN_DEG := 14.0
var _evade_until_msec := 0
var _evade_tween: Tween
var _evade_rest := Vector3.ZERO

func is_evading() -> bool:
	return Time.get_ticks_msec() < _evade_until_msec

func _play_evade() -> void:
	_evade_until_msec = Time.get_ticks_msec() + int(EVADE_ATTACK_DELAY * 1000.0)
	if _model_root == null or not health.is_alive() or (_reel_tween and _reel_tween.is_valid()):
		return
	if _anim_controller:
		_anim_controller.play_evade()
	if _evade_tween and _evade_tween.is_valid():
		_evade_tween.kill()
		_model_root.position = _evade_rest
	_evade_rest = _model_root.position
	var lean_axis_sign := -1.0 if randf() < 0.5 else 1.0
	var side := _model_root.basis.x.normalized() * EVADE_SWAY * lean_axis_sign
	var base_z := _model_root.rotation.z
	_evade_tween = create_tween().set_parallel(true)
	_evade_tween.tween_property(_model_root, "position", _evade_rest + side, EVADE_ATTACK_DELAY * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_evade_tween.tween_property(_model_root, "rotation:z", base_z + deg_to_rad(EVADE_LEAN_DEG) * lean_axis_sign, EVADE_ATTACK_DELAY * 0.4)
	_evade_tween.chain().tween_property(_model_root, "position", _evade_rest, EVADE_ATTACK_DELAY * 0.8).set_trans(Tween.TRANS_SINE)
	_evade_tween.parallel().tween_property(_model_root, "rotation:z", base_z, EVADE_ATTACK_DELAY * 0.8)

func _with_typed_flat(split: Dictionary, damage_type: Constants.DamageType, attacker: StatSheet) -> Dictionary:
	var weapon: Weapon = _player.get_active_weapon() if is_instance_valid(_player) else null
	if weapon == null:
		return split
	var shares := weapon.typed_damage_shares(attacker)
	if shares.is_empty():
		return split
	var typed_total := 0.0
	for t: int in shares:
		typed_total += float(shares[t])
	var scale := 1.0 if typed_total <= 0.95 else 0.95 / typed_total
	var native: Dictionary = split if not split.is_empty() else {damage_type: 1.0}
	var out := {}
	for t: int in native:
		out[t] = float(native[t]) * (1.0 - typed_total * scale)
	for t: int in shares:
		out[t] = float(out.get(t, 0.0)) + float(shares[t]) * scale
	return out

## Armour against Physical, Resistance against Elemental and Esoteric.
func _mitigate_part(amount: float, damage_type: Constants.DamageType, is_dot: bool, ignore_armor: bool, attacker: StatSheet) -> float:
	var category = Constants.DAMAGE_TYPE_CATEGORY.get(damage_type)
	if category == Constants.DamageCategory.PHYSICAL and armor_value > 0.0 and not is_dot and not ignore_armor:
		var armor := armor_value * (status_effects.get_armor_multiplier() if status_effects else 1.0)
		amount *= 1.0 - DamageCalculator.physical_mitigation(armor, amount)
	if status_effects and (category == Constants.DamageCategory.ELEMENTAL or category == Constants.DamageCategory.ESOTERIC):
		var shred := status_effects.get_resistance_shred() + _aura_shred() + status_effects.get_curse_resistance_shred(damage_type)
		var res := DamageCalculator.get_effective_resistance(resistance, damage_type, attacker, shred)
		if res != 0.0:
			amount *= 1.0 - DamageCalculator.resistance_mitigation(res)
	return amount

const DAMAGE_NUMBER_SCENE := preload("res://ui/damage_number/DamageNumber.tscn")

## An evaded or front-guarded hit: a word over the enemy and a sound at it,
## at most once per CALLOUT_GAP_MSEC so shotgun pellets don't stack them.
const EVADE_CALLOUT_COLOR := Color(0.75, 0.9, 1.0)
const BLOCK_CALLOUT_COLOR := Color(1.0, 0.85, 0.45)
const CALLOUT_GAP_MSEC := 250
var _last_callout_msec := -100000

func _show_defence_callout(text: String, color: Color, sounds: Array[AudioStream], volume_db: float, pitch: float) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_callout_msec < CALLOUT_GAP_MSEC or not is_inside_tree():
		return
	_last_callout_msec = now
	if not sounds.is_empty():
		AudioManager.play_at(sounds.pick_random(), global_position + Vector3.UP * body_height * 0.6, volume_db, pitch * randf_range(0.95, 1.05))
	var number: DamageNumber = DAMAGE_NUMBER_SCENE.instantiate()
	get_tree().current_scene.add_child(number)
	number.global_position = global_position + Vector3(0.0, body_height + 0.25, 0.0)
	number.setup_text(text, color)
const WARD_NUMBER_EXTRA_HEIGHT := 0.35  # Ward numbers sit a little above health numbers

## Continuous damage over time from a ground field or aura: dps x delta now,
## reported in batches under `key` like ailments. Returns what was dealt.
func take_dot(dps: float, delta: float, damage_type: int, source: Node, key: String) -> float:
	var dmg := dps * delta
	if dmg <= 0.0:
		return 0.0
	take_damage(dmg, damage_type, true, false, true)
	if status_effects:
		status_effects.report_dot(key, dmg, damage_type, source, delta)
	return dmg

## Damage over time arrives every frame; its numbers are summed per damage
## type and shown once per StatusEffectComponent.DOT_REPORT_INTERVAL.
var _dot_numbers: Dictionary = {}  # damage type -> {"amount", "since" (msec)}
## The last direct-hit number and the frame it spawned on. Attackers emit
## damage_dealt (with the crit flag) right after take_damage(), so a crit
## arriving the same frame restyles that number.
var _hit_number: DamageNumber
var _hit_number_frame: int = -1

## Crit is always false for now: take_damage() has no crit info (callers
## hold it in their roll_damage() result but don't pass it through).
func _spawn_damage_number(amount: float, damage_type: Constants.DamageType, alpha: float = 1.0, extra_height: float = 0.0, is_dot: bool = false) -> void:
	if amount <= 0.0 or not is_inside_tree():
		return
	if is_dot:
		var now := Time.get_ticks_msec()
		var entry: Dictionary = _dot_numbers.get(damage_type, {"amount": 0.0, "since": now})
		entry["amount"] += amount
		if now - int(entry["since"]) < int(StatusEffectComponent.DOT_REPORT_INTERVAL * 1000.0):
			_dot_numbers[damage_type] = entry
			return
		_dot_numbers.erase(damage_type)
		amount = entry["amount"]
		alpha = 1.0
		extra_height = 0.0
	var number: DamageNumber = DAMAGE_NUMBER_SCENE.instantiate()
	get_tree().current_scene.add_child(number)
	number.global_position = global_position + Vector3(randf_range(-0.3, 0.3), body_height - 0.1 + extra_height, randf_range(-0.3, 0.3))
	number.setup(amount, damage_type, false, alpha, is_dot)
	if alpha >= 1.0 and not is_dot:
		_hit_number = number
		_hit_number_frame = Engine.get_process_frames()

func _on_damage_dealt_mark_crit(_source: Node, target: Node, _amount: float, _damage_type: int, _more: bool, is_critical: bool) -> void:
	if is_critical and target == self and _hit_number_frame == Engine.get_process_frames() and is_instance_valid(_hit_number):
		_hit_number.mark_crit()
		_hit_number = null

## Area Level plus the rarity offset (Normal +0, Elite/Champion +1,
## Ascendant and bosses +2), for gear and Lens drops.
func _compute_item_level() -> int:
	return drop_area_level() + item_level_offset()

func item_level_offset() -> int:
	if rank == Constants.EnemyRank.BOSS:
		return 2
	if rarity_component == null:
		return 0
	match rarity_component.rarity:
		Constants.EnemyRarity.ASCENDANT:
			return 2
		Constants.EnemyRarity.ELITE, Constants.EnemyRarity.CHAMPION:
			return 1
	return 0

## Area Level for drops; the monster's own level outside an area, and in the
## open world, where it may come from another region or a harder quest area.
func drop_area_level() -> int:
	if AreaLevel.world_level > 0 and AreaLevel.current() == AreaLevel.world_level:
		return AreaLevel.drop_level(level)
	return AreaLevel.drop_level(AreaLevel.current() if AreaLevel.current() > 0 else level)

## Never moves, falls or gets pushed: it hovers where it was placed.
var immovable: bool = false

## Where this enemy's spells and projectiles start.
func get_cast_origin() -> Vector3:
	if definition and definition.cast_height > 0.0:
		return global_position + Vector3(0, definition.cast_height * (_model_root.scale.y if _model_root else 1.0), 0)
	return global_position + Vector3(0, 0.95, 0)

## Loaded by path, not class name: a stale global class cache can't break it.
const BossFx := preload("res://entities/effects/boss_fx/BossFx.gd")

## Called by BossBrain as an ability is telegraphed at `target`, landing
## after `delay` seconds; bosses override it for casting effects.
func on_ability_telegraph(_ability: BossAbility, _target: Vector3, _delay: float) -> void:
	pass

## Where a PULL ability drags the player and slams.
func get_pull_center() -> Vector3:
	return global_position

## True when the player can't be pulled (the Herald's Anchor pylons).
func is_player_anchored(_player_node: Player) -> bool:
	return false

## Called every step of a CHARGE; true ends it early.
func blocks_charge(_direction: Vector3) -> bool:
	return false

## A CUSTOM BossAbility: the boss's own move. Bosses override it (as a
## coroutine; BossBrain awaits it).
func cast_custom(_ability: BossAbility) -> void:
	await get_tree().process_frame

## Phase marks on the boss health bar; a boss that heals between forms shows
## only the current form's.
func boss_bar_marks() -> Array[float]:
	var marks: Array[float] = []
	if boss_brain:
		marks = boss_brain.phase_thresholds
	return marks

## BossBrain awaits this between phases while the boss is invulnerable;
## bosses with a longer transformation override it.
func run_phase_transition(_phase: int, seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

## False holds a ready ability back (e.g. until an arena event is over).
func can_use_ability(_ability: BossAbility) -> bool:
	return true

## Multiplies a ready ability's pick weight (bosses favour combos).
func ability_weight(_ability: BossAbility) -> float:
	return 1.0

## An ability BossBrain casts at once, skipping the gap and its cooldown
## (null for none).
func urgent_ability(_distance: float) -> BossAbility:
	return null

## Called for each unit a SUMMON ability brings in.
func on_unit_summoned(_unit: Enemy) -> void:
	pass

## Set by a BossBrain child: abilities, phases and the casting lock.
var boss_brain: BossBrain
## Phase transitions: hits land but deal nothing.
var invulnerable: bool = false
## A BARRIER ability's shield: soaks hits before Ward.
var ability_shield: float = 0.0
var ability_shield_max: float = 0.0

func raise_ability_shield(amount: float) -> void:
	ability_shield = amount
	ability_shield_max = amount

## Half-angle (radians) of the front a front_guard covers.
const FRONT_GUARD_ARC := deg_to_rad(65.0)

## The player stands in front of a front-guarded model (hits get turned aside).
func is_guarding_front() -> bool:
	if definition == null or definition.front_guard <= 0.0 or _model_root == null or not is_instance_valid(_player):
		return false
	if status_effects and status_effects.is_stunned():
		return false
	var to_player := _flat(_player.global_position - global_position)
	if to_player.length() < 0.05:
		return false
	var facing := _model_root.rotation.y - model_forward_yaw_offset + global_rotation.y
	return Vector3(sin(facing), 0.0, cos(facing)).dot(to_player.normalized()) >= cos(FRONT_GUARD_ARC)

func clear_ability_shield() -> void:
	ability_shield = 0.0
	ability_shield_max = 0.0

func is_casting() -> bool:
	return boss_brain != null and boss_brain.casting

## Base damage boss abilities scale from: the boss's own attack damage.
func get_ability_base_damage() -> float:
	var melee := get_node_or_null("MeleeAttack") as EnemyMeleeAttack
	var ranged := get_node_or_null("RangedAttack") as EnemyRangedAttack
	var base := melee.damage_amount if melee else (ranged.damage_amount if ranged else 20.0)
	return base * get_outgoing_damage_multiplier()

## Damage type for abilities that don't set their own (BossAbility.damage_type -1).
func get_ability_damage_type() -> int:
	var melee := get_node_or_null("MeleeAttack") as EnemyMeleeAttack
	return melee.damage_type if melee else (definition.damage_type if definition else Constants.DamageType.KINETIC)

## In an attack's wind-up or strike, or casting (not its follow-through):
## when a BossBrain may not start an ability.
func is_mid_attack() -> bool:
	if is_casting():
		return true
	for path in ["MeleeAttack", "RangedAttack"]:
		var attack := get_node_or_null(path)
		if attack and attack.has_method("is_attacking") and attack.is_attacking():
			return true
	return false

## Rooted in place from an attack's wind-up until its animation finishes.
func is_attack_locked() -> bool:
	if is_casting():
		return true
	for path in ["MeleeAttack", "RangedAttack"]:
		var attack := get_node_or_null(path)
		if attack and attack.has_method("is_attacking") and attack.is_attacking():
			return true
	return _anim_controller != null and _anim_controller.is_playing_attack()

## The attack animation is the telegraph: started at wind-up begin and
## timed so its hit frame lands when the wind-up ends (windup_sec later).
## `heavy` uses the set's attack_heavy clip (a boss's melee among its spells).
func begin_attack_telegraph(windup_sec: float, heavy := false) -> void:
	if _anim_controller:
		_anim_controller.play_attack(windup_sec, heavy)

## Called by the player's ParryRiposteHandler when it deflects a blow that
## doesn't open this enemy to a Riposte.
func on_parried() -> void:
	if _anim_controller and health.is_alive():
		_anim_controller.play_parried()

## A channelled ability: loops the set's channel clip for `seconds`, or
## falls back to a slowed attack swing.
func begin_channel(seconds: float) -> void:
	if _anim_controller and not _anim_controller.play_channel(seconds):
		_anim_controller.play_attack(seconds)

## The element a ground ability landed as (the Lord's cycle picks it per strike).
func strike_damage_type(ability: BossAbility, _center: Vector3) -> int:
	return ability.damage_type if ability.damage_type >= 0 else get_ability_damage_type()

## EnemyRangedAttack hooks: its wind-up starting, and each shot it fires.
func on_ranged_windup(_seconds: float) -> void:
	pass

func on_projectile_fired(_projectile: Projectile) -> void:
	pass

## The shape of this enemy's ranged shots. Enemies that dress their own
## (on_projectile_fired) return NONE.
func projectile_look() -> ProjectileLook.Kind:
	return ProjectileLook.for_enemy(definition)

## Played as a boss enters a new phase (BossFx.phase_roar()).
func roar_sound() -> AudioStream:
	return SoundLib.pick_random(SoundLib.library.boss_roar)

## Called as an EnemyMeleeAttack's strike starts; bosses show their blow.
func on_melee_strike() -> void:
	pass

## Several drops from one kill spread out instead of stacking in one spot.
const DROP_SCATTER := 0.9

## A scatter spot only counts if there's floor at most this far below the feet,
## so drops never hang over a ledge or gap (the Vault's jump platform).
const DROP_MAX_STEP := 0.6
const DROP_ATTEMPTS := 8
## Drops float this high above the floor they land on.
const DROP_HOVER := 0.35

## A random spot near the body that has floor under it, set onto that floor.
## Falls back to the floor under the body itself.
func _drop_position() -> Vector3:
	for attempt in DROP_ATTEMPTS:
		var angle := randf() * TAU
		var spot := global_position + Vector3(cos(angle), 0.0, sin(angle)) * randf() * DROP_SCATTER
		var floor_y: float = _floor_below(spot, DROP_MAX_STEP)
		if not is_nan(floor_y):
			return Vector3(spot.x, floor_y + DROP_HOVER, spot.z)
	var under: float = _floor_below(global_position, 100.0)
	if not is_nan(under):
		return Vector3(global_position.x, under + DROP_HOVER, global_position.z)
	return _nearest_floor_spot()

## Nothing under the body (a boss hovering over the void): the nearest floor
## in rings out to DROP_SEARCH_RADIUS, nearest the player first; else the
## player's own feet, which are always reachable.
const DROP_SEARCH_RADIUS := 16.0

func _nearest_floor_spot() -> Vector3:
	var player := get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null
	var radius := 1.5
	while radius <= DROP_SEARCH_RADIUS:
		var best := Vector3.INF
		for i in 12:
			var angle := TAU * i / 12.0
			var spot := global_position + Vector3(cos(angle), 0.0, sin(angle)) * radius
			var floor_y: float = _floor_below(spot, 20.0)
			if is_nan(floor_y):
				continue
			var found := Vector3(spot.x, floor_y + DROP_HOVER, spot.z)
			if best == Vector3.INF or (player and found.distance_to(player.global_position) < best.distance_to(player.global_position)):
				best = found
		if best != Vector3.INF:
			return best + Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4))
		radius += 1.5
	return player.global_position + Vector3(randf_range(-0.6, 0.6), DROP_HOVER, randf_range(-0.6, 0.6)) if player else global_position

## Height of the level geometry below `point` (searched from a little above
## it down to max_drop below), skipping creatures. NAN when there's none.
func _floor_below(point: Vector3, max_drop: float) -> float:
	if not is_inside_tree():
		return point.y
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [get_rid()]
	for i in 4:
		var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.8, point + Vector3.DOWN * max_drop, 1)
		query.exclude = exclude
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return NAN
		if hit["collider"] is CharacterBody3D or hit["collider"] is RigidBody3D:
			exclude.append(hit["rid"])
			continue
		return (hit["position"] as Vector3).y
	return NAN
