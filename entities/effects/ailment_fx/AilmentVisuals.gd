extends Node3D
class_name AilmentVisuals
## What an enemy's ailments look like on its body, and how its corpse looks
## after the killing blow. One per Enemy (Enemy._ready()).
## - Ignite: a smouldering overlay (ailment_overlay.gdshader) and embers.
## - Shock: lightning veins over the body and stray sparks.
## - Electrocute: the same, brighter, with arcs, and the body shakes.
## - Chill: a thin frost skin. Freeze: thick frost and an IceSpike from the ground.
## Death (on_death()): Fire chars the corpse, Lightning leaves it twitching
## with arcs, Cold leaves it a frost-rimed statue; dying Frozen shatters the
## top of the ice.

const OVERLAY_SHADER := preload("res://shaders/ailment_overlay.gdshader")
const FADE_RATE := 4.0
const SHAKE := 0.045
const ARC_GAP := Vector2(0.12, 0.3)
const ELECTROCUTE_ARC_GAP := Vector2(0.04, 0.09)
const SPARK := Color(0.72, 0.86, 1.0)
const EMBER := Color(1.0, 0.45, 0.1)
## Corpse looks: how long the charred embers / death twitches last.
const CHAR_COOL_SECONDS := 6.0
const DEATH_TWITCH_SECONDS := 2.2

var _enemy: Enemy
var _material: ShaderMaterial
var _meshes: Array[MeshInstance3D] = []
## Shader strength now and where it's heading, per uniform.
var _now := {"burn": 0.0, "charred": 0.0, "shock": 0.0, "frost": 0.0}
var _goal := {"burn": 0.0, "charred": 0.0, "shock": 0.0, "frost": 0.0}
var _embers: CPUParticles3D
var _flames: CPUParticles3D
var _spike: IceSpike
var _arc_timer := 0.0
var _shake_base := Vector3.INF
var _dead := false
var _twitch_left := 0.0

static func attach(enemy: Enemy) -> AilmentVisuals:
	var v := AilmentVisuals.new()
	v.name = "AilmentVisuals"
	v._enemy = enemy
	enemy.add_child(v)
	enemy.status_effects.effect_applied.connect(v._on_changed)
	enemy.status_effects.effect_expired.connect(v._on_expired)
	return v

## The overlay that should sit on the meshes now (null when nothing shows),
## so a hit flash can hand back to it.
func overlay() -> Material:
	return _material if _visible() else null

func _visible() -> bool:
	for key in _now:
		if _now[key] > 0.01 or _goal[key] > 0.0:
			return true
	return false

func _ensure_material() -> void:
	if _material:
		return
	_material = ShaderMaterial.new()
	_material.shader = OVERLAY_SHADER
	_material.set_shader_parameter("seed", randf() * 8.0)
	var root: Node = _enemy._model_root if _enemy._model_root else _enemy
	for node in root.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)
	if root is MeshInstance3D:
		_meshes.append(root as MeshInstance3D)

func _on_changed(_effect_id: String) -> void:
	_refresh_goals()

func _on_expired(effect_id: String) -> void:
	if effect_id == "freeze" and is_instance_valid(_spike) and not _dead:
		_spike.thaw()
		_spike = null
	_refresh_goals()

func _refresh_goals() -> void:
	if _dead:
		return
	var s := _enemy.status_effects
	if s.has_effect("bleed"):
		set_process(true)
	_goal["burn"] = 1.0 if s.has_effect("ignite") or s.has_effect("forbidden_fire") else (0.4 if s.has_effect("scorch") else 0.0)
	_goal["shock"] = 1.0 if s.has_effect("electrocute") else (0.6 if s.has_effect("shock") else 0.0)
	_goal["frost"] = 1.0 if s.has_effect("freeze") else (0.45 if s.has_effect("chill") else 0.0)
	if s.has_effect("freeze") and not is_instance_valid(_spike):
		_spike = IceSpike.spawn(_enemy.get_parent(), _enemy.global_position, _enemy.body_radius, _enemy.body_height)
	_set_embers(_goal["burn"] >= 1.0)
	if _visible():
		set_process(true)

