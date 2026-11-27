extends Node
## Corpse Explosion, Vendetta, Dredge, Reanimate, Restless Dead, and enemies
## fighting undead allies.
## Run: Godot --headless --path . res://tests/undead/test_corpse_spells.tscn --quit-after 8000

var _checks := 0
var _failures := 0
var _finished := 0
const TEST_COUNT := 5
var _arena: Node3D
var _player: Player
var _cast: PlayerAbilityCast

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	_arena = Node3D.new()
	add_child(_arena)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(120, 1, 120)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	_arena.add_child(body)
	_player = load("res://entities/player/Player.tscn").instantiate()
	_arena.add_child(_player)
	_player.global_position = Vector3(0, 0, 20)
	await _frames(3)
	_player.set_physics_process(false)
	_player.health.max_health = 1.0e9
	_player.health.current_health = 1.0e9
	_cast = _player.ability_cast
	await _test_corpse_explosion()
	await _test_vendetta()
	await _test_dredge()
	await _test_reanimate()
	await _test_restless_dead()
	_check(_finished == TEST_COUNT, "every test ran to the end (%d/%d)" % [_finished, TEST_COUNT])
	print("corpse spell tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _ability(id: String) -> Ability:
	return (load("res://data/abilities/instances/%s.tres" % id) as Ability).duplicate() as Ability

func _dummy(pos: Vector3, life: float, unit := "unchartered_brigand") -> Enemy:
	var e := EnemyRoster.create_unit(unit)
	_arena.add_child(e)
	e.global_position = pos
	e.move_speed = 0.0
	e.health.max_health = life
	e.health.current_health = life
	e.status_effects.threshold_scale = 0
	var melee := e.get_node_or_null("MeleeAttack")
	if melee:
		melee.set_physics_process(false)
	return e

func _corpse_at(pos: Vector3, life: float) -> Enemy:
	var e := _dummy(pos, life)
	await _frames(2)
	e.take_damage(life * 10.0, Constants.DamageType.KINETIC)
	for i in 300:
		await get_tree().physics_frame
		if Corpses.all().has(e):
			break
	return e

func _clear() -> void:
	for c in Corpses.all():
		c.release_corpse()
	for n in get_tree().get_nodes_in_group("enemy"):
		n.queue_free()
	await _frames(70)

func _test_corpse_explosion() -> void:
	var ahead := _player.global_position + Vector3(0, 0, -8)
	var first := await _corpse_at(ahead, 1000.0)
	var second := await _corpse_at(ahead + Vector3(3, 0, 0), 1000.0)
	_check(Corpses.all().has(first) and Corpses.all().has(second), "two corpses lie ready")
	var target := _dummy(ahead + Vector3(0, 0, -1.5), 1.0e7)
	await _frames(2)
	var ce := _ability("corpse_explosion")
	ce.web_points = {"mass_detonation": 1}
	_check(_cast.corpse_cast_error(ce) == "", "Corpse Explosion finds the aimed corpse")
	var before := target.health.current_health
	_cast._cast_resolved(ce, ahead)
	await _frames(30)
	_check(not Corpses.all().has(first) and not Corpses.all().has(second), "Mass Detonation blows up a second corpse")
	var taken := before - target.health.current_health
	_check(taken >= 2.0 * 1000.0 * PlayerAbilityCast.CORPSE_LIFE_SHARE * 0.5, "the blasts deal a share of the corpses' Life (%.0f)" % taken)
	_check(ce.damage_type == Constants.DamageType.EXPLOSIVE, "Corpse Explosion is Explosive")
	await _clear()
	_finished += 1

func _test_vendetta() -> void:
	var centre := _player.global_position + Vector3(0, 0, -6)
	var doomed := _dummy(centre, 2000.0)
	var near := _dummy(centre + Vector3(1.5, 0, 0), 1.0e7)
	await _frames(2)
	var v := _ability("vendetta")
	_cast._cast_resolved(v, centre)
	_check(doomed.status_effects.has_effect("vendetta"), "Vendetta curses enemies in the area")
	var before := near.health.current_health
	doomed.take_damage(1.0e6, Constants.DamageType.KINETIC)
	await _frames(3)
	var taken := before - near.health.current_health
	_check(taken >= 2000.0 * PlayerAbilityCast.VENDETTA_LIFE_SHARE * 0.5, "a cursed death explodes for a share of its Life (%.0f)" % taken)
	await _clear()
	_finished += 1

func _test_dredge() -> void:
	var dummy := _dummy(Vector3(30, 0, 30), 100.0, "hollowed_ghoul")
	await _frames(2)
	var d := _ability("dredge")
	var centre := _player.global_position + Vector3(0, 0, -6)
	_cast._cast_resolved(d, centre)
	await _frames(5)
	for n in get_tree().get_nodes_in_group("enemy"):
		_check(n == dummy, "dredged bodies never join the fight")
	var fresh: Array = []
	for i in 300:
		await get_tree().physics_frame
		fresh = Corpses.all().filter(func(c: Enemy) -> bool: return c.spawn_as_corpse)
		if fresh.size() >= PlayerAbilityCast.DREDGE_CORPSES:
			break
	_check(fresh.size() == PlayerAbilityCast.DREDGE_CORPSES, "Dredge lays %d corpses (got %d)" % [PlayerAbilityCast.DREDGE_CORPSES, fresh.size()])
	var want := PlayerAbilityCast.dredge_level(d, _player.stat_sheet)
	_check(fresh.all(func(c: Enemy) -> bool: return c.level == want), "corpses are at the Dredge level %d" % want)
	_check(fresh.all(func(c: Enemy) -> bool: return c.definition.display_name == dummy.definition.display_name), "corpses are kinds that live here")
	await _clear()
	_finished += 1

func _test_reanimate() -> void:
	var ahead := _player.global_position + Vector3(0, 0, -8)
	var corpse := await _corpse_at(ahead, 500.0)
	var r := _ability("reanimate")
	_check(_cast.corpse_cast_error(r) == "", "Reanimate can raise a Normal corpse")
	if corpse.rarity_component:
		corpse.rarity_component.rarity = Constants.EnemyRarity.ASCENDANT
		_check(_cast.corpse_cast_error(r) != "", "Reanimate refuses an Ascendant")
		corpse.rarity_component.rarity = Constants.EnemyRarity.NORMAL
	_cast._cast_resolved(r, ahead)
	await _frames(5)
	var allies := get_tree().get_nodes_in_group(UndeadAlly.GROUP)
	_check(allies.size() == 1 and GameState.undead_allies.size() == 1, "one ally rises and is remembered")
	if allies.is_empty():
		_finished += 1
		return
	var ally := allies[0] as UndeadAlly
	_check(ally.definition == corpse.definition, "the ally is the corpse's own kind")
	# A live enemy closer to the ally than to the player turns on it, and they fight.
	var foe := EnemyRoster.create_unit("unchartered_brigand")
	_arena.add_child(foe)
	foe.global_position = ally.global_position + Vector3(0, 0, -5)
	foe.status_effects.threshold_scale = 0
	await _frames(2)
	var foe_full := foe.health.max_health
	var ally_full := ally.life
	var turned := false
	for i in 900:
		await get_tree().physics_frame
		if is_instance_valid(foe) and foe.move_target == ally:
			turned = true
		if not is_instance_valid(foe) or not foe.health.is_alive() or (ally.life < ally_full and foe.health.current_health < foe_full):
			break
	_check(turned, "the enemy turns on the closer ally")
	_check(not is_instance_valid(foe) or foe.health.current_health < foe_full, "the ally hurts the enemy")
	_check(ally.life < ally_full, "the enemy hurts the ally")
	ally.take_hit(INF)
	await _frames(2)
	_check(GameState.undead_allies.is_empty(), "a dead ally is forgotten")
	await _clear()
	_finished += 1

func _test_restless_dead() -> void:
	var ahead := _player.global_position + Vector3(0, 0, -8)
	var rd := _ability("restless_dead")
	for i in PlayerAbilityCast.RESTLESS_DEAD_LIMIT + 1:
		await _corpse_at(ahead, 300.0)
		_cast._cast_resolved(rd, ahead)
		await _frames(70)
	var zombies := UndeadAlly.count(get_tree(), UndeadAlly.Kind.ZOMBIE)
	_check(zombies == PlayerAbilityCast.RESTLESS_DEAD_LIMIT, "zombies stop at the limit, the oldest replaced (%d)" % zombies)
	_check(GameState.undead_allies.size() == PlayerAbilityCast.RESTLESS_DEAD_LIMIT, "the remembered list matches")
	_finished += 1
