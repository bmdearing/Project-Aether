extends Node
## Builds every map style over a few seeds and checks each one: the navmesh
## bakes and has a walkable path from the start to the Vault, every room is
## reachable, there are 1-2 league sites with no doodads, hills or chests in
## them, and wading works where a style has water.
## Run: Godot --headless --path . res://tests/maps/test_map_sweep.tscn --quit-after 200000 -- [style,style...] [seeds]

const MAP := "res://levels/generated_map/GeneratedMap.tscn"
const MdxModelScript := preload("res://entities/enemies/models/MdxModel.gd")

var _checks := 0
var _failures := 0

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var styles: PackedStringArray = MapTileset.all_ids()
	if args.size() > 0 and args[0] != "all":
		styles = args[0].split(",")
	var seeds := int(args[1]) if args.size() > 1 else 3
	GameState.reset_to_defaults()
	GameState.game_started = false
	for style in styles:
		for i in seeds:
			await _sweep(style, 1000 + i * 7919)
	print("map sweep: %d checks, %d failures" % [_checks, _failures])
	print("MAP SWEEP DONE")
	get_tree().quit(1 if _failures > 0 else 0)

func _sweep(style: String, map_seed: int) -> void:
	var tag := "%s seed %d" % [style, map_seed]
	var figment := FigmentRoller.roll(1)
	figment.tileset_id = style
	GameState.active_map = figment
	GameState.portal_map_state = {}
	seed(map_seed)
	var map: GeneratedMap = load(MAP).instantiate()
	add_child(map)
	var frames := 0
	while (map.nav_region == null or map.nav_region.navigation_mesh == null) and frames < 2400:
		await get_tree().physics_frame
		frames += 1
	for e in get_tree().get_nodes_in_group("enemy"):
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		player.process_mode = Node.PROCESS_MODE_DISABLED
	_check(map.tileset_id == style, "%s: built the asked style (got %s)" % [tag, map.tileset_id])
	_check(map.graph.all_rooms_reachable(), "%s: every cell is joined to the start" % tag)
	var baked := map.nav_region != null and map.nav_region.navigation_mesh != null and map.nav_region.navigation_mesh.get_polygon_count() > 0
	_check(baked, "%s: navmesh baked" % tag)
	if baked and OS.get_environment("SWEEP_DEBUG") == "1":
		var verts := map.nav_region.navigation_mesh.get_vertices()
		var box := AABB(verts[0], Vector3.ZERO)
		for v in verts:
			box = box.expand(v)
		print("DEBUG %s polys=%d box=%s spawn=%s vault=%s dims=%s shape=%s" % [tag, map.nav_region.navigation_mesh.get_polygon_count(), box, map.last_player_spawn, map.boss_portal_point, map.graph.dims, map.graph.shape])
	if baked:
		var nav := map.get_world_3d().navigation_map
		# The region's mesh reaches the navigation map on a later sync; the last
		# map leaving also bumps the count, so wait for the spawn to be on it too.
		var iteration := NavigationServer3D.map_get_iteration_id(nav)
		for i in 120:
			await get_tree().physics_frame
			if NavigationServer3D.map_get_iteration_id(nav) > iteration and i > 3 and NavigationServer3D.map_get_closest_point(nav, map.last_player_spawn).distance_to(map.last_player_spawn) < 2.5:
				break
		var start := NavigationServer3D.map_get_closest_point(nav, map.last_player_spawn)
		var goal := NavigationServer3D.map_get_closest_point(nav, map.boss_portal_point)
		var path := NavigationServer3D.map_get_path(nav, start, goal, true, 0xFFFFFFFF)
		var reached := path.size() > 0 and path[path.size() - 1].distance_to(goal) < 2.0
		_check(reached, "%s: a path runs from the start to the Vault (%d points, ends %.1f m off)" % [tag, path.size(), path[path.size() - 1].distance_to(goal) if path.size() > 0 else -1.0])
		_check(start.distance_to(map.last_player_spawn) < 2.5, "%s: the player spawns on the navmesh (%.1f m off)" % [tag, start.distance_to(map.last_player_spawn)])
		if not reached or OS.get_environment("SWEEP_DEBUG") == "1":
			var cut: Array[String] = []
			for cell in map.graph.rooms:
				var at := NavigationServer3D.map_get_closest_point(nav, map._cell_to_world(cell))
				var p := NavigationServer3D.map_get_path(nav, start, at, true, 0xFFFFFFFF)
				if p.is_empty() or p[p.size() - 1].distance_to(at) > 2.0:
					cut.append("%s" % cell)
			print("  %s %s shape=%s dims=%s start=%s vault=%s cut off: %s" % [tag, "DEBUG", map.graph.shape, map.graph.dims, map.graph.start_cell, map.graph.vault_cell, ", ".join(cut)])
			if not path.is_empty():
				print("  path ends at %s, goal %s, last points %s" % [path[path.size() - 1], goal, path.slice(maxi(0, path.size() - 4))])
	# League sites.
	if OS.get_environment("SWEEP_DEBUG") == "1":
		for ch in map._chests:
			print("CHEST ", ch.global_position, " ", ch.position)
	var sites := map.league_sites
	_check(sites.size() >= 1 and sites.size() <= 2, "%s: 1-2 league sites (%d)" % [tag, sites.size()])
	for site in sites:
		var c: Vector3 = site["centre"]
		var r: float = site["radius"]
		_check(r >= 4.0, "%s: league site radius %.1f" % [tag, r])
		var cell: Vector2i = site["cell"]
		var room: MapGraph.RoomData = map.graph.rooms.get(cell)
		_check(room != null and not room.is_start and not room.is_vault, "%s: league site not at the start or the Vault" % tag)
		var clutter := 0
		var what: Array[String] = []
		for child in map.get_children():
			if child is Node3D and ((child as Node3D).get_script() == MdxModelScript or child.scene_file_path.contains("/doodads/props/") or child.scene_file_path.contains("/doodads/rocks/") or child.scene_file_path.contains("/grove/Log") or child.scene_file_path.contains("/grove/Stump") or child.scene_file_path.contains("/doodads/town/")):
				var p := (child as Node3D).global_position
				if Vector2(p.x - c.x, p.z - c.z).length() < r - 0.5:
					clutter += 1
					what.append(child.name)
			elif child is TreasureChest and map._chests.has(child):
				var q := (child as Node3D).global_position
				if Vector2(q.x - c.x, q.z - c.z).length() < r:
					clutter += 1
					what.append("chest@%s" % q)
		_check(clutter == 0, "%s: league site at %s is clear (%d props inside: %s)" % [tag, cell, clutter, what])
		if not (map.water and map.water.flooded):
			for h in map.hills:
				_check((h["centre"] as Vector2).distance_to(Vector2(c.x, c.z)) > float(h["footprint"]) + r - 0.5, "%s: no hill in the league site" % tag)
	# Water: somewhere slows you on styles that have it.
	if map.water and (map.water.has_sea() or not map.water.pools.is_empty()):
		var wet := 0
		for cell in map.graph.rooms:
			for k in 9:
				var p := map._cell_to_world(cell) + Vector3((k % 3 - 1) * 9.0, 0.0, (k / 3 - 1) * 9.0)
				p.y = map.terrace_top(p) + 0.02
				if map.water.slow_at(p) < 1.0:
					wet += 1
		_check(wet > 0, "%s: some ground is under water" % tag)
	map.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
