extends Node
## Windowed look check of a Campaign rift at a spot set in memory: shut
## from 50 m, open, and its marker on the World Map. Writes PNGs to the folder
## given after "--".

const ID := "test_rift"

func _ready() -> void:
	_run.call_deferred()

func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	GameState.reset_to_defaults()
	GameState.game_started = false
	var w := get_parent() as CampaignWorld
	w.atmosphere.time_of_day = 0.4
	var n: Dictionary = preload("res://tests/world/test_world_rifts_runner.gd").add_rift(w, ID)
	w.player.set_physics_process(false)
	for spec: Array in [["shut", 50.0, 1.5], ["open", 9.5, 4.5]]:
		var x := float(n.x) - w.world.size_m().x * 0.5 + float(spec[1])
		var z := float(n.z) - w.world.size_m().y * 0.5
		w.player.global_position = Vector3(x - w.offset.x, w.world.ground_at(x, z) + 0.1, z - w.offset.y)
		w.player.rotation.y = PI / 2.0
		w.player.head.rotation.x = 0.05
		w.player.health.max_health = 1.0e9
		w.player.health.current_health = 1.0e9
		w.collision.build_now(w.player.global_position)
		await get_tree().create_timer(1.0).timeout
		if spec[0] == "open":
			w.rifts.rift(ID).tear_open()
		await get_tree().create_timer(spec[2]).timeout
		await _shot(out.path_join("world_rift_%s.png" % spec[0]))
	GameState.world_rifts.erase(ID)
	var screen := get_tree().get_first_node_in_group("map_screen") as WorldMapScreen
	screen.open()
	screen.view().dist = 160.0
	await get_tree().create_timer(1.5).timeout
	await _shot(out.path_join("world_rift_map.png"))
	print("CAPTURE_DONE")
	get_tree().quit()