func _ready() -> void:
	set_process(false)

func _process(delta: float) -> void:
	if not is_instance_valid(_enemy):
		return
	_ensure_material()
	var any := false
	for key in _now:
		_now[key] = move_toward(_now[key], _goal[key], FADE_RATE * delta)
		_material.set_shader_parameter(key, _now[key])
		any = any or _now[key] > 0.01
	_apply_overlay(any)
	if is_instance_valid(_spike) and not _dead:
		_spike.global_position = _enemy.global_position
	_tick_arcs(delta)
	_tick_shake()
	_tick_drips(delta)
	if _dead:
		_twitch_left = maxf(_twitch_left - delta, 0.0)
		if _twitch_left <= 0.0 and _goal["shock"] > 0.0:
			_goal["shock"] = 0.0
	if not any and not _visible() and not _enemy.status_effects.has_effect("bleed"):
		set_process(false)

func _apply_overlay(on: bool) -> void:
	for mesh in _meshes:
		if not is_instance_valid(mesh):
			continue
		# A hit flash owns the overlay for its blink; it hands back after.
		if mesh.material_overlay != null and mesh.material_overlay != _material:
			continue
		mesh.material_overlay = _material if on else null

func _tick_arcs(delta: float) -> void:
	if _now["shock"] < 0.3:
		return
	_arc_timer -= delta
	if _arc_timer > 0.0:
		return
	var electro := _enemy.status_effects.has_effect("electrocute") or (_dead and _twitch_left > 0.0)
	var gap := ELECTROCUTE_ARC_GAP if electro else ARC_GAP
	_arc_timer = randf_range(gap.x, gap.y)
	for i in (randi_range(2, 3) if electro else 1):
		_body_arc(electro)

## One short arc crawling over the body's surface, with a crackle of sparks
## where it lands; now and then one leaps down to the ground instead.
func _body_arc(electro: bool) -> void:
	var h := _enemy.body_height
	var r := _enemy.body_radius * 1.05
	var base := _enemy.global_position
	var angle := randf() * TAU
	var y := randf_range(0.15, 0.9) * h
	var a := base + Vector3(cos(angle) * r, y, sin(angle) * r)
	var b: Vector3
	if randf() < 0.2:
		var out := angle + randf_range(-0.6, 0.6)
		b = base + Vector3(cos(out), 0.0, sin(out)) * r * randf_range(1.6, 2.6) + Vector3.UP * 0.03
	else:
		var turn := angle + randf_range(0.5, 1.4) * (1.0 if randf() < 0.5 else -1.0)
		b = base + Vector3(cos(turn) * r, clampf(y + randf_range(-0.45, 0.45) * h * 0.5, 0.1 * h, h), sin(turn) * r)
	var parent := _enemy.get_parent()
	LightningArc.spawn(parent, a, b, SPARK, 0.3 if electro else 0.18, false, 1 if electro else 0)
	SpellFx.burst(parent, b, SPARK.lightened(0.3), 5 if electro else 3, Vector2(1.0, 2.5), 0.18, Vector2(0.02, 0.04), 180.0, -6.0)

var _drip_timer := 0.0

func _tick_drips(delta: float) -> void:
	if _dead or not _enemy.status_effects.has_effect("bleed"):
		return
	_drip_timer -= delta
	if _drip_timer <= 0.0:
		_drip_timer = randf_range(BloodFx.DRIP_GAP.x, BloodFx.DRIP_GAP.y)
		BloodFx.drip(_enemy)

## Electrocute shakes the model in place (alive only).
func _tick_shake() -> void:
	var root := _enemy._model_root
	if root == null:
		return
	var shaking := not _dead and _enemy.status_effects.has_effect("electrocute")
	if shaking:
		if not _shake_base.is_finite():
			_shake_base = root.position
		root.position = _shake_base + Vector3(randf_range(-SHAKE, SHAKE), randf_range(-SHAKE, SHAKE) * 0.5, randf_range(-SHAKE, SHAKE))
	elif _shake_base.is_finite():
		root.position = _shake_base
		_shake_base = Vector3.INF

