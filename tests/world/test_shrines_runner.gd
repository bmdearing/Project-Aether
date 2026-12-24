extends Node
## Star shrines and their constellations in the Campaign world: all seven stand
## on level ground facing their constellation, one is found by looking at it at
## night and not by day, attuning gives its bonus and only one holds at a time,
## and it all survives a save. Never saves (game_started stays false).
## Run: Godot --headless --path . res://tests/world/test_shrines.tscn --quit-after 60000

var _fails := 0

func _ready() -> void:
	_run.call_deferred()

func _process(_delta: float) -> void:
	if Time.get_ticks_msec() > 100000:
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
	if w.get("roamers"):
		w.get("roamers").set("enabled", false)
	w.player.set_physics_process(false)
	w.player.set_process(false)
	var half := w.world.size_m() * 0.5
	_check(w.shrines.sites.size() == 7 and Constellations.ALL.size() == 7, "seven shrines for seven constellations")
	var closest := INF
	for s in w.shrines.sites:
		var c := w.shrines.place(s)
		var info: Dictionary = Constellations.ALL[s.id]
		var dir := Constellations.direction(s.id)
		var front := WorldSetPieces.turned(Vector2(0, 1), s.turn)
		_check(WorldWilds.level_ground(w.world, c, 9.0, 1.7) and front.dot(Vector2(dir.x, dir.z).normalized()) < -0.99, "%s: level ground, and its ring looks at its stars" % s.id)
		_check(info.stars.size() <= Constellations.MAX_STARS and info.links.size() <= Constellations.MAX_LINKS and not "\n".join(Constellations.bonus_lines(s.id)).contains("_"), "%s: fits the shader, bonus reads \"%s\"" % [s.id, ", ".join(Constellations.bonus_lines(s.id))])
		for o in w.shrines.sites:
			if o.id != s.id:
				for a: Vector3 in info.stars:
					for b: Vector3 in Constellations.ALL[o.id].stars:
						closest = minf(closest, rad_to_deg(Constellations.star_direction(dir, a).angle_to(Constellations.star_direction(Constellations.direction(o.id), b))))
	_check(closest > 5.0, "constellations keep apart (nearest stars %.1f degrees)" % closest)

	# The nearest one, by day.
	var s: Dictionary = w.shrines.sites[0]
	var id := str(s.id)
	var at := w.shrines.place(s)
	var stand := at + WorldSetPieces.turned(Vector2(0, 2.4), s.turn)
	w.stand_at(Vector3(stand.x, w.world.ground_at(stand.x, stand.y) + 0.6, stand.y))
	w.atmosphere.time_of_day = 0.5
	await _frames(40)
	w.set_pieces.finish()
	var shrine := w.shrines.shrine(id)
	_check(shrine != null and w.set_pieces.ready_for("shrine:" + id) and WorldShrines.is_known(id), "it stands, and you have been there")
	if shrine == null:
		get_tree().quit(1)
		return
	_look(w, id)
	await _frames(150)
	_check(not Constellations.is_found(id) and shrine.prompt_text(false).contains("wait for night"), "nothing to find by day")
	shrine.use()
	for i in 400:
		await _frames(1)
		if w.atmosphere.is_night() and not shrine._waiting:
			break
	_check(w.atmosphere.is_night(), "E waits for night")
	_look(w, id, 25.0)
	await _frames(150)
	_check(not Constellations.is_found(id) and not Constellations.attune(id), "looking elsewhere finds nothing, and it can't be attuned yet")
	_look(w, id)
	for i in 600:
		await _frames(1)
		if Constellations.is_found(id):
			break
		if i == 60:
			var cam := w.player.camera
			print("INFO after a second: night %s, %.1f m away, %.1f degrees off, looked %.2f" % [w.atmosphere.is_night(), shrine.global_position.distance_to(w.player.global_position), rad_to_deg((-cam.global_basis.z).angle_to(Constellations.direction(id))), shrine._looked])
	_check(Constellations.is_found(id) and Constellations.drawing.is_empty(), "looking at it finds it")

	# Walking up to the slab over the steps.
	var from := at + WorldSetPieces.turned(Vector2(1.3, 9.0), s.turn)
	w.player.global_position = Vector3(from.x - w.offset.x, w.world.ground_at(from.x, from.y) + 0.2, from.y - w.offset.y)
	w.player.velocity = Vector3.ZERO
	w.player.rotation.y = deg_to_rad(s.turn)
	w.player.set_physics_process(true)
	Input.action_press("move_forward")
	for i in 300:
		await _frames(1)
		if shrine.to_local(w.player.global_position).z < 1.6:
			break
	Input.action_release("move_forward")
	w.player.set_physics_process(false)
	var stood := shrine.to_local(w.player.global_position)
	_check(stood.z < 1.7 and stood.y > 0.35, "you can walk up to the slab (%.1f m off, %.2f m up)" % [stood.z, stood.y])

	# Attuning.
	var sheet := w.player.stat_sheet
	var speed := sheet.get_misc_bonus("move_speed")
	shrine.use()
	_check(Constellations.attuned() == id and is_equal_approx(sheet.get_misc_bonus("move_speed"), speed + 10.0), "attuned to the Hound: 10% faster")
	var rows := StatSources.collect(w.player)
	_check(rows.any(func(r: Dictionary) -> bool: return r.key == "move_speed" and r.sources.any(func(q: Array) -> bool: return str(q[0]).contains("The Hound"))), "the character screen says where it comes from")
	var rarity: float = Loot.multipliers()["rarity"]
	Constellations.find("lantern")
	Constellations.attune("lantern")
	_check(is_equal_approx(sheet.get_misc_bonus("move_speed"), speed) and is_equal_approx(Loot.multipliers()["rarity"], rarity + 0.2), "the Lantern takes its place: 20% more Item Rarity")
	for other: String in Constellations.ALL:
		Constellations.find(other)
		Constellations.attune(other)
		var bonus: Dictionary = Constellations.ALL[other].bonus
		_check(bonus.keys().all(func(k: String) -> bool: return sheet.slate_misc_bonus.get(k, 0.0) >= bonus[k]), "%s reaches the stat sheet" % other)

	# Saved, and gone with a new character.
	var saved: Variant = JSON.parse_string(JSON.stringify({"f": GameState.constellations_found, "a": GameState.attuned_constellation}))
	_check(saved.f.size() == 7 and Constellations.ALL.has(saved.a), "plain data to save")
	SaveManager.slot_prefix = "user://test_shrines_slot"
	GameState.game_started = true
	SaveManager.save_game()
	GameState.constellations_found = []
	GameState.attuned_constellation = ""
	SaveManager.load_game()
	_check(GameState.constellations_found.size() == 7 and GameState.attuned_constellation == saved.a, "a save keeps them")
	GameState.game_started = false
	GameState.reset_to_defaults()
	_check(GameState.constellations_found.is_empty() and Constellations.attuned() == "", "a new character has none")
	print("DONE %d failed" % _fails)
	get_tree().quit(1 if _fails else 0)

func _look(w: CampaignWorld, id: String, off := 0.0) -> void:
	# The sway would turn the camera back every frame.
	for n in w.player.find_children("*", "", true, false):
		if n is CameraSway:
			n.set_process(false)
	var cam := w.player.camera
	cam.look_at(cam.global_position + Constellations.direction(id).rotated(Vector3.UP, deg_to_rad(off)))
