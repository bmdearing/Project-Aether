extends Node3D
class_name AetherRift
## A tear into the Aether (MapEncounters.RIFT). It hangs as a glinting
## hairline until the player comes near, then rips open and Aetherials pour
## out one after another, faster as it goes on, a Champion last. It turns to
## keep facing the player. With the last of them dead it caves in on itself
## and leaves loot behind.
## At most MAX_ALIVE stand at once; the rest wait inside. Those already
## killed stay dead over a portal trip, the others come through again.
## Used on Figment league sites and, by WorldRifts, in the Campaign world.

signal opened
signal closed

enum Stage { DORMANT, POURING, CLOSED }

## Placeholder numbers.
const TOTAL := 18
const MAX_ALIVE := 9
const WAKE_RADIUS := 9.0
## Seconds between arrivals, first to last.
const GAP := Vector2(0.7, 0.3)
const OPEN_SECONDS := 1.1
## Aetherials that never die (fell off, stuck) stop holding it open this long
## after the last one came through.
const GIVE_UP_SECONDS := 90.0
const CURRENCY_DROPS := 2
const GEAR_DROPS := 2
const RARITY_BONUS := 0.3
const UNITS := {"aetherial_shardling": 6.0, "crystal_wolf": 3.0, "aether_touched_bandit": 1.0}
const CHAMPION_UNIT := "aetherial_shardling"

const VIOLET := Color(0.56, 0.36, 1.0)
const BLUE := Color(0.35, 0.55, 1.0)
const SHADER := preload("res://shaders/aether_rift.gdshader")
const LOOT_PICKUP_SCENE := preload("res://entities/pickups/loot_pickup/LootPickup.tscn")
const QUAD := Vector2(5.0, 6.0)
const TEAR_HALF := Vector2(0.95, 2.35)
## Height of the tear's middle: its lower tip just meets the ground.
const CENTRE_HEIGHT := 2.4
const TURN_SPEED := 0.7
const STEP_OUT_SPEED := 9.0
const CRYSTALS := 15
const BEAM_HEIGHT := 60.0

var map: GeneratedMap
## Level of its Aetherials and loot where there is no Area Level (the Campaign
## world); 0 uses the area.
var level := 0
## A tall faint beam over the shut rift, to find it by in the open world.
var beacon := false
var stage: Stage = Stage.DORMANT
## Killed so far, and sent through so far (which counts the killed).
var killed := 0
var sent := 0

var _alive: Dictionary = {}
var _timer := 0.0
var _since_last := 0.0
var _grounded := false
var _player: Player
var _face: Node3D
var _mat: ShaderMaterial
var _light: OmniLight3D
var _motes: CPUParticles3D
var _crystals: MultiMeshInstance3D
var _flare: Tween
var _opening: Tween
var _beam: MeshInstance3D
## Loaded as the map builds, so the first arrivals cause no hitch.
var _loaded: Array[EnemyDefinition] = []

func _ready() -> void:
	add_to_group("aether_rift")
	for id: String in UNITS:
		_loaded.append(EnemyRoster.load_definition(id))
	_build()
	EventBus.enemy_died.connect(_on_enemy_died)

func setup_site(in_map: GeneratedMap, _site: Dictionary) -> void:
	map = in_map

## ---- Look -------------------------------------------------------------------

