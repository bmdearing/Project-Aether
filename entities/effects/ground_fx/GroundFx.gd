extends Node3D
class_name GroundFx
## Ground effects: a lit, textured patch projected onto whatever is below
## (Decal: follows slopes, stairs and rubble), an emissive layer tinted by the
## accent colour that cools off, and ambient particles while it lasts.
## Textures are baked by tools/ground_fx/bake_ground_fx.gd.
##
## GroundFx.spawn(parent, at, radius, GroundFx.Kind.BURNING) is all a new
## skill needs; SpellFx.ground_mark() routes through here too.

## CHILLED is a frost dusting (slowing ground); PERMAFROST a thick ice sheet
## (ground that hurts as well as slows).
enum Kind { BURNING, SHOCKED, CHILLED, DECAYED, PALLID, FISSURE, PERMAFROST }

const TEX_DIR := "res://assets/textures/ground_fx/"
const NAMES: Array[String] = ["burning", "shocked", "chilled", "decayed", "pallid", "fissure", "permafrost"]
const ACCENTS: Array[Color] = [
	Color(1.0, 0.45, 0.1), Color(0.55, 0.75, 1.0), Color(0.75, 0.92, 1.0),
	Color(0.55, 0.85, 0.35), Color(0.88, 0.95, 1.0), Color(1.0, 0.5, 0.15), Color(0.55, 0.85, 1.0),
]
## Emission energy at full heat (HDR, so the glow pass blooms it).
const GLOW: Array[float] = [6.0, 4.5, 2.4, 1.6, 2.6, 2.0, 2.2]
const MAX_MARKS := 40
const MAX_LIGHTS := 6
const GROW_SECONDS := 0.2
## Seconds between live arcs on shocked ground.
const ARC_GAP := Vector2(0.4, 1.0)

## Compatibility (OpenGL) has no decals: SpellFx keeps its flat plane there.
static var supported := RenderingServer.get_current_rendering_method() != "gl_compatibility"
static var _tex: Dictionary[String, Texture2D] = {}
static var _live: Array = []
static var _lights := 0

var kind := Kind.BURNING
var radius := 1.0
var duration := 3.0
var cool := 0.8
var accent := Color.WHITE
var _surface: Decal
var _glow: Decal
var _light: OmniLight3D
var _ambient: Array[CPUParticles3D] = []
var _age := 0.0
var _spike := 0.0
var _next_spike := 0.0
var _next_arc := 0.0
## Set by expire(): the fade runs from here to `duration`.
var _fade_from := -1.0
var _seed := 0.0

static func texture(name: String) -> Texture2D:
	if not _tex.has(name):
		var path := TEX_DIR + name + ".png"
		_tex[name] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _tex[name]

## Loads every kind's textures (and blood's) and draws one short patch of
## each kind at `at`, so no first spawn loads from disk mid-fight (~20 ms).
## SpellWarmup calls this behind the loading screen.
static func warm(parent: Node, at: Vector3) -> void:
	for n in NAMES:
		for layer in ["_albedo", "_normal", "_orm", "_emission"]:
			texture(n + layer)
	var v := 0
	while texture("blood_%d_albedo" % v):
		texture("blood_%d_normal" % v)
		texture("blood_%d_orm" % v)
		v += 1
	if supported:
		for k in Kind.values():
			spawn(parent, at, 1.5, k as Kind, Color(0, 0, 0, 0), 0.3, 0.1)

## `accent` with alpha 0 uses the kind's own colour. `cool`: seconds the glow
## takes to die down; the patch fades over the last third of `duration`.
static func spawn(parent: Node, at: Vector3, patch_radius: float, what: Kind, tint: Color = Color(0, 0, 0, 0), lasts: float = 3.0, cool_seconds: float = 0.8, ambient: bool = true) -> GroundFx:
	var g := GroundFx.new()
	g.kind = what
	g.radius = patch_radius
	g.duration = maxf(lasts, 0.3)
	g.cool = maxf(cool_seconds, 0.05)
	g.accent = tint if tint.a > 0.0 else ACCENTS[what]
	g._seed = randf() * 100.0
	parent.add_child(g)
	g.global_position = at
	g._build(ambient)
	_live.append(g)
	_trim()
	return g

static func _trim() -> void:
	var i := 0
	while i < _live.size():
		if not is_instance_valid(_live[i]):
			_live.remove_at(i)
		else:
			i += 1
	while _live.size() > MAX_MARKS:
		var oldest: Variant = _live.pop_front()
		if is_instance_valid(oldest):
			(oldest as GroundFx).expire(0.4)

