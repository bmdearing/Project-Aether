extends Node
## A falling star in the Campaign world: only by night, lands near the player
## but not on them, lets out its Starborn at the region's level, drops loot
## when they are dead and goes with a warp; and the Starborn Demon's leap and
## breath hit inside their marks and miss outside. Never saves.
## Run: Godot --headless --path . res://tests/world/test_meteors.tscn --quit-after 60000

var _fails := 0
var _hits := 0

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

func _keep_alive(w: CampaignWorld) -> void:
	w.player.health.max_health = 1.0e9
	if w.player.health.current_health < 1.0e9:
		_hits += 1
	w.player.health.current_health = 1.0e9

func _seconds(s: float, w: CampaignWorld) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		_keep_alive(w)
		await get_tree().physics_frame

## Runs one of the demon's moves and says whether the player was hurt.
func _move(w: CampaignWorld, demon: StarbornDemon, move: String, away: float, sidestep: Vector3) -> bool:
	demon.global_position = w.player.global_position + Vector3(0.0, 0.0, away)
	demon.global_position.y = w.world.ground_at(demon.global_position.x + w.offset.x, demon.global_position.z + w.offset.y) + 0.1
	demon.velocity = Vector3.ZERO
	for node in ["MeleeAttack"]:
		demon.get_node(node).set_physics_process(false)
	await _seconds(0.1, w)
	_hits = 0
	demon._leap_in = 99.0
	demon._breath_in = 99.0
	var stood := w.player.global_position
	demon.call(move)
	await _seconds(0.2, w)
	w.player.global_position += sidestep
	for i in 400:
		await _seconds(0.02, w)
		if not demon.is_casting():
			break
	w.player.global_position = stood
	return _hits > 0

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	GameState.player_level = 9
	var w := get_parent() as CampaignWorld
	await _seconds(0.4, w)
	w.player.set_physics_process(false)
	w.wilds.enabled = false
	w.wilds.clear()
	w.meteors.enabled = false
	w.atmosphere.time_of_day = 0.5
	_check(not w.meteors.may_fall(), "none by day")
	w.atmosphere.time_of_day = 0.0
	_check(w.meteors.may_fall(), "one may fall at night")
	# Somewhere open, starting where a new game does.
	var spot := w.meteors.find_spot()
	var start := w.player_world_position()
	for i in range(1, 25):
		if spot != Vector2.INF:
			break
		var p := Vector2(start.x, start.z) + Vector2.from_angle(i * 2.4) * 700.0 * i
		if not WorldWilds.level_ground(w.world, p, 10.0, 3.0):
			continue
		w.stand_at(Vector3(p.x, w.world.ground_at(p.x, p.y) + 0.2, p.y))
		await _seconds(0.2, w)
		spot = w.meteors.find_spot()
	_check(spot != Vector2.INF, "open ground found")
	var m := w.meteors.call_down()
	_check(m != null, "a meteor is called down")
	if m == null:
		get_tree().quit(1)
		return
	var away := Vector2(m.global_position.x - w.player.global_position.x, m.global_position.z - w.player.global_position.z).length()
	_check(away > Meteor.IMPACT_RADIUS * 2.0 and away < 30.0, "it lands beside the player (%.1f m)" % away)
	_hits = 0
	await _seconds(Meteor.FALL_SECONDS + 0.3, w)
	_check(m.stage == Meteor.Stage.EMERGING and _hits == 0, "it strikes without hurting someone outside the mark")
	await _seconds(Meteor.FIRST_SECONDS + Meteor.GAP_SECONDS * Meteor.UNITS.size() + 0.3, w)
	var foes := m.living()
	_check(foes.size() == Meteor.UNITS.size() and m.stage == Meteor.Stage.FIGHTING, "%d Starborn climb out" % foes.size())
	_check(foes.all(func(e: Enemy) -> bool: return e.level == m.level and e.faction == "starborn" and CreatureType.of(e.definition) == CreatureType.DEMON and not e.bleeds()), "demons of the region's level that don't bleed")
	_check(foes.any(func(e: Enemy) -> bool: return e.rarity_component.rarity == Constants.EnemyRarity.CHAMPION), "a Champion leads them")
	await _seconds(4.0, w)
	_check(_hits > 0, "they fight")
	_check(m.living().all(func(e: Enemy) -> bool: return absf(e.global_position.y - m._ground(e.global_position)) < 6.0), "nobody falls through the ground")
	var before := get_tree().get_node_count_in_group("loot_pickup")
	var children := w.find_children("*", "LootPickup", false, false).size()
	for e in m.living():
		e.health.apply_damage(1.0e12)
	await _seconds(0.4, w)
	_check(m.stage == Meteor.Stage.SPENT, "the last death ends it")
	_check(w.find_children("*", "LootPickup", false, false).size() > children or get_tree().get_node_count_in_group("loot_pickup") > before, "the stone leaves loot")
	w.meteors.clear()
	await _seconds(0.1, w)
	_check(not is_instance_valid(m) and w.meteors.meteor == null, "a warp takes it away")

	var demon := EnemyRoster.create_unit("starborn_demon") as StarbornDemon
	EnemyRarityComponent.attach_normal(demon)
	demon.level_override = 9
	w.add_child(demon)
	_check(await _move(w, demon, "_leap", 9.0, Vector3.ZERO), "the leap hits someone who stays")
	_check(not await _move(w, demon, "_leap", 9.0, Vector3(6.0, 0.0, 0.0)), "stepping out of the mark dodges the leap")
	_check(await _move(w, demon, "_breathe", 5.0, Vector3.ZERO), "the breath hits someone who stays")
	_check(not await _move(w, demon, "_breathe", 5.0, Vector3(6.0, 0.0, 0.0)), "stepping out of the cone dodges the breath")
	print("DONE %d failed" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
