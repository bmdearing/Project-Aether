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
	var ks := g.rooms.keys()
	ks.sort()
	for c in ks:
		print("conn %s -> %s site %s" % [c, g.rooms[c].connections, map.organic.sites[c] if map.organic else "-"])
	for t in map.terraces:
		if t.has("poly"):
			var poly: PackedVector2Array = t["poly"]
			print("plateau top %.1f pts %d area %.0f rect %s" % [t["top"], poly.size(), OrganicField.signed_area(poly), t["rect"]])
	var kinds := {}
	for child in map.get_children():
		if child is StaticBody3D:
			var k := "%s:%s" % [child.name.rstrip("0123456789@"), child.get_child(0).get_class() if child.get_child_count() > 0 else "-"]
			kinds[k] = int(kinds.get(k, 0)) + 1
	print(kinds)
	print("start site %s spawn %s" % [map._cell_to_world(g.start_cell), map.last_player_spawn])
	if map.organic:
		for loop in map._terrain._field_loops:
			print("loop pts %d area %.0f len %.0f" % [loop.size(), OrganicField.signed_area(loop), OrganicField.loop_length(loop)])
		var hits := 0
		for k in 40:
			var p := map.organic.bounds.position + Vector2(randf(), randf()) * map.organic.bounds.size
			if map.organic.field_sdf(p) > 6.0:
				var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 30, p.y), Vector3(p.x, -200, p.y))
				var hit := map.get_world_3d().direct_space_state.intersect_ray(q)
				if hits < 6:
					print("outside %s sdf %.1f hit y %s by %s" % [p, map.organic.field_sdf(p), (hit["position"] as Vector3).y if hit else "none", (hit["collider"] as Node).name if hit else ""])
				hits += 1
	for cell in [g.start_cell] + g.rooms[g.start_cell].connections:
		print("site %s at %s r %.1f" % [cell, map.organic.sites[cell] if map.organic else "-", map.organic.site_r[cell] if map.organic else 0.0])
	for h in map.hills:
		print("hill %s fp %.1f h %.1f" % [h["centre"], h["footprint"], h["height"]])
	if map.secret:
		print("secret %s access %d" % [map.secret.centre, map.secret.access])
	var s0 := Vector2(map.last_player_spawn.x, map.last_player_spawn.z)
	for k in 16:
		var dir := Vector2.from_angle(TAU * k / 16.0)
		var q := PhysicsRayQueryParameters3D.create(map.last_player_spawn, map.last_player_spawn + Vector3(dir.x, 0, dir.y) * 40.0)
		var hit := map.get_world_3d().direct_space_state.intersect_ray(q)
		print("ray %d -> %s %s sdf_at_10=%.1f" % [k, (hit["position"] as Vector3).distance_to(map.last_player_spawn) if hit else -1.0, (hit["collider"] as Node).name if hit else "", map.organic.field_sdf(s0 + dir * 10.0) if map.organic else 0.0])
	for child in map.get_children():
		for mi in child.find_children("*", "MeshInstance3D", true, false):
			var m: Mesh = (mi as MeshInstance3D).mesh
			if m is BoxMesh and (m as BoxMesh).size.x > 3.0:
				print("box %s size %s parent %s" % [(mi as Node3D).global_position, (m as BoxMesh).size, child.name])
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
			var sq := PhysicsShapeQueryParameters3D.new()
			var sph := SphereShape3D.new()
			sph.radius = 1.6
			sq.shape = sph
			sq.transform = Transform3D(Basis(), lo + Vector3.UP * 1.0)
			var names := []
			for r in map.get_world_3d().direct_space_state.intersect_shape(sq, 8):
				var col: Node = r["collider"]
				names.append("%s@%s" % [col.name, (col as Node3D).global_position])
			print("  near low: ", names, " field_sdf=", map.organic.field_sdf(Vector2(lo.x, lo.z)) if map.organic else 0.0)
			var hat := NavigationServer3D.map_get_closest_point(nav, hi)
			var ph := NavigationServer3D.map_get_path(nav, start, hat, true, 0xFFFFFFFF)
			var hok := not ph.is_empty() and ph[ph.size() - 1].distance_to(hat) < 1.5
			print("link low %s (snap %.1f m) high %s (snap %.1f) cell %s reach=%s high_reach_all=%s" % [lo, at.distance_to(lo), hi, hat.distance_to(hi), Vector2i(roundi(lo.x / map.cell_size), roundi(lo.z / map.cell_size)), ok, hok])
	get_tree().quit()
