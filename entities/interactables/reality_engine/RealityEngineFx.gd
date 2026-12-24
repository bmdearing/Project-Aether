extends Node3D
class_name RealityEngineFx
## The Reality Engine's body: a great broken ring, its torn-out pieces, the
## crystal turning in its gimbals, and a floor lens (this node's origin) the
## crystal shines down on. Models: tools/blender/build_nexus.py. awake (player
## nearby) spins it up and brightens the beam; surge() is a brief flare.
## set_working(false) stops it dead: dark, still, its lens an empty socket where
## the Escapement belongs. start_up() brings it to life.

const MODELS := "res://assets/models/doodads/memory/"
const COLOR := Color(0.35, 0.75, 1.0)
## Foot of the ring behind the lens, and its middle over that, as built.
const RING_FOOT := Vector3(0, 0, -4.6)
const RING_RADIUS := 6.2
const HEART := RING_FOOT + Vector3(0, 7.0, 0)
## Angle from +X, how far each torn-out piece has drifted, tilt.
const FRAGMENTS := [[58.0, 0.7, 0.35], [80.0, 1.9, -0.5], [103.0, 1.0, 0.3]]
## Size, tilt, turns speed.
const GIMBALS := [[2.7, Vector3(0.5, 0.0, 0.25), 0.22], [3.5, Vector3(-0.35, 0.0, -0.5), -0.16], [4.3, Vector3(0.12, 0.0, 0.8), 0.1]]
const CORE_SPIN := 0.14
## Glass left faintly lit while it is broken.
const DEAD_GLOW := 0.05
const START_UP := 3.2
const PART_SPIN := -0.35
const START_SOUND := preload("res://assets/sfx/ui/gear_turn_02.ogg")

var awake := false

## 0 broken, 1 running; between the two while it starts up.
var _power := 1.0
var _wake := 0.0
var _surge := 0.0
var _t := 0.0
var _core: Node3D
var _gimbals: Array[Node3D] = []
var _fragments: Array = []   # [node, base position, outward]
## Memory glass that brightens with the engine, and the beam's material.
var _glass: Array[ShaderMaterial] = []
var _beam: ShaderMaterial
var _beam_root: Node3D
var _motes: CPUParticles3D
var _halo: MeshInstance3D
var _heart_light: OmniLight3D
var _lens_light: OmniLight3D
## The ring's own glass and lights, steady while it runs.
var _feeds: Array[ShaderMaterial] = []
var _feed_lights: Array = []   # [light, energy]
var _socket: Node3D
var _part: Node3D

func _ready() -> void:
	# Keeps turning behind the selection screen's veil (the tree is paused).
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ring_body := _model("nx_engine", RING_FOOT, self, true)
	_glow_with(ring_body, _feeds)
	for l in ring_body.find_children("*", "OmniLight3D", true, false):
		_feed_lights.append([l, (l as OmniLight3D).light_energy])
	_glow_with(_model("nx_focus", Vector3.ZERO, self), _glass)
	_socket = _model("nx_socket", Vector3.ZERO, self)
	_part = _model("nx_escapement", Vector3(0, 0.13, 0), self)
	_glow_with(_part, _glass)
	_core = _model("nx_core", HEART, self)
	_glow_with(_core, _glass)
	for g in GIMBALS:
		# The tilt sits on a pivot, so the ring turns in its own plane.
		var pivot := Node3D.new()
		pivot.position = HEART
		pivot.rotation = g[1]
		add_child(pivot)
		var ring := _model("nx_gimbal", Vector3.ZERO, pivot)
		ring.scale = Vector3.ONE * float(g[0])
		_glow_with(ring, _feeds)
		_gimbals.append(ring)
	for f in FRAGMENTS:
		var a := deg_to_rad(f[0])
		var out := Vector3(cos(a), sin(a), 0)
		var piece := _model("nx_fragment", HEART + out * (RING_RADIUS + float(f[1])), self)
		piece.scale = Vector3.ONE * 0.85
		_glow_with(piece, _feeds)
		piece.rotation = Vector3(f[2], float(f[2]) * 0.6, a - PI / 2.0)
		_fragments.append([piece, piece.position, out])
	_build_beam()
	_halo = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(7.0, 7.0)
	var mat := SpellFx.glow_material(Color(0.4, 0.65, 1.0, 0.22))
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	quad.material = mat
	_halo.mesh = quad
	_halo.position = HEART
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halo)
	_heart_light = _light(HEART, 13.0)
	_lens_light = _light(Vector3(0, 0.9, 0), 6.0)

## Running, or stopped dead where it stands.
func set_working(on: bool) -> void:
	_power = 1.0 if on else 0.0
	_apply_power()

## The part drops in: the works catch, light climbs, everything turns again.
func start_up() -> void:
	AudioManager.play_at(START_SOUND, global_position, 2.0)
	_part.visible = true
	_part.position.y = 0.7
	var tw := create_tween()
	tw.tween_property(_part, "position:y", 0.13, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	AudioManager.play_2d(SoundLib.library.level_up, -6.0)
	_power = 0.01
	_apply_power()
	surge()
	create_tween().tween_property(self, "_power", 1.0, START_UP).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)

