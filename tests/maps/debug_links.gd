extends Node
## Debug dump: a map's cells, terrace heights and climb links, and which links
## the start can walk to. Run: Godot --headless --path . res://tests/maps/debug_links.tscn --quit-after 99999 -- <style> <seed>

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.reset_to_defaults()
	GameState.game_started = false
	var figment := FigmentRoller.roll(1)
	figment.tileset_id = args[0]
	GameState.active_map = figment
	GameState.portal_map_state = {}
	seed(int(args[1]))
	var map: GeneratedMap = load("res://levels/generated_map/GeneratedMap.tscn").instantiate()
	add_child(map)
	while map.nav_region == null or map.nav_region.navigation_mesh == null:
		await get_tree().physics_frame
	for i in 30:
		await get_tree().physics_frame
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var g := map.graph
	print("shape=%s dims=%s start=%s vault=%s" % [g.shape, g.dims, g.start_cell, g.vault_cell])
	for y in g.dims.y:
		var row := ""
		for x in g.dims.x:
			var c := Vector2i(x, y)
			row += ("  .  " if not g.rooms.has(c) else " %3.1f" % float(map.room_floor.get(c, 0.0)))
		print(row)
	var nav := map.get_world_3d().navigation_map
	var start := NavigationServer3D.map_get_closest_point(nav, map.last_player_spawn)
	for child in map.get_children():
		if child is NavigationLink3D:
			var l := child as NavigationLink3D
			var lo := l.start_position if l.start_position.y < l.end_position.y else l.end_position
			var at := NavigationServer3D.map_get_closest_point(nav, lo)
			var p := NavigationServer3D.map_get_path(nav, start, at, true, 1)
			var ok := not p.is_empty() and p[p.size() - 1].distance_to(at) < 1.5
			var hi := l.end_position if lo == l.start_position else l.start_position
			print("link low %s (snap %.1f m) high %s cell %s reach=%s" % [lo, at.distance_to(lo), hi, Vector2i(roundi(lo.x / map.cell_size), roundi(lo.z / map.cell_size)), ok])
	get_tree().quit()
