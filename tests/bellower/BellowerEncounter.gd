extends "res://levels/main_menu_background/NightWatch.gd"
## Standalone, non-damaging first-person encounter. Launch with res://tests/ for test saves.

var camera := Camera3D.new()
var beast: Node3D
var anim: AnimationPlayer
var roar := AudioStreamPlayer3D.new()
var elapsed := 0.0
var paused := false
var capture := false
var target := Vector3(0, 0, 17)

func _ready() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	DisplayServer.window_set_title("Project Aether  |  The Bellower")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 720))
	DisplayServer.window_set_position(DisplayServer.screen_get_usable_rect().get_center() - Vector2i(640, 360))
	_rng.seed = 47
	_ground()
	for side in [-1, 1]:
		for i in 18:
			_pine(PINE_A if i % 2 else PINE_B, side * _rng.randf_range(2.9, 8.0),
				_rng.randf_range(4, 20), _rng.randf_range(0.62, 1.15))
	for i in 12:
		_pine(PINE_B, _rng.randf_range(-5, 5), _rng.randf_range(3, 6), 0.9)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("192739")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("93acd5")
	env.ambient_light_energy = 0.52
	env.fog_enabled = true
	env.fog_light_color = Color("31435b")
	env.fog_density = 0.078
	camera.environment = env
	camera.fov = 80
	camera.near = 0.045
	camera.position = target + Vector3.UP * 1.6
	add_child(camera)
	camera.make_current()
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-42, 152, 0)
	moon.light_color = Color("a5caff")
	moon.light_energy = 2.1
	add_child(moon)
	camera.add_child(_lamp)
	_lamp.position = Vector3(-0.45, 0.38, 0.1)
	_lamp.light_color = Color("ffc296")
	_lamp.omni_range = 6.5
	_lamp.omni_attenuation = 0.6
	beast = BELLOWER.instantiate()
	add_child(beast)
	beast.scale = Vector3.ONE * 1.27
	for part: MeshInstance3D in beast.find_children("*", "MeshInstance3D", true, false):
		if "Maw" in part.name:
			var gums := StandardMaterial3D.new()
			gums.vertex_color_use_as_albedo = true
			gums.vertex_color_is_srgb = true
			gums.cull_mode = BaseMaterial3D.CULL_DISABLED
			gums.metallic_specular = 0.12
			part.material_override = gums
		elif "void_white" in part.name:
			part.hide()
	anim = beast.get_node("AnimationPlayer")
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	roar.stream = preload("res://assets/sfx/boss/deep_roar_01.ogg")
	roar.volume_db = -13
	beast.add_child(roar)
	var hint := Label.new()
	hint.text = "WASD   Move      /      Mouse   Look      /      Space   Freeze      /      R   Replay      /      Esc   Exit"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -68
	hint.add_theme_color_override("font_color", Color("d8e1ed"))
	hint.add_theme_constant_override("outline_size", 6)
	hint.add_theme_font_size_override("font_size", 22)
	add_child(hint)
	if capture:
		_pose(3.25)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://docs/bellower_encounter.png")
		get_tree().quit.call_deferred()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_pose(0)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera.rotation.y -= event.relative.x * 0.002
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * 0.002, -1.4, 1.4)
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: get_tree().quit()
			KEY_SPACE:
				paused = not paused
				roar.stream_paused = paused
			KEY_R:
				paused = false
				roar.stop()
				elapsed = 0
				camera.rotation = Vector3.ZERO
				camera.position = Vector3(0, 1.6, 17)
				_pose(0)

func _process(delta: float) -> void:
	if capture: return
	var stride := Vector3(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		0, float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	var next := camera.position + stride.normalized().rotated(Vector3.UP, camera.rotation.y) * delta * 3.2
	next.x = clampf(next.x, -2, 2)
	next.z = clampf(next.z, 15, 18)
	if Vector2(next.x - beast.position.x, next.z - beast.position.z).length() > 0.76:
		camera.position = next
	if paused: return
	var previous := elapsed
	elapsed = fmod(elapsed + minf(delta, 0.08), 7.0)
	if previous < 2.87 and elapsed >= 2.87:
		roar.play()
	_pose(elapsed)

func _pose(t: float) -> void:
	# Keep the open phase of the exported idle jaw at eye level during the lunge.
	var distance := 6.0 - 4.38 * smoothstep(1.0, 2.73, t) - 0.80 * smoothstep(2.84, 3.18, t)
	distance += 5.18 * smoothstep(4.27, 6.94, t)
	var clip := "Idle"
	var seconds := 0.25 + t * 0.38
	if t < 1.0:
		target = Vector3(camera.position.x, 0, camera.position.z)
	elif t < 2.73:
		clip = "Jog_Fwd"
		seconds = (t - 1.0) * 1.06
		target = Vector3(camera.position.x, 0, camera.position.z)
	elif t < 4.27:
		seconds = 0.86 + minf(t - 2.73, 0.52) * 1.04 + maxf(t - 3.25, 0.0) * 0.72
	else:
		clip = "Walk"
		seconds = (7.0 - t) * 1.0
		target = target.lerp(Vector3(camera.position.x, 0, camera.position.z), smoothstep(5, 7, t))
	beast.position = target + Vector3.FORWARD * distance
	if anim.current_animation != clip:
		anim.play(clip, 0.0)
	anim.seek(fmod(seconds, anim.get_animation(clip).length), true)
	anim.advance(0.0)
	_lamp.light_energy = 0.52 + 0.035 * sin(t * 16)
