extends Node3D
## Several models in one row, each frozen in a clip.
## Run windowed: Godot --path . res://tests/ui_capture/capture_lineup.tscn -- <out.png> <model.tscn@clip@seconds@yaw degrees> ...
## A first spec of "night" lights them by moonlight.

const GAP := 2.3

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var out: String = args.pop_front()
	var night: bool = args[0] == "night"
	if night:
		args.pop_front()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.03, 0.04, 0.07) if night else Color(0.5, 0.55, 0.6)
	env.environment.ambient_light_color = Color(0.4, 0.5, 0.8) if night else Color.WHITE
	env.environment.ambient_light_energy = 0.35 if night else 0.8
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.glow_enabled = true
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.light_energy = 0.6 if night else 1.0
	add_child(sun)
	for i in args.size():
		var spec: PackedStringArray = str(args[i]).split("@")
		var model: Node3D = (load(spec[0]) as PackedScene).instantiate()
		add_child(model)
		model.position.x = (i - (args.size() - 1) * 0.5) * GAP
		model.rotation_degrees.y = float(spec[3]) if spec.size() > 3 else 0.0
		var player := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		player.play(spec[1])
		player.seek(float(spec[2]), true)
		player.pause()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 28.0
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var wide := maxf(args.size() * GAP / aspect, 2.9)
	cam.position = Vector3(0, 1.35, wide * 0.5 / tan(deg_to_rad(14.0)) + 0.5)
	cam.look_at(Vector3(0, 1.15, 0), Vector3.UP)
	cam.make_current()
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.resize(1800, roundi(1800.0 / aspect), Image.INTERPOLATE_LANCZOS)
	img.save_png(out)
	get_tree().quit()