## Starts the fade now, over `seconds`.
func expire(seconds: float) -> void:
	if _age + seconds >= duration:
		return
	_fade_from = _age
	duration = _age + seconds

func _build(ambient: bool) -> void:
	var n := NAMES[kind]
	rotation.y = randf() * TAU
	var depth := clampf(radius * 0.8, 0.8, 2.5)
	_surface = _decal(n, depth)
	_surface.texture_normal = texture(n + "_normal")
	_surface.texture_orm = texture(n + "_orm")
	_glow = _decal(n, depth)
	_glow.albedo_mix = 0.0
	_glow.texture_emission = texture(n + "_emission")
	_glow.modulate = accent
	_glow.emission_energy = GLOW[kind]
	if (kind == Kind.BURNING or kind == Kind.SHOCKED) and radius >= 0.9 and _lights < MAX_LIGHTS:
		_light = OmniLight3D.new()
		_light.light_color = accent
		_light.light_energy = 0.0
		_light.omni_range = minf(radius * 2.2 + 1.0, SpellFx.MAX_LIGHT_RANGE)
		_light.shadow_enabled = false
		_light.position = Vector3.UP * 0.5
		add_child(_light)
		_lights += 1
	if ambient:
		_build_ambient()
	_apply(0.0)

func _decal(n: String, depth: float) -> Decal:
	var d := Decal.new()
	d.texture_albedo = texture(n + "_albedo")
	d.size = Vector3(radius * 2.0, depth, radius * 2.0)
	d.upper_fade = 0.25
	d.lower_fade = 0.25
	d.normal_fade = 0.35
	d.distance_fade_enabled = true
	d.distance_fade_begin = 45.0
	d.distance_fade_length = 10.0
	add_child(d)
	return d

func _exit_tree() -> void:
	if _light:
		_lights -= 1
		_light = null

func _process(delta: float) -> void:
	_age += delta
	if _age >= duration:
		queue_free()
		return
	_apply(delta)

func _apply(delta: float) -> void:
	var grow := ease(clampf(_age / GROW_SECONDS, 0.0, 1.0), 0.4)
	var span := Vector3(radius * 2.0, _surface.size.y, radius * 2.0) * lerpf(0.55, 1.0, grow)
	_surface.size = span
	_glow.size = span
	var fade_start := _fade_from if _fade_from >= 0.0 else duration * 2.0 / 3.0
	var alpha := 1.0 - clampf((_age - fade_start) / maxf(duration - fade_start, 0.01), 0.0, 1.0)
	var heat := 1.0 - ease(clampf(_age / cool, 0.0, 1.0), 1.6)
	var energy := heat * _flicker(delta, heat)
	_surface.modulate.a = alpha
	_glow.modulate.a = alpha
	_glow.emission_energy = GLOW[kind] * energy
	_glow.visible = energy * alpha > 0.01
	if _light:
		_light.light_energy = energy * alpha * (1.4 if kind == Kind.BURNING else 2.0)
	for p in _ambient:
		if is_instance_valid(p) and p.emitting and (alpha < 0.6 or (_heat_bound() and heat < 0.08)):
			p.emitting = false

func _heat_bound() -> bool:
	return kind == Kind.BURNING or kind == Kind.SHOCKED

## Burning embers breathe; shocked ground sits low and spikes with each arc.
func _flicker(delta: float, heat: float) -> float:
	var t := _age + _seed
	match kind:
		Kind.BURNING:
			return 0.78 + 0.14 * sin(t * 7.1) + 0.08 * sin(t * 17.3)
		Kind.SHOCKED:
			_spike = maxf(_spike - delta * 9.0, 0.0)
			_next_spike -= delta
			if _next_spike <= 0.0 and heat > 0.08:
				_next_spike = randf_range(0.07, 0.3)
				_spike = randf_range(0.7, 1.4)
				_arc_sparks()
			return 0.3 + _spike
		Kind.DECAYED:
			return 0.85 + 0.15 * sin(t * 2.3)
		Kind.PALLID:
			return 0.8 + 0.2 * sin(t * 1.4)
	return 1.0

## A crackle: sparks off the crust; now and then (ARC_GAP) a short arc snaps
## between two points anywhere on the patch.
func _arc_sparks() -> void:
	if radius < 0.6 or not is_inside_tree():
		return
	var at := global_position + Vector3.UP * 0.05 + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).limit_length(1.0) * radius * 0.7
	SpellFx.burst(get_parent(), at, accent, 5, Vector2(1.5, 3.5), 0.22, Vector2(0.02, 0.05), 70.0, -9.0)
	if _age < _next_arc:
		return
	_next_arc = _age + randf_range(ARC_GAP.x, ARC_GAP.y)
	var from := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).limit_length(1.0) * radius * 0.75
	var heading := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	var to := (from + heading * radius * randf_range(0.3, 0.7)).limit_length(radius * 0.8)
	var lift := Vector3.UP * 0.08
	LightningArc.spawn(get_parent(), global_position + from + lift, global_position + to + lift, accent.lightened(0.3), 0.35, false, 1)

