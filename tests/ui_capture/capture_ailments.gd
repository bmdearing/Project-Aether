extends Node
## Screenshots enemy ailment looks (AilmentVisuals) from the player's camera:
## three brigands ahead, each given one effect.
## Run windowed: Godot --path . res://tests/ui_capture/capture_ailments.tscn --resolution 1600x900 -- <out_prefix> <effects,csv> <times,csv>
## e.g. -- shots/ail shock,electrocute,ignite 0.5,1.0  (also chill, freeze, bleed)

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var effects: PackedStringArray = args[1].split(",")
	var times: PackedStringArray = args[2].split(",") if args.size() > 2 else PackedStringArray(["1.0"])
	GameState.reset_to_defaults()
	var figment := FigmentRoller.roll(1)
	figment.tileset_id = "dungeon_cellblock"
	GameState.active_map = figment
	GameState.portal_map_state = {"seed": 7, "tileset_id": "dungeon_cellblock"}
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
	var target := player.global_position + fwd * 4.5
	var eye := player.camera.global_position
	player.head.rotation.x = -atan2(eye.y - (target.y + 0.9), eye.distance_to(Vector3(target.x, eye.y, target.z)))
	var enemies: Array[Enemy] = []
	for i in effects.size():
		var offset := (i - (effects.size() - 1) * 0.5) * 1.8
		var e := EnemyRoster.create_unit("unchartered_brigand")
		map.add_child(e)
		e.global_position = target + right * offset
		e.move_speed = 0.0
		e.health.max_health = 1.0e6
		e.health.current_health = 1.0e6
		for path in ["MeleeAttack", "RangedAttack"]:
			var attack := e.get_node_or_null(path)
			if attack:
				attack.set_physics_process(false)
		enemies.append(e)
	await get_tree().create_timer(0.4).timeout
	for i in effects.size():
		enemies[i].status_effects.apply_forced(effects[i], player, 500.0)
	var started := Time.get_ticks_msec()
	for t in times:
		while (Time.get_ticks_msec() - started) / 1000.0 < float(t):
			await get_tree().process_frame
		for node in get_tree().root.find_children("*", "CanvasLayer", true, false):
			(node as CanvasLayer).visible = false
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, t])
	print("CAPTURE_DONE")
	get_tree().quit()
