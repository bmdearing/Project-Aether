extends Node
## A swamp's air by the clock: a Figment map or the open world's bayou at dawn, noon, in rain and
## at night, from the player's eye height by a pool, with frame times with the mist and without.
## Run windowed: Godot --path . res://tests/ui_capture/capture_swamp.tscn --resolution 1280x720 -- <folder> <style id | world> [seed]

const HOURS := {"dawn": [0.262, 0], "noon": [0.45, 0], "rain": [0.42, 1], "night": [0.95, 0]}

func _ready() -> void:
	_run.call_deferred()

func _process(_delta: float) -> void:
	if Time.get_ticks_msec() > 100000:
		get_tree().quit(1)

func _ms(frames: int) -> float:
	var t0 := Time.get_ticks_usec()
	for i in frames:
		await get_tree().process_frame
	return (Time.get_ticks_usec() - t0) / 1000.0 / frames

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var where := args[1]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	GameState.reset_to_defaults()
	GameState.debug_overlay_enabled = false
	GameState.game_started = false
	seed(int(args[2]) if args.size() > 2 else 5)
	var map: Node3D
	var eye := Vector3.ZERO
	var at := Vector3.ZERO
	if where == "world":
		map = load("res://levels/world/World.tscn").instantiate()
		get_tree().root.add_child(map)
		await get_tree().create_timer(0.5).timeout
		var w := map as CampaignWorld
		for part in [w.wilds, w.roamers, w.meteors, w.critters]:
			part.enabled = false
		var c := Vector2(-58300.0, 1100.0)
		w.stand_at(Vector3(c.x, w.world.ground_at(c.x, c.y) + 0.2, c.y))
		await get_tree().create_timer(2.0).timeout
		var near := w.flora.pools_near(c, 100.0)
		near.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z > b.z)
		var p := near[0]
		at = w.flora._local(Vector3(p.x, w.world.ground_at(p.x, p.y) + 0.8, p.y))
		eye = w.flora._local(Vector3(p.x - p.z - 7.0, w.world.ground_at(p.x - p.z - 7.0, p.y) + 1.7, p.y))
		# The grass and the mist's map of the ground are round the player.
		w.player.global_position = eye
		await get_tree().create_timer(1.0).timeout
		w.player.set_physics_process(false)
		w.player.visible = false
	else:
		var figment := FigmentRoller.roll(1)
		figment.tileset_id = where
		GameState.active_map = figment
		map = load("res://levels/generated_map/GeneratedMap.tscn").instantiate()
		get_tree().root.add_child(map)
		await get_tree().create_timer(2.0).timeout
		var g := map as GeneratedMap
		var spots: Array[Vector3] = g.water.spots()
		# The longest open view over water: from the bank, clear of trunks and banks.
		var best := 0.0
		var space := map.get_world_3d().direct_space_state
		for s in spots:
			for k in 12:
				var d := Vector3(cos(k * TAU / 12.0), 0.0, sin(k * TAU / 12.0))
				var from := s - d * 9.0
				if not g.in_field(from, 2.0) or g.terrace_top(from) > 0.5:
					continue
				from.y = g.terrace_top(from) + 1.7
				var free := 60.0
				for side: float in [-0.35, -0.15, 0.0, 0.15, 0.35]:
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d.rotated(Vector3.UP, side) * 60.0))
					free = minf(free, from.distance_to(hit.position) if hit else 60.0)
				if free > best:
					best = free
					eye = from
					at = s + d * 6.0 + Vector3.UP * 1.0
		print("view ", best)
		(get_tree().get_first_node_in_group("player") as Player).set_physics_process(false)
		for e in get_tree().get_nodes_in_group("enemy"):
			e.set_physics_process(false)
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.near = 0.05
	cam.far = 20000.0
	map.add_child(cam)
	cam.global_position = eye
	cam.look_at(at)
	cam.make_current()
	var sky: Node = map.get(&"atmosphere")
	for hour: String in HOURS:
		sky.set(&"time_of_day", HOURS[hour][0])
		sky.set(&"weather", HOURS[hour][1])
		await get_tree().create_timer(4.5 if hour == "dawn" else 0.8).timeout
		for node in get_tree().root.find_children("*", "CanvasLayer", true, false):
			(node as CanvasLayer).visible = false
		var air: SwampAir = sky.get(&"air")
		var with := await _ms(60)
		var line := "%s %s: %.2f ms" % [where, hour, with]
		if air:
			var amount: float = air._mist_mat.get_shader_parameter("amount")
			air.hide()
			var without := await _ms(60)
			if hour == "rain":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(args[0].path_join("%s_noair.png" % where))
			air.show()
			line += ", without the air %.2f ms (mist %.2f, %d lights)" % [without, amount, air.lights.multimesh.instance_count if air.lights.visible else 0]
			await get_tree().create_timer(1.5).timeout  # saving a picture stalls the rain
		print(line)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[0].path_join("%s_%s.png" % [where, hour]))
	print("DONE")
	get_tree().quit()
