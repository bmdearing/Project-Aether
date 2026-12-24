extends Node
## Styles with a boss landmark (JourneyBuilder): it stands clear of the boss and
## of every other clearing, on level ground, with its posts and stops placed.
## Styles of built rooms (InteriorBuilder): the piece fits the boss's room, the
## floor strip reaches it and most rooms get a scene.
## Run: Godot --headless --path . res://tests/maps/test_journeys.tscn --quit-after 60000 -- [style,style...]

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
	var styles := Array(args[0].split(",")) if args.size() > 0 else Array(MapTileset.all_ids()).filter(func(id: String) -> bool: return JourneyBuilder.wanted(MapTileset.load_style(id)) or InteriorBuilder.wanted(MapTileset.load_style(id)))
	GameState.reset_to_defaults()
	for style: String in styles:
		var stood := 0
		for i in 3:
			var map := await _build(style, 100 + i * 101)
			if map.interior:
				_check_rooms(map, style)
				stood += 1
				map.queue_free()
				await get_tree().process_frame
				continue
			var j := map.journey
			_check(j != null, "%s has a journey" % style)
			if j.back != Vector2i.ZERO:
				stood += 1
				var vault := map._cell_to_world(map.graph.vault_cell)
				var ground := j.footprint()
				_check(OrganicField._box_sdf(Vector2(vault.x, vault.z), ground) > 10.0, "%s: room before the landmark" % style)
				_check(is_equal_approx(j.landmark.position.y, vault.y), "%s: the landmark is on the boss's level" % style)
				if map.organic.cave:
					ground = ground.grow(-1.0)  # uneven rock may close round its edges
				for corner: Vector2 in [ground.position, ground.end, Vector2(ground.position.x, ground.end.y), Vector2(ground.end.x, ground.position.y)]:
					_check(map.in_field(Vector3(corner.x, 0, corner.y)), "%s: ground under the landmark's corners" % style)
			var stops := map.tileset.route_stops.size()
			_check(j.stop_count >= stops - 1, "%s: stops on the way (%d of %d)" % [style, j.stop_count, stops])
			_check(map.tileset.way_strip == null or j.strip_count >= 15, "%s: a strip leads there (%d)" % [style, j.strip_count])
			_check(map.tileset.route_post == null or j.post_count >= 4, "%s: posts on the way (%d)" % [style, j.post_count])
			# A league site on a short way can leave room for only two.
			_check(map.tileset.route_span == null or j.span_count >= 2, "%s: spans between them (%d)" % [style, j.span_count])
			map.queue_free()
			await get_tree().process_frame
		_check(stood >= 2, "%s: the landmark mostly finds its place (%d of 3)" % [style, stood])
	print("journeys: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _check_rooms(map: GeneratedMap, style: String) -> void:
	var cell := map.graph.vault_cell
	var middle := map._cell_to_world(cell)
	var piece := map.interior.piece
	_check(piece != null, "%s: something fills the back of the boss's room" % style)
	var half: Vector2 = map.room_half[cell]
	var box := piece.transform * map._dresser._local_bounds(piece)
	var room := AABB(middle + Vector3(-half.x, -1.0, -half.y), Vector3(half.x * 2.0, map._wall_height_of(cell) + 1.0, half.y * 2.0))
	_check(room.encloses(box.grow(-0.1)), "%s: it fits the room (%s in %s)" % [style, box, room])
	var front := piece.global_basis.z
	var gap := absf((middle - (box.get_center() + front * (box.size * front.abs()).length() / 2.0)).dot(front))
	_check(gap > 3.5, "%s: room to fight before it (%.1f m from the middle)" % [style, gap])
	_check(map.tileset.way_strip == null or map.interior.strip_count >= 8, "%s: a strip leads there (%d)" % [style, map.interior.strip_count])
	var rooms := map.graph.rooms.size() - 1
	_check(map._dresser.sets.size() * 2 >= rooms, "%s: scenes in the rooms (%d in %d)" % [style, map._dresser.sets.size(), rooms])

func _build(style: String, map_seed: int) -> GeneratedMap:
	var figment := FigmentRoller.roll(1)
	figment.tileset_id = style
	GameState.active_map = figment
	GameState.portal_map_state = {}
	seed(map_seed)
	var map: GeneratedMap = load("res://levels/generated_map/GeneratedMap.tscn").instantiate()
	add_child(map)
	await get_tree().create_timer(0.5).timeout
	return map