func _apply_power() -> void:
	var on := _power > 0.0
	set_process(on)
	_part.visible = on
	_socket.visible = not on
	_beam_root.visible = on
	_motes.emitting = on
	_halo.visible = on
	_heart_light.visible = on
	_lens_light.visible = on
	for g: ShaderMaterial in _glass + _feeds:
		g.set_shader_parameter("flow", 1.0 if on else 0.0)
		g.set_shader_parameter("energy", DEAD_GLOW)
	for l in _feed_lights:
		(l[0] as OmniLight3D).visible = on

func surge() -> void:
	_surge = 1.0

func _process(delta: float) -> void:
	_t += delta * _power
	_wake = lerpf(_wake, 1.0 if awake else 0.0, 1.0 - exp(-delta * 2.2))
	_surge = maxf(_surge - delta * 0.8, 0.0)
	var spin := (1.0 + _wake * 4.0 + _surge * 10.0) * _power
	_core.rotation.y += CORE_SPIN * spin * delta
	_core.position.y = HEART.y + 0.22 * sin(_t * 0.5)
	_part.rotation.y += PART_SPIN * spin * delta
	for i in _gimbals.size():
		_gimbals[i].rotation.y += float(GIMBALS[i][2]) * spin * delta
	for i in _fragments.size():
		# The torn pieces draw in toward the ring as it wakes.
		var f: Array = _fragments[i]
		(f[0] as Node3D).position = f[1] - f[2] * float(FRAGMENTS[i][1]) * 0.45 * _wake * _power + Vector3(0, 0.16 * sin(_t * 0.45 + i * 2.1), 0)
	var pulse := 0.5 + 0.5 * sin(_t * 2.2)
	var glow := (1.0 + _wake * 0.7 + _surge * 1.6) * lerpf(DEAD_GLOW, 1.0, _power)
	for g in _feeds:
		g.set_shader_parameter("energy", lerpf(DEAD_GLOW, 1.0, _power))
	for l in _feed_lights:
		(l[0] as OmniLight3D).light_energy = float(l[1]) * _power
	for g in _glass:
		g.set_shader_parameter("energy", glow * (0.94 + 0.12 * pulse))
	_beam.set_shader_parameter("energy", (0.45 + _wake * 0.9 + _surge * 1.8 + 0.12 * pulse) * _power)
	_motes.speed_scale = 1.0 + _wake * 0.8 + _surge
	_halo.scale = Vector3.ONE * (0.8 + _wake * 0.25 + _surge * 0.6 + 0.05 * pulse) * maxf(_power, 0.01)
	_heart_light.light_energy = 3.0 * glow
	_lens_light.light_energy = (0.7 + 0.2 * pulse) * glow

func _model(file: String, pos: Vector3, parent: Node3D, solid := false) -> Node3D:
	var node := (load(MODELS + file + ".glb") as PackedScene).instantiate() as Node3D
	node.position = pos
	var body := node.get_node_or_null("Solid")
	if body and not solid:
		node.remove_child(body)
		body.free()
	parent.add_child(node)
	return node

## Gives the model's memory glass its own material, added to `into`, to brighten from here.
func _glow_with(model: Node3D, into: Array[ShaderMaterial]) -> void:
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s) as ShaderMaterial
			if mat and mat.shader.resource_path.ends_with("nexus_memory.gdshader"):
				var own := mat.duplicate() as ShaderMaterial
				mi.set_surface_override_material(s, own)
				into.append(own)

## A shaft of light from the crystal down to the lens, motes climbing it.
func _build_beam() -> void:
	var along := HEART.normalized()
	var side := along.cross(Vector3.RIGHT).normalized()
	_beam = ShaderMaterial.new()
	_beam.shader = load("res://shaders/nexus_beam.gdshader")
	_beam.set_shader_parameter("color", COLOR)
	_beam.set_shader_parameter("scroll_speed", 0.12)
	_beam_root = Node3D.new()
	add_child(_beam_root)
	for k in 2:
		var shaft := MeshInstance3D.new()
		var quad := QuadMesh.new()
		# Longer than the gap: the shader fades both ends.
		quad.size = Vector2(1.9, HEART.length() * 1.5)
		shaft.mesh = quad
		shaft.material_override = _beam
		shaft.position = HEART * 0.45
		shaft.basis = Basis(Vector3.RIGHT, along, Vector3.RIGHT.cross(along)) if k == 0 else Basis(side, along, side.cross(along))
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_beam_root.add_child(shaft)
	_motes = SpellFx.emitter(self, 60, 3.4)
	_motes.mesh = SpellFx.glow_quad()
	_motes.position.y = 0.12
	_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_motes.emission_ring_axis = Vector3.UP
	_motes.emission_ring_radius = 1.0
	_motes.emission_ring_inner_radius = 0.1
	_motes.emission_ring_height = 0.05
	_motes.direction = along
	_motes.spread = 3.0
	_motes.initial_velocity_min = 1.2
	_motes.initial_velocity_max = 1.9
	_motes.scale_amount_min = 0.05
	_motes.scale_amount_max = 0.11
	_motes.color_ramp = SpellFx.ramp(Color(0.5, 0.85, 1.0, 0.0), Color(0.65, 0.7, 1.0, 1.0), 0.25)

func _light(pos: Vector3, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = COLOR
	light.omni_range = reach
	light.shadow_enabled = false
	add_child(light)
	return light
