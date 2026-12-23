extends Node
## The Aether Rift in a real map: opens when the player comes near, sends all
## its Aetherials (a Champion last) within the alive cap, closes with loot
## once they are dead, and carries its kills over a portal trip.
## Run: Godot --headless --path . res://tests/rift/test_rift.tscn --quit-after 40000 --fixed-fps 60

var _checks := 0
var _failures := 0

func _ready() -> void:
	_run.call_deferred()

func _process(_delta: float) -> void:
	if Time.get_ticks_msec() > 70000:
		print("FAIL: stalled")
		get_tree().quit(1)

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	var figment := FigmentRoller.roll(1)
	figment.tileset_id = "dungeon_undercroft"
	GameState.active_map = figment
	GameState.portal_map_state = {}
	GameState.returning_through_portal = false
	var map: GeneratedMap = load("res://levels/generated_map/GeneratedMap.tscn").instantiate()
	add_child(map)
	for i in 10:
		await get_tree().physics_frame
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	for old in get_tree().get_nodes_in_group("aether_rift"):
		old.queue_free()
	var player := get_tree().get_first_node_in_group("player") as Player
	player.set_physics_process(false)
	player.health.max_health = 1.0e9
	player.health.current_health = 1.0e9
	var site: Dictionary = map.league_sites[0]
	var rift := MapEncounters.create(MapEncounters.RIFT, map) as AetherRift
	map.add_child(rift)
	rift.global_position = site["centre"]
	rift.setup_site(map, site)
	for i in 30:
		await get_tree().physics_frame
	_check(rift.stage == AetherRift.Stage.DORMANT, "stays shut with the player far off")
	player.global_position = rift.global_position + Vector3(0, 0.1, 4.5)
	for i in 5:
		await get_tree().physics_frame
	_check(rift.stage == AetherRift.Stage.POURING, "tears open when the player comes near")

	var most := 0
	var types := {}
	var champion := false
	var off_floor := 0
	var frames := 0
	while rift.stage == AetherRift.Stage.POURING and frames < 12000:
		await get_tree().physics_frame
		frames += 1
		# A level-up resets max Life, and dying would pause the game.
		player.health.max_health = 1.0e9
		player.health.current_health = 1.0e9
		most = maxi(most, rift._alive.size())
		# Left alone until the cap holds the rest back, then killed steadily.
		if frames < 900 or frames % 20 != 0:
			continue
		if frames == 900:
			_check(rift._alive.size() == AetherRift.MAX_ALIVE and rift.sent == AetherRift.MAX_ALIVE, "holds at the cap (%d alive, %d sent)" % [rift._alive.size(), rift.sent])
		for e: Enemy in rift._alive.values():
			if is_instance_valid(e) and e.health.is_alive():
				types[CreatureType.of(e.definition)] = true
				champion = champion or e.rarity_component.rarity == Constants.EnemyRarity.CHAMPION
				if absf(e.global_position.y - rift.global_position.y) > 2.5:
					off_floor += 1
				e.health.apply_damage(1.0e9)
				break
	_check(rift.stage == AetherRift.Stage.CLOSED, "closes once they are all dead (%d frames)" % frames)
	_check(rift.sent == AetherRift.TOTAL and rift.killed == AetherRift.TOTAL, "all came through and died (%d sent, %d killed)" % [rift.sent, rift.killed])
	_check(most <= AetherRift.MAX_ALIVE, "never over the cap (%d)" % most)
	_check(types.keys() == [CreatureType.AETHERIAL], "only Aetherials (%s)" % [types.keys()])
	_check(champion, "a Champion came through")
	_check(off_floor == 0, "they stand on the floor (%d didn't)" % off_floor)
	var pickups := map.find_children("*", "LootPickup", false, false).size()
	await get_tree().create_timer(1.5).timeout
	_check(map.find_children("*", "LootPickup", false, false).size() >= pickups + 3, "leaves loot")

	var back := AetherRift.new()
	map.add_child(back)
	back.global_position = site["centre"]
	back.setup_site(map, site)
	back.restore_state({"stage": AetherRift.Stage.POURING, "killed": 12})
	_check(back.stage == AetherRift.Stage.POURING and back.sent == 12 and back.capture_state()["killed"] == 12, "a half-cleared rift comes back with its kills")
	print("rift tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)
