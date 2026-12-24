extends Node
## Creature ranges (WorldWilds) and quest areas (WorldQuestSites) in the
## Campaign world: a range's den and creatures stand on the ground and live
## their own life, wake near the player, go home when chased too far, and stay
## dead until they return; a quest area greets you, knows its spots and is
## cleared for good. Never saves (game_started stays false).
## Run: Godot --headless --path . res://tests/world/test_world_wilds.tscn --quit-after 60000

var _fails := 0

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

func _frames(n: int, w: CampaignWorld = null) -> void:
	for i in n:
		if w:
			w.player.health.max_health = 1.0e9
			w.player.health.current_health = 1.0e9
		await get_tree().physics_frame

func _stand(w: CampaignWorld, at: Vector2) -> void:
	w.player.global_position = Vector3(wrapf(at.x - w.offset.x, -w.world.size_m().x * 0.5, w.world.size_m().x * 0.5), w.world.ground_at(at.x, at.y) + 0.3, at.y - w.offset.y)
	w.player.velocity = Vector3.ZERO
	w.collision.build_now(w.player.global_position)

## A dry spot that far from a place.
func _by(w: CampaignWorld, at: Vector2, away: float) -> Vector2:
	for i in 16:
		var p := at + Vector2.from_angle(TAU * i / 16.0) * away
		if WorldWilds.level_ground(w.world, p, 4.0, 5.0):
			return p
	return at + Vector2(away, 0)

func _grounded(w: CampaignWorld, b: CreatureBand) -> bool:
	return b.living().all(func(e: Enemy) -> bool:
		return absf(e.global_position.y - w.world.ground_at(e.global_position.x + w.offset.x, e.global_position.z + w.offset.y)) < 1.2)

