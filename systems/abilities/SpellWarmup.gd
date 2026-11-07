extends RefCounted
class_name SpellWarmup
## The first time a spell's effects draw, their shaders compile, which used to
## hitch the first cast of every spell. Once per session, while the loading
## screen still covers the view (LoadingScreen._finish), every spell's effect
## and the shared spell visuals are played far below the level in front of
## a temporary camera for a few frames. They finish on their own down there,
## away from every enemy; only the motionless sample bolts are removed.

const FRAMES := 4
## Far below any level, where nothing can reach or see them.
const WARM_SPOT := Vector3(0, -600, 0)
const ABILITY_DIR := "res://data/abilities/instances/"
## Spells that play through their own launcher rather than a range effect.
const SKIP_RANGE_EFFECT := ["winters_eye"]

static var done := false
const BossFx := preload("res://entities/effects/boss_fx/BossFx.gd")

static func run(tree: SceneTree) -> void:
	if done:
		return
	var player := tree.get_first_node_in_group("player") as Player
	if player == null or player.camera == null or player.ability_cast == null:
		return
	done = true
	var scene := tree.current_scene
	var spot := WARM_SPOT
	var cam := Camera3D.new()
	scene.add_child(cam)
	cam.global_position = spot + Vector3(0, 4, 9)
	cam.look_at(spot + Vector3.UP, Vector3.UP)
	cam.current = true
	var cast := player.ability_cast
	var bolts: Array[Node] = []
	for f in DirAccess.get_files_at(ABILITY_DIR):
		f = f.trim_suffix(".remap")
		if not f.ends_with(".tres"):
			continue
		var ability := load(ABILITY_DIR + f) as Ability
		if ability == null:
			continue
		if not SKIP_RANGE_EFFECT.has(ability.ability_id):
			cast._play_range_effect(ability, spot)
		if ability.has_tag(Ability.TAG_PROJECTILE):
			bolts.append(_bolt(scene, player, ability, spot))
	for type in Constants.DAMAGE_TYPE_COLOR:
		var color: Color = Constants.DAMAGE_TYPE_COLOR[type]
		SpellFx.burst(scene, spot, color)
		SpellFx.shards(scene, spot, color)
		SpellFx.flash(scene, spot, color)
		SpellFx.light_pop(scene, spot, color)
		SpellFx.shockwave(scene, spot, 2.0, color)
		SpellFx.sweep(scene, spot, Vector3.FORWARD, 3.0, 50.0, color)
		LightningArc.spawn(scene, spot + Vector3.UP * 0.5, spot + Vector3(1, 2, 0), color)
	GroundFx.warm(scene, spot)
	BloodFx.warm_sounds()
	# Boss effects, silently: impacts, wind-up glows, hazard auras, bolt dressing.
	var holders: Array[Node] = []
	for type in [Constants.DamageType.FIRE, Constants.DamageType.COLD, Constants.DamageType.LIGHTNING, Constants.DamageType.ENTROPIC, Constants.DamageType.KINETIC]:
		BossFx.impact(scene, spot, 3.0, type, false)
		var holder := Node3D.new()
		scene.add_child(holder)
		holder.global_position = spot
		holders.append(holder)
		BossFx.charge(holder, spot + Vector3.UP, type, 0.2, false)
		BossFx.hazard_aura(holder, 2.0, type)
		BossFx.dress_bolt(holder, type)
	holders.append_array(_fading_bodies(tree, scene, spot))
	for i in FRAMES:
		await tree.process_frame
	for holder in holders:
		if is_instance_valid(holder):
			holder.queue_free()
	for bolt in bolts:
		if is_instance_valid(bolt):
			bolt.queue_free()
	if is_instance_valid(cam):
		cam.queue_free()
	if is_instance_valid(player) and player.camera:
		player.camera.current = true

## Corpses fade out (Enemy._dissolve_then_free), and a see-through body
## draws through new pipelines: the first corpse of each type hitched as it
## began to fade. One half-faded copy of each enemy type on the map, here.
static func _fading_bodies(tree: SceneTree, scene: Node, spot: Vector3) -> Array[Node]:
	var copies: Array[Node] = []
	var seen := {}
	for e in tree.get_nodes_in_group("enemy"):
		var enemy := e as Enemy
		if enemy == null:
			continue
		var key: String = enemy.definition.resource_path if enemy.definition else enemy.scene_file_path
		if seen.has(key):
			continue
		seen[key] = true
		var copy: Node3D
		if enemy._model_root:
			copy = enemy._model_root.duplicate() as Node3D
		else:
			# Bosses build their bodies without a model root: copy the meshes alone.
			copy = Node3D.new()
			for g: GeometryInstance3D in enemy.find_children("*", "GeometryInstance3D", true, false):
				var part := g.duplicate(0) as GeometryInstance3D
				copy.add_child(part)
				part.transform = enemy.global_transform.affine_inverse() * g.global_transform
		copy.process_mode = Node.PROCESS_MODE_DISABLED
		scene.add_child(copy)
		copy.global_position = spot + Vector3(randf_range(-2.0, 2.0), 0, randf_range(-1.0, 1.0))
		for g: GeometryInstance3D in copy.find_children("*", "GeometryInstance3D", true, false):
			g.transparency = 0.5
		copies.append(copy)
	return copies

## A harmless, motionless copy of the spell's bolt, so its look compiles too.
static func _bolt(scene: Node, player: Player, ability: Ability, spot: Vector3) -> Node:
	var bolt: PiercingBolt = PlayerAbilityCast.PIERCING_BOLT_SCENE.instantiate()
	bolt.damage_amount = 0.0
	bolt.damage_type = ability.damage_type
	bolt.speed = 0.0
	bolt.source = player
	bolt.ability = ability
	scene.add_child(bolt)
	bolt.global_position = spot + Vector3.UP
	return bolt
