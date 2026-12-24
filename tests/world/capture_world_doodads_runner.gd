extends Node
## Windowed look check of the world's trees, roads and bridges, on foot and on
## the World Map. Saves to the folder after "--"; a second argument "map" or
## "world" does only that half, and a third names the shots to take in the world
## (part of the file name, comma separated: "taiga_road,hills"). Prints frame times.

var _out := "user://"
var _wanted := PackedStringArray()

func _ready() -> void:
	call_deferred("_run")

func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file))
	print("saved ", file)

func _settle(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame

func _look(w: CampaignWorld, from: Vector2, to: Vector2, pitch: float, lift: float, file: String) -> void:
	if _wanted.size() > 0 and not Array(_wanted).any(func(part: String) -> bool: return file.contains(part)):
		return
	await w.warp_to_pixel(w.world.to_pixel(Vector3(from.x, 0.0, from.y)))
	var at := w.player_world_position()
	w.player.global_position += Vector3(from.x - at.x, 0.0, from.y - at.z)
	var y := maxf(w.world.ground_at(from.x, from.y), w.world.water_at(from.x, from.y)) + lift
	var d := to - from
	w.player.rotation.y = atan2(-d.x, -d.y)
	w.player.head.rotation.x = pitch
	w.player.set_physics_process(false)
	w.player.global_position.y = y
	w.player.velocity = Vector3.ZERO
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4500:
		w.player.global_position.y = y
		await get_tree().process_frame
	await _settle(5)
	t0 = Time.get_ticks_usec()
	await _settle(60)
	print("%s: %.1f ms a frame, %d draw calls, %.1f M tris" % [file, (Time.get_ticks_usec() - t0) / 60000.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	await _shot(file)

## The road spot nearest the start on one of the ground styles.
func _road_in(w: CampaignWorld, style: String) -> Vector4:
	var best := INF
	var out := Vector4.ZERO
	var a := w.world.from_pixel(Vector2(w.world.start_pixel))
	var net := WorldRoadNet.get_net(w.world)
	for s in net.segments:
		var d := Vector2(s.x - a.x, s.y - a.z).length()
		if d < best and w.world.style_at(Vector3(s.x, 0.0, s.y)) == style and w.world.surface.get_pixelv(Vector2i(w.world.to_pixel(Vector3(s.x, 0, s.y)))).g < 0.2:
			best = d
			out = s
	return out

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	var only := args[1] if args.size() > 1 else ""
	if args.size() > 2:
		_wanted = args[2].split(",")
	GameState.game_started = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var w := get_parent() as CampaignWorld
	w.atmosphere.time_of_day = 0.4
	w.atmosphere.weather = 0
	await _settle(30)
	var net := WorldRoadNet.get_net(w.world)
	var river: Dictionary = {}
	var sea: Dictionary = {}
	for b in net.bridges:
		var l: float = b.a.distance_to(b.b)
		if b.water > 0.5 and (river.is_empty() or absf(l - 140.0) < absf(river.a.distance_to(river.b) - 140.0)):
			river = b
		if b.water < 0.5 and (sea.is_empty() or absf(l - 280.0) < absf(sea.a.distance_to(sea.b) - 280.0)):
			sea = b
	if only != "map":
		for style in ["forest_river_valley", "forest_hills", "snow_taiga", "forest_plains"]:
			var s := _road_in(w, style)
			var p := Vector2(s.x, s.y)
			var f := Vector2(s.z, s.w).normalized()
			await _look(w, p, p + f, 0.06, 0.1, "w_%s_road.png" % style)
			if style == "forest_river_valley":
				await _look(w, p + Vector2(-f.y, f.x) * 60.0, p, -0.32, 95.0, "w_valley_above.png")
		for pair: Array in [["river", river], ["sea", sea]]:
			var b: Dictionary = pair[1]
			var f: Vector2 = (b.b - b.a).normalized()
			var side := Vector2(-f.y, f.x)
			await _look(w, b.start - f * 9.0, b.finish, 0.0, 0.2, "w_%s_approach.png" % pair[0])
			await _look(w, b.a + f * 20.0 + side * 60.0, (b.a + b.b) * 0.5, -0.1, 14.0, "w_%s_side.png" % pair[0])
	if only != "world":
		var screen := get_tree().get_first_node_in_group("map_screen") as WorldMapScreen
		var t1 := Time.get_ticks_msec()
		screen.open()
		print("map open: %d ms a frame once" % (Time.get_ticks_msec() - t1))
		var v := screen.view()
		var valley := _road_in(w, "forest_river_valley")
		for spec: Array in [["m_world.png", Vector2(2000, 1000), 4200.0], ["m_start.png", Vector2(w.world.start_pixel), 500.0],
				["m_valley.png", w.world.to_pixel(Vector3(valley.x, 0, valley.y)), 220.0],
				["m_river.png", w.world.to_pixel(Vector3(river.a.x, 0, river.a.y)), 130.0], ["m_sea.png", w.world.to_pixel(Vector3(sea.a.x, 0, sea.a.y)), 220.0]]:
			v.look_at_pixel(spec[1], spec[2])
			await _settle(8)
			var t0 := Time.get_ticks_usec()
			await _settle(30)
			print("%s: %.1f ms a frame" % [spec[0], (Time.get_ticks_usec() - t0) / 30000.0])
			await _shot(spec[0])
	get_tree().quit()
