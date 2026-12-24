extends Node
## Walks both ways through the portals between the Memory Nexus and Trevinstir,
## with real scene changes. With a folder after "--" (windowed) it saves a
## picture of each end.
##   Godot --headless --path . res://tests/world/test_town_portal.tscn

var _fails := 0
var _shots := ""

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_shots = args[0] if args.size() > 0 else ""
	GameState.game_started = false
	reparent(get_tree().root)     # outlives the scene changes
	LoadingScreen.change_scene(GameState.HUB_SCENE)
	await _arrive(GameState.HUB_SCENE)
	_check(_player().global_position.distance_to(Vector3(0, 0, 6)) < 1.0, "the Hub still starts you at its centre")
	await _picture("nexus", Vector3(0.4, 0.1, 8.6), _portal(Portal.Destination.TOWN).global_position)

	await _walk_into(Portal.Destination.TOWN)
	await _arrive(GameState.WORLD_SCENE)
	var w := get_tree().current_scene as CampaignWorld
	var town := w.world.towns[0]
	var at := w.player_world_position() - Vector3(town.centre.x, 0.0, town.centre.y)
	_check(Vector2(at.x, at.z).distance_to(Vector2(14.5, 0.9)) < 0.6, "you step out into Trevinstir's courtyard (%s)" % at)
	_check(w.player.is_on_floor(), "standing on the paving")
	await _stays(GameState.WORLD_SCENE)
	var gate := _portal(Portal.Destination.NEXUS)
	_check(gate != null and absf(gate.global_position.y - w.player.global_position.y) < 0.4, "the portal stands level with you")
	var c := Vector2(gate.global_position.x, gate.global_position.z)
	var crowded := 0
	for p: Dictionary in town.pieces:
		if Vector2(p.x, p.z).distance_to(town.centre + WorldTowns.PORTAL_AT) < 2.5:
			crowded += 1
			print("  too near: ", p.model)
	_check(crowded == 0, "nothing stands on the portal")
	var inside := Vector3(town.centre.x + WorldTowns.PORTAL_AT.x, 0.0, town.centre.y + WorldTowns.PORTAL_AT.y)
	_check(w.towns.clear_spot(inside).distance_to(inside) > 2.5, "a save or warp on the portal lands beside it")
	await _picture("trevinstir", w.player.global_position + Vector3(-1.5, 0.0, 6.0), Vector3(c.x, 0, c.y))
	await _walk_into(Portal.Destination.NEXUS)
	await _arrive(GameState.HUB_SCENE)
	var home := _portal(Portal.Destination.TOWN)
	var away := _player().global_position - home.global_position
	_check(absf(Vector2(away.x, away.z).length() - Portal.STEP_OUT) < 0.5 and _player().is_on_floor(), "back in the Nexus beside its portal")
	_check((-_player().global_basis.z).dot(away.normalized()) > 0.8, "facing away from it")
	await _stays(GameState.HUB_SCENE)
	print("town portal: %d failures" % _fails)
	get_tree().quit(1 if _fails else 0)

func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

func _portal(to: Portal.Destination) -> Portal:
	for p: Portal in get_tree().get_nodes_in_group("portal"):
		if p.destination == to:
			return p
	return null

func _arrive(path: String) -> void:
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != path or LoadingScreen.visible:
		await get_tree().process_frame
	for i in 30:
		await get_tree().physics_frame

func _stays(path: String) -> void:
	for i in 90:
		await get_tree().physics_frame
	_check(get_tree().current_scene.scene_file_path == path and not LoadingScreen.visible, "arriving doesn't send you straight back")

func _walk_into(to: Portal.Destination) -> void:
	_player().global_position = _portal(to).global_position + Vector3.UP * 0.1
	for i in 30:
		await get_tree().physics_frame
		if LoadingScreen.visible:
			return
	_check(false, "walking in starts the trip")

func _picture(shot: String, from: Vector3, to: Vector3) -> void:
	if _shots == "":
		return
	_player().global_position = from
	_player().rotation.y = atan2(from.x - to.x, from.z - to.z)
	for i in 90:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shots.path_join(shot + ".png"))