func _full(w: CampaignWorld, b: CreatureBand) -> void:
	for i in 600:
		await _frames(1, w)
		if b.members.size() == b.size():
			return

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	GameState.player_level = 9
	var w := get_parent() as CampaignWorld
	await _frames(20)
	w.player.set_physics_process(false)
	w.roamers.enabled = false
	# How much of the country is lived in, and by what.
	var abs_p := w.player_world_position()
	var c := w.wilds.cell_of(Vector2(abs_p.x, abs_p.z))
	var t0 := Time.get_ticks_msec()
	var counts := {}
	var pack := {}
	for y in range(-25, 25):
		for x in range(-25, 25):
			var info := w.wilds.range_in(w.wilds.cell_of((Vector2(c) + Vector2(x + 0.5, y + 0.5)) * WorldWilds.CELL))
			if info.is_empty():
				continue
			counts[info.group] = int(counts.get(info.group, 0)) + 1
			if info.group == "wolves" and (pack.is_empty() or (info.at as Vector2).distance_to(Vector2(abs_p.x, abs_p.z)) < (pack.at as Vector2).distance_to(Vector2(abs_p.x, abs_p.z))):
				pack = info
	print("INFO ranges in 32 x 32 km: %s, %d ms" % [counts, Time.get_ticks_msec() - t0])
	_check(counts.size() >= 3 and not pack.is_empty(), "several kinds live round the start")
	if pack.is_empty():
		get_tree().quit(1)
		return
	for g: String in WorldWilds.GROUPS:
		for u: Array in WorldWilds.GROUPS[g].units:
			if not ResourceLoader.exists(EnemyRoster.DEFINITION_DIR + str(u[0]) + ".tres"):
				_check(false, "%s has a definition" % u[0])
		for p: Dictionary in WorldWilds.GROUPS[g].den:
			if not ResourceLoader.exists(WorldSetPieces.DIR + str(p.model) + ".glb"):
				_check(false, "%s has a model" % p.model)
	for k: String in QuestSiteKinds.KINDS:
		var kind: Dictionary = QuestSiteKinds.KINDS[k]
		_check((kind.spots as Dictionary).has_all(["arrive", "giver", "goal", "boss"]) and kind.foes.all(func(f: Dictionary) -> bool: return ResourceLoader.exists(EnemyRoster.DEFINITION_DIR + str(f.unit) + ".tres"))
			and kind.pieces.all(func(p: Dictionary) -> bool: return ResourceLoader.exists(WorldSetPieces.DIR + str(p.model) + ".glb")), "%s is complete" % k)

	# A wolf pack's range.
	_stand(w, _by(w, pack.at, 120.0))
	await _frames(40)
	var b := w.wilds.band(pack.id)
	_check(b != null, "a pack stands near you")
	if b == null:
		get_tree().quit(1)
		return
	await _full(w, b)
	_check(b.members.size() == b.posts.size() and b.living().all(func(e: Enemy) -> bool: return e.level == w.area_level_at(pack.at)), "all %d wolves, at the area's level" % b.members.size())
	_check(w.set_pieces.ready_for(pack.id), "its den stands")
	var before := b.living().map(func(e: Enemy) -> Vector3: return e.global_position)
	var moved := false
	for i in 2200:
		await _frames(1, w)
		if i % 30 == 0 and b.living()[0].global_position.distance_to(before[0]) > 6.0:
			moved = true
			break
	_check(moved and _grounded(w, b), "far off they roam, on the ground")
	_check(b.living().all(func(e: Enemy) -> bool: return not e.is_physics_processing() and not e.is_in_combat()), "without physics or a fight")
	var wolf := b.living()[0]
	var at := Vector2(wolf.global_position.x + w.offset.x, wolf.global_position.z + w.offset.y)
	_stand(w, _by(w, at, 30.0))
	await _frames(60, w)
	_check(wolf.is_physics_processing() and not wolf.is_in_combat(), "at 30 m they are awake but calm")
	at = Vector2(wolf.global_position.x + w.offset.x, wolf.global_position.z + w.offset.y)
	_stand(w, _by(w, at, 9.0))
	await _frames(60, w)
	_check(wolf.is_in_combat() and wolf.move_target == null, "close by they attack")
	_check(_grounded(w, b), "and still stand on the ground")
	# Chased off its range.
	_stand(w, _by(w, pack.at, 150.0))
	wolf.global_position = w.player.global_position + Vector3(-12, 0, 0)
	wolf.health.apply_damage(1.0)
	await _frames(40, w)
	at = Vector2(wolf.global_position.x + w.offset.x, wolf.global_position.z + w.offset.y)
	_check(b.members.any(func(m: CreatureBand.Member) -> bool: return m.foe == wolf and m.returning), "too far out it turns back")
	# Dead ones stay dead, for a while.
	wolf.health.apply_damage(1.0e12)
	await _frames(5, w)
	_check(b.size() == b.posts.size() - 1 and GameState.world_wilds[pack.id].dead.size() == 1, "a kill is remembered")
	_stand(w, _by(w, pack.at, 400.0))
	await _frames(60, w)
	_check(w.wilds.band(pack.id) == null and not w.set_pieces.has(pack.id), "far away it is taken down")
	GameState.world_wilds = JSON.parse_string(JSON.stringify(GameState.world_wilds))
	_stand(w, _by(w, pack.at, 120.0))
	await _frames(60, w)
	_check(w.wilds.band(pack.id).size() == b.posts.size() - 1, "the dead stay dead")
	_stand(w, _by(w, pack.at, 400.0))
	await _frames(60, w)
	w.sim.clock += WorldWilds.RETURN_AFTER + 5.0
	_stand(w, _by(w, pack.at, 120.0))
	await _frames(60, w)
	_check(w.wilds.band(pack.id).size() == b.posts.size(), "later the pack is whole again")

	_check(w.places.regions.level_at(Vector2(w.world.start_pixel)) == 1 and AreaLevel.current() == w.area_level_at(Vector2(w.player_world_position().x, w.player_world_position().z)), "the world starts at level 1 and tells you where you stand")
	for s in w.quest_sites.sites_of("roost"):
		_check(w.quest_sites.level_of(s) >= WorldQuestSites.LAST_OF_LEVEL, "%s is level %d" % [s.unit, w.quest_sites.level_of(s)])
	# A quest area.
	w.wilds.enabled = false
	var camp: Dictionary = w.quest_sites.sites_of("bandit_camp")[0]
	var id := str(camp.id)
	var got := []
	w.quest_sites.arrived.connect(func(i: String) -> void: got.append("arrived " + i))
	w.quest_sites.cleared.connect(func(i: String) -> void: got.append("cleared " + i))
	var way := w.quest_sites.spot(id, "arrive")
	_stand(w, Vector2(way.x, way.z))
	await _frames(60, w)
	_check(got == ["arrived " + id] and WorldQuestSites.is_known(id), "a quest area greets you")
	var guards := w.quest_sites.guards(id)
	await _full(w, guards)
	_check(guards.members.size() == QuestSiteKinds.KINDS.bandit_camp.foes.size() and _grounded(w, guards), "its %d guards stand there" % guards.members.size())
	_check(w.set_pieces.ready_for(id), "so does the camp")
	var gap := guards.living()[0].global_position
	w._shift_loose(Vector3(1024.0, 0.0, 0.0))
	w.collision.shift(Vector2i(1024, 0), w.offset + Vector2i(1024, 0))
	w._set_offset(w.offset + Vector2i(1024, 0))
	_check(absf(guards.living()[0].global_position.x - gap.x + 1024.0) < 0.1 or absf(guards.living()[0].global_position.x - gap.x - 1024.0) < 0.1, "an origin shift carries them along")
	await _frames(20, w)
	_check(_grounded(w, guards), "and leaves them on the ground")
	for e in guards.living():
		e.health.apply_damage(1.0e12)
	await _frames(10, w)
	_check(got.back() == "cleared " + id and WorldQuestSites.is_cleared(id), "beaten, it is cleared")
	await _frames(40, w)
	_check(w.quest_sites.guards(id) == null, "and stays so")
	w.quest_sites.refill(id)
	await _frames(60, w)
	_check(w.quest_sites.guards(id) != null, "until a quest refills it")
	w.quest_sites.set_quiet(id, true)
	await _frames(60, w)
	_check(w.quest_sites.guards(id) == null, "or keeps them away")
	# A dragon's roost and its hide.
	var roost: Dictionary = w.quest_sites.sites_of("roost").filter(func(s: Dictionary) -> bool: return s.unit == "drake")[0]
	var rid := str(roost.id)
	way = w.quest_sites.spot(rid, "arrive")
	_stand(w, Vector2(way.x, way.z))
	await _frames(60, w)
	guards = w.quest_sites.guards(rid)
	await _full(w, guards)
	var hide := w.quest_sites.last_source(rid)
	_check(guards.living()[0].definition.resource_path.get_file() == "drake.tres" and hide != null and not hide._model.visible and hide.take() == 0, "its own dragon holds a roost, and keeps its hide")
	var drake := guards.living()[0] as Dragon
	w.player.health.max_health = 1.0e9
	w.player.health.current_health = 1.0e9
	var lair := w.quest_sites.spot(rid, "boss")
	_stand(w, Vector2(lair.x, lair.z + 13.0))
	drake.mark_in_combat()
	for i in 12:
		await _frames(60, w)
	_check(drake.boss_brain.engaged and drake._greeted and not drake.boss_brain._cooldowns.is_empty() and _grounded(w, guards), "roused, it roars and fights on the ground of its lair (%s)" % [drake.boss_brain._cooldowns.keys()])
	guards.living()[0].health.apply_damage(1.0e12)
	await _frames(10, w)
	_check(hide._model.visible and hide.take() > 0 and LastOf.left(hide.source) < int(hide.source.amount), "dead, it can be skinned")
	print("DONE fails=", _fails)
	get_tree().quit(1 if _fails > 0 else 0)
