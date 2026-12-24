extends Node
## Pictures of the start in Trevinstir, its banner and the World Map's tip.
## Run windowed: Godot --path . --resolution 1600x900 res://tests/world/capture_map_tip.tscn --quit-after 60000 -- <folder>

func _ready() -> void:
	_run.call_deferred()

func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(file + ".png"))

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	var w := get_parent() as CampaignWorld
	for i in 20:
		await get_tree().physics_frame
	var at := w._start_spot()  # the scene itself may have opened at a save's spot
	at.y = w.world.ground_at(at.x, at.z) + 0.3
	w.stand_at(at)
	w.player.rotation.y = 0.0
	await get_tree().create_timer(2.5).timeout
	await _shot("start")
	var map := get_tree().get_first_node_in_group("map_screen") as WorldMapScreen
	map.open()
	await get_tree().create_timer(2.5).timeout
	await _shot("map")
	map.close()
	EventBus.player_leveled_up.emit(4)
	await get_tree().create_timer(WorldGuide.LEVEL_WAIT + 1.5).timeout
	await _shot("suits")
	print("DONE ", w.player_world_position())
	get_tree().quit()
