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
	for c in [[Vector2(2000, 0), 1500.0, 0.0, -0.35, "map_6_north_shallow.png"], [Vector2(900, 2000), 4200.0, PI * 0.5, 0.0, "map_7_south_side.png"], [Vector2(2000, 1000), 4200.0, 0.0, 0.0, "map_8_max_out.png"]]:
		v.look_at_pixel(c[0], c[1])
		v.yaw = c[2]
		v.tilt_bias = c[3]
		v._apply_camera()
		var fz := v._footprint_z()
		print("%s  footprint z %.0f..%.0f  dist %.0f  %s" % [c[4], fz.x, fz.y, v.dist, "PASS" if fz.x >= -1000.5 and fz.y <= 1000.5 else "FAIL"])
		await _shot(c[4])
	v.look_at_pixel(Vector2(4000, 390), 260.0)
	v.yaw = 0.0
	v.tilt_bias = 0.0
	v._apply_camera()
	print("secret island 1 painted_water ", v.painted_water(Vector2(47.9, 350.1)), "  surface units ", snappedf(v._surface_units(Vector2(47.9, 350.1)), 0.01))
	await _shot("map_9_secret_islands.png")
	var sp := v.pick(Vector2(601, 527))
	print("speck at ", sp, " painted_water ", v.painted_water(sp), " ground ", v.world.coarse_ground_px(sp), " water ", v.world.coarse_water_px(sp))
	screen._levels_btn.button_pressed = true
	v.look_at_pixel(Vector2(2000, 1000), WorldMapView.MAX_DIST)
	await _shot("map_10_levels.png")
	v.look_at_pixel(Vector2(v.world.start_pixel), 1500.0)
	await _shot("map_11_levels_start.png")
	screen._levels_btn.button_pressed = false
	await _shot("map_12_levels_off.png")
	var hit := v.pick(v.size * 0.5)
	print("pick centre -> ", hit, "  target pixel ", v.to_pixel(v.target))
	get_tree().quit()
