extends Node
## Windowed look check of the World Map screen: opens it in the Campaign world
## and saves views at several zooms to the folder given after "--", then quits.

var _out := "user://"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	call_deferred("_run")

func _shot(file: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file))
	print("saved ", file)

func _run() -> void:
	GameState.game_started = false
	for i in 90:
		await get_tree().process_frame
	var screen := get_tree().get_first_node_in_group("map_screen") as WorldMapScreen
	var t0 := Time.get_ticks_msec()
	screen.open()
	print("map open took ", Time.get_ticks_msec() - t0, " ms")
	var v := screen.view()
	await _shot("map_1_open.png")
	v.dist = WorldMapView.MAX_DIST
	v.target = Vector3.ZERO
	v._apply_camera()
	await _shot("map_2_world.png")
	v.look_at_pixel(Vector2(1120, 520), 1400.0)
	v.yaw = 0.5
	v._apply_camera()
	await _shot("map_3_region.png")
	v.look_at_pixel(Vector2(1850, 640), 160.0)
	v.yaw = -0.3
	v._apply_camera()
	await _shot("map_4_close.png")
	v.look_at_pixel(Vector2(3990, 900), 600.0)
	v.yaw = 0.0
	v._apply_camera()
	await _shot("map_5_wrap.png")
	var hit := v.pick(v.size * 0.5)
	print("pick centre -> ", hit, "  target pixel ", v.to_pixel(v.target))
	get_tree().quit()
