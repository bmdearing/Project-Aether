extends Node
## Look check for quest areas and creature ranges as the world builds them:
## pass a folder after "--", then kinds or site ids to pick some ("den",
## "wolves", "site_035"), "cleared" for quest areas without their guards. One
## picture of the first site of each kind and of the range of each group
## nearest the start, and the World Map with every site known ("map").

const HOUR := 0.4

@onready var _w := get_parent() as CampaignWorld

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.game_started = false
	_w.atmosphere.weather = 0
	_w.atmosphere.time_of_day = HOUR
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var shots: Array = []      # name, world metres, facing degrees, camera distance
	for kind: String in QuestSiteKinds.KINDS:
		var s := _w.quest_sites.sites_of(kind)[0]
		shots.append([kind, _w.quest_sites.place(s), float(s.get("turn", 0.0)), 25.0])
	for s in _w.quest_sites.sites:
		if args.has("cleared"):
			GameState.world_sites[s.id] = {"seen": true, "dead": [], "cleared": true}
		if args.has(str(s.id)):
			shots.append([str(s.id), _w.quest_sites.place(s), float(s.get("turn", 0.0)), 25.0])
	for group: String in WorldWilds.GROUPS:
		var r := _nearest(group)
		if not r.is_empty():
			shots.append([group, r.at, r.turn, 17.0])
	var cam := Camera3D.new()
	cam.fov = 65.0
	cam.far = 20000.0
	add_child(cam)
	for shot: Array in shots:
		if args.size() > 1 and not Array(args.slice(1)).has(shot[0]):
			continue
		var at: Vector2 = shot[1]
		var out := WorldSetPieces.turned(Vector2(0.25, 1.0).normalized(), shot[2])
		var stand := at + out * 48.0
		await _w.warp_to_pixel(_w.world.to_pixel(Vector3(stand.x, 0.0, stand.y)))
		_w.player.visible = false
		_w.player.set_physics_process(false)
		cam.current = true
		var eye := at + out * float(shot[3])
		await get_tree().create_timer(3.5).timeout
		cam.global_position = _local(eye, 5.0)
		cam.look_at(_local(at, 1.8))
		for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
			(layer as CanvasLayer).offset.x = 1e5
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[0].path_join("wild_%s.png" % shot[0]))
		print("saved %s" % shot[0])
	if args.size() == 1 or args.has("map"):
		await _map(args[0])
	get_tree().quit()

## The World Map with every site known.
func _map(folder: String) -> void:
	for s in _w.quest_sites.sites:
		GameState.world_sites[s.id] = {"seen": true}
	var screen := get_tree().get_first_node_in_group("map_screen") as WorldMapScreen
	screen.offset.x = 0.0
	screen.open()
	var v := screen.view()
	var s := _w.quest_sites.sites[0]
	v.look_at_pixel(Vector2(s.x, s.z) / v.world.mpp, 900.0)
	v._apply_camera()
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join("wild_map.png"))

func _local(p: Vector2, up: float) -> Vector3:
	return Vector3(p.x - _w.offset.x, _w.world.ground_at(p.x, p.y) + up, p.y - _w.offset.y)

func _nearest(group: String) -> Dictionary:
	var here := _w.player_world_position()
	var c := _w.wilds.cell_of(Vector2(here.x, here.z))
	for ring in 26:
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) == ring:
					var r := _w.wilds.range_in(_w.wilds.cell_of((Vector2(c) + Vector2(dx + 0.5, dy + 0.5)) * WorldWilds.CELL))
					if not r.is_empty() and r.group == group:
						return r
	return {}
