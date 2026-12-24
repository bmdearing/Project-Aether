extends Node
## Screenshots a generated map in a given style for visual review.
## Run windowed: Godot --path . res://tests/ui_capture/capture_map.tscn --resolution 1600x900 -- <out.png> <style_id> <view> [seed]
## Views: top (whole map from above), boss (inside the boss room), rarity
## (an Elite pack, a Champion pack and an Ascendant in front of you), spawn
## (the player's view), room (a camera in the first ordinary room), stairs (up a
## dungeon staircase), landmark / way (journeys), avenue / alley / plaza / vault (street maps), dock (the climb), quay (along the waterfront) / sea (out over it), birds (a flock flying over, outdoor styles with birds).

const CaptureTiming := preload("res://tests/ui_capture/CaptureTiming.gd")

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://map.png"
	var style: String = args[1] if args.size() > 1 else "dungeon_cellblock"
	var view: String = args[2] if args.size() > 2 else "top"
	GameState.reset_to_defaults()
	# CAPTURE_PRESET=<0-3> draws at that graphics preset.
	var preset := OS.get_environment("CAPTURE_PRESET")
	if preset != "":
		GraphicsOptions.use_preset(preset.to_int())
		EventBus.settings_changed.emit()
	GameState.debug_overlay_enabled = false
	# CAPTURE_CEL=1 turns cel shading on for the shot.
	GameState.cel_shading = OS.get_environment("CAPTURE_CEL") == "1"
	EventBus.settings_changed.emit()
	var figment := FigmentRoller.roll(1)
	figment.tileset_id = style
	GameState.active_map = figment
	if args.size() > 3:
		GameState.portal_map_state = {"seed": int(args[3]), "tileset_id": style}
		GameState.returning_through_portal = false
	var map: GeneratedMap = load("res://levels/generated_map/GeneratedMap.tscn").instantiate()
	# GeneratedMap only reads the portal seed on a real return; it falls back to randi(), so seed that.
	seed(int(GameState.portal_map_state.get("seed", randi())))
	get_tree().root.add_child(map)
	await get_tree().create_timer(1.5).timeout
	# CAPTURE_WEAPON=res://... puts that weapon in the player's hands (keeps a greatsword off the centre of the shot).
	var held := OS.get_environment("CAPTURE_WEAPON")
	if held != "":
		(get_tree().get_first_node_in_group("player") as Player).equipment.equip(load(held) as Item, true)
	if view != "rarity":
		for node in get_tree().root.find_children("*", "CanvasLayer", true, false):
			(node as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.far = 600.0
	map.add_child(cam)
	var vault := map._cell_to_world(map.graph.vault_cell)
	match view:
		"rocks":
			# Nearest faceted rock heap to the vault, from a few metres off.
			var best: MeshInstance3D = null
			for mi in map.find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				if m.mesh is ArrayMesh and m.scale.x > 2.0 and m.get_parent() is StaticBody3D and (best == null or m.global_position.distance_to(vault) < best.global_position.distance_to(vault)):
					best = m
			if best:
				var at := best.global_position
				cam.position = at + Vector3(best.scale.x * 2.2, best.scale.y * 1.2 + 1.5, best.scale.x * 1.2)
				cam.look_at(at, Vector3.UP)
				for node in get_tree().root.find_children("*", "CanvasLayer", true, false):
					(node as CanvasLayer).visible = false
		"top":
			var size := map.cell_size * maxf(map.graph.dims.x, map.graph.dims.y)
			var centre := Vector3((map.graph.dims.x - 1) * map.cell_size / 2.0, 0, (map.graph.dims.y - 1) * map.cell_size / 2.0)
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = size * 1.05
			cam.position = centre + Vector3(0, 120, 0)
			cam.rotation_degrees = Vector3(-90, 0, 0)
			var sun := DirectionalLight3D.new()  # rooms are lit for first person, not from above
			sun.rotation_degrees = Vector3(-70, 30, 0)
			sun.light_energy = 1.4
			map.add_child(sun)
		"boss":
			var to_altar := map.boss_portal_point - vault
			to_altar.y = 0
			var back := to_altar.normalized() if to_altar.length() > 0.1 else Vector3.FORWARD
			cam.position = vault - back * 11.0 + Vector3(0, 6.0, 0)
			cam.look_at(map.boss_portal_point, Vector3.UP)
		"set":
			# A room set or a stop on the way, from in front of it.
			var node: Node3D = map._dresser.sets[(int(args[3]) if args.size() > 3 else 0) % map._dresser.sets.size()]
			cam.position = node.global_position + node.global_basis.z * 5.6 + Vector3.UP * 2.0
			cam.look_at(node.global_position + Vector3.UP * 1.3, Vector3.UP)
		"way" when map.journey == null:
			var path := map._path_to_vault()
			var a := map._cell_to_world(path[path.size() / 2 - 1])
			var b := map._cell_to_world(path[path.size() / 2])
			cam.position = a - a.direction_to(b) * 3.0 + Vector3.UP * 2.4
			cam.look_at(Vector3(b.x, a.y + 1.0, b.z), Vector3.UP)
		"landmark" when map.journey == null:
			var back := map.interior.piece.global_basis.z * -1.0
			cam.position = vault - back * 9.0 + back.cross(Vector3.UP) * 2.0 + Vector3.UP * 2.6
			cam.look_at(vault + back * 9.0 + Vector3.UP * 2.6, Vector3.UP)
		"landmark", "way":
			# Journeys: the boss's landmark from the way in, or the marked way from a third along it.
			var line := map.journey._route()
			if view == "landmark" and map.journey.back != Vector2i.ZERO:
				var beyond := Vector3(map.journey.back.x, 0, map.journey.back.y)
				cam.position = vault - beyond * 11.0 + beyond.cross(Vector3.UP) * 7.0 + Vector3.UP * 2.6
				cam.look_at(vault + beyond * 18.0 + Vector3.UP * 5.0, Vector3.UP)
			else:
				var k := line.size() / 3
				var a := line[k]
				var b := line[mini(k + 14, line.size() - 1)]
				cam.position = Vector3(a.x, map.terrace_top(Vector3(a.x, 0, a.y)) + 2.0, a.y)
				cam.look_at(Vector3(b.x, map.terrace_top(Vector3(b.x, 0, b.y)) + 2.0, b.y), Vector3.UP)
		"rarity":
			var player := get_tree().get_first_node_in_group("player") as Player
			player._iframes_remaining = 999.0  # the packs can't kill the player before the shot
			var existing := get_tree().get_nodes_in_group("enemy")
			var fwd := -player.global_transform.basis.z
			var champs: Array[String] = ["unchartered_brigand", "unchartered_brigand", "unchartered_cutthroat"]
			map._spawn_pack(champs, player.global_position + fwd * 7.0 + player.global_transform.basis.x * 3.0, Constants.EnemyRarity.CHAMPION)
			var elites: Array[String] = ["unchartered_javelineer", "unchartered_cutthroat"]
			map._spawn_pack(elites, player.global_position + fwd * 6.0 - player.global_transform.basis.x * 3.0, Constants.EnemyRarity.ELITE)
			var asc: Array[String] = []
			map._spawn_pack(asc, player.global_position + fwd * 10.0, Constants.EnemyRarity.ASCENDANT)
			for e in get_tree().get_nodes_in_group("enemy"):
				e.set_physics_process(false)
				if not existing.has(e):
					e._last_combat_msec = Time.get_ticks_msec() + 100000
			cam.global_transform = player.camera.global_transform
		"aura":
			# A Champion pack seen from above and behind, to show its whole aura.
			var player := get_tree().get_first_node_in_group("player") as Player
			player._iframes_remaining = 999.0
			var existing := get_tree().get_nodes_in_group("enemy")
			var fwd := -player.global_transform.basis.z
			var at := player.global_position + fwd * 9.0
			var champs: Array[String] = ["unchartered_brigand", "unchartered_cutthroat"]
			map._spawn_pack(champs, at, Constants.EnemyRarity.CHAMPION)
			for e in get_tree().get_nodes_in_group("enemy"):
				e.set_physics_process(false)
				if not existing.has(e):
					e._last_combat_msec = Time.get_ticks_msec() + 100000
			for c in get_tree().get_nodes_in_group("ceiling"):
				(c as Node3D).visible = false
			cam.global_position = player.global_position - fwd * 4.0 + Vector3(0, 9.0, 0)
			cam.look_at(at, Vector3.UP)
		"treetest":
			var player := get_tree().get_first_node_in_group("player") as Player
			var fwd := -player.global_transform.basis.z
			for i in 2:
				var scene: PackedScene = load(["res://entities/environment/doodads/grove/AcaciaTreeA.tscn", "res://entities/environment/doodads/grove/AcaciaTreeB.tscn"][i])
				var t := scene.instantiate() as Node3D
				map.add_child(t)
				t.global_position = player.global_position + fwd * 8.0 + player.global_transform.basis.x * (i * 5.0 - 2.5)
			cam.global_transform = player.camera.global_transform
		"minion":
			# A Wraith at the player's side and a Reap sweep in front.
			var player := get_tree().get_first_node_in_group("player") as Player
			player.ward.current_ward = 100.0
			var wraith := load("res://data/abilities/instances/wraith.tres") as Ability
			player.ability_cast._cast(wraith, player.global_position)
			await get_tree().create_timer(0.6).timeout
			player.ability_cast._cast(load("res://data/abilities/instances/reap.tres") as Ability, player.global_position)
			await get_tree().create_timer(0.08).timeout
			cam.global_transform = player.camera.global_transform
			cam.global_position += player.global_transform.basis.z * 2.5 + Vector3.UP * 1.2
			cam.rotation.x -= 0.25
		"secret_in":
			# Just inside an open-layout secret's crack or cave mouth.
			if map.secret and map.secret.access != SecretRoomBuilder.Access.CRACKED:
				var s := map.secret
				var n := Vector3(s.crack_dir.x, 0, s.crack_dir.y)
				var ground := map.terrace_top(s.centre) if not map.terraces.is_empty() or not map.hills.is_empty() else s.centre.y
				var c := Vector3(s.centre.x, ground, s.centre.z)
				cam.position = c + n * 3.0 + Vector3.UP * 1.7
				cam.look_at(c - n * 6.0 + Vector3.UP * 1.4, Vector3.UP)
				print("SECRET access=", s.access)
		"hill":
			# A hill from a little off its foot, at eye height.
			if not map.hills.is_empty():
				var h: Dictionary = map.hills[0]
				var c := Vector3(h["centre"].x, float(h["ground"]), h["centre"].y)
				cam.position = c + Vector3(float(h["footprint"]) + 6.0, 1.7, 3.0)
				cam.look_at(c + Vector3(0, float(h["height"]) * 0.5, 0), Vector3.UP)
		"mapscreen":
			# The M map with the start and a couple of cells explored.
			var screen := get_tree().get_first_node_in_group("map_screen") as MapScreen
			var n := 0
			for cell in map.graph.rooms:
				if n < 4:
					screen.explored[cell] = true
					n += 1
			screen.explored[map.graph.start_cell] = true
			cam.global_transform = (get_tree().get_first_node_in_group("player") as Player).camera.global_transform
			screen.open()
		"aerial":
			# Angled overview from inside the draw distance (top is out of it).
			var centre := Vector3((map.graph.dims.x - 1) * map.cell_size / 2.0, 0, (map.graph.dims.y - 1) * map.cell_size / 2.0)
			cam.position = centre + Vector3(0, 38, map.cell_size * map.graph.grid_size * 0.42)
			cam.look_at(centre, Vector3.UP)
		"water":
			# From the bank, looking at a river's ford (or any channel's middle).
			if map.water and not map.water.channels.is_empty():
				var c: Dictionary = map.water.channels[0]
				var pts: PackedVector3Array = c["points"]
				var at := pts[pts.size() / 2]
				for p in pts:
					if not (c["fords"] as Array).is_empty() and absf((p.x if c["axis"] == "z" else p.z) - float(c["fords"][1 if c["fords"].size() > 1 else 0])) < 3.0:
						at = p
				var side := (pts[1] - pts[0]).normalized().cross(Vector3.UP)
				cam.position = at + side * 9.0 + Vector3(0, 3.0, 0) + (pts[1] - pts[0]).normalized() * 4.0
				cam.look_at(at, Vector3.UP)
		"wade":
			# The player stepping into a river and wading along it (wakes).
			if map.water and not map.water.channels.is_empty():
				var player := get_tree().get_first_node_in_group("player") as Player
				player._iframes_remaining = 999.0
				var pts: PackedVector3Array = map.water.channels[0]["points"]
				var at := pts[pts.size() / 2]
				var dir := (pts[pts.size() / 2 + 1] - at).normalized()
				player.global_position = at - dir * 3.0 + Vector3.UP * 0.2
				for i in 6:
					await get_tree().create_timer(0.25).timeout
					player.global_position = at - dir * 3.0 + dir * (i * 1.0) + Vector3.UP * 0.05
				var side := dir.cross(Vector3.UP)
				cam.position = at + side * 5.0 - dir * 2.0 + Vector3(0, 3.2, 0)
				cam.look_at(at, Vector3.UP)
		"secret":
			# The secret's way in at eye height: the host room's cracked wall,
			# or the outcrop from off its crack side.
			var s := map.secret
			if s and s.access != SecretRoomBuilder.Access.CRACKED:
				var n := Vector3(s.crack_dir.x, 0, s.crack_dir.y)
				cam.position = s.centre + n * 13.0 + Vector3(n.z, 0, n.x) * 7.0 + Vector3(0, 1.7, 0)
				cam.look_at(s.centre + Vector3(0, 3.0, 0), Vector3.UP)
			elif s:
				var origin := map._cell_to_world(s.host_cell)
				var away := Vector3(s.host_dir.x, 0, s.host_dir.y)
				var half: Vector2 = map.room_half[s.host_cell]
				var reach: float = half.x if s.host_dir.x != 0 else half.y
				cam.position = origin + away * (reach - 3.5) + Vector3(0, 1.7, 0) + Vector3(away.z, 0, away.x) * 0.8
				cam.look_at(origin + away * reach + Vector3(0, 1.3, 0), Vector3.UP)
		"step":
			# Down a corridor at a raised room's ledge.
			for child in map.get_children():
				if child is NavigationLink3D:
					var link := child as NavigationLink3D
					var dir := (link.end_position - link.start_position) * Vector3(1, 0, 1)
					cam.position = link.start_position - dir.normalized() * 5.0 + Vector3(0, 1.6, 0)
					cam.look_at(link.end_position + Vector3(0, 1.0, 0), Vector3.UP)
					break
		"avenue", "alley", "plaza", "vault":
			# Streets: down the middle of the avenue, down a side street, across a
			# plaza from its corner, and at the courtyard from the way in.
			var sb := map.streets
			var way := map._path_to_vault()
			for cell: Vector2i in map.graph.rooms:
				var at := map._cell_to_world(cell)
				if view == "plaza" and (sb.garden_cell == StreetBuilder.NO_CELL or cell == sb.garden_cell) and sb._is_wide(cell) and cell != sb.secret_cell and not map.graph.rooms[cell].is_vault and not map.graph.rooms[cell].is_start:
					var h: float = sb.half[cell]
					cam.position = at + Vector3(-h + 1.5, 1.7, -h + 1.5)
					cam.look_at(at + Vector3(h, 3.5, h), Vector3.UP)
				for n: Vector2i in map.graph.rooms[cell].connections:
					if view == "alley" and not (cell in way and n in way) and not map.graph.rooms[cell].is_vault:
						var dir := (map._cell_to_world(n) - at).normalized()
						cam.position = at + dir * (float(sb.half[cell]) - 1.0) + Vector3(0, 1.7, 0) + dir.cross(Vector3.UP) * 1.0
						cam.look_at(map._cell_to_world(n) + Vector3.UP * 3.0, Vector3.UP)
			if view == "avenue" or view == "vault":
				var i := way.size() / 2 - 1 if view == "avenue" else way.size() - 2
				var dock: Rect2 = sb.causeway.get("rect", Rect2())
				for k in way.size() - 1:  # a stretch without the climb across it
					var mid := (map._cell_to_world(way[k]) + map._cell_to_world(way[k + 1])) / 2.0
					if view == "avenue" and not dock.has_point(Vector2(mid.x, mid.z)):
						i = k
						break
				var a := map._cell_to_world(way[i])
				var b := map._cell_to_world(way[i + 1])
				var dir := (b - a).normalized()
				cam.position = (a if view == "avenue" else b - dir * 12.0) + Vector3(0, 1.7, 0) + dir.cross(Vector3.UP) * (3.6 if view == "avenue" else 1.5)
				cam.look_at(b + dir * 13.0 + Vector3.UP * (4.0 if view == "avenue" else 9.0), Vector3.UP)
		"dock":
			# The climb across the main street, from the low ground before it.
			var c := map.streets.causeway
			var to := ((c["b"] as Vector3) - (c["a"] as Vector3)).normalized()
			cam.position = (c["a"] as Vector3) - to * 9.0 + Vector3.UP * 1.7 + to.cross(Vector3.UP) * 3.0
			cam.look_at((c["a"] as Vector3) + Vector3.UP * 2.5, Vector3.UP)
		"quay", "sea":
			var sb := map.streets
			var seaward := Vector3(sb._water_side.x, 0, sb._water_side.y)
			var step := Vector3(absf(seaward.z), 0, absf(seaward.x))
			var row: Array = map.graph.rooms.keys().filter(sb._on_water_line)
			row.sort()
			var at := map._cell_to_world(row[0])
			cam.position = at + Vector3.UP * 1.7 + seaward * 5.0 - step * 6.0
			cam.look_at(at + step * 30.0 + (seaward * 8.0 if view == "quay" else seaward * 45.0) + Vector3.UP * 4.0, Vector3.UP)
		"stairs":
			# Up a dungeon staircase from the floor below it.
			var flights := get_tree().get_nodes_in_group(&"stairs")
			if not flights.is_empty():
				var s := flights[0] as Node3D
				var down: Vector3 = s.get_meta(&"out")
				cam.position = s.global_position + down * 8.0 + Vector3(0, 1.7, 0) + Vector3(down.z, 0, down.x) * 0.8
				cam.look_at(s.global_position + Vector3.UP * 2.2, Vector3.UP)
		"room":
			for cell in map.graph.rooms:
				var room: MapGraph.RoomData = map.graph.rooms[cell]
				if not room.is_start and not room.is_vault:
					var c := map._cell_to_world(cell)
					var half: Vector2 = map.room_half.get(cell, Vector2(8, 8))
					cam.position = c + Vector3(-half.x + 1.5, 3.2, -half.y + 1.5)
					cam.look_at(c + Vector3(half.x, 0, half.y) * 0.4, Vector3.UP)
					break
		"prop":
			# At a doodad whose scene path contains LOOK_FOR, from the first clear side.
			var seen := false
			for node in map.find_children("*", "Node3D", true, false):
				if seen or not node.scene_file_path.contains(OS.get_environment("LOOK_FOR")):
					continue
				var at := (node as Node3D).global_position
				var own: Array[RID] = []
				for body in node.find_children("*", "CollisionObject3D", true, false):
					own.append((body as CollisionObject3D).get_rid())
				for i in 8:
					cam.position = at + Vector3(float(OS.get_environment("LOOK_BACK")) if OS.get_environment("LOOK_BACK") != "" else 5.0, 0, 0).rotated(Vector3.UP, TAU * (i + 0.5) / 8.0) + Vector3.UP * 2.6
					var ray := PhysicsRayQueryParameters3D.create(cam.position, at + Vector3.UP * 2.2)
					ray.hit_from_inside = true
					ray.exclude = own
					if cam.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
						cam.look_at(at + Vector3.UP * (1.8 if own.size() > 0 else 0.5), Vector3.UP)
						seen = true
						break
			print("PROP VIEW: ", "found" if seen else "none in this map")
		"shore":
			# Inland of a shore strip's waterline, looking out to sea.
			if map.water:
				for s in map.water.sheets:
					if not s.has("side"):
						continue
					var side: Vector2i = s["side"]
					var span: Vector2 = s["span"]
					var along := lerpf(span.x, span.y, 0.45)
					var depth := WaterBuilder._strip_depth(s, along)
					var inward := -Vector2(side)
					var shore := (Vector2(float(s["outer"]), along) if side.x != 0 else Vector2(along, float(s["outer"]))) + inward * depth
					var eye := shore + inward * 9.0 + Vector2(inward.y, inward.x) * 6.0
					cam.position = Vector3(eye.x, map.terrace_top(Vector3(eye.x, 0, eye.y)) + 2.0, eye.y)
					cam.look_at(Vector3(shore.x - inward.x * 12.0, 0.0, shore.y - inward.y * 12.0), Vector3.UP)
					break
		"edge":
			# At the organic field's edge nearest the start, looking out over it.
			if map.organic:
				var s := Vector2(map.last_player_spawn.x, map.last_player_spawn.z)
				var best := Vector2.ZERO
				var best_n := Vector2.RIGHT
				var best_d := INF
				for loop in map._terrain._field_loops:
					for i in loop.size():
						var d := loop[i].distance_to(s)
						if d < best_d and OrganicField.signed_area(loop) < 0.0:
							best_d = d
							best = loop[i]
							best_n = OrganicField.outward(loop, i)
				var eye := best - best_n * 4.0
				cam.position = Vector3(eye.x, map.terrace_top(Vector3(eye.x, 0, eye.y)) + float(OS.get_environment("CAPTURE_EYE") if OS.get_environment("CAPTURE_EYE") != "" else "2.2"), eye.y)
				cam.look_at(cam.position + Vector3(best_n.x, -float(OS.get_environment("CAPTURE_TILT") if OS.get_environment("CAPTURE_TILT") != "" else "0.35"), best_n.y), Vector3.UP)
		"fp":
			# The player's own camera, so the held weapon is in shot.
			cam.queue_free()
			cam = (get_tree().get_first_node_in_group("player") as Player).camera
		_:
			var player := get_tree().get_first_node_in_group("player") as Player
			cam.global_transform = player.camera.global_transform
	cam.make_current()
	# CAPTURE_NOON=1 holds the clock at midday, so outdoor shots aren't taken at night.
	if OS.get_environment("CAPTURE_NOON") == "1" and map.atmosphere:
		map.atmosphere.time_of_day = 0.5
	# CAPTURE_NOFOG=1 clears fog (top views of misty styles).
	if OS.get_environment("CAPTURE_NOFOG") == "1":
		if map.atmosphere:
			map.atmosphere.process_mode = Node.PROCESS_MODE_DISABLED
		var env: Environment = map.get_node("WorldEnvironment").environment
		env.fog_enabled = false
		env.volumetric_fog_enabled = false
	await get_tree().create_timer(1.0).timeout
	if view == "birds" and map.atmosphere and map.atmosphere.birds:
		# A flock sent over now, the camera turned to it as it comes close.
		var birds := map.atmosphere.birds
		birds.active = false
		birds.spawn_flock()
		await get_tree().create_timer(3.6).timeout
		var flock: Node3D = birds.get_child(birds.get_child_count() - 1)
		cam.look_at(flock.global_position, Vector3.UP)
		await get_tree().process_frame
	if view != "rarity":
		for node in get_tree().root.find_children("*", "CanvasLayer", true, false):
			(node as CanvasLayer).visible = false
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	await CaptureTiming.measure(self, out.get_file().get_basename())
	get_tree().quit()
