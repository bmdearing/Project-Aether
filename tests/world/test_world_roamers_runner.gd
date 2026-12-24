extends Node
## Wandering packs (WorldRoamers) in the Campaign world: they arrive out of
## sight and on the ground, one comes near, killed ones are replaced for good
## XP and loot, and none come in a town or while creatures are off.
## Never saves (game_started stays false). Prints how fast a player who stands
## still and kills what comes gets fights.
## Run: Godot --headless --path . res://tests/world/test_world_roamers.tscn --quit-after 60000
## Just outside Trevinstir, where a new character starts.

var _fails := 0
var _w: CampaignWorld

func _ready() -> void:
	_run.call_deferred()

func _process(_delta: float) -> void:
	if Time.get_ticks_msec() > 110000:
		print("FAIL stalled")
		get_tree().quit(1)

func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1

func _frames(n: int) -> void:
	for i in n:
		_w.player.health.max_health = 1.0e9
		_w.player.health.current_health = 1.0e9
		await get_tree().physics_frame

## The nearest open, level ground outside a town.
func _out_of_town(town: TownGround) -> Vector3:
	for ring in 60:
		for i in 24:
			var p := town.centre + Vector2.from_angle(TAU * i / 24.0) * (200.0 + ring * 50.0)
			if _w.roamers.open_country(p) and WorldWilds.level_ground(_w.world, p, 6.0, 4.0) and not _w.wilds.row_at(p).is_empty():
				return Vector3(p.x, 0.0, p.y)
	return Vector3.ZERO

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	_w = get_parent() as CampaignWorld
	await _frames(20)
	_w.player.set_physics_process(false)
	var r := _w.roamers
	var here := _out_of_town(_w.world.town_of(WorldTowns.PORTAL_TOWN))
	here.y = _w.world.ground_at(here.x, here.z) + 0.3
	_w.stand_at(here)
	_check(r.open_country(Vector2(here.x, here.z)), "open country here")
	print("INFO Area Level %d, %.0f m from town, %s" % [_w.area_level_at(Vector2(here.x, here.z)), r.wilds._delta(_w.world.town_of(WorldTowns.PORTAL_TOWN).centre, Vector2(here.x, here.z)).length(), r.wilds.row_at(Vector2(here.x, here.z))])
	var step := 1.0 / Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second *= 4
	Engine.max_physics_steps_per_frame = 32
	Engine.time_scale = 4.0
	if "travel" in OS.get_cmdline_user_args():
		await _travel(Vector2(here.x, here.z), step)
		return
	var seconds := 0.0
	var arrived := {}
	var kills := 0
	var first := -1.0
	var hidden := true
	var grounded := true
	var most := 0
	var kinds := {}
	while seconds < 150.0:
		await _frames(1)
		seconds += step
		most = maxi(most, r.packs.size())
		for b in r.packs:
			if not arrived.has(b):
				arrived[b] = true
				for p in b.posts:
					kinds[p.unit] = int(kinds.get(p.unit, 0)) + 1
				var d := r.wilds._delta(Vector2(here.x, here.z), b.centre).length()
				hidden = hidden and d >= WorldRoamers.OFFROAD_UNSEEN.x - 1.0
			for foe in b.living():
				var g := _w.world.ground_at(foe.global_position.x + _w.offset.x, foe.global_position.z + _w.offset.y)
				grounded = grounded and absf(foe.global_position.y - g) < 1.5
				if foe.global_position.distance_to(_w.player.global_position) < 20.0:
					if first < 0.0:
						first = seconds
					foe.health.apply_damage(1.0e12)
					kills += 1
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second /= 4
	print("INFO 150 s standing still: %d packs, %d kills, first at %.0f s, level %d, %.0f XP, %s" % [arrived.size(), kills, first, GameState.player_level, GameState.player_xp, kinds])
	_check(arrived.size() >= 5 and hidden, "packs keep arriving, never close by")
	_check(most <= WorldRoamers.MAX_PACKS and grounded, "no more than %d at once, on the ground" % WorldRoamers.MAX_PACKS)
	_check(kills >= 8 and first < 60.0, "and they come to you")
	_check(GameState.player_level > 1 or GameState.player_xp > 0.0, "kills give XP")
	_check(GameState.world_wilds.keys().all(func(k: String) -> bool: return not k.begins_with("roam")), "nothing about them is saved")
	var drop := (load("res://entities/pickups/gold_pickup/GoldPickup.tscn") as PackedScene).instantiate() as GoldPickup
	drop.amount = 1
	_w.add_child(drop)
	drop.global_position = _w.player.global_position + Vector3(400, 0, 0)
	await _frames(40)
	_check(not is_instance_valid(drop), "loot left far behind goes")
	_w.wilds.enabled = false
	await _frames(5)
	_check(r.packs.is_empty(), "with creatures off there are none")
	_w.wilds.enabled = true
	_check(not r.open_country(_w.world.town_of(WorldTowns.PORTAL_TOWN).centre), "a built town is not open country")
	var stop: WorldRail.Stop = _w.rail.stops[0]
	_check(not r.open_country(Vector2(stop.at.x, stop.at.z)), "nor is a station")
	print("DONE fails=", _fails)
	get_tree().quit(1 if _fails > 0 else 0)

## -- travel: walk an unobstructed simulated route, recording distinct packs
## that actually get close, including those the player leaves alive.
func _travel(start: Vector2, step: float) -> void:
	var r := _w.roamers
	var direction := Vector2.ZERO
	var origin := start
	for i in 512:
		start = origin + Vector2.from_angle(i * 2.4) * (100 + 4 * i)
		var candidate := Vector2.from_angle(i * TAU / 32)
		var clear := true
		for j in 25:
			var p := start + candidate * j * 20.0
			if WorldWilds.near_road(_w.flora.net, p) or not r.open_country(p) or not WorldWilds.level_ground(_w.world, p, 2, 5):
				clear = false
				break
		if clear:
			direction = candidate
			break
	_check(direction != Vector2.ZERO, "found 480 m of open backcountry")
	if direction == Vector2.ZERO:
		get_tree().quit(1)
		return
	_w.stand_at(Vector3(start.x, _w.world.ground_at(start.x, start.y) + 0.3, start.y))
	var velocity := Vector3(direction.x, 0, direction.y) * 8
	_w.player.camera.look_at(_w.player.camera.global_position + velocity)
	var passed := {}
	var seen := {}
	var seconds := 0.0
	while seconds < 60.0:
		var pos := start + direction * seconds * 8
		_w.player.global_position = Vector3(pos.x - _w.offset.x, _w.world.ground_at(pos.x, pos.y) + 0.3, pos.y - _w.offset.y)
		_w.player.velocity = velocity
		await _frames(1)
		seconds += step
		for b in r.packs:
			seen[b] = true
			for foe in b.living():
				if foe.global_position.distance_to(_w.player.global_position) < 25.0:
					passed[b] = true
	print("INFO moving 480 m: ", seen.size(), " packs spawned, ", passed.size(), " within 25 m")
	_check(passed.size() >= 2, "multiple packs reach a moving player")
	get_tree().quit(1 if _fails else 0)
