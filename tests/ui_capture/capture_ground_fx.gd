extends Node
## Screenshots GroundFx patches or blood from the player's camera in a real map.
## Run windowed: Godot --path . res://tests/ui_capture/capture_ground_fx.tscn --resolution 1600x900 -- <out_prefix> <ground|blood> <times,csv> [style_id] [kind_index]
## ground: all six kinds in two rows ahead. blood: hits and a kill on dummies.

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var mode: String = args[1]
	var times: PackedStringArray = args[2].split(",")
	var style: String = args[3] if args.size() > 3 else "dungeon_cellblock"
	GameState.reset_to_defaults()
	var figment := FigmentRoller.roll(1)
	figment.tileset_id = style
	GameState.active_map = figment
	GameState.portal_map_state = {"seed": 7, "tileset_id": style}
	GameState.returning_through_portal = false
	var map: GeneratedMap = load("res://levels/generated_map/GeneratedMap.tscn").instantiate()
	seed(7)
	get_tree().root.add_child(map)
	await get_tree().create_timer(1.5).timeout
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	var player := get_tree().get_first_node_in_group("player") as Player
	player.set_physics_process(false)
	var vault := map._cell_to_world(map.graph.vault_cell)
	var to_altar := map.boss_portal_point - vault
	to_altar.y = 0.0
	var fwd := to_altar.normalized() if to_altar.length() > 0.1 else Vector3.FORWARD
	player.global_position = vault - fwd * 6.0 + Vector3.UP * 0.1
	player.look_at(player.global_position + fwd, Vector3.UP)
	var right := fwd.cross(Vector3.UP)
	var origin := player.global_position
	var eye := player.camera.global_position
	var look_at_point := origin + fwd * 3.5
	player.head.rotation.x = -atan2(eye.y - look_at_point.y, eye.distance_to(Vector3(look_at_point.x, eye.y, look_at_point.z)))
	await get_tree().create_timer(0.3).timeout
	var started := Time.get_ticks_msec()
	if mode == "ground":
		var kinds := [GroundFx.Kind.BURNING, GroundFx.Kind.SHOCKED, GroundFx.Kind.CHILLED, GroundFx.Kind.DECAYED, GroundFx.Kind.PALLID, GroundFx.Kind.FISSURE, GroundFx.Kind.PERMAFROST]
		var only := int(args[4]) if args.size() > 4 else -1
		for k in kinds.size():
			if only >= 0 and k != only:
				continue
			("integer_division")
			var row := k / 3 if only < 0 else 0
			var col := k % 3 - 1 if only < 0 else 0
			var spot := origin + fwd * (3.5 + row * 3.5) + right * col * 3.4
			GroundFx.spawn(map, _floor(spot), 1.5, kinds[k], Color(0, 0, 0, 0), 60.0, 60.0)
	else:
		var dummies: Array[Enemy] = []
		for offset in [-1.8, 1.8]:
			var e := EnemyRoster.create_unit("unchartered_brigand")
			map.add_child(e)
			e.global_position = _floor(origin + fwd * 4.5 + right * offset)
			e.set_physics_process(false)
			e.set_process(false)
			dummies.append(e)
		await get_tree().create_timer(0.3).timeout
		started = Time.get_ticks_msec()
		for i in 4:
			for e in dummies:
				var d: Vector3 = (right * signf((e.global_position - origin).dot(right)) + fwd * randf_range(-0.5, 0.2)).normalized()
				BloodFx.hit(e, d, 1.0 + i * 0.3, i == 3, e.body_hit_point(player.camera.global_position, d))
			await get_tree().create_timer(0.12).timeout
	for t in times:
		while (Time.get_ticks_msec() - started) / 1000.0 < float(t):
			await get_tree().process_frame
		for node in get_tree().root.find_children("*", "CanvasLayer", true, false):
			(node as CanvasLayer).visible = false
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, t])
	print("DECALS ", get_tree().root.find_children("*", "Decal", true, false).size())
	print("CAPTURE_DONE")
	get_tree().quit()

func _floor(at: Vector3) -> Vector3:
	var space := get_viewport().get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 4.0, 1))
	return hit.position if not hit.is_empty() else at
