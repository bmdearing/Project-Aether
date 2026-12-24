class_name Meteor
extends Node3D
## One falling star (WorldMeteors): streaks down the night sky, strikes where
## this node stands and lies there cracked and glowing while Starborn climb out
## of the crater one by one, a Champion last. With the last of them dead the
## stone breaks open on its loot. The landing is marked, and standing in it hurts.

signal struck
signal finished

enum Stage { FALLING, EMERGING, FIGHTING, SPENT }

const FALL_SECONDS := 4.5
## Where it comes into view, from the crater: along the way it comes, and up.
const FALL_FROM := Vector2(620.0, 380.0)
## It crosses the sky first and dives at the end. Coming straight down the line
## to its crater, it would show the player beside it no tail at all.
const DIVE := 3.5
const TAIL := Vector2(36.0, 340.0)
const MARK_SECONDS := 2.6
const STONE := 1.25
const EMBER := Color(1.0, 0.45, 0.12)
const CRUST := preload("res://assets/materials/starborn/starborn_crust.tres")
const TAIL_SHADER := preload("res://shaders/meteor_tail.gdshader")
const LOOT_PICKUP_SCENE := preload("res://entities/pickups/loot_pickup/LootPickup.tscn")

## Placeholder numbers.
const IMPACT_RADIUS := 6.0
## Times an ordinary heavy monster's blow at the crater's level.
const IMPACT_DAMAGE := 2.0
const UNITS: Array[String] = ["starborn_imp", "starborn_imp", "starborn_demon", "starborn_imp", "starborn_demon"]
const FIRST_SECONDS := 1.6
const GAP_SECONDS := 0.8
const COOL_SECONDS := 8.0
const CURRENCY_DROPS := 2
const GEAR_DROPS := 2
const RARITY_BONUS := 0.4
const CLUSTERS := 1

## Level of its Starborn and loot.
var level := 1
## Which way it comes from, flat.
var from_way := Vector3.FORWARD
## Height of the ground at a point in the scene.
var ground := Callable()
var stage := Stage.FALLING
var sent := 0

var _t := 0.0
var _next := 0.0
var _head: Node3D
var _stone: MeshInstance3D
var _light: OmniLight3D
var _rubble: Array[MeshInstance3D] = []
var _foes: Array[Enemy] = []
var _marked := false
var _whooshed := false
var _molten := 1.0

static var _rocks: Dictionary = {}

func _ready() -> void:
	add_to_group("meteor")
	_head = Node3D.new()
	add_child(_head)
	_stone = _rock(RockMesh.Type.CRAGGY, 0, STONE * 1.3)
	_head.add_child(_stone)
	var tail := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = TAIL
	quad.center_offset = Vector3(0.0, TAIL.y * 0.5 - 2.0, 0.0)
	tail.mesh = quad
	tail.name = "Tail"
	var mat := ShaderMaterial.new()
	mat.shader = TAIL_SHADER
	tail.material_override = mat
	tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It turns in the shader, so its own bounds don't say where it is drawn.
	tail.extra_cull_margin = TAIL.y
	_head.add_child(tail)
	var glow := MeshInstance3D.new()
	glow.mesh = SpellFx.glow_quad()
	var halo := SpellFx.glow_material(Color(1.0, 0.62, 0.32, 0.55), true, BaseMaterial3D.BILLBOARD_ENABLED)
	halo.vertex_color_use_as_albedo = false
	halo.disable_fog = true
	glow.material_override = halo
	halo.no_depth_test = true
	halo.billboard_keep_scale = true
	glow.scale = Vector3.ONE * 13.0
	glow.name = "Halo"
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(glow)
	# Lights the country up as it comes down.
	_light = OmniLight3D.new()
	_light.light_color = EMBER
	_light.omni_range = 90.0
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	_head.add_child(_light)
	_fly(0.0)
	AudioManager.play_2d(SoundLib.pick_random(SoundLib.library.boss_fire), -9.0)

func _fly(k: float) -> void:
	var way := from_way.normalized()
	_head.position = way * FALL_FROM.x * (1.0 - k) + Vector3.UP * FALL_FROM.y * (1.0 - pow(k, DIVE))
	# Local Y points back the way it came, along the tail.
	var back := (way * FALL_FROM.x + Vector3.UP * FALL_FROM.y * DIVE * pow(k, DIVE - 1.0)).normalized()
	var side := back.cross(Vector3.UP).normalized()
	_head.basis = Basis(side, back, side.cross(back))

