extends Node
## Windowed look check: saves a few views of the Campaign world to the folder given
## after "--" (default user://), then quits.

var _out := "user://"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	call_deferred("_run")

func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file))
	print("saved ", file)

func _settle(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame

func _view(w: CampaignWorld, yaw: float, pitch: float) -> void:
	w.player.rotation.y = yaw
	w.player.head.rotation.x = pitch

## Moves the player to world point `abs_p` (feet on the ground unless `y` given).
func _put(w: CampaignWorld, abs_p: Vector3, y: float = NAN) -> void:
	var before := w.player_world_position()
	w.player.global_position += Vector3(abs_p.x - before.x, 0.0, abs_p.z - before.z)
	w.player.global_position.y = (w.world.ground_at(abs_p.x, abs_p.z) + 0.1) if is_nan(y) else y
	w.player.velocity = Vector3.ZERO

func _look_at(w: CampaignWorld, from: Vector3, to: Vector3, pitch: float) -> void:
	var d := to - from
	_view(w, atan2(-d.x, -d.z), pitch)

func _run() -> void:
	GameState.game_started = false
	var w := get_parent() as CampaignWorld
	w.atmosphere.time_of_day = 0.4
	w.atmosphere.weather = 0
	await _settle(90)
	_view(w, 0.0, -0.08)
	await _settle(30)
	await _shot("world_1_start.png")
	_view(w, 2.2, -0.05)
	await _settle(20)
	await _shot("world_1b_hills.png")
	# Water: the nearest deep water, seen from its shore.
	var start := w.player_world_position()
	var wet := Vector3.INF
	for ring in range(1, 120):
		for k in 24:
			var q := start + Vector3(cos(TAU * k / 24.0), 0.0, sin(TAU * k / 24.0)) * ring * 40.0
			if wet == Vector3.INF and w.world.water_at(q.x, q.z) - w.world.ground_at(q.x, q.z) > 2.0 and w.world.water_at(q.x, q.z) > 1.0:
				wet = q
	if wet != Vector3.INF:
		var shore := wet
		var dir := (start - wet).normalized()
		while w.world.water_at(shore.x, shore.z) > w.world.ground_at(shore.x, shore.z) - 0.5:
			shore += dir * 4.0
		shore += dir * 6.0
		_put(w, shore)
		_look_at(w, shore, wet, -0.12)
		await _settle(90)
		await _shot("world_2_water.png")
	# The sea: the nearest coast, looking out.
	var sea := Vector3.INF
	for ring in range(1, 200):
		for k in 24:
			var q := start + Vector3(cos(TAU * k / 24.0), 0.0, sin(TAU * k / 24.0)) * ring * 60.0
			if sea == Vector3.INF and w.world.water_at(q.x, q.z) < 0.05 and w.world.ground_at(q.x, q.z) < -4.0:
				sea = q
	if sea != Vector3.INF:
		var coast := sea
		var back := (start - sea).normalized()
		while w.world.ground_at(coast.x, coast.z) < 1.0:
			coast += back * 4.0
		coast += back * 3.0
		_put(w, coast)
		_look_at(w, coast, sea, -0.1)
		await _settle(90)
		await _shot("world_2b_sea.png")
		await _settle(60)
		await _shot("world_2c_sea_later.png")
	# A cave: its mouth from downhill, then inside.
	var c0 := w.streamer.cell_of(w.player_world_position())
	var cave: CaveSystem = null
	for r in (10 if CampaignWorld.streamed_caves else 0):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if cave == null and maxi(absi(dx), absi(dy)) == r:
					cave = CaveSystem.plan_cell(w.world, c0 + Vector2i(dx, dy), WorldStreamer.CELL, null)
	if cave:
		var m := cave.origin + cave.mouth
		var into: Vector3 = (cave.prims[0]["b"] as Vector3) - (cave.prims[0]["a"] as Vector3)
		into.y = 0.0
		into = into.normalized()
		var stand := m - into * 22.0
		_put(w, stand)
		_look_at(w, stand, m, -0.05)
		var t0 := Time.get_ticks_msec()
		while w._caves.filter(func(c): return c.origin == cave.origin).is_empty() and Time.get_ticks_msec() - t0 < 30000:
			await get_tree().process_frame
		await _settle(90)
		await _shot("world_3_cave_mouth.png")
		var inside := m + into * 8.0
		_put(w, inside, m.y + 0.2)
		_look_at(w, inside, inside + into, -0.1)
		await _settle(60)
		await _shot("world_4_cave_entry.png")
		var deep: Dictionary = cave.prims[mini(3, cave.prims.size() - 1)]
		var dp := cave.origin + (deep["a"] as Vector3)
		_put(w, dp, float(deep["fa"]) + 0.3)
		await _settle(240)
		await _shot("world_5_cave_deep.png")
		_view(w, w.player.rotation.y + PI, -0.1)
		await _settle(20)
		await _shot("world_6_cave_deep_back.png")
	var screen := get_tree().get_first_node_in_group("map_screen") as WorldMapScreen
	screen.open()
	await _settle(10)
	await _shot("world_7_map.png")
	get_tree().quit()
