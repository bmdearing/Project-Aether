extends Node
## Windowed look check of the railway in the open world:
##   ... tests/world/capture_railway.tscn -- <folder> <station> [shot prefix] [hour 0-1]
## Shots are in the station's own space, except the viaduct and ride ones.

const SHOTS := [
	["01_front", Vector3(34, 1.7, 46), Vector3(0, 9, 0)],
	["02_stairs", Vector3(24, 1.7, 13), Vector3(2, 9, 10)],
	["03_kiosk", Vector3(-1, 10.8, 8), Vector3(-10, 10, 4)],
	["04_platform", Vector3(16, 10.8, 6), Vector3(-14, 10, 0)],
	["05_above", Vector3(120, 60, 130), Vector3(0, 8, 0)],
	["06_along", Vector3(60, 4, 40), Vector3(400, 10, 0)],
]

func _ready() -> void:
	call_deferred("_run")

func _shot(path: String, w: CampaignWorld, eye: Vector3, target: Vector3, cam: Camera3D) -> void:
	cam.look_at_from_position(eye, target)
	w.clipmap.follow(eye)
	for i in 25:
		await get_tree().process_frame
	w.rail.visible = false
	for i in 2:
		await get_tree().process_frame
	var bare := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000
	w.rail.visible = true
	for i in 3:
		await get_tree().process_frame
	print("without the railway ktris ", bare)
	get_viewport().get_texture().get_image().save_jpg(path, 0.88)
	print(path.get_file(), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" ktris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, " fps ", Engine.get_frames_per_second())

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var only := args[2] if args.size() > 2 else ""
	GameState.game_started = false
	var w := get_parent() as CampaignWorld
	w.atmosphere.time_of_day = float(args[3]) if args.size() > 3 else 0.4
	w.atmosphere.weather = 0
	for i in 5:
		await get_tree().process_frame
	w.wilds.enabled = false
	var rail := w.rail
	var stop: WorldRail.Stop = rail.stops[0]
	for s in rail.stops:
		if s.line.stations[s.index].name == args[1]:
			stop = s
	w.stand_at(rail.from_station(stop, WorldRail.KIOSK + Vector3(0.5, 8.1, 0)))
	await get_tree().create_timer(5.0).timeout
	for h in w.find_children("*", "CanvasLayer", true, false):
		h.set("visible", false)
	var cam := Camera3D.new()
	cam.far = 40000.0
	cam.fov = 75.0
	w.add_child(cam)
	var at := func(p: Vector3) -> Vector3: return rail._local(rail.from_station(stop, p))
	if "".begins_with(only) or "00_board".begins_with(only):
		var board := DeparturesScreen.open_for(get_tree(), rail, stop)
		for i in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg(args[0] + "/00_board.jpg", 0.9)
		board.close()
	cam.make_current()
	w.player.visible = false
	for s: Array in SHOTS:
		if (s[0] as String).begins_with(only):
			await _shot("%s/%s_%s.jpg" % [args[0], args[1], s[0]], w, at.call(s[1]), at.call(s[2]), cam)
	if "07_viaduct".begins_with(only):
		# The tallest arches within reach.
		var best := -1
		var most := 0.0
		for i in stop.line.joints.size():
			var j := stop.line.joints[i]
			if rail._delta(stop.at, j).length() < 9000.0:
				var h := j.y - maxf(w.world.ground_at(j.x, j.z), 0.0)
				if h > most:
					most = h
					best = i
		var j := stop.line.joints[best]
		var side := stop.line.way(best).cross(Vector3.UP)
		w.stand_at(j + Vector3.UP)
		w.player.set_physics_process(false)
		await get_tree().create_timer(6.0).timeout
		var eye := j - side * 230.0 + stop.line.way(best) * 130.0 - Vector3.UP * most * 0.45
		await _shot("%s/%s_07_viaduct.jpg" % [args[0], args[1]], w, rail._local(eye), rail._local(j - Vector3.UP * most * 0.4), cam)
		eye = j + side * 60.0 + stop.line.way(best) * 260.0 + Vector3.UP * 40.0
		await _shot("%s/%s_08_line.jpg" % [args[0], args[1]], w, rail._local(eye), rail._local(j), cam)
		w.player.set_physics_process(true)
	if "09_ride".begins_with(only):
		w.stand_at(rail.from_station(stop, WorldRail.KIOSK + Vector3(0.5, 8.1, 0)))
		await get_tree().create_timer(2.0).timeout
		GameState.coin = 100000
		var list := rail.departures(stop)
		w.player.camera.make_current()
		print("board: ", await rail.board(list[list.size() - 1].stop))
		print("facing ", rad_to_deg(angle_difference(rail.riding.saloon().global_rotation.y + PI, w.player.rotation.y)))
		await get_tree().create_timer(9.0).timeout
		# A shuttle of the same leg comes past, on the other track.
		w.player.rotation.y = rail.riding.saloon().global_rotation.y
		var sh: WorldRail.Shuttle = rail._shuttles.filter(func(x: WorldRail.Shuttle) -> bool: return x.line == stop.line and x.leg == stop.index)[0]
		var ahead := func() -> float: return WorldRail.shuttle_at(sh.line, sh.leg, sh.half, rail._clock)[0] - rail._ride_s
		while fposmod(rail._clock, sh.half * 2.0) < sh.half or ahead.call() < 60.0 or ahead.call() > 120.0:
			rail._clock += 0.5
		var got := 0
		for t in 400:
			await get_tree().process_frame
			if got < 3 and sh.train and sh.train.global_position.distance_to(w.player.global_position) < 32.0 - got * 13.0:
				got += 1
				w.player.rotation.y = rail.riding.saloon().global_rotation.y
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%s_12_pass%d.jpg" % [args[0], args[1], got], 0.88)
		print("passes ", got)
		# By the door at the carriage's end.
		rail._ride_walk = Vector2(4.6, 0.0)
		w.player.rotation.y = rail.riding.saloon().global_rotation.y - 0.5
		await get_tree().create_timer(0.3).timeout
		get_viewport().get_texture().get_image().save_jpg("%s/%s_13_door.jpg" % [args[0], args[1]], 0.88)
		rail._ride_walk = Vector2.ZERO
		for i in 6:
			w.player.rotation.y = rail.riding.saloon().global_rotation.y + PI + i * PI / 3.0
			await get_tree().create_timer(0.4).timeout
			var shuttles := rail._shuttles.filter(func(sh: WorldRail.Shuttle) -> bool: return sh.train != null).map(func(sh: WorldRail.Shuttle) -> float: return sh.train.global_position.distance_to(w.player.global_position))
			print("ride ", i, " shuttles at ", shuttles, " aisle ", rail.riding.saloon().to_local(w.player.global_position))
			get_viewport().get_texture().get_image().save_jpg("%s/%s_09_ride%d.jpg" % [args[0], args[1], i], 0.88)
		print("ride fps ", Engine.get_frames_per_second())
		cam.make_current()
		var car := rail.riding.saloon().global_transform
		await _shot("%s/%s_11_train.jpg" % [args[0], args[1]], w, car * Vector3(70, 6, 34), car * Vector3(20, 2, 0), cam)
	print("DONE")
	get_tree().quit()
