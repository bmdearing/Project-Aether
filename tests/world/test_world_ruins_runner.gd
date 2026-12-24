extends Node
## Unmarked ruins in the Campaign world: how many there are, that you can walk
## down into the crypt of every layout to its chest and out again, and that one
## spills, stays open and is saved. Never saves (game_started stays false).
## With a folder after "--" (windowed) it takes a picture of each layout instead.
## Run: Godot --headless --path . res://tests/world/test_world_ruins.tscn --quit-after 60000

var _fails := 0

func _ready() -> void:
	_run.call_deferred()

func _process(_delta: float) -> void:
	if Time.get_ticks_msec() > 150000:
		print("FAIL stalled")
		get_tree().quit(1)

func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	var w := get_parent() as CampaignWorld
	await _frames(10)
	w.wilds.enabled = false
	w.roamers.set("enabled", false)
	w.player.set_physics_process(false)
	w.player.set_process(false)

	# Every tenth cell of the world.
	var cells := Vector2i((w.world.size_m() / WorldRuins.CELL).round())
	var found: Array[Dictionary] = []
	var asked := 0
	var dry := 0
	var began := Time.get_ticks_usec()
	for i in range(0, cells.x * cells.y, 11):
		var c := Vector2i(i % cells.x - cells.x / 2, i / cells.x - cells.y / 2)
		var mid := (Vector2(c) + Vector2(0.5, 0.5)) * WorldRuins.CELL
		asked += 1
		if w.world.ground_at(mid.x, mid.y) > 1.0:
			dry += 1
		var info := w.ruins.ruin_in(c)
		if not info.is_empty():
			found.append(info)
	print("INFO %d ruins in %d cells (%d on land), about %d in the world, %.2f ms a cell" % [found.size(), asked, dry, found.size() * 11, (Time.get_ticks_usec() - began) / 1000.0 / asked])
	_check(found.size() * 11 > 300, "the world has ruins")
	var kinds := {}
	for info in found:
		if not kinds.has(info.kind):
			kinds[info.kind] = info
	_check(kinds.size() == WorldRuins.LAYOUTS.size(), "every layout turns up")
	_check(found.all(func(r: Dictionary) -> bool: return w.wilds.is_wild(r.at) and not WorldWilds.near_road(w.flora.net, r.at)), "none on a road or in a settlement")
	_check(str(WorldRuins.layout(found[0])) == str(WorldRuins.layout(found[0])), "a ruin is the same every time")

	if not OS.get_cmdline_user_args().is_empty():
		# Each layout on ground of its own.
		var seen: Array[String] = []
		for kind: String in kinds:
			for r in found:
				var style := w.world.style_at(Vector3(r.at.x, 0.0, r.at.y))
				if r.kind == kind and not style in seen:
					kinds[kind] = r
					seen.append(style)
					break
		await _pictures(w, kinds)
		get_tree().quit()
		return

	# Each layout stands, and you can get to its chest.
	var space := w.get_world_3d().direct_space_state
	print("INFO rooms ", found.reduce(func(n: Dictionary, r: Dictionary) -> Dictionary: n[r.room] = int(n.get(r.room, 0)) + 1; return n, {}))
	for kind: String in kinds:
		var info: Dictionary = kinds[kind]
		await _go(w, info)
		var chest := w.ruins.chest(info.id)
		_check(chest != null and w.set_pieces.ready_for(info.id), "%s stands (%d pieces)" % [kind, WorldRuins.layout(info).pieces.size()])
		if chest == null:
			continue
		await _walk(w, kind, info)
		var own: Array[RID] = [chest._body.get_rid(), w.player.get_rid(), w.collision.get_rid()]
		var front := chest.global_position + chest.global_basis.z * 1.3
		var q := PhysicsShapeQueryParameters3D.new()
		var man := CapsuleShape3D.new()
		man.radius = 0.35
		man.height = 1.7
		q.shape = man
		q.exclude = own
		q.transform.origin = front + Vector3.UP * 1.05
		_check(space.intersect_shape(q, 1).is_empty(), "%s: there is room to stand before the chest" % kind)

	# Finding one: nothing gives it away until the slab is moved.
	var info: Dictionary = kinds["hall"]
	w.stand_at(Vector3(info.at.x + 3000.0, 0.0, info.at.y))
	await _frames(40)
	await _go(w, info, false)
	var slab := w.ruins.crypt(info.id)
	_check(w.ruins.chest(info.id) == null and w.ruins.holes().is_empty() and not slab._prompt.visible, "shut, there is no chest, no hole and no prompt")
	w.player.global_position = slab.to_global(Vector3(0.5, 0.2, 0.5))
	await _frames(3)
	_check(slab._prompt.visible and not w.underground_at(w.player_world_position()), "standing on the slab you are asked to move it")
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(5)
	_check(slab.is_open and w.ruins.chest(info.id) != null, "E moves it")
	var chest := w.ruins.chest(info.id)
	_check(not chest.is_in_group("treasure_chest"), "its chest is not on the minimap")
	chest.open()
	await _frames(3)
	var loot := w.find_children("*", "LootPickup", false, false).size()
	_check(loot >= 3 and WorldRuins.is_looted(info.id), "it spills %d drops and is remembered" % loot)
	w.stand_at(Vector3(info.at.x + 3000.0, 0.0, info.at.y))
	await _frames(40)
	_check(w.ruins.chest(info.id) == null and not w.set_pieces.has(info.id), "it goes when you leave")
	SaveManager.slot_prefix = "user://test_ruins_slot"
	GameState.game_started = true
	SaveManager.save_game()
	GameState.world_ruins = {}
	SaveManager.load_game()
	GameState.game_started = false
	_check(WorldRuins.is_looted(info.id), "a save keeps it")
	await _go(w, info)
	_check(w.ruins.chest(info.id).is_opened(), "and it is still open when you come back")
	GameState.reset_to_defaults()
	_check(GameState.world_ruins.is_empty(), "a new character finds them all shut")
	print("DONE %d failed" % _fails)
	get_tree().quit(1 if _fails else 0)

