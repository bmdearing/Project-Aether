extends Node
## The Reality Engine's missing part: the Engine is dead in the Campaign until
## the Escapement falls at level 65, is found and is fitted.
## Run: Godot --headless --path . res://tests/quests/test_escapement.tscn
## Windowed with "-- <folder>" it also saves pictures. Exits 0 when all pass.

const STEP := 0.4
const BODY := 0.42
const LENS := Vector3(0, 1.3, -14.6)

var _checks := 0
var _failures := 0
var _hub: Node
var _cam: Camera3D
var _folder := ""

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _enter_hub() -> RealityEngine:
	if _hub:
		_hub.queue_free()
		await get_tree().process_frame
	_hub = load("res://levels/hub/Hub.tscn").instantiate()
	get_tree().root.add_child(_hub)
	get_tree().current_scene = _hub
	await get_tree().create_timer(0.8).timeout
	if _cam:
		_cam.make_current()
	return _hub.get_node("RealityEngine") as RealityEngine

func _press_e() -> void:
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().create_timer(0.2).timeout

func _menu_open() -> bool:
	return AetherStyle.menu_open(get_tree())

func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player

func _stand(at: Vector3) -> void:
	_player().global_position = at
	_player().velocity = Vector3.ZERO
	await get_tree().create_timer(0.4).timeout

func _shot(file: String, from: Vector3, to: Vector3) -> void:
	if _folder == "":
		return
	for layer in _hub.find_children("*", "CanvasLayer", true, false):
		if not layer is PlaceBanner:
			(layer as CanvasLayer).visible = false
	_player().visible = false
	_cam.global_position = from
	_cam.look_at(to)
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder.path_join(file + ".png"))

func _pickup() -> QuestItemPickup:
	for n in get_tree().get_nodes_in_group("quest_item_pickup"):
		if not n.is_queued_for_deletion():
			return n as QuestItemPickup
	return null

## Cells a player can walk to from the spawn, flooded over the platforms: cell -> floor height.
func _walkable() -> Dictionary:
	var space := (_hub as Node3D).get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = BODY
	shape.height = 1.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	query.exclude = [_player().get_rid()]
	var seen := {Vector2i(0, 15): 0.0}
	var open: Array[Vector2i] = [Vector2i(0, 15)]
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := cell + d
			if seen.has(n):
				continue
			var from := Vector3(n.x * STEP, float(seen[cell]) + 0.9, n.y * STEP)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.8, 1, [_player().get_rid()]))
			if hit.is_empty() or absf((hit.position as Vector3).y - float(seen[cell])) > 0.4:
				continue
			query.transform = Transform3D(Basis(), (hit.position as Vector3) + Vector3.UP)
			if not space.intersect_shape(query, 1).is_empty():
				continue
			seen[n] = (hit.position as Vector3).y
			open.append(n)
	return seen

