extends Node
## Walks the player into every cave near the start (outside the mouth, hold forward) and
## reports which ones let you in. Run as the child of a world: probe_cave_walk.tscn.
## `-- 0 4` and `-- 4 4` walk the first and second four, to run side by side.

func _ready() -> void:
	CampaignWorld.streamed_caves = true
	call_deferred("_run")

func _run() -> void:
	GameState.game_started = false
	var w := get_parent() as CampaignWorld
	for i in 30:
		await get_tree().physics_frame
	var c0 := w.streamer.cell_of(w.player_world_position())
	var caves: Array = []
	for dy in range(-8, 9):
		for dx in range(-8, 9):
			var cave := CaveSystem.plan_cell(w.world, c0 + Vector2i(dx, dy), WorldStreamer.CELL, null)
			if cave:
				caves.append(cave)
	var p := w.player
	var ok := 0
	var args := OS.get_cmdline_user_args()
	var first := int(args[0]) if args.size() > 1 else 0
	var some := caves.slice(first, first + (int(args[1]) if args.size() > 1 else 8))
	for cave: CaveSystem in some:
		var into: Vector3 = (cave.prims[0]["b"] as Vector3) - (cave.prims[0]["a"] as Vector3)
		into.y = 0.0
		into = into.normalized()
		var m := cave.origin + cave.mouth
		var outside := m - into * 12.0
		var before := w.player_world_position()
		p.global_position += Vector3(outside.x - before.x, 0.0, outside.z - before.z)
		p.global_position.y = w.world.ground_at(outside.x, outside.z) + 0.3
		p.velocity = Vector3.ZERO
		var t0 := Time.get_ticks_msec()
		while w._caves.filter(func(c): return c.origin == cave.origin).is_empty() and Time.get_ticks_msec() - t0 < 20000:
			await get_tree().physics_frame
		for i in 240:   # the collision patch resamples with the new mouth
			await get_tree().physics_frame
		p.global_position.y = w.world.ground_at(outside.x, outside.z) + 0.3
		p.rotation.y = atan2(-into.x, -into.z)
		p.head.rotation.x = 0.0
		Input.action_press("move_forward")
		var inside := false
		var t1 := Time.get_ticks_msec()
		var stuck_at := Vector3.ZERO
		while Time.get_ticks_msec() - t1 < 10000:
			await get_tree().physics_frame
			var q := w.player_world_position()
			if w.cave_at(q) != null and w.world.ground_at(q.x, q.z) - q.y > 3.0:
				inside = true
				break
			stuck_at = q
		if not inside:
			for k in p.get_slide_collision_count():
				var col := p.get_slide_collision(k)
				var who := col.get_collider() as Node
				print("  hit %s (%s) normal %s at %s" % [who.name, who.get_parent().name if who.get_parent() else "", col.get_normal().snapped(Vector3.ONE * 0.01), (col.get_position() + Vector3(w.offset.x, 0, w.offset.y)).snapped(Vector3.ONE * 0.1)])
		Input.action_release("move_forward")
		var slope := (w.world.ground_at(m.x + into.x * 8.0, m.z + into.z * 8.0) - w.world.ground_at(m.x, m.z)) / 8.0
		var dist := Vector2(stuck_at.x - m.x, stuck_at.z - m.z).dot(Vector2(into.x, into.z))
		print("CAVE %s slope %.2f r %.1f: %s%s" % [cave.origin, slope, cave.prims[0]["ra"], "IN" if inside else "BLOCKED",
			"" if inside else " (stopped %.1f m along the mouth axis, %.1f m above ground)" % [dist, stuck_at.y - w.world.ground_at(stuck_at.x, stuck_at.z)]])
		if inside:
			ok += 1
	print("PROBE_DONE %d/%d" % [ok, some.size()])
	get_tree().quit()
