extends Node
## Headless checks for the Campaign world: data loads, the player lands on the
## ground, warping and the floating origin keep you on the ground, people
## move while far away and get bodies near you, caves stream in and hold you.

var _fails := 0

func _ready() -> void:
	call_deferred("_run")

func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1

func _run() -> void:
	GameState.game_started = false
	var w := get_parent() as CampaignWorld
	for i in 30:
		await get_tree().physics_frame
	_check(w.world != null, "world data loaded")
	var p := w.player
	var a := w.player_world_position()
	var g := w.world.ground_at(a.x, a.z)
	print("start ", a, " ground ", g, " player y ", p.global_position.y, " on floor ", p.is_on_floor())
	_check(absf(p.global_position.y - g) < 1.5, "player stands on the ground at the start")
	var t0 := Time.get_ticks_msec()
	w.collision.build_now(p.global_position)
	print("collision patch ms ", Time.get_ticks_msec() - t0)
	# Warp to the far east side, then push past the recentre distance.
	w.warp_to_pixel(Vector2(3200, 900))
	for i in 90:
		await get_tree().physics_frame
	a = w.player_world_position()
	g = w.world.ground_at(a.x, a.z)
	print("after warp ", a, " offset ", w.offset, " ground ", g, " y ", p.global_position.y)
	_check(absf(p.global_position.y - g) < 1.5, "player on the ground after warp")
	var target := w._walkable_near(w.player_world_position() + Vector3(1600.0, 0.0, 0.0))
	var before := w.player_world_position()
	p.global_position += Vector3(target.x - before.x, 0.0, target.z - before.z)
	p.global_position.y = w.world.ground_at(target.x, target.z) + 0.5
	for i in 20:
		await get_tree().physics_frame
	a = w.player_world_position()
	print("after shift ", a, " local ", p.global_position, " offset ", w.offset)
	_check(absf(p.global_position.x) < 1100.0 and absf(p.global_position.z) < 1100.0, "floating origin moved")
	_check(Vector2(a.x - target.x, a.z - target.z).length() < 30.0, "world position kept across the shift")
	_check(absf(p.global_position.y - w.world.ground_at(a.x, a.z)) < 1.5, "on the ground after the shift")
	await _people(w)
	await _caves(w)
	print("DONE fails=", _fails)
	get_tree().quit()

func _people(w: CampaignWorld) -> void:
	_check(w.sim.agents.size() == WorldSim.POPULATION, "people populated")
	var far: WorldSim.Agent = null
	for ag in w.sim.agents:
		if ag.body == null and ag.wait <= 0.0 and ag.goal.distance_to(ag.pos) > 50.0:
			far = ag
			break
	var from := far.pos if far else Vector3.ZERO
	# Bring one traveller near you.
	var near := w.sim.agents[0]
	near.pos = w.player_world_position() + Vector3(20.0, 0.0, 0.0)
	near.pos.y = 0.0
	for i in 120:
		await get_tree().physics_frame
	_check(far != null and far.pos.distance_to(from) > 0.5, "a far traveller walked on without a body (%.1f m)" % (far.pos.distance_to(from) if far else 0.0))
	_check(near.body != null and w.sim.body_count() >= 1, "a traveller near you has a body")
	if near.body:
		var abs_b := near.body.position + Vector3(w.offset.x, 0.0, w.offset.y)
		_check(absf(near.body.position.y - w.world.ground_at(abs_b.x, abs_b.z)) < 0.1, "its body stands on the ground")
	near.pos += Vector3(2000.0, 0.0, 0.0)
	for i in 30:
		await get_tree().physics_frame
	_check(near.body == null, "its body goes when it is far")