func _physics_process(delta: float) -> void:
	_t += delta
	match stage:
		Stage.FALLING:
			var k := minf(_t / FALL_SECONDS, 1.0)
			_fly(k)
			_light.light_energy = lerpf(0.0, 5.0, k * k)
			if not _marked and _t >= FALL_SECONDS - MARK_SECONDS:
				_marked = true
				BossTelegraph.circle(get_parent(), global_position + Vector3.UP * 0.1, IMPACT_RADIUS, FALL_SECONDS - _t, EMBER)
			if not _whooshed and _t >= FALL_SECONDS - 1.3:
				_whooshed = true
				AudioManager.play_2d(SoundLib.pick_random(SoundLib.library.boss_whoosh), 2.0)
			if k >= 1.0:
				_strike()
		Stage.EMERGING:
			if _t >= _next:
				_next = _t + GAP_SECONDS
				_send_one()
				if sent >= UNITS.size():
					stage = Stage.FIGHTING
		Stage.FIGHTING:
			if living().is_empty():
				_break_open()
	if stage != Stage.FALLING:
		_cool(delta)
		_keep_on_ground()

## ---- The impact ---------------------------------------------------------------

func _strike() -> void:
	stage = Stage.EMERGING
	_t = 0.0
	_next = FIRST_SECONDS
	_head.get_node("Tail").queue_free()
	_head.get_node("Halo").queue_free()
	_head.basis = Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, 0.35)
	_head.position = Vector3(0.0, 0.25, 0.0)
	_light.omni_range = 16.0
	_light.light_energy = 6.0
	_light.position = Vector3.UP * 2.2
	_lay_rubble()
	var parent := get_parent()
	var at := global_position
	SpellFx.flash(parent, at + Vector3.UP * 2.2, Color(1.0, 0.86, 0.66, 0.8), 7.0, 0.22)
	SpellFx.flash(parent, at + Vector3.UP * 3.2, Color(EMBER, 0.45), 10.0, 0.4)
	_flames()
	SpellFx.shockwave(parent, at + Vector3.UP * 0.1, 15.0, EMBER, 0.6)
	SpellFx.shards(parent, at + Vector3.UP * 0.5, Color(0.24, 0.2, 0.17), 60, Vector2(8, 20), Vector2(0.12, 0.4), 1.6, 65.0, false)
	SpellFx.burst(parent, at + Vector3.UP * 0.5, EMBER, 70, Vector2(6, 18), 1.6, Vector2(0.08, 0.25), 80.0, -7.0)
	SpellFx.ground_mark(parent, at, 7.0, SpellFx.Mark.SCORCH, Color(0.05, 0.03, 0.02, 0.85), EMBER, 180.0, 14.0)
	GroundFx.spawn(parent, at, 4.6, GroundFx.Kind.FISSURE, EMBER, 180.0, 25.0)
	_dust()
	AudioManager.play_at(SoundLib.pick_random(SoundLib.library.explosion), at, 6.0, 0.6)
	AudioManager.play_at(SoundLib.pick_random(SoundLib.library.boss_heavy_impact), at, 6.0, 0.6)
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		var away := player.global_position.distance_to(at)
		var sway := player.camera.get_node_or_null("CameraSway") as CameraSway
		if sway and away < 80.0:
			sway.shake(0.05 * clampf(1.0 - away / 80.0, 0.3, 1.0), 1.2)
		if player.health.is_alive() and GroundHit.in_circle(at, IMPACT_RADIUS, player.global_position):
			var blow: float = Constants.MOB_BASE_DAMAGE["heavy"] * AreaLevel.damage_scale(level, AreaLevel.current_tier()) * IMPACT_DAMAGE
			player.take_damage(blow, Constants.DamageType.FIRE, null, Player.HitKind.SPELL)
	struck.emit()