func _build() -> void:
	_face = Node3D.new()
	_face.position.y = CENTRE_HEIGHT
	add_child(_face)
	var tear := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = QUAD
	tear.mesh = quad
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("color", VIOLET)
	_mat.set_shader_parameter("quad_size", QUAD)
	_mat.set_shader_parameter("tear_half", TEAR_HALF)
	_mat.set_shader_parameter("seed", float(randi_range(0, 400)))
	tear.material_override = _mat
	tear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_face.add_child(tear)

	_light = OmniLight3D.new()
	_light.light_color = VIOLET
	_light.light_energy = 0.5
	_light.omni_range = SpellFx.MAX_LIGHT_RANGE
	_light.shadow_enabled = false
	_light.position = Vector3(0, -0.4, 0.8)
	_face.add_child(_light)

	# Motes blown out of the opening.
	_motes = SpellFx.emitter(_face, 46, 1.8)
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_motes.emission_box_extents = Vector3(0.35, 1.6, 0.05)
	_motes.direction = Vector3(0, 0.1, 1)
	_motes.spread = 38.0
	_motes.initial_velocity_min = 1.0
	_motes.initial_velocity_max = 3.4
	_motes.damping_min = 0.6
	_motes.damping_max = 1.4
	_motes.scale_amount_min = 0.03
	_motes.scale_amount_max = 0.1
	_motes.color_ramp = SpellFx.ramp(Color(1, 1, 1, 0.0), Color(VIOLET.lerp(BLUE, 0.4), 0.9), 0.2)
	_motes.mesh = SpellFx.glow_quad()
	_motes.emitting = false

	_build_crystals()
	if beacon:
		_build_beam()

func _build_beam() -> void:
	_beam = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2.4, BEAM_HEIGHT)
	_beam.mesh = quad
	var mat := SpellFx.glow_material(Color(VIOLET * 1.6, 0.8), true, BaseMaterial3D.BILLBOARD_DISABLED)
	mat.vertex_color_use_as_albedo = false
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	_beam.material_override = mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.position.y = BEAM_HEIGHT * 0.4
	_face.add_child(_beam)

## Aether crystal that breaks out of the ground around the foot of the tear
## as it opens, thickest close in and leaning outward.
func _build_crystals() -> void:
	var spike := CylinderMesh.new()
	spike.top_radius = 0.0
	spike.bottom_radius = 0.5
	spike.height = 1.0
	spike.radial_segments = 5
	spike.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.26, 0.8)
	mat.roughness = 0.18
	mat.metallic = 0.2
	mat.emission_enabled = true
	mat.emission = VIOLET
	mat.emission_energy_multiplier = 0.55
	spike.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = spike
	mm.instance_count = CRYSTALS
	for i in CRYSTALS:
		var angle := TAU * i / CRYSTALS + randf_range(-0.2, 0.2)
		var out := randf_range(0.7, 1.7)
		var tall := lerpf(1.0, 0.3, (out - 0.7)) * randf_range(0.7, 1.2)
		var dir := Vector3(cos(angle), 0, sin(angle))
		var lean := Basis(dir.cross(Vector3.UP).normalized(), -randf_range(0.25, 0.7))
		var stand := lean * Basis(Vector3.UP, randf() * TAU)
		var thick := tall * 0.28
		var at := dir * out + stand.y * (tall * 0.5 - 0.12)
		mm.set_instance_transform(i, Transform3D(stand.scaled_local(Vector3(thick, tall, thick)), at))
	_crystals = MultiMeshInstance3D.new()
	_crystals.multimesh = mm
	_crystals.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crystals.visible = false
	add_child(_crystals)

func _set_open(value: float) -> void:
	_mat.set_shader_parameter("open", value)
	_light.light_energy = lerpf(0.5, 2.6, value)

func _set_flare(value: float) -> void:
	_mat.set_shader_parameter("flare", value)