func _run() -> void:
	SaveManager.slot_prefix = "user://test_escapement_%d_slot" % OS.get_process_id()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and DisplayServer.get_name() != "headless":
		_folder = args[0]
		_cam = Camera3D.new()
		_cam.fov = 75.0
		_cam.far = 2000.0
		add_child(_cam)
	Dev.enabled = false
	var id := QuestItems.ESCAPEMENT

	GameState.reset_to_defaults()
	GameState.game_started = true
	var engine := await _enter_hub()
	_check(QuestItems.engine_works() and engine.fx.is_processing(), "Fragmented Reality: the Engine runs")
	await _stand(LENS)
	await _shot("engine_running", Vector3(4.0, 1.9, -7.0), Vector3(0, 4.2, -17))
	await _press_e()
	_check(_menu_open(), "Fragmented Reality: E opens the Figments")
	get_tree().paused = false

	GameState.reset_to_defaults()
	GameState.game_started = true
	GameState.game_mode = GameState.GameMode.CAMPAIGN
	GameState.player_level = 64
	engine = await _enter_hub()
	_check(not engine.fx.is_processing(), "Campaign: the Engine stands still")
	_check(_pickup() == null, "nothing has fallen before level 65")
	await _stand(LENS)
	_check(engine.prompt_label.visible and "missing" in engine.prompt_label.text, "the prompt says a part is missing")
	await _press_e()
	_check(not _menu_open() and QuestItems.state_of(id) == "", "E does nothing to a dead Engine")
	await _shot("engine_dead", Vector3(4.0, 1.9, -7.0), Vector3(0, 4.2, -17))
	await _shot("lens_empty", Vector3(0, 2.9, -13.2), Vector3(0, 1.6, -15.8))

	var walk := _walkable()
	var spots: Array = QuestItems.ALL[id]["spots"]
	for i in spots.size():
		GameState.quest_items = {"escapement": {"state": QuestItems.LYING, "spot": i}}
		EventBus.quest_item_changed.emit(id)
		await get_tree().create_timer(0.15).timeout
		var p := _pickup()
		var near := 99.0
		var stand := Vector3.ZERO
		for c: Vector2i in walk:
			var at := Vector3(c.x * STEP, float(walk[c]), c.y * STEP)
			if at.distance_to(p.global_position) < near:
				near = at.distance_to(p.global_position)
				stand = at
		_check(near < 0.8, "spot %d %s can be walked to (nearest %.2f m)" % [i, spots[i], near])
		_check(p.global_position.y > -0.1 and p.global_position.y < 1.3, "spot %d lies on the floor (%.2f)" % [i, p.global_position.y])
		await _shot("spot_%d" % i, p.global_position + Vector3(1.6, 1.7, 1.6), p.global_position)
		await _stand(stand + Vector3.UP * 0.1)
		await _press_e()
		_check(QuestItems.state_of(id) == QuestItems.CARRIED and not _menu_open(), "spot %d: E picks it up, and opens nothing else" % i)
		get_tree().paused = false

	GameState.quest_items = {}
	EventBus.quest_item_changed.emit(id)
	GameState.player_level = 65
	EventBus.player_leveled_up.emit(65)
	await get_tree().create_timer(0.2).timeout
	var part := _pickup()
	_check(part != null, "level 65: the part falls")
	var spot := QuestItems.spot_of(id)
	EventBus.player_leveled_up.emit(66)
	_check(QuestItems.spot_of(id) == spot, "it stays where it fell")
	SaveManager.save_game()
	GameState.reset_to_defaults()
	SaveManager.load_game()
	_check(QuestItems.state_of(id) == QuestItems.LYING and QuestItems.spot_of(id) == spot, "saved and loaded, lying in the same spot")
	engine = await _enter_hub()
	part = _pickup()
	_check(part != null and Vector2(part.position.x, part.position.z).is_equal_approx(spot), "still there on coming back")
	await _stand(part.global_position + Vector3(0, 0.1, 0))
	await _press_e()
	_check(QuestItems.state_of(id) == QuestItems.CARRIED and _pickup() == null, "E picks it up")
	var bag := _hub.get_node("InventoryScreen") as InventoryScreen
	bag._refresh_pouch_title()
	_check(bag._quest_label.visible and "Escapement" in bag._quest_label.text, "the inventory names it")
	await _stand(LENS)
	_check("Fit" in engine.prompt_label.text, "the lens offers to take it")
	await _press_e()
	_check(QuestItems.engine_works() and not _menu_open(), "E fits it")
	await get_tree().create_timer(2.6).timeout
	await _shot("engine_waking", Vector3(4.0, 1.9, -7.0), Vector3(0, 4.2, -17))
	await get_tree().create_timer(2.4).timeout
	_check(engine.fx._power > 0.99, "the Engine runs")
	await _shot("lens_fitted", Vector3(0, 2.9, -13.2), Vector3(0, 1.6, -15.8))
	await _press_e()
	_check(_menu_open(), "and opens the Figments")
	get_tree().paused = false
	GameState.reset_to_defaults()
	SaveManager.load_game()
	_check(QuestItems.engine_works() and GameState.game_mode == GameState.GameMode.CAMPAIGN, "it stays fitted after a reload")
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("test_escapement_%d_" % OS.get_process_id()):
			DirAccess.remove_absolute("user://" + file)
	print("test_escapement: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)