## Holds forward from in front of the stairs to the chest, then back out.
func _walk(w: CampaignWorld, kind: String, info: Dictionary) -> void:
	var crypt := w.ruins.crypt(info.id)
	var p := w.player
	p.set_physics_process(true)
	for way: Array in [["down", Vector3(0.0, 0.5, 4.2), crypt.chest_spot(), 0.0], ["up", crypt.chest_spot() + Vector3(0.0, 0.2, 1.6), Vector3(0.0, 0.2, 5.0), PI]]:
		p.global_position = crypt.to_global(way[1])
		p.velocity = Vector3.ZERO
		await _frames(20)
		p.rotation.y = crypt.rotation.y + float(way[3])
		Input.action_press("move_forward")
		var best := INF
		for i in 420:
			await get_tree().physics_frame
			var off := crypt.to_local(p.global_position) - (way[2] as Vector3)
			best = minf(best, Vector2(off.x, off.z).length() + absf(off.y))
			if best < 1.6:
				break
		Input.action_release("move_forward")
		_check(best < 1.6, "%s (%s): you can walk %s (%.1f m short)" % [kind, info.room, way[0], best])
		if best >= 1.6:
			print("  at ", crypt.to_local(p.global_position), " yaw ", p.rotation.y - crypt.rotation.y, " touching ", range(p.get_slide_collision_count()).map(func(k: int) -> String: return "%s %s" % [(p.get_slide_collision(k).get_collider() as Node).get_path(), crypt.to_local(p.get_slide_collision(k).get_position())]))
		await _frames(3)
		if way[0] == "down":
			_check(w.underground_at(w.player_world_position()), "%s: the world knows you are underground" % kind)
	p.set_physics_process(false)
	await _frames(20)
	_check(not w.collision in p.get_collision_exceptions(), "%s: back on the world's own ground outside" % kind)

func _go(w: CampaignWorld, info: Dictionary, heave := true) -> void:
	var at: Vector2 = info.at + WorldSetPieces.turned(Vector2(3.0, 16.0), info.turn)
	w.stand_at(Vector3(at.x, w.world.ground_at(at.x, at.y) + 0.5, at.y))
	await _frames(40)
	w.set_pieces.finish()
	for i in 200:
		if w.ruins.crypt(info.id):
			break
		await _frames(2)
	if heave and w.ruins.crypt(info.id):
		w.ruins.crypt(info.id).open()
	await _frames(90)     # the walkable ground is cut on a worker

func _pictures(w: CampaignWorld, kinds: Dictionary) -> void:
	var folder := OS.get_cmdline_user_args()[0]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 20000.0
	add_child(cam)
	w.player.visible = false
	w.atmosphere.time_of_day = 0.42
	for kind: String in kinds:
		var info: Dictionary = kinds[kind]
		await _go(w, info, false)
		await get_tree().create_timer(1.5).timeout
		for shot: String in ["", "_stairs", "_room"]:
			var crypt := w.ruins.crypt(info.id)
			if shot == "":
				var eye: Vector2 = info.at + WorldSetPieces.turned(Vector2(9.0, 15.0), info.turn)
				cam.global_position = Vector3(eye.x - w.offset.x, w.world.ground_at(eye.x, eye.y) + 5.0, eye.y - w.offset.y)
				cam.look_at(Vector3(info.at.x - w.offset.x, w.world.ground_at(info.at.x, info.at.y) + 1.2, info.at.y - w.offset.y))
			elif shot == "_stairs":
				cam.global_position = crypt.to_global(Vector3(0.9, 2.1, 5.6))
				cam.look_at(crypt.to_global(Vector3(0.0, -1.2, 0.0)))
				if kinds.keys().find(kind) % 2 == 1:
					crypt.open()
					await get_tree().create_timer(3.0).timeout
			else:
				crypt.open()
				cam.global_position = crypt.to_global(Vector3(0.7, -3.7, -6.3))
				cam.look_at(crypt.to_global(Vector3(0.0, -4.5, -13.0)))
				w.player.global_position = crypt.to_global(Vector3(0.0, -5.3, -7.5))
				await get_tree().create_timer(2.5).timeout
			cam.current = true
			for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
				(layer as CanvasLayer).offset.x = 1e5
			await get_tree().create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(folder.path_join("ruin_%s%s.png" % [kind, shot]))
		print("saved ", kind, " ", info.id, " ", w.world.style_at(Vector3(info.at.x, 0.0, info.at.y)))