func _caves(w: CampaignWorld) -> void:
	var start := w.player_world_position()
	var c0 := w.streamer.cell_of(start)
	var cave: CaveSystem = null
	for r in 10:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if cave == null and maxi(absi(dx), absi(dy)) == r:
					cave = CaveSystem.plan_cell(w.world, c0 + Vector2i(dx, dy), WorldStreamer.CELL, null)
	_check(cave != null, "a cave near here")
	if cave == null:
		return
	# Stand at its mouth and let it stream in.
	var m := cave.origin + cave.mouth
	var p := w.player
	var before := w.player_world_position()
	p.global_position += Vector3(m.x - before.x, 0.0, m.z - before.z)
	p.global_position.y = w.world.ground_at(m.x, m.z) + 1.0
	var t0 := Time.get_ticks_msec()
	while w._caves.is_empty() and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().physics_frame
	print("cave streamed in after %d ms, %d loaded" % [Time.get_ticks_msec() - t0, w._caves.size()])
	_check(not w._caves.is_empty(), "the cave streamed in")
	if w._caves.is_empty():
		return
	var loaded: CaveSystem = w._caves[0]
	for c: CaveSystem in w._caves:
		if c.origin == cave.origin:
			loaded = c
	print("cave tris ", loaded.triangle_count(), " prims ", loaded.prims.size())
	# Walk in: from outside the mouth, hold forward.
	var into: Vector3 = (loaded.prims[0]["b"] as Vector3) - (loaded.prims[0]["a"] as Vector3)
	into.y = 0.0
	into = into.normalized()
	var lm := loaded.origin + loaded.mouth
	var outside := lm - into * 12.0
	before = w.player_world_position()
	p.global_position += Vector3(outside.x - before.x, 0.0, outside.z - before.z)
	p.global_position.y = w.world.ground_at(outside.x, outside.z) + 0.3
	p.velocity = Vector3.ZERO
	p.rotation.y = atan2(-into.x, -into.z)
	p.head.rotation.x = 0.0
	for i in 20:
		await get_tree().physics_frame
	Input.action_press("move_forward")
	var walked_in := false
	var t2 := Time.get_ticks_msec()
	var deepest_reached := 0.0
	while Time.get_ticks_msec() - t2 < 15000:
		await get_tree().physics_frame
		var q := w.player_world_position()
		var under := w.world.ground_at(q.x, q.z) - q.y
		deepest_reached = maxf(deepest_reached, under)
		if w.cave_at(q) != null and under > 3.0:
			walked_in = true
			break
	Input.action_release("move_forward")
	print("walked from %s, deepest under ground %.1f m, now %s" % [outside, deepest_reached, w.player_world_position()])
	_check(walked_in, "you can walk into the cave from outside")
	# Down into the deepest chamber.
	var deepest: Dictionary = loaded.prims[0]
	for prim: Dictionary in loaded.prims:
		if float(prim["fa"]) < float(deepest["fa"]):
			deepest = prim
	var floor_p := loaded.origin + (deepest["a"] as Vector3)
	floor_p.y = float(deepest["fa"]) + 1.0
	before = w.player_world_position()
	p.global_position += floor_p - before
	p.velocity = Vector3.ZERO
	for i in 90:
		await get_tree().physics_frame
	var a := w.player_world_position()
	var g := w.world.ground_at(a.x, a.z)
	print("in cave at ", a, " floor ", deepest["fa"], " ground above ", g)
	_check(w.cave_at(a) != null, "inside the cave")
	_check(absf(a.y - float(deepest["fa"])) < 2.5, "standing on the cave floor, %.0f m under the ground" % (g - a.y))
	_check(w._underground > 0.5, "daylight dims underground")
	# The hip lantern: lights, burns oil, runs dry, refills from a flask.
	GameState.lantern_lit = false
	GameState.lantern_oil = 3.0
	GameState.lantern_flasks = 1
	w.lantern.toggle()
	_check(GameState.lantern_lit and w.lantern.light.visible, "lantern lights")
	var t1 := Time.get_ticks_msec()
	while GameState.lantern_lit and Time.get_ticks_msec() - t1 < 8000:
		await get_tree().process_frame
	_check(not GameState.lantern_lit and GameState.lantern_oil == 0.0, "it burns dry and goes out")
	w.lantern.toggle()
	_check(GameState.lantern_lit and GameState.lantern_flasks == 0 and GameState.lantern_oil > HipLantern.FULL - 5.0, "lighting it empty pours in a flask")
	w.lantern.toggle()
	GameState.lantern_oil = 0.0
	w.lantern.toggle()
	_check(not GameState.lantern_lit, "no oil and no flasks: it stays dark")
