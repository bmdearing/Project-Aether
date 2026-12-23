extends Node
## Screenshots an Aether Rift from the player's camera on a real map's site.
## Run windowed: Godot --path . res://tests/rift/capture_rift.tscn --resolution 1280x720 -- <out_prefix> <style> <times,csv> [distance] [angle_deg]
## Writes <out_prefix>_shut.png, then one per time (seconds after it opens).

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var style: String = args[1]
	var distance: float = float(args[3]) if args.size() > 3 else 7.0
	var angle := deg_to_rad(float(args[4]) if args.size() > 4 else 0.0)
	GameState.reset_to_defaults()
	GameState.game_started = false
	var figment := FigmentRoller.roll(1)
	figment.tileset_id = style
	GameState.active_map = figment
	GameState.portal_map_state = {}
	GameState.returning_through_portal = false
	seed(7)
	var map: GeneratedMap = load("res://levels/generated_map/GeneratedMap.tscn").instantiate()
	add_child(map)
	await get_tree().create_timer(1.5).timeout
	for group in ["enemy", "aether_rift"]:
		for node in get_tree().get_nodes_in_group(group):
			node.queue_free()
	var player := get_tree().get_first_node_in_group("player") as Player
	player.set_physics_process(false)
	player.health.max_health = 1.0e9
	player.health.current_health = 1.0e9
	var rift := AetherRift.new()
	map.add_child(rift)
	rift.global_position = map.league_sites[0]["centre"]
	rift.setup_site(map, map.league_sites[0])
	await get_tree().physics_frame
	await get_tree().physics_frame
	player.global_position = rift.global_position + Vector3(sin(angle), 0, cos(angle)) * distance + Vector3.UP * 0.1
	player.look_at(Vector3(rift.global_position.x, player.global_position.y, rift.global_position.z), Vector3.UP)
	rift.stage = AetherRift.Stage.CLOSED  # hold it shut for the first shot
	rift._face.rotation.y = angle
	await get_tree().create_timer(1.0).timeout
	await _shot(args[0] + "_shut")
	rift.stage = AetherRift.Stage.DORMANT
	rift.tear_open()
	var started := Time.get_ticks_msec()
	for t in args[2].split(","):
		while (Time.get_ticks_msec() - started) / 1000.0 < float(t):
			await get_tree().process_frame
		await _shot("%s_%s" % [args[0], t])
	print("CAPTURE_DONE")
	get_tree().quit()

func _shot(path: String) -> void:
	for node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(node as CanvasLayer).visible = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path + ".png")
