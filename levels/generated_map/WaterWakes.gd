extends Node3D
## Ripple rings behind the player and nearby enemies wading through water,
## a small splash when the player steps in, and sloshing footsteps and
## splashes (synth_water.js). Added by WaterBuilder.build().

const WAKE_SHADER := preload("res://shaders/water_wake.gdshader")
const SCAN_INTERVAL := 0.1
## Enemies further than this from the player leave no wake.
const ENEMY_RANGE := 30.0
## A new ring every this many metres moved (or this often while moving).
const RING_STEP := 0.9
const RING_EVERY := 0.45
const RING_LIFE := 1.5
const RING_SIZE := Vector2(0.7, 3.2)  # diameter at birth and at the end
const MAX_RINGS := 40
## Enemies further than this from the player make no sound.
const ENEMY_SOUND_RANGE := 15.0
const STEP_SOUNDS := ["res://assets/sfx/world/water_step_01.ogg", "res://assets/sfx/world/water_step_02.ogg", "res://assets/sfx/world/water_step_03.ogg",
	"res://assets/sfx/world/water_step_04.ogg", "res://assets/sfx/world/water_step_05.ogg", "res://assets/sfx/world/water_step_06.ogg"]
const SPLASH_SOUNDS := ["res://assets/sfx/world/water_splash_01.ogg", "res://assets/sfx/world/water_splash_02.ogg", "res://assets/sfx/world/water_splash_03.ogg"]

var water: Object  # the WaterBuilder (untyped: it preloads this script)

var _mat := ShaderMaterial.new()
var _rings: Array[MeshInstance3D] = []
var _ages: PackedFloat32Array = []
var _sizes: PackedFloat32Array = []
var _next := 0
## instance id -> [last ring position, seconds since that ring, was wet]
var _track := {}
var _scan_in := 0.0
var _splash: CPUParticles3D
var _steps: Array[AudioStream] = []
var _splashes: Array[AudioStream] = []

func _ready() -> void:
	_mat.shader = WAKE_SHADER
	_mat.render_priority = 1  # over the water surface
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.orientation = PlaneMesh.FACE_Y
	for i in MAX_RINGS:
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_rings.append(mi)
		_ages.append(1.0)
		_sizes.append(1.0)
	_splash = _make_splash()
	add_child(_splash)
	for p in STEP_SOUNDS:
		if ResourceLoader.exists(p):
			_steps.append(load(p))
	for p in SPLASH_SOUNDS:
		if ResourceLoader.exists(p):
			_splashes.append(load(p))

func _physics_process(delta: float) -> void:
	for t in _track.values():
		t[1] += delta
	_scan_in -= delta
	if _scan_in > 0.0:
		return
	_scan_in = SCAN_INTERVAL
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	_check(player, 1.0, true, true)
	for e in get_tree().get_nodes_in_group("enemy"):
		var enemy := e as Node3D
		if enemy == null:
			continue
		var d2 := enemy.global_position.distance_squared_to(player.global_position)
		if d2 < ENEMY_RANGE * ENEMY_RANGE:
			_check(enemy, 1.3, false, d2 < ENEMY_SOUND_RANGE * ENEMY_SOUND_RANGE)

func _check(body: Node3D, size: float, is_player: bool, audible: bool) -> void:
	var pos := body.global_position
	var surface: float = water.surface_at(pos)
	var id := body.get_instance_id()
	# Already in the water when first seen (spawned there): no splash.
	var fresh := not _track.has(id)
	var t: Array = _track.get(id, [pos, 0.0, false])
	_track[id] = t
	if is_nan(surface):
		t[2] = false
		return
	var at := Vector3(pos.x, surface + 0.015, pos.z)
	var moved := Vector2(pos.x - t[0].x, pos.z - t[0].z).length()
	if not t[2]:
		# Stepping in.
		_ring(at, size * 1.3)
		if is_player and not fresh:
			_burst(at)
		if audible and not fresh:
			_sound(_splashes, at, -3.0 if is_player else -9.0)
	elif moved >= RING_STEP or (moved > 0.15 and float(t[1]) >= RING_EVERY):
		_ring(at, size)
		if audible:
			_sound(_steps, at, -7.0 if is_player else -13.0, 1.0 if is_player else 0.85)
	else:
		return
	t[0] = pos
	t[1] = 0.0
	t[2] = true

func _sound(pool: Array[AudioStream], at: Vector3, volume_db: float, pitch: float = 1.0) -> void:
	if not pool.is_empty():
		AudioManager.play_at(pool.pick_random(), at, volume_db, pitch)

func _ring(at: Vector3, size: float) -> void:
	var i := _next
	_next = (_next + 1) % MAX_RINGS
	_rings[i].global_position = at
	_rings[i].rotation.y = randf() * TAU
	_rings[i].visible = true
	_ages[i] = 0.0
	_sizes[i] = size * randf_range(0.85, 1.15)

func _burst(at: Vector3) -> void:
	_splash.global_position = at
	_splash.restart()

func _process(delta: float) -> void:
	for i in MAX_RINGS:
		if _ages[i] >= 1.0:
			continue
		_ages[i] = minf(_ages[i] + delta / RING_LIFE, 1.0)
		var ring := _rings[i]
		if _ages[i] >= 1.0:
			ring.visible = false
			continue
		var grow := 1.0 - pow(1.0 - _ages[i], 2.2)
		var d := lerpf(RING_SIZE.x, RING_SIZE.y, grow) * _sizes[i]
		ring.scale = Vector3(d, 1.0, d)
		ring.set_instance_shader_parameter(&"age", _ages[i])

func _exit_tree() -> void:
	_track.clear()

func _make_splash() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = 18
	p.lifetime = 0.7
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 1.6
	p.initial_velocity_max = 3.2
	p.gravity = Vector3(0, -9.8, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25
	p.scale_amount_min = 0.04
	p.scale_amount_max = 0.09
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0.3))
	p.scale_amount_curve = curve
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.92, 0.95, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