# --- ambient --------------------------------------------------------------

func _build_ambient() -> void:
	var area := clampf(radius * radius, 0.4, 12.0)
	match kind:
		Kind.BURNING:
			# Embers: bright sparks swirling up off the coals, cooling from
			# white-gold through orange to a dull red as they climb.
			var embers := _emitter(int(area * 14.0), 2.2, true, 0.1)
			embers.initial_velocity_min = 1.0
			embers.initial_velocity_max = 2.4
			embers.spread = 30.0
			embers.gravity = Vector3(0, 0.6, 0)
			embers.damping_min = 0.4
			embers.damping_max = 0.9
			embers.tangential_accel_min = -2.5
			embers.tangential_accel_max = 2.5
			embers.orbit_velocity_min = -0.15
			embers.orbit_velocity_max = 0.15
			embers.scale_amount_min = 0.035
			embers.scale_amount_max = 0.08
			embers.scale_amount_curve = SpellFx.curve(1.0, 0.3)
			embers.color_ramp = _ember_ramp()
			# A few fat, slow embers drifting low over the patch.
			var drift := _emitter(int(area * 4.0), 3.0, true, 0.25)
			drift.initial_velocity_min = 0.2
			drift.initial_velocity_max = 0.6
			drift.spread = 70.0
			drift.tangential_accel_min = -1.2
			drift.tangential_accel_max = 1.2
			drift.scale_amount_min = 0.06
			drift.scale_amount_max = 0.11
			drift.scale_amount_curve = SpellFx.curve(1.0, 0.2)
			drift.color_ramp = _ember_ramp()
			# The fire catching: a puff of embers thrown up as it lands.
			var catch := SpellFx.burst(self, global_position + Vector3.UP * 0.2, accent, clampi(int(area * 10.0), 10, 40), Vector2(2.0, 4.5), 0.9, Vector2(0.03, 0.07), 50.0, -3.0)
			catch.color_ramp = _ember_ramp()
		Kind.PERMAFROST:
			var fog := _emitter(int(area * 5.0), 2.6, false, 0.1)
			fog.direction = Vector3.UP
			fog.spread = 90.0
			fog.initial_velocity_min = 0.05
			fog.initial_velocity_max = 0.25
			fog.scale_amount_min = 0.9
			fog.scale_amount_max = 1.6
			fog.scale_amount_curve = SpellFx.curve(0.6, 1.0)
			fog.color_ramp = SpellFx.ramp(Color(0.75, 0.88, 1.0, 0.0), Color(0.75, 0.88, 1.0, 0.32), 0.35)
			var sparkle := _emitter(int(area * 8.0), 0.45, true, 0.03)
			sparkle.initial_velocity_min = 0.0
			sparkle.initial_velocity_max = 0.05
			sparkle.scale_amount_min = 0.04
			sparkle.scale_amount_max = 0.09
			sparkle.scale_amount_curve = SpellFx.curve(0.2, 0.0)
			sparkle.color_ramp = SpellFx.ramp(Color(1, 1, 1, 0.0), Color(accent.lightened(0.6), 1.0), 0.3)
			var flurry := _emitter(int(area * 3.0), 1.6, true, 0.6)
			flurry.direction = Vector3.DOWN
			flurry.spread = 40.0
			flurry.initial_velocity_min = 0.2
			flurry.initial_velocity_max = 0.5
			flurry.scale_amount_min = 0.02
			flurry.scale_amount_max = 0.04
			flurry.color_ramp = SpellFx.ramp(Color(1, 1, 1, 0.0), Color(0.9, 0.96, 1.0, 0.8), 0.3)
		Kind.CHILLED:
			var mist := _emitter(int(area * 3.0), 2.2, false, 0.15)
			mist.direction = Vector3.UP
			mist.spread = 90.0
			mist.initial_velocity_min = 0.08
			mist.initial_velocity_max = 0.3
			mist.scale_amount_min = 0.7
			mist.scale_amount_max = 1.3
			mist.scale_amount_curve = SpellFx.curve(0.6, 1.0)
			mist.color_ramp = SpellFx.ramp(Color(0.85, 0.93, 1.0, 0.0), Color(0.85, 0.93, 1.0, 0.22), 0.35)
			var glints := _emitter(int(area * 6.0), 0.5, true, 0.03)
			glints.initial_velocity_min = 0.0
			glints.initial_velocity_max = 0.05
			glints.scale_amount_min = 0.03
			glints.scale_amount_max = 0.07
			glints.scale_amount_curve = SpellFx.curve(0.2, 0.0)
			glints.color_ramp = SpellFx.ramp(Color(1, 1, 1, 0.0), Color(accent.lightened(0.6), 1.0), 0.3)
		Kind.DECAYED:
			var spores := _emitter(int(area * 4.0), 2.2, true, 0.08)
			spores.initial_velocity_min = 0.2
			spores.initial_velocity_max = 0.6
			spores.spread = 30.0
			spores.scale_amount_min = 0.04
			spores.scale_amount_max = 0.1
			spores.color_ramp = SpellFx.ramp(Color(accent, 0.0), Color(accent.lightened(0.2), 0.85), 0.3)
			var murk := _emitter(int(area * 1.5), 2.5, false, 0.1)
			murk.initial_velocity_min = 0.05
			murk.initial_velocity_max = 0.2
			murk.scale_amount_min = 0.5
			murk.scale_amount_max = 0.9
			murk.color_ramp = SpellFx.ramp(Color(0.1, 0.05, 0.12, 0.0), Color(0.12, 0.07, 0.14, 0.35), 0.4)
		Kind.PALLID:
			var wisps := _emitter(int(area * 3.0), 2.4, false, 0.1)
			wisps.initial_velocity_min = 0.3
			wisps.initial_velocity_max = 0.7
			wisps.spread = 15.0
			wisps.scale_amount_min = 0.25
			wisps.scale_amount_max = 0.5
			wisps.scale_amount_curve = SpellFx.curve(0.4, 1.0)
			wisps.color_ramp = SpellFx.ramp(Color(accent, 0.0), Color(accent, 0.28), 0.4)
			var motes := _emitter(int(area * 4.0), 1.8, true, 0.2)
			motes.initial_velocity_min = 0.15
			motes.initial_velocity_max = 0.45
			motes.scale_amount_min = 0.02
			motes.scale_amount_max = 0.045
			motes.color_ramp = SpellFx.ramp(Color(accent, 0.0), Color(accent, 0.9), 0.4)
		Kind.SHOCKED:
			var crackle := _emitter(int(area * 4.0), 0.25, true, 0.05)
			crackle.initial_velocity_min = 0.5
			crackle.initial_velocity_max = 2.0
			crackle.spread = 60.0
			crackle.scale_amount_min = 0.02
			crackle.scale_amount_max = 0.05
			crackle.color_ramp = SpellFx.ramp(Color(accent.lightened(0.8), 1.0), Color(accent.lightened(0.4), 1.0), 0.2)
		Kind.FISSURE:
			var dust := _emitter(int(area * 4.0), 1.2, false, 0.1)
			dust.one_shot = true
			dust.explosiveness = 0.9
			dust.direction = Vector3.UP
			dust.spread = 70.0
			dust.initial_velocity_min = 0.6
			dust.initial_velocity_max = 1.6
			dust.damping_min = 1.0
			dust.damping_max = 2.0
			dust.scale_amount_min = 0.4
			dust.scale_amount_max = 0.8
			dust.scale_amount_curve = SpellFx.curve(0.5, 1.0)
			dust.color_ramp = SpellFx.ramp(Color(0.32, 0.28, 0.22, 0.5), Color(0.32, 0.28, 0.22, 0.4), 0.2)

## White-gold to orange to dull red, then gone: one ember's life.
func _ember_ramp() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1.6, 1.3, 0.8, 1.0))
	g.set_color(1, Color(0.5, 0.06, 0.02, 0.0))
	g.add_point(0.25, Color(accent.r * 1.8, accent.g * 1.6, accent.b * 1.2, 1.0))
	g.add_point(0.7, Color(0.9, 0.18, 0.04, 0.8))
	return g

## A continuous emitter over the patch (a disc at `lift` above the ground).
func _emitter(amount: int, lifetime: float, additive: bool, lift: float) -> CPUParticles3D:
	var p := SpellFx.emitter(self, clampi(amount, 3, 48), lifetime)
	p.position = Vector3.UP * lift
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = radius * 0.8
	p.emission_ring_inner_radius = 0.0
	p.emission_ring_height = 0.05
	p.direction = Vector3.UP
	p.spread = 10.0
	p.mesh = SpellFx.glow_quad(additive)
	p.emitting = true
	_ambient.append(p)
	return p
