extends Node
## Pictures of the swamps: a pool from its bank, the wood round it, the canopy, the far view, and
## each low model close up. Also prints how many pools the ground takes, and frame times.
## Run windowed: Godot --path . res://tests/world/capture_bog.tscn --resolution 1280x720 -- <folder> [models]

const MODELS := ["tussock_a", "bog_cotton", "pitcher_plants", "bog_arum", "moss_hummock", "cypress_knees_a", "bog_log_a", "bog_cattails"]

var _w: CampaignWorld
var _cam: Camera3D
var _folder := ""

func _ready() -> void:
	_run.call_deferred()

func _process(_delta: float) -> void:
	if Time.get_ticks_msec() > 100000:
		get_tree().quit(1)

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _snap(file: String, eye: Vector3, at: Vector3) -> void:
	_cam.global_position = eye
	_cam.look_at(at)
	await _wait(0.35)
	var t0 := Time.get_ticks_usec()
	for i in 20:
		await get_tree().process_frame
	var ms := (Time.get_ticks_usec() - t0) / 20000.0
	for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder.path_join(file + ".png"))
	print("%s: %.1f ms, %d draws, %.1f M tris" % [file, ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])

func _local(x: float, z: float, up: float) -> Vector3:
	var p := _w.flora._local(Vector3(x, 0.0, z))
	p.y = _w.world.ground_at(x, z) + up
	return p

func _run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	_folder = args[0]
	GameState.reset_to_defaults()
	GameState.game_started = false
	_w = get_parent() as CampaignWorld
	await _wait(0.3)
	for part in [_w.wilds, _w.roamers, _w.meteors, _w.critters]:
		part.enabled = false
	_w.atmosphere.weather = 0
	_w.atmosphere.time_of_day = 0.4
	# The square with the most pools of a big stretch of bayou.
	var best: WorldFlora.Chunk
	var pools: Array = []
	var asked := 0
	var found := 0
	for j in 24:
		for i in 24:
			var c := WorldFlora.Chunk.new()
			c.origin = Vector3(-60300.0 + i * 128.0, 0.0, -1000.0 + j * 128.0)
			if _w.world.style_at(c.origin) != "wetland_bayou":
				continue
			var here := _w.flora._pools_in(c, 64.0)
			asked += 1
			found += here.size()
			if here.size() > pools.size():
				best = c
				pools = here
	print("pools: %d in %d squares" % [found, asked])
	if best == null:
		get_tree().quit(1)
		return
	var p: Array = pools[0]
	for q: Array in pools:
		if WorldFlora.POOLS[q[3]][0] * q[4] > WorldFlora.POOLS[p[3]][0] * p[4]:
			p = q
	var side := Vector2(cos(p[6] * TAU + 3.6), sin(p[6] * TAU + 3.6))
	var far: float = WorldFlora.POOLS[p[3]][0] * p[4] + 4.0
	_w.stand_at(Vector3(p[0] + side.x * (far + 3.0), _w.world.ground_at(p[0] + side.x * (far + 3.0), p[1] + side.y * (far + 3.0)) + 0.2, p[1] + side.y * (far + 3.0)))
	_w.player.visible = false
	_w.player.set_physics_process(false)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_cam.near = 0.05
	_cam.far = 20000.0
	add_child(_cam)
	_cam.make_current()
	await _wait(3.0)
	var mid := _local(p[0], p[1], 0.2)
	var eye := _local(p[0] + side.x * far, p[1] + side.y * far, 1.7)
	await _snap("1_pool", eye, mid)
	await _snap("2_wood", eye + Vector3.UP * 0.4, eye + (mid - eye).rotated(Vector3.UP, 1.9) + Vector3.UP * 3.0)
	await _snap("3_canopy", eye, eye + (mid - eye).rotated(Vector3.UP, -1.6) + Vector3.UP * 9.0)
	await _snap("4_above", mid + Vector3(30.0, 38.0, 30.0), mid)
	await _snap("5_far", mid + Vector3(-120.0, 70.0, -60.0), mid + Vector3(500.0, 0.0, 300.0))
	if args.size() > 1:
		_cam.fov = 40.0
		for i in MODELS.size():
			var q := Vector2(p[0], p[1]) + side * (far + 6.0) + Vector2(-side.y, side.x) * (i * 4.0 - 14.0)
			var mi := MeshInstance3D.new()
			mi.mesh = _w.flora._mesh_for(MODELS[i], "wetland_bayou")
			add_child(mi)
			mi.global_position = _local(q.x, q.y, -0.05)
			var r := mi.get_aabb().size.length()
			await _snap("m_" + MODELS[i], mi.global_position + Vector3(side.x, 0.45, side.y) * maxf(r, 0.8) * 1.5, mi.global_position + Vector3.UP * mi.get_aabb().size.y * 0.4)
	print("DONE")
	get_tree().quit()