func _set_embers(on: bool) -> void:
	if on and not is_instance_valid(_embers):
		_embers = SpellFx.emitter(self, 22, 0.9)
		_embers.position = Vector3.UP * _enemy.body_height * 0.5
		_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		var r := _enemy.body_radius * 0.7
		_embers.emission_box_extents = Vector3(r, _enemy.body_height * 0.4, r)
		_embers.direction = Vector3.UP
		_embers.spread = 20.0
		_embers.gravity = Vector3.UP * 1.5
		_embers.initial_velocity_min = 0.4
		_embers.initial_velocity_max = 1.2
		_embers.scale_amount_min = 0.04
		_embers.scale_amount_max = 0.09
		_embers.color_ramp = SpellFx.ramp(Color(EMBER, 0.0), Color(EMBER.lightened(0.3), 1.0), 0.2)
		_embers.mesh = SpellFx.glow_quad()
		_embers.emitting = true
		# Small flame licks hugging the lower body.
		_flames = SpellFx.emitter(self, 30, 0.5)
		_flames.local_coords = false
		_flames.position = Vector3.UP * _enemy.body_height * 0.3
		_flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_flames.emission_box_extents = Vector3(r, _enemy.body_height * 0.3, r)
		_flames.direction = Vector3.UP
		_flames.spread = 10.0
		_flames.gravity = Vector3.UP * 2.0
		_flames.initial_velocity_min = 0.6
		_flames.initial_velocity_max = 1.4
		_flames.scale_amount_min = 0.12
		_flames.scale_amount_max = 0.24
		_flames.scale_amount_curve = SpellFx.curve(1.0, 0.1)
		_flames.color_ramp = SpellFx.ramp(Color(1.0, 0.85, 0.4, 0.9), Color(1.0, 0.4, 0.08, 0.7), 0.35)
		_flames.mesh = SpellFx.glow_quad()
		_flames.emitting = true
	elif is_instance_valid(_embers):
		_embers.emitting = on
		if is_instance_valid(_flames):
			_flames.emitting = on and not _dead

## The killing blow's type decides the corpse: burnt, shocked or frozen.
func on_death(damage_type: int) -> void:
	_refresh_goals()
	_dead = true
	var was_frozen := is_instance_valid(_spike)
	if was_frozen:
		_spike.shatter()
		_spike = null
	for key in _goal:
		_goal[key] = 0.0
	match damage_type:
		Constants.DamageType.FIRE:
			_goal["charred"] = 1.0
			_now["burn"] = maxf(_now["burn"], 0.8)
			_set_embers(true)
			get_tree().create_timer(CHAR_COOL_SECONDS, false).timeout.connect(func() -> void:
				if is_instance_valid(self):
					_set_embers(false))
			SpellFx.burst(_enemy.get_parent(), _enemy.global_position + Vector3.UP * _enemy.body_height * 0.6, Color(0.08, 0.07, 0.07, 0.7), 14, Vector2(0.3, 0.9), 1.6, Vector2(0.12, 0.3), 40.0, 0.8)
		Constants.DamageType.LIGHTNING:
			_goal["shock"] = 1.0
			_twitch_left = DEATH_TWITCH_SECONDS
			_goal["charred"] = 0.35
		Constants.DamageType.COLD:
			_goal["frost"] = 1.0
			_now["frost"] = maxf(_now["frost"], 0.6)
		_:
			_set_embers(false)
	if damage_type != Constants.DamageType.FIRE:
		_set_embers(false)
	set_process(true)

## Cold kills stand as statues: the death clip stops a moment in.
func freezes_pose(damage_type: int) -> bool:
	return damage_type == Constants.DamageType.COLD
