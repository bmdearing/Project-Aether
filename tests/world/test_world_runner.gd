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
	_pads(w.world)
	await _water(w)
	await _holdings(w)
	await _people(w)
	await _caves(w)
	await _flora(w)
	await _roads(w)
	await _town(w)
	print("DONE fails=", _fails)
	get_tree().quit()

func _pads(d: WorldData) -> void:
	var worst := 0.0
	var steep := 0.0
	for i in d.yards:
		var pad := d.pads[i]
		for k in 16:
			var dir := Vector2.from_angle(TAU * k / 16.0)
			var p := Vector2(pad.x, pad.y) + dir * (pad.z - 0.5)
			worst = maxf(worst, absf(d.ground_at(p.x, p.y) - d.pad_heights[i]))
			var q := Vector2(pad.x, pad.y) + dir * (pad.z + pad.w + 0.5)
			worst = maxf(worst, absf(d.ground_at(q.x, q.y) - d.raw_ground_at(q.x, q.y)))
			for f: float in [0.25, 0.5, 0.75]:
				var e := Vector2(pad.x, pad.y) + dir * (pad.z + pad.w * f)
				steep = maxf(steep, absf(d.ground_at(e.x + dir.x, e.y + dir.y) - d.ground_at(e.x - dir.x, e.y - dir.y)) * 0.5)
	print("pads ", d.pads.size(), " steepest easing ", steep)
	_check(d.pads.size() > 50 and worst < 0.05, "Holdings stand on level ground that eases into the land (%.3f m off)" % worst)

## Rivers run unbroken: no river pixel is without real depth in or right beside it.
func _water(w: CampaignWorld) -> void:
	var d := w.world
	var seen := 0
	var dry := 0
	var ford := Vector3.INF
	for y in range(100, d.height - 100, 3):
		for x in range(0, d.width, 3):
			if d.surface.get_pixel(x, y).a < 0.75:
				continue
			var p := d.from_pixel(Vector2(x + 0.5, y + 0.5))
			var deep := d.water_at(p.x, p.z) - d.ground_at(p.x, p.z)
			seen += 1
			var best := deep
			for k in 8:
				var q := p + Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 8.0) * d.mpp
				best = maxf(best, d.water_at(q.x, q.z) - d.ground_at(q.x, q.z))
			dry += 1 if best < 0.4 else 0
			if ford == Vector3.INF and deep > 0.7 and deep < 1.1:
				ford = p
	_check(seen > 200 and dry < seen * 0.02, "rivers hold water (%d of %d spots dry)" % [dry, seen])
	await _stand(w, ford)
	var at := w.player_world_position()
	w.player.global_position += Vector3(ford.x - at.x, 0.0, ford.z - at.z)
	w.player.global_position.y = d.ground_at(ford.x, ford.z) + 0.1
	for i in 20:
		await get_tree().physics_frame
	var here := w.player.global_position
	_check(not is_nan(w.surface_at(here)) and WaterBuilder.wading_factor(here) < 0.9, "wading slows you (x%.2f)" % WaterBuilder.wading_factor(here))
	_check(WaterBuilder.wading_factor(here + Vector3.UP * 5.0) == 1.0, "a bridge over it does not")

func _holdings(w: CampaignWorld) -> void:
	var net := WorldRoadNet.get_net(w.world)
	var inside := 0
	var lost := 0
	for site in w.holdings.sites:
		for s in net.segments:
			var from := w.holdings._delta(site.at, Vector2(s.x, s.y))
			var along := Vector2(s.z, s.w)
			if from.length() > 120.0 + along.length():
				continue
			if Geometry2D.get_closest_point_to_segment(Vector2.ZERO, from, from + along).length() < WorldRoadNet.GATE - 0.1:
				inside += 1
			# The ground shader finds a road the same way: every piece must show.
			for k in 5:
				var p := Vector2(s.x, s.y) + along * (k / 4.0)
				if w.holdings._delta(site.at, p).length() < 60.0 and net.distance_at(p.x, p.y) > WorldRoadNet.HALF_WIDTH:
					lost += 1
	_check(w.holdings.sites.size() > 30 and inside == 0, "no road runs into a Holding's buildings (%d do)" % inside)
	# Where three roads run together, a spot or two can miss both index slots.
	_check(lost <= 6, "the roads round the yards are drawn (%d spots missing)" % lost)
	var site: Dictionary = w.holdings.sites[0]
	await _stand(w, Vector3(site.at.x, 0.0, site.at.y))
	var at := w.player_world_position()
	var off := w.holdings._delta(site.at, Vector2(at.x, at.z))
	_check(off.length() > WorldHoldings.YARD and absf(off.angle_to(site.dir)) < 0.2, "a warp to a Holding stops before its front (%.0f m out)" % off.length())
	var root := w.holdings.built(site.id)
	_check(root != null and root.get_child_count() == 1, "a Holding stands at its first grade")
	NodeLedger.set_grade(site.id, 3)
	for i in 240:
		await get_tree().physics_frame
	_check(root.get_child_count() == 3, "raising its grade adds the other layers")
	var top := root.global_position + Vector3.UP * 40.0
	var hits := 0
	for i in 100:
		var p := top + Vector3((i % 10) * 4.0 - 18.0, 0.0, (i / 10) * 4.0 - 18.0)
		var hit := w.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 80.0))
		if not hit.is_empty() and hit.position.y > root.global_position.y + 0.3:
			hits += 1
	_check(hits > 10, "its buildings are solid (%d of 100 rays stop on them)" % hits)
	GameState.node_ledger.erase(site.id)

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
	_check(w._caves.is_empty() and w.streamer.providers.is_empty(), "no caves load in the open world")

