extends Node
## Styles with a boss landmark (JourneyBuilder): it stands clear of the boss and
## of every other clearing, on level ground, with its posts and stops placed.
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
	var styles := Array(args[0].split(",")) if args.size() > 0 else Array(MapTileset.all_ids()).filter(func(id: String) -> bool: return JourneyBuilder.wanted(MapTileset.load_style(id)))
	GameState.reset_to_defaults()
	for style: String in styles:
		var stood := 0
		for i in 3:
			var map := await _build(style, 100 + i * 101)
			var j := map.journey
			_check(j != null, "%s has a journey" % style)
			if j.back != Vector2i.ZERO:
				stood += 1
				var vault := map._cell_to_world(map.graph.vault_cell)
				var ground := j.footprint()
				_check(OrganicField._box_sdf(Vector2(vault.x, vault.z), ground) > 10.0, "%s: room before the landmark" % style)
				_check(is_equal_approx(j.landmark.position.y, vault.y), "%s: the landmark is on the boss's level" % style)
				for corner: Vector2 in [ground.position, ground.end, Vector2(ground.position.x, ground.end.y), Vector2(ground.end.x, ground.position.y)]:
					_check(map.in_field(Vector3(corner.x, 0, corner.y)), "%s: ground under the landmark's corners" % style)
			var stops := map.tileset.route_stops.size()
			_check(j.stop_count >= stops - 1, "%s: stops on the way (%d of %d)" % [style, j.stop_count, stops])
			_check(map.tileset.route_post == null or j.post_count >= 4, "%s: posts on the way (%d)" % [style, j.post_count])
			# A league site on a short way can leave room for only two.
			_check(map.tileset.route_span == null or j.span_count >= 2, "%s: spans between them (%d)" % [style, j.span_count])
			map.queue_free()
			await get_tree().process_frame
		_check(stood >= 2, "%s: the landmark mostly finds its place (%d of 3)" % [style, stood])
	print("journeys: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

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
