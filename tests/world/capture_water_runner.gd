extends Node
## Windowed look check of the Campaign world's water: flies a camera to a list
## of spots and saves a view of each, then quits.
##   Godot --path . res://tests/world/capture_water.tscn -- <folder> <spots.json>
## A spot: {"name", "px": [x, y] map pixel looked at, "yaw": degrees, "dist":
## metres back, "lift": metres above the ground or water, "time": 0-1 (optional)}.

var _out := "user://"

func _ready() -> void:
	call_deferred("_run")

func _settle(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	var spots: Array = JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	GameState.game_started = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var w := get_parent() as CampaignWorld
	w.atmosphere.weather = 0
	await _settle(30)
	for c in w.get_children():
		if c is CanvasLayer:
			c.visible = false
	w.player.set_physics_process(false)
	w.set_physics_process(false)
	w.player.head.visible = false
	var cam := Camera3D.new()
	cam.far = CampaignWorld.CAMERA_FAR
	cam.fov = 75.0
	w.add_child(cam)
	for s: Dictionary in spots:
		w.atmosphere.time_of_day = float(s.get("time", 0.4))
		var at := w.world.from_pixel(Vector2(s.px[0] + 0.5, s.px[1] + 0.5))
		var yaw := deg_to_rad(float(s.yaw))
		var from := at + Vector3(sin(yaw), 0.0, cos(yaw)) * float(s.dist)
		w._set_offset(w._shift_for(from))
		w._load_around(from)
		var top := maxf(w.world.ground_at(from.x, from.z), w.world.water_at(from.x, from.z))
		var to := at
		to.y = maxf(w.world.ground_at(at.x, at.z), w.world.water_at(at.x, at.z))
		from.y = top + float(s.lift)
		if s.has("pitch"):
			to = from + (at - from) * Vector3(1, 0, 1)
			to.y = from.y + tan(deg_to_rad(float(s.pitch))) * float(s.dist)
		var o := w._offset3()
		w.player.global_position = from - o + Vector3(0, 5, 0)
		cam.look_at_from_position(from - o, to - o)
		cam.make_current()
		await _settle(50)
		var t0 := Time.get_ticks_usec()
		await _settle(40)
		var ms := (Time.get_ticks_usec() - t0) / 40000.0
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_out.path_join(str(s.name) + ".png"))
		print("%s: %.1f ms a frame" % [s.name, ms])
	get_tree().quit()
