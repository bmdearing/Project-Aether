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

func _run() -> void:
	GameState.game_started = false
	var w := get_parent() as CampaignWorld
	w.atmosphere.time_of_day = 0.42
	w.atmosphere.weather = 0
	await _settle(90)
	_view(w, 0.0, -0.08)
	await _settle(30)
	await _shot("world_1_start.png")
	_view(w, PI * 0.5, -0.25)
	await _settle(20)
	await _shot("world_2_start_side.png")
	# Up high, looking over the land: lift the player and let gravity wait.
	w.player.global_position.y += 300.0
	w.player.set_physics_process(false)
	_view(w, 0.6, -0.35)
	await _settle(40)
	await _shot("world_3_aerial.png")
	w.player.set_physics_process(true)
	w.warp_to_pixel(Vector2(2070, 330))
	await _settle(120)
	_view(w, 2.5, -0.05)
	await _settle(30)
	await _shot("world_4_north.png")
	var screen := get_tree().get_first_node_in_group("map_screen") as WorldMapScreen
	screen.open()
	await _settle(10)
	await _shot("world_5_map.png")
	get_tree().quit()