## Stands you on `abs_p` with everything around it built.
func _stand(w: CampaignWorld, abs_p: Vector3) -> void:
	w.warp_to_pixel(w.world.to_pixel(abs_p))
	for i in 60:
		await get_tree().physics_frame

func _roads(w: CampaignWorld) -> void:
	var net := WorldRoadNet.get_net(w.world)
	_check(net.segments.size() > 1000 and net.bridges.size() > 10, "roads baked (%d pieces, %d bridges)" % [net.segments.size(), net.bridges.size()])
	var s := net.segments[100]
	_check(net.distance_at(s.x + s.z * 0.5, s.y + s.w * 0.5) < 0.01, "a road is found where it lies")
	# Every deck climbs gently and clears the water.
	var steep := 0.0
	var low := INF
	var hang := 0.0
	for b in net.bridges:
		var d := b.joints as PackedVector3Array
		for i in d.size() - 1:
			steep = maxf(steep, absf(d[i + 1].y - d[i].y) / Vector2(d[i + 1].x - d[i].x, d[i + 1].z - d[i].z).length())
		for i in range(3, d.size() - 3):
			if w.world.water_at(d[i].x, d[i].z) > w.world.ground_at(d[i].x, d[i].z):
				low = minf(low, d[i].y - w.world.water_at(d[i].x, d[i].z))
		for e: Vector3 in [d[0], d[d.size() - 1]]:
			hang = maxf(hang, e.y - maxf(w.world.ground_at(e.x, e.z), w.world.water_at(e.x, e.z)))
	var buried := 0.0
	for b in net.bridges:
		var d := b.joints as PackedVector3Array
		for i in d.size() - 1:
			var side := Vector3(d[1].x - d[0].x, 0.0, d[1].z - d[0].z).normalized().cross(Vector3.UP)
			for k in 8:
				for edge: float in [-3.5, 0.0, 3.5]:
					var q := d[i].lerp(d[i + 1], k / 8.0) + side * edge
					buried = maxf(buried, w.world.ground_at(q.x, q.z) - q.y)
	print("deepest ground over a deck %.2f" % buried)
	_check(buried < 0.15, "no bank buries a deck")
	var closest := INF
	for i in net.bridges.size():
		for k in i:
			var p := net.bridges[i]
			var q := net.bridges[k]
			var near := Geometry2D.get_closest_points_between_segments(p.start, p.finish, q.start, q.finish)
			closest = minf(closest, near[0].distance_to(near[1]))
	print("closest two bridges %.0f m" % closest)
	_check(closest > WorldRoadNet.LEAD_IN, "no two bridges run into each other")
	var waded := 0.0
	for piece in net.segments:
		var n := ceili(Vector2(piece.z, piece.w).length() / 4.0)
		for k in n + 1:
			var p := Vector2(piece.x, piece.y) + Vector2(piece.z, piece.w) * k / n
			var depth := w.world.water_at(p.x, p.y) - w.world.ground_at(p.x, p.y)
			if depth > waded and not net.bridges.any(func(b: Dictionary) -> bool:
					var from := p + net._wrapped((b.start as Vector2) - p)
					return WorldRoadNet._to_line(p, from, from + (b.finish as Vector2) - (b.start as Vector2)) < 3.0):
				waded = depth
	print("deepest water on a road %.2f" % waded)
	_check(waded < 0.5, "no road runs through water without a bridge")
	print("steepest deck %.2f, lowest over water %.2f, highest end %.2f" % [steep, low, hang])
	_check(steep < 0.45 and low > 0.8 and hang < 0.6, "decks are walkable, clear the water and meet the banks")
	# Walk over the longest river bridge.
	var best: Dictionary = {}
	var deepest := 0.0
	for b in net.bridges:
		var m: Vector2 = (b.a + b.b) * 0.5
		var deep := w.world.water_at(m.x, m.y) - w.world.ground_at(m.x, m.y)
		if WorldBridges.kind_of(b) == "stone" and b.start.distance_to(b.finish) < 260.0 and deep > deepest:
			deepest = deep
			best = b
	print("crossing %.1f m of water" % deepest)
	var length: float = best.start.distance_to(best.finish)
	var along: Vector2 = (best.finish as Vector2 - best.start).normalized()
	var start: Vector2 = best.start - along * 5.0
	await _stand(w, Vector3(start.x, 0.0, start.y))
	var p := w.player
	var at := w.player_world_position()
	p.global_position += Vector3(start.x - at.x, 0.0, start.y - at.z)
	p.global_position.y = w.world.ground_at(start.x, start.y) + 1.0
	p.rotation.y = atan2(-along.x, -along.y)
	Input.action_press("move_forward")
	Engine.time_scale = 4.0
	var gone := 0.0
	var over_water := false
	for i in 1500:
		await get_tree().physics_frame
		var q := w.player_world_position()
		gone = (Vector2(q.x, q.z) - best.start).dot(along)
		if w.world.water_at(q.x, q.z) - w.world.ground_at(q.x, q.z) > 0.5 and q.y > w.world.water_at(q.x, q.z):
			over_water = true
		if gone > length + 4.0:
			break
	Engine.time_scale = 1.0
	Input.action_release("move_forward")
	print("walked %.0f of %.0f m of bridge" % [gone, length])
	_check(gone > length + 2.0 and over_water, "you can walk a bridge from bank to bank over the river")