## Earth thrown up in a ring, and splinters of the stone round the pit.
func _lay_rubble() -> void:
	var count := 13
	for i in count:
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / count + randf_range(-0.18, 0.18))
		var spot := global_position + way * randf_range(2.6, 4.4)
		var rock := _rock(RockMesh.Type.SHARD if i % 3 else RockMesh.Type.WEDGE, i % RockMesh.VARIANTS, randf_range(0.3, 0.75))
		rock.basis = Basis(way.cross(Vector3.UP).normalized(), -randf_range(0.3, 0.9)) * Basis(Vector3.UP, randf() * TAU) * rock.basis
		add_child(rock)
		rock.global_position = Vector3(spot.x, _ground(spot) - 0.05, spot.z)
		_rubble.append(rock)

## Fire thrown out of the crater.
func _flames() -> void:
	var p := SpellFx.emitter(self, 110, 1.0)
	p.one_shot = true
	p.explosiveness = 0.95
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.5
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 17.0
	p.damping_min = 5.0
	p.damping_max = 10.0
	p.gravity = Vector3.UP * 2.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.6
	p.scale_amount_curve = SpellFx.curve(1.0, 0.2)
	p.color_ramp = SpellFx.ramp(Color(1.0, 0.92, 0.75, 1.0), Color(EMBER, 0.85), 0.2)
	p.mesh = SpellFx.glow_quad()
	p.emitting = true

func _dust() -> void:
	var dust := SpellFx.emitter(self, 80, 3.4)
	dust.one_shot = true
	dust.explosiveness = 0.9
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_radius = 2.5
	dust.emission_ring_inner_radius = 0.5
	dust.emission_ring_height = 0.5
	dust.direction = Vector3(1.0, 0.12, 0.0)
	dust.spread = 180.0
	dust.flatness = 0.92
	dust.initial_velocity_min = 2.0
	dust.initial_velocity_max = 11.0
	dust.damping_min = 3.5
	dust.damping_max = 6.0
	dust.gravity = Vector3.UP * 0.25
	dust.scale_amount_min = 3.0
	dust.scale_amount_max = 6.0
	dust.scale_amount_curve = SpellFx.curve(0.45, 1.0)
	var earth := Color(0.2, 0.17, 0.15)
	dust.color_ramp = SpellFx.ramp(Color(earth, 0.0), Color(earth, 0.2), 0.12)
	dust.mesh = SpellFx.glow_quad(false)
	dust.emitting = true

func _cool(delta: float) -> void:
	if _molten <= 0.15:
		return
	_molten = maxf(_molten - delta / 40.0, 0.15)
	for rock in _rubble + [_stone]:
		if is_instance_valid(rock):
			(rock as MeshInstance3D).set_instance_shader_parameter(&"molten", _molten)
	_light.light_energy = lerpf(0.8, 4.0, _molten) * (0.92 + 0.08 * sin(_t * 9.0))

## A RockMesh in Starborn crust: glowing cracks along some of its edges.
static func _rock(type: int, variant: int, size: float) -> MeshInstance3D:
	var key := type * 100 + variant
	if not _rocks.has(key):
		var arrays := RockMesh.mesh(type, variant).surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors := PackedColorArray()
		var uvs := PackedVector2Array()
		var noise := FastNoiseLite.new()
		noise.seed = key
		noise.frequency = 1.1
		for p in points:
			var crack := 0.75 * (1.0 - smoothstep(0.0, 0.07, absf(noise.get_noise_3dv(p))))
			colors.append(Color(0.35 + 0.3 * noise.get_noise_3dv(p * 3.0 + Vector3.ONE * 7.0), crack, 0.0))
			uvs.append(Vector2(p.x + p.y * 0.6, p.z + p.y * 0.4) * 0.8)
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, CRUST)
		_rocks[key] = mesh
	var rock := MeshInstance3D.new()
	rock.mesh = _rocks[key]
	rock.scale = Vector3.ONE * size
	rock.set_instance_shader_parameter(&"molten", 1.0)
	return rock

## ---- The Starborn ---------------------------------------------------------------

