extends Node
## What the open world keeps loaded, and the hitches of streaming it. Windowed:
##   ... res://tests/perf/probe_world_streaming.tscn --resolution 1600x900 -- [folder for pictures] [part of a spot's name, or "none"] [the town's node id, Trevinstir if left out]
## Stands at a few spots, then flies out of the town and back at the speeds in FLY.

## Metres a second: a sprint on foot, then far faster than anyone travels.
const FLY := [12.0, 60.0]
const FLY_SECONDS := 20.0

var _w: CampaignWorld
var _town: TownGround

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	GameState.game_started = false
	_w = get_parent() as CampaignWorld
	while _w.roamers == null:     # the world is still being built
		await get_tree().process_frame
	_w.atmosphere.time_of_day = 0.4
	_w.atmosphere.weather = 0
	_w.wilds.enabled = false   # roaming creatures would blur the numbers
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var size := _w.world.size_m()
	var named := OS.get_cmdline_user_args()[2] if OS.get_cmdline_user_args().size() > 2 else WorldTowns.PORTAL_TOWN
	_town = _w.world.town_of(named)
	var town: Vector2 = _town.centre
	var holding: Vector2 = _w.holdings.sites[0].at
	var only := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	for spot: Array in [["start", Vector2.INF], ["town", town], ["town_edge_1500m", town + Vector2(-1500, 0)], ["town_edge_900m", town + Vector2(-600, -700)], ["holding", holding], ["far_wilds", Vector2(-size.x * 0.05, size.y * 0.1)]]:
		if only != "" and not str(spot[0]).contains(only):
			continue
		if spot[1] != Vector2.INF:
			var t := Time.get_ticks_msec()
			await _w.warp_to_pixel(_w.world.to_pixel(Vector3(spot[1].x, 0.0, spot[1].y)))
			print("warp to %s: %d ms (fade 250)" % [spot[0], Time.get_ticks_msec() - t])
		_w.player.set_physics_process(false)
		if str(spot[0]).begins_with("town_edge"):
			# Over the hills, looking at the whole town.
			_w.player.global_position.y += 120.0
			var to := town - Vector2(_w.player_world_position().x, _w.player_world_position().z)
			_w.player.rotation.y = atan2(-to.x, -to.y)
			_w.player.head.rotation.x = -0.12
		await _wait(8.0)
		await _report(spot[0])
	for speed: float in FLY:
		await _fly(town, speed)
	get_tree().quit()

func _wait(seconds: float) -> void:
	var until := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame

func _report(what: String) -> void:
	var frames := 0
	var t := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t < 2000000:
		await get_tree().process_frame
		frames += 1
	var ms := (Time.get_ticks_usec() - t) / 1000.0 / frames
	print("%s: %.1f ms, nodes %d, draws %d, %.2f M tris, video %.0f MB (tex %.0f, buf %.0f), ram %.0f MB" % [what, ms,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	for part: Node in [_w.towns, _w.holdings, _w.flora, _w.bridges]:
		print("    %s: %d drawn nodes, %d solid" % [part.name, part.find_children("*", "GeometryInstance3D", true, false).size(), part.find_children("*", "CollisionObject3D", true, false).size()])
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[0].path_join(what + ".png"))

## Out of the town's sight and back, as fast travel over land would.
func _fly(from: Vector2, speed: float) -> void:
	await _w.warp_to_pixel(_w.world.to_pixel(Vector3(from.x, 0.0, from.y)))
	_w.player.set_physics_process(false)
	await _wait(5.0)
	var times: Array[float] = []
	var gone := 0.0
	var nodes := 0
	var last := Time.get_ticks_usec()
	while gone < FLY_SECONDS:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1e6
		last = now
		gone += dt
		times.append(dt * 1000.0)
		if dt > 0.04:
			print("  %.1f s: %.0f ms (scripts %.0f, physics %.0f), nodes %+d, whole houses %d, pipelines %d" % [gone, dt * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT) - nodes, _w.towns.standing(_town.id),
				Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)])
		nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var p := _w.player.global_position + Vector3(-1.0 if gone < FLY_SECONDS * 0.5 else 1.0, 0.0, 0.0) * speed * minf(dt, 0.1)
		p.y = _w.world.ground_at(p.x + _w.offset.x, p.z + _w.offset.y) + 6.0
		_w.player.global_position = p
	times.sort()
	print("flight at %.0f m/s: median %.1f ms, 99%% %.1f ms, worst %.1f ms, over 25 ms: %d, over 50 ms: %d of %d frames" % [speed, times[times.size() / 2], times[int(times.size() * 0.99)],
		times[-1], times.filter(func(m: float) -> bool: return m > 25.0).size(), times.filter(func(m: float) -> bool: return m > 50.0).size(), times.size()])
