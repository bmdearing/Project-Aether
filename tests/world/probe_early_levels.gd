extends Node
## How long levels 1-20 take in the open world: at one spot in each early region,
## a player of the region's level stands still, and whatever comes near dies after
## `KILL_TIME` seconds. A floor: ranges, quest areas and sites walked to come on top.
## Also checks the start, the map tip and the guide.
## Run: Godot --headless --path . res://tests/world/probe_early_levels.tscn --quit-after 60000 [-- <region index>]

const KILL_TIME := 2.0
const SECONDS := 150.0
var _w: CampaignWorld
var _fails := 0

func _ready() -> void:
	_run.call_deferred()

func _process(_delta: float) -> void:
	if Time.get_ticks_msec() > 170000:
		print("FAIL stalled")
		get_tree().quit(1)

func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1

func _spot(from: Vector2) -> Vector2:
	for i in 4000:
		var p := from + Vector2.from_angle(i * 2.4) * (60.0 + i * 1.5)
		if _w.roamers.open_country(p) and WorldWilds.level_ground(_w.world, p, 6.0, 4.0) and not _w.wilds.row_at(p).is_empty():
			return p
	return Vector2.ZERO

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	_w = get_parent() as CampaignWorld
	_w.stand_at(_w._start_spot())  # the scene itself may have opened at a save's spot
	for i in 20:
		await get_tree().physics_frame
	var which := int(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 0
	var region := _w.guide.regions[which]
	var level := WorldRegions.level_of(region)
	var here := _w.player_world_position()
	if which == 0:
		var town := _w.world.town_at(here.x, here.z)
		_check(town != null and town.id == WorldTowns.PORTAL_TOWN, "a new character starts in Trevinstir")
		_check(_w.wilds._delta(town.centre, Vector2(here.x, here.z)).distance_to(town.arrive) < 1.0, "in its courtyard, at %s" % _w.wilds._delta(town.centre, Vector2(here.x, here.z)))
		_check(_w.area_level_at(Vector2(here.x, here.z)) == 1, "at Area Level 1")
		_check(_w.wilds._starters.size() == WorldWilds.STARTERS.size(), "easy first fights stand outside: %s" % [_w.wilds._starters.map(func(s: Dictionary) -> String: return "%s %d m" % [s.group, (s.at as Vector2).distance_to(Vector2(here.x, here.z))])])
		var names := []
		for l in range(1, 66):
			var r := _w.guide.region_for(l)
			if l == 1 or r != _w.guide.region_for(l - 1):
				names.append("%d %s (%d)" % [l, r.name, WorldRegions.level_of(r)])
		print("INFO guide: ", names)
		var map := get_tree().get_first_node_in_group("map_screen") as WorldMapScreen
		map.open()
		_check(map._tip.visible and map._tip._how.visible and "Wytchlands" in map._tip._where.text, "the map says how to travel, and where suits level 1")
		map.warp(_w.player_pixel() + Vector2(60, 0))
		await get_tree().create_timer(1.2).timeout
		map.open()
		_check(not map._tip._how.visible and map._tip._where.visible, "once travelled, only the region to go to")
		map.close()
	_w.player.set_physics_process(false)
	var home := Vector2.ZERO
	var best := INF
	for n in _w.places.nodes.nodes:
		if str(n.get("region", "")) == str(region.id):
			var at := Vector2(n.x, n.z) - _w.world.size_m() * 0.5
			var d := _w.wilds._delta(Vector2(here.x, here.z), at).length()
			var p := _spot(at) if d < best else Vector2.ZERO
			if p != Vector2.ZERO:
				best = d
				home = p
	_w.stand_at(Vector3(home.x, _w.world.ground_at(home.x, home.y) + 0.3, home.y))
	GameState.player_level = level
	var earned := _w.player.experience
	earned.level = level
	earned.xp = 0.0
	var step := 1.0 / Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second *= 4
	Engine.max_physics_steps_per_frame = 32
	Engine.time_scale = 4.0
	var seconds := 0.0
	var busy := 0.0
	var kills := 0
	var xp := 0.0
	var need := earned.xp_to_next_level()
	while seconds < SECONDS:
		_w.player.health.max_health = 1.0e9
		_w.player.health.current_health = 1.0e9
		await get_tree().physics_frame
		seconds += step
		xp += earned.xp
		earned.level = level
		earned.xp = 0.0
		busy -= step
		if busy > 0.0:
			continue
		for foe: Enemy in get_tree().get_nodes_in_group("enemy"):
			if foe.health.current_health > 0.0 and foe.global_position.distance_to(_w.player.global_position) < 20.0:
				foe.health.apply_damage(1.0e12)
				kills += 1
				busy = KILL_TIME
				break
	Engine.time_scale = 1.0
	print("RATE region %s level %d at %s: %d kills in %.0f s, %.0f XP of %.0f, %.1f min a level" % [region.name, _w.area_level_at(home), _w.wilds.row_at(home), kills, SECONDS, xp, need, need / maxf(xp, 0.001) * SECONDS / 60.0])
	print("DONE fails=", _fails)
	get_tree().quit(1 if _fails else 0)