func _flora(w: CampaignWorld) -> void:
	var abs_p := w.player_world_position()
	var solid := 0
	var on_road := 0
	var chunks: Dictionary = w.flora._rings[0].chunks
	for c: WorldFlora.Chunk in chunks.values():
		if c.body:
			solid += 1
		for s: Array in c.solids:
			var q: Vector3 = c.origin + s[0]
			if WorldRoadNet.get_net(w.world).distance_at(q.x, q.z) < WorldRoadNet.HALF_WIDTH + 1.0:
				on_road += 1
	print("flora chunks %d, solid %d at %s" % [chunks.size(), solid, abs_p])
	_check(chunks.size() > 50 and on_road == 0, "woods stream in and none stand on a road (%d do)" % on_road)
	var one := WorldFlora.Chunk.new()
	var two := WorldFlora.Chunk.new()
	one.origin = (chunks.values()[0] as WorldFlora.Chunk).origin
	two.origin = one.origin
	w.flora._plan_trees(one)
	w.flora._plan_trees(two)
	_check(one.groups == two.groups, "a chunk grows back the same")

## A town: a warp to it lands in the courtyard, on paving, with the houses round it up.
func _town(w: CampaignWorld) -> void:
	var town := w.world.town_of(WorldTowns.PORTAL_TOWN)
	var middle := Vector3(town.centre.x, 0.0, town.centre.y)
	await _stand(w, middle)
	for i in 60:
		await get_tree().physics_frame
	var at := w.player_world_position()
	_check(Vector2(at.x - middle.x, at.z - middle.z).length() < 34.0, "a warp to a town lands in its courtyard")
	_check(w.player.is_on_floor() and absf(at.y - w.world.ground_at(at.x, at.z)) < 0.3, "the paving holds you where the ground says it is")
	_check(w.towns.standing(town.id) > 100, "the houses near the courtyard stand on arrival")
	_check(w.towns.standing(town.id) < town.pieces.size() * 0.6, "the far side of town is only drawn (%d of %d stand)" % [w.towns.standing(town.id), town.pieces.size()])
	var off := 0
	for p: Dictionary in town.pieces:
		if str(p.model).begins_with("buildings/tv_row") and absf(w.world.ground_at(p.x, p.z) - p.y) > 0.6:
			off += 1
	_check(off == 0, "every terrace stands level with its ground (%d don't)" % off)
	# A pier's deck, out over the sea.
	var deck: Dictionary = town.pieces.filter(func(p: Dictionary) -> bool: return p.model == "buildings/tv_pier")[3]
	w.player.global_position += Vector3(deck.x, deck.y + 0.5, deck.z) - w.player_world_position()
	w.towns.update(Vector3(deck.x, deck.y, deck.z), true)     # nobody walks this far in a frame
	for i in 90:
		await get_tree().physics_frame
	at = w.player_world_position()
	_check(w.player.is_on_floor() and absf(at.y - deck.y) < 0.3 and w.world.water_at(at.x, at.z) - w.world.ground_at(at.x, at.z) > 1.5, "you can stand on a pier over deep water")
	var row := town.paved(town.centre.x - town.origin.x, town.centre.y - town.origin.y)
	_check(row > 0.0 and w.world.town_at(middle.x, middle.z) == town, "the courtyard is paved and known as town")