func _pulse() -> void:
	if _flare:
		_flare.kill()
	_flare = create_tween()
	_flare.tween_method(_set_flare, 1.0, 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

## ---- The tear -----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _grounded:
		_grounded = true
		global_position.y = _floor_at(global_position)
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
		if _player == null:
			return
	_turn(delta)
	if stage == Stage.DORMANT:
		if _player_near():
			tear_open()
	elif stage == Stage.POURING:
		_pour(delta)

func _turn(delta: float) -> void:
	var to := _player.global_position - global_position
	if Vector2(to.x, to.z).length() < 1.2:
		return
	var yaw := atan2(to.x, to.z)
	# The hairline always shows its face; an open tear swings round slowly.
	_face.rotation.y = yaw if stage == Stage.DORMANT else rotate_toward(_face.rotation.y, yaw, TURN_SPEED * delta)

func _player_near() -> bool:
	var eye := _player.global_position + Vector3.UP * 1.4
	var middle := global_position + Vector3.UP * 1.6
	if eye.distance_to(middle) > WAKE_RADIUS:
		return false
	var ray := PhysicsRayQueryParameters3D.create(middle, eye, 1)
	ray.exclude = [_player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func tear_open() -> void:
	if stage != Stage.DORMANT:
		return
	stage = Stage.POURING
	opened.emit()
	_timer = OPEN_SECONDS
	var lib := SoundLib.library
	AudioManager.play_at(SoundLib.pick_random(lib.boss_ice_shatter), global_position, 0.0, 0.7)
	AudioManager.play_at(SoundLib.pick_random(lib.boss_void_burst), global_position, 0.0, 0.8)
	_opening = create_tween()
	_opening.tween_method(_set_open, 0.0, 1.0, OPEN_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_crystals.visible = true
	_crystals.create_tween().tween_property(_crystals, "scale", Vector3.ONE, OPEN_SECONDS * 0.7) \
		.from(Vector3(0.6, 0.02, 0.6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_motes.emitting = true
	if _beam:
		_beam.create_tween().tween_property(_beam, "scale:x", 0.0, 0.4)
	var middle := global_position + Vector3.UP * CENTRE_HEIGHT
	SpellFx.flash(get_parent(), middle, VIOLET, 4.0, 0.35)
	SpellFx.shards(get_parent(), global_position + Vector3.UP * 0.2, VIOLET, 18)
	SpellFx.shockwave(get_parent(), global_position + Vector3.UP * 0.05, 5.0, VIOLET, 0.5)

func _pour(delta: float) -> void:
	for id: int in _alive.keys():
		var e: Variant = _alive[id]
		if not is_instance_valid(e) or not (e as Enemy).health.is_alive():
			_alive.erase(id)
	if sent < TOTAL:
		_timer -= delta
		if _timer <= 0.0 and _alive.size() < MAX_ALIVE:
			_send_one()
			_timer = lerpf(GAP.x, GAP.y, float(sent) / TOTAL)
		return
	_since_last += delta
	if _alive.is_empty() or _since_last >= GIVE_UP_SECONDS:
		collapse()

func _send_one() -> void:
	sent += 1
	var last := sent >= TOTAL
	var enemy := EnemyRoster.create_unit(CHAMPION_UNIT if last else _roll_unit())
	var members: Array = [enemy]
	if last:
		EnemyRarityComponent.attach(enemy, Constants.EnemyRarity.CHAMPION, EnemyRarityComponent.roll_affixes(Constants.EnemyRarity.CHAMPION), members)
	else:
		EnemyRarityComponent.attach_normal(enemy)
	enemy.pack = members
	enemy.level_override = level
	var out := _face.global_basis.z
	var at := global_position + out * 0.6 + _face.global_basis.x * randf_range(-0.6, 0.6)
	at.y = _floor_at(at) + 0.05
	if map:
		map._spawn_enemy(enemy, at)
		map._emit_enemy_count()
	else:
		get_parent().add_child(enemy)
		enemy.global_position = at
	_alive[enemy.get_instance_id()] = enemy
	enemy.alert()
	# Out of the light: it swells from nothing while it is thrown forward.
	enemy.apply_knockback(out.rotated(Vector3.UP, randf_range(-0.7, 0.7)) * STEP_OUT_SPEED)
	if enemy._model_root:
		var full := enemy._model_root.scale
		enemy._model_root.scale = full * 0.05
		enemy._model_root.create_tween().tween_property(enemy._model_root, "scale", full, 0.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pulse()
	SpellFx.burst(get_parent(), at + Vector3.UP * 1.1, VIOLET.lerp(BLUE, randf()), 26 if last else 14, Vector2(2.0, 5.0))
	AudioManager.play_at(SoundLib.pick_random(SoundLib.library.boss_void_cast), at, 0.0 if last else -8.0, randf_range(1.0, 1.25))

func _roll_unit() -> String:
	var total := 0.0
	for id: String in UNITS:
		total += float(UNITS[id])
	var pick := randf() * total
	for id: String in UNITS:
		pick -= float(UNITS[id])
		if pick < 0.0:
			return id
	return CHAMPION_UNIT

func _on_enemy_died(enemy: Node) -> void:
	if _alive.erase(enemy.get_instance_id()):
		killed += 1

## The Aetherials standing now.
func living() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e: Variant in _alive.values():
		if is_instance_valid(e) and (e as Enemy).health.is_alive():
			out.append(e)
	return out

## Takes its Aetherials back (the player left); the kills stand.
func withdraw() -> void:
	for e in living():
		e.queue_free()
	_alive.clear()

## Caves in to a point, then drops its loot.
func collapse() -> void:
	if stage != Stage.POURING:
		return
	stage = Stage.CLOSED
	_motes.emitting = false
	if _opening:
		_opening.kill()
	AudioManager.play_at(SoundLib.pick_random(SoundLib.library.boss_void_burst), global_position, 0.0, 1.2)
	var middle := global_position + Vector3.UP * CENTRE_HEIGHT
	var tween := create_tween()
	tween.tween_method(_set_flare, 0.0, 1.5, 0.35)
	tween.tween_method(_set_open, 1.0, 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_face, "scale", Vector3(0.3, 0.02, 1.0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		_face.visible = false
		SpellFx.flash(get_parent(), middle, VIOLET, 5.0, 0.3)
		SpellFx.burst(get_parent(), middle, VIOLET, 40, Vector2(3.0, 8.0), 0.7)
		_drop_loot()
		closed.emit())

## ---- Loot ---------------------------------------------------------------------

func _drop_loot() -> void:
	var area := AreaLevel.current() if AreaLevel.current() > 0 else level
	var loot_level := AreaLevel.drop_level(area if area > 0 else maxi(GameState.player_level, 1))
	var rarity: float = Loot.multipliers()["rarity"] + RARITY_BONUS
	for i in CURRENCY_DROPS:
		var pickup: LootPickup = LOOT_PICKUP_SCENE.instantiate()
		pickup.currency_id = Constants.roll_currency_drop(loot_level)
		_place(pickup)
	var cluster: LootPickup = LOOT_PICKUP_SCENE.instantiate()
	cluster.currency_id = MonsterLoot.key(&"aether_cluster", MonsterLoot.roll_tier(loot_level, rarity))
	_place(cluster)
	for i in GEAR_DROPS:
		var item := ItemRoller.roll(loot_level, rarity)
		if item == null or Loot.is_culled(item, loot_level):
			continue
		var pickup: LootPickup = LOOT_PICKUP_SCENE.instantiate()
		pickup.item = item
		_place(pickup)

func _place(pickup: LootPickup) -> void:
	if pickup.item == null and pickup.currency_id == &"":
		pickup.free()
		return
	get_parent().add_child(pickup)
	var angle := randf() * TAU
	var spot := global_position + Vector3(cos(angle), 0.0, sin(angle)) * randf_range(1.9, 2.8)
	pickup.global_position = Vector3(spot.x, _floor_at(spot) + 0.4, spot.z)

func _floor_at(spot: Vector3) -> float:
	var ray := PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 2.0, spot + Vector3.DOWN * 4.0, 1)
	var skip: Array[RID] = []
	for group: StringName in [&"player", &"enemy"]:
		for node in get_tree().get_nodes_in_group(group):
			if node is CollisionObject3D:
				skip.append((node as CollisionObject3D).get_rid())
	ray.exclude = skip
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit["position"].y if hit else spot.y

## ---- Portal trips -------------------------------------------------------------

func capture_state() -> Dictionary:
	return {"stage": int(stage), "killed": killed}

func restore_state(state: Dictionary) -> void:
	killed = int(state.get("killed", 0))
	sent = killed
	match int(state.get("stage", Stage.DORMANT)):
		Stage.POURING:
			# Everything through and killed as the player left: it closes at once.
			tear_open()
		Stage.CLOSED:
			stage = Stage.CLOSED
			_face.visible = false
			_crystals.visible = true
