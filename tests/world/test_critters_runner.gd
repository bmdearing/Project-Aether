extends Node
## Critters in the Campaign world: they come by themselves out of sight and stay
## within their numbers, bolt from the player as a group, die to a swing, a shot
## and a blast, give nothing at all, and go with a warp. Never saves.
## Run: Godot --headless --path . res://tests/world/test_critters.tscn --quit-after 60000

var _fails := 0
var _kills := 0

func _ready() -> void:
	_run.call_deferred()

func _process(_delta: float) -> void:
	if Time.get_ticks_msec() > 90000:
		print("FAIL stalled")
		get_tree().quit(1)

func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1

func _wait(s: float) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame

func _loot(w: CampaignWorld) -> int:
	return w.get_children().filter(func(c: Node) -> bool: return c is LootPickup or c is GoldPickup).size()

## One critter of a kind, held still in front of the player.
func _place(w: CampaignWorld, kind: String, away: float) -> Critter:
	var me := w.player_world_position()
	var ahead := -w.player.global_basis.z
	var g := w.critters.settle(kind, Vector2(me.x + ahead.x * away, me.z + ahead.z * away))
	if g == null:
		return null
	while g.members.size() > 1:
		(g.members.pop_back() as Critter).queue_free()
	var c := g.members[0]
	c.global_position = w.player.global_position + ahead * away
	c.global_position.y = c.ground.call(c.global_position)
	c.set_physics_process(false)
	return c

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	var w := get_parent() as CampaignWorld
	await _wait(0.3)
	w.wilds.enabled = false
	w.roamers.enabled = false
	w.meteors.enabled = false
	w.critters.enabled = false
	w.atmosphere.time_of_day = 0.4
	EventBus.enemy_died.connect(func(_e: Node) -> void: _kills += 1)
	var start := w.player_world_position()
	for i in range(1, 60):
		var p := Vector2(start.x, start.z) + Vector2.from_angle(i * 2.4) * 250.0 * i
		if WorldWilds.level_ground(w.world, p, 14.0, 2.0) and w.critters.pick(p) != "" and w.world.style_at(Vector3(p.x, 0, p.y)).begins_with("forest_"):
			w.stand_at(Vector3(p.x, w.world.ground_at(p.x, p.y) + 0.2, p.y))
			break
	await _wait(1.0)

	w.critters.enabled = true
	var seen := 0
	var near := INF
	for i in 24:
		await _wait(0.5)
		if w.critters.count() > seen:
			near = minf(near, w.critters.groups[-1].members[0].global_position.distance_to(w.player.global_position))
		seen = maxi(seen, w.critters.count())
	_check(seen > 0, "animals come by themselves (%d in 12 s)" % seen)
	_check(near > WorldCritters.UNSEEN.x - 12.0, "never beside the player (nearest arrival %.0f m)" % near)
	_check(w.critters.groups.size() <= WorldCritters.MAX_GROUPS and seen <= WorldCritters.MAX_CRITTERS + 6, "kept within their numbers")
	w.critters.enabled = false
	await _wait(0.5)
	_check(get_tree().get_nodes_in_group("critter").is_empty(), "gone when switched off")

	# Only the parts under test may bring or take animals from here on.
	w.critters.set_physics_process(false)
	var xp := GameState.player_xp
	var gold := GameState.gold
	var loot := _loot(w)
	for kind: String in WorldCritters.GROUPS:
		if WorldCritters.GROUPS[kind].has("shore"):
			continue
		var c := _place(w, kind, 6.0)
		_check(c != null and c._mesh.mesh.get_surface_count() == 1 and c._mesh.mesh.surface_get_material(0) is ShaderMaterial, "%s stands and wears its material" % kind)
		w.critters.clear()
	await _wait(0.1)

	var me := w.player_world_position()
	var herd := w.critters.settle("deer", Vector2(me.x, me.z) + Vector2(3.0, 0.0))
	await _wait(3.0)
	var ran := herd.members.all(func(c: Critter) -> bool: return c.global_position.distance_to(w.player.global_position) > 20.0)
	_check(ran, "a herd bolts from the player together (%s)" % [herd.members.map(func(c: Critter) -> int: return int(c.global_position.distance_to(w.player.global_position)))])
	w.critters.clear()
	var crows := w.critters.settle("crow", Vector2(me.x, me.z) + Vector2(5.0, 0.0))
	await _wait(2.5)
	_check(crows.members.all(func(c: Critter) -> bool: return c.state == Critter.State.FLY and c.global_position.y > w.player.global_position.y + 3.0), "crows take to the air")
	w.critters.clear()
	await _wait(0.1)

	var swung := _place(w, "hare", 1.4)
	Critter.harm_arc(get_tree(), w.player.camera.global_position, -w.player.camera.global_basis.z, 2.2, 45.0)
	_check(not swung.is_alive(), "a swing kills a hare")
	var behind := _place(w, "hare", -2.0)
	Critter.harm_arc(get_tree(), w.player.camera.global_position, -w.player.camera.global_basis.z, 2.2, 45.0)
	_check(behind.is_alive(), "one behind you is safe")
	behind.queue_free()
	var shot := _place(w, "deer", 8.0)
	await _wait(0.1)
	var bullet: Projectile = load("res://entities/projectile/Projectile.tscn").instantiate()
	bullet.source = w.player
	bullet.damage_amount = 10.0
	bullet.speed = 40.0
	w.add_child(bullet)
	bullet.global_position = shot.middle() + (w.player.global_position - shot.global_position).normalized() * 3.0
	bullet.look_at(shot.middle())
	await _wait(0.4)
	_check(not shot.is_alive(), "a shot kills a deer")
	var burnt := _place(w, "fox", 5.0)
	Critter.harm_area(get_tree(), burnt.global_position + Vector3.RIGHT * 2.0, 3.0)
	_check(not burnt.is_alive(), "a blast kills a fox")
	await _wait(1.0)
	_check(_kills == 0 and GameState.player_xp == xp and GameState.gold == gold and _loot(w) == loot, "no XP, no coin, no loot, no kill counted")

	_place(w, "hare", 6.0)
	w.stand_at(w.player_world_position() + Vector3(300.0, 0.0, 0.0))
	await _wait(0.1)
	_check(get_tree().get_nodes_in_group("critter").is_empty(), "a warp leaves none behind")
	print("DONE fails=%d" % _fails)
	get_tree().quit(_fails)