func _send_one() -> void:
	var leader := sent == UNITS.size() - 1
	var foe := EnemyRoster.create_unit(UNITS[sent]) as Starborn
	sent += 1
	if leader:
		EnemyRarityComponent.attach(foe, Constants.EnemyRarity.CHAMPION, EnemyRarityComponent.roll_affixes(Constants.EnemyRarity.CHAMPION), [foe])
	else:
		EnemyRarityComponent.attach_normal(foe)
	foe.level_override = level
	# Spread round the stone, the first ones toward the player.
	var player := get_tree().get_first_node_in_group("player") as Player
	var way := Vector3.FORWARD
	if player:
		way = player.global_position - global_position
		way.y = 0.0
		way = way.normalized() if way.length() > 0.1 else Vector3.FORWARD
	way = way.rotated(Vector3.UP, [0.5, -0.6, 0.0, 1.5, -0.15][(sent - 1) % 5])
	var at := global_position + way * 1.9
	at.y = _ground(at) + 0.1
	get_parent().add_child(foe)
	foe.global_position = at
	_foes.append(foe)
	foe.pack = living()
	foe.cool_from_impact(COOL_SECONDS)
	foe.alert()
	foe.apply_knockback(way * 8.0)
	if foe._model_root:
		var full := foe._model_root.scale
		foe._model_root.scale = full * 0.1
		foe._model_root.create_tween().tween_property(foe._model_root, "scale", full, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	SpellFx.burst(get_parent(), at + Vector3.UP * 0.6, EMBER, 22, Vector2(2.0, 6.0), 0.7)
	SpellFx.shards(get_parent(), at + Vector3.UP * 0.3, Color(0.24, 0.2, 0.17), 10, Vector2(3, 7), Vector2(0.06, 0.18), 0.8, 60.0, false)
	SpellFx.light_pop(get_parent(), at + Vector3.UP, Starborn.STARLIGHT, 4.0, 7.0, 0.5)
	AudioManager.play_at(SoundLib.library.boss_deep_roar if leader else SoundLib.pick_random(SoundLib.library.boss_void_cast), at, 0.0 if leader else -5.0, randf_range(0.9, 1.1))

func living() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for e: Variant in _foes:
		if is_instance_valid(e) and (e as Enemy).health.is_alive():
			out.append(e)
	return out

## Still coming down, or with Starborn left to face.
func is_active() -> bool:
	return stage != Stage.SPENT

## Takes the Starborn away (the player left).
func withdraw() -> void:
	for e in living():
		e.queue_free()
	_foes.clear()
	stage = Stage.SPENT

func _ground(at: Vector3) -> float:
	return ground.call(at) if ground.is_valid() else global_position.y

## One that strays off the ground that collides would fall for ever.
func _keep_on_ground() -> void:
	for e in living():
		var y := _ground(e.global_position)
		if e.global_position.y < y - 1.0:
			e.global_position.y = y + 0.1
			e.velocity.y = 0.0

## ---- Loot -------------------------------------------------------------------------

func _break_open() -> void:
	stage = Stage.SPENT
	var parent := get_parent()
	var at := global_position + Vector3.UP * 0.6
	SpellFx.flash(parent, at, Starborn.STARLIGHT, 5.0, 0.3)
	SpellFx.shards(parent, at, Color(0.24, 0.21, 0.2), 30, Vector2(4, 10), Vector2(0.1, 0.32), 1.1, 70.0, false)
	SpellFx.burst(parent, at, Starborn.STARLIGHT, 30, Vector2(3, 8), 0.8)
	AudioManager.play_at(SoundLib.pick_random(SoundLib.library.boss_ice_shatter), at, 2.0, 0.7)
	_stone.visible = false
	_drop_loot()
	finished.emit()

func _drop_loot() -> void:
	var loot_level := AreaLevel.drop_level(level)
	var rarity: float = Loot.multipliers()["rarity"] + RARITY_BONUS
	for i in CURRENCY_DROPS:
		_drop(null, Constants.roll_currency_drop(loot_level))
	for i in CLUSTERS:
		_drop(null, MonsterLoot.key(&"aether_cluster", MonsterLoot.roll_tier(loot_level, rarity)))
	for i in GEAR_DROPS:
		var item := ItemRoller.roll(loot_level, rarity)
		if item != null and not Loot.is_culled(item, loot_level):
			_drop(item, &"")

func _drop(item: Item, currency: StringName) -> void:
	if item == null and currency == &"":
		return
	var pickup: LootPickup = LOOT_PICKUP_SCENE.instantiate()
	pickup.item = item
	if item == null:
		pickup.currency_id = currency
	get_parent().add_child(pickup)
	var spot := global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(0.6, 1.9)
	pickup.global_position = Vector3(spot.x, _ground(spot) + 0.4, spot.z)
