extends Node
## Windowed look check of the towns tools/build_kit_towns.gd bakes, in the world itself:
##   ... tests/world/capture_kit_towns.tscn --resolution 1280x720 -- <folder> <hour 0-1> [node id ...]
## Four views of each, with frame times: from above, on the square, down a street, at a counter.

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.game_started = false
	var w := get_parent() as CampaignWorld
	w.atmosphere.time_of_day = float(args[1])
	w.atmosphere.weather = 0
	while w.roamers == null:
		await get_tree().process_frame
	w.wilds.enabled = false
	w.roamers.enabled = false
	for town in w.world.towns:
		if town.walks.is_empty() or (args.size() > 2 and not town.id in args):
			continue
		await w.warp_to_pixel(w.world.to_pixel(Vector3(town.centre.x, 0.0, town.centre.y)))
		w.player.set_physics_process(false)
		var t0 := Time.get_ticks_msec()
		while not w.towns.built(town.id) and Time.get_ticks_msec() - t0 < 30000:
			await get_tree().process_frame
		print("%s built in %.1f s" % [town.id, (Time.get_ticks_msec() - t0) / 1000.0])
		for h in w.find_children("*", "CanvasLayer", true, false) + w.find_children("*", "Control", true, false):
			if not h.get_viewport() is SubViewport:     # the grass is drawn from one
				h.visible = false
				h.process_mode = Node.PROCESS_MODE_DISABLED
		for vm in w.player.find_children("*", "VisualInstance3D", true, false):
			if not vm is Light3D:
				(vm as Node3D).visible = false
		var hall := Vector2(0, -36)
		var inn := Vector2(0, -36)
		var lamp := Vector2.ZERO
		var side := Vector2.ZERO
		for p: Dictionary in town.pieces:
			var at := Vector2(p.x, p.z) - town.centre
			var face := Vector2(sin(p.turn), cos(p.turn))
			if p.has("counter") and str(p.model).ends_with("_inn"):
				inn = at + face * p.counter.front
				if hall == Vector2(0, -36):
					hall = at
			if str(p.model).ends_with("_hall"):
				hall = at
			if str(p.model).ends_with("_lamp") and at.length() > lamp.length():
				lamp = at
				side = face
		var over := -hall.normalized().rotated(0.5)
		for v: Array in [["above", over * 85.0, 55.0, Vector2.ZERO, 0.0], ["square", -hall.normalized().rotated(0.35) * 17.0, 1.7, hall, 6.0],
				["street", lamp + side * 3.6 + lamp.normalized() * 6.0, 1.7, side * 2.0, 5.0], ["counter", inn - inn.normalized().rotated(0.6) * 7.0, 1.7, inn, 1.8]]:
			var from := _at(w, town, v[1], v[2])
			var to := _at(w, town, v[3], v[4])
			w.player.global_position += from - w.player_world_position() - Vector3(0, w.player.head.position.y, 0)
			var d := to - from
			w.player.rotation.y = atan2(-d.x, -d.z)
			w.player.head.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
			for i in 30:
				await get_tree().process_frame
			var t := Time.get_ticks_usec()
			for i in 20:
				await get_tree().process_frame
			var ms := (Time.get_ticks_usec() - t) / 20000.0
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(args[0].path_join("%s_%s.png" % [town.id, v[0]]))
			print("%s %s: %.1f ms, %d draws, %.2f M tris" % [town.id, v[0], ms, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	get_tree().quit()

func _at(w: CampaignWorld, town: TownGround, p: Vector2, up: float) -> Vector3:
	var x := town.centre.x + p.x
	var z := town.centre.y + p.y
	return Vector3(x, w.world.ground_at(x, z) + up, z)
