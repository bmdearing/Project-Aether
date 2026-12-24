extends Node
## Look check for the star shrines: pass a folder after "--", then shots:
##   <id>        its shrine by night, unfound, from the front
##   <id>_day    the same by day
##   <id>_found  found and attuned, from the slab
##   sky / sky_found   every constellation in turn, without and with its lines
##   map         the World Map with all seven known

@onready var _w := get_parent() as CampaignWorld
var _cam: Camera3D

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.reset_to_defaults()
	GameState.game_started = false
	for i in 10:
		await get_tree().process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_w.wilds.enabled = false
	if _w.get("roamers"):
		_w.get("roamers").set("enabled", false)
	_cam = Camera3D.new()
	_cam.fov = 75.0
	_cam.far = 20000.0
	add_child(_cam)
	for shot in args.slice(1):
		if shot == "map":
			await _map(args[0])
			continue
		GameState.constellations_found = Constellations.ALL.keys() if shot.ends_with("_found") else []
		GameState.attuned_constellation = shot.trim_suffix("_found") if shot.ends_with("_found") and shot != "sky_found" else ""
		_w.atmosphere.time_of_day = 0.42 if shot.ends_with("_day") else 0.9
		if shot.begins_with("sky"):
			await _go("hound", 60.0)
			for id: String in Constellations.ALL:
				_cam.look_at(_cam.global_position + Constellations.direction(id))
				await _save(args[0], "%s_%s" % [shot, id])
			continue
		var id := shot.trim_suffix("_found").trim_suffix("_day")
		if not shot.ends_with("_found"):
			await _go(id, 11.0)
			_cam.look_at(_w.shrines.shrine(id).global_position + Vector3.UP * 3.0)
		else:
			await _go(id, 3.1)
			_cam.position.y += 0.4
			_cam.look_at(_cam.global_position + Constellations.direction(id).lerp(Vector3(Constellations.direction(id).x, 0.0, Constellations.direction(id).z), 0.35))
		await _save(args[0], shot)
	get_tree().quit()

func _go(id: String, away: float) -> void:
	for s in _w.shrines.sites:
		if s.id == id:
			var p := _w.shrines.place(s) + WorldSetPieces.turned(Vector2(0.0, 1.0), s.turn) * away
			_w.stand_at(Vector3(p.x, _w.world.ground_at(p.x, p.y) + 0.5, p.y))
			_w.player.visible = false
			_w.player.set_physics_process(false)
			await get_tree().create_timer(2.5).timeout
			_cam.global_position = Vector3(p.x - _w.offset.x, _w.world.ground_at(p.x, p.y) + 1.75, p.y - _w.offset.y)
			_cam.current = true

func _save(folder: String, shot: String) -> void:
	for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).offset.x = 1e5
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(shot + ".png"))
	print("saved ", shot)

func _map(folder: String) -> void:
	GameState.constellations_found = ["hound", "lantern"]
	GameState.attuned_constellation = "hound"
	for id: String in Constellations.ALL:
		GameState.world_discovered.append("shrine:" + id)
	var screen := get_tree().get_first_node_in_group("map_screen") as WorldMapScreen
	screen.offset.x = 0.0
	screen.open()
	var s := _w.shrines.sites[0]
	screen.view().look_at_pixel(Vector2(s.x, s.z) / _w.world.mpp, 900.0)
	screen.view()._apply_camera()
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join("map.png"))
