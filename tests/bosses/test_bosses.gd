extends Node
## Bosses: the Figment boss pool, every BossAbility kind against a live
## player, phases, Maw Fragments and the Pinnacle (Reality Engine entries,
## the arena, its bosses' phases and rewards).
## Run: Godot --headless --path . res://tests/bosses/test_bosses.tscn
## Exits 0 when every check passes. Never writes the save file.

const ARENA := "res://levels/pinnacle_boss/PinnacleArena.tscn"
const FIGMENT_BOSS := "res://entities/enemies/figment_boss/FigmentBoss.tscn"
const TEST_COUNT := 9

var _checks := 0
var _failures := 0
var _finished := 0
var _arena: Node3D
var _player: Player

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

func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	await _setup()
	await _test_figment_bosses()
	await _test_ability_kinds()
	await _test_phases()
	await _test_fragments()
	_test_reality_engine()
	await _test_pinnacle_arena()
	await _test_lord_sigils()
	await _test_maw_arena()
	await _test_sand_arena()
	_check(_finished == TEST_COUNT, "every test function ran to the end (%d/%d)" % [_finished, TEST_COUNT])
	print("boss tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _setup() -> void:
	_arena = Node3D.new()
	add_child(_arena)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	_arena.add_child(body)
	_player = load("res://entities/player/Player.tscn").instantiate()
	_arena.add_child(_player)
	_player.global_position = Vector3(0, 0.1, 0)
	await _frames(3)
	_player.set_physics_process(false)

func _heal_player() -> void:
	_player._impulse = Vector3.ZERO
	_player.health.current_health = _player.health.max_health
	_player.ward.current_ward = 0.0
	_player.status_effects.clear_all_effects()

func _boss(profile: String = "chieftain") -> FigmentBoss:
	var boss: FigmentBoss = load(FIGMENT_BOSS).instantiate()
	boss.profile_id = profile
	_arena.add_child(boss)
	boss.global_position = Vector3(0, 0.1, -6)
	return boss

func _test_figment_bosses() -> void:
	_check(FigmentBoss.PROFILES.size() >= 4, "the Figment boss pool has the Chieftain and the former Vault elites")
	for id in FigmentBoss.PROFILES:
		var boss := _boss(id)
		await _frames(2)
		var profile: Dictionary = FigmentBoss.PROFILES[id]
		_check(boss.display_name == profile["name"], "%s: named %s" % [id, profile["name"]])
		_check(boss.boss_brain != null and boss.boss_brain.abilities.size() == profile["abilities"].size(), "%s: has its abilities" % id)
		_check(boss.boss_brain != null and boss.boss_brain.phase_thresholds.size() == 1, "%s: has a second phase" % id)
		_check(boss.health.max_health >= FigmentBoss.BOSS_HEALTH, "%s: has boss health" % id)
		if profile.get("ranged", false):
			_check(boss.get_node_or_null("RangedAttack") != null, "%s: casts at range" % id)
		boss.free()
	_check(not Constants.get("ENEMY_PACKS_VAULT_ELITE"), "the Vault no longer spawns an elite pack")
	_finished += 1

## A plain boss carrying one ability, for driving BossBrain directly.
func _caster(fields: Dictionary) -> Enemy:
	var boss := _boss("chieftain")
	await _frames(2)
	boss.set_physics_process(false)
	for n in ["MeleeAttack", "RangedAttack"]:
		var attack := boss.get_node_or_null(n)
		if attack:
			attack.set_physics_process(false)
	boss.boss_brain.set_physics_process(false)
	boss.boss_brain.abilities = [BossAbility.make(fields)]
	boss.boss_brain._player = _player
	return boss

func _hurt() -> float:
	return _player.health.max_health - _player.health.current_health

func _test_ability_kinds() -> void:
	_player.parry_handler.set_physics_process(false)
	var Kind := BossAbility.Kind

	# SLAM: around the boss, so it misses at range and hits up close.
	var boss := await _caster({"id": "slam", "kind": Kind.SLAM, "telegraph": 0.3, "radius": 4.0, "damage_mult": 1.0})
	_heal_player()
	_player.global_position = Vector3(0, 0.1, 6)
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	_check(_hurt() == 0.0, "a slam misses a player outside its circle")
	_check(not boss.boss_brain.casting and not boss.boss_brain.is_ready(boss.boss_brain.abilities[0]), "casting ends and starts the cooldown")
	_player.global_position = boss.global_position + Vector3(2, 0, 0)
	boss.boss_brain._cooldowns.clear()
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	_check(_hurt() > 0.0, "a slam hits a player inside its circle")
	boss.free()

	# BLAST: lands where the player stood when it was cast.
	boss = await _caster({"id": "blast", "kind": Kind.BLAST, "telegraph": 0.3, "radius": 2.0, "damage_mult": 1.0})
	_heal_player()
	_player.global_position = Vector3(5, 0.1, 5)
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	_check(_hurt() > 0.0, "a blast hits where the player stands")
	_heal_player()
	var blast := boss.boss_brain.abilities[0]
	boss.boss_brain._cooldowns.clear()
	var dodge := func():
		await _seconds(0.1)
		_player.global_position = Vector3(12, 0.1, 5)
	dodge.call()
	await boss.boss_brain.cast(blast)
	_check(_hurt() == 0.0, "stepping out of a blast avoids it")
	boss.free()

	# HAZARD: stays and ticks.
	boss = await _caster({"id": "pool", "kind": Kind.HAZARD, "telegraph": 0.2, "radius": 3.0, "duration": 1.6, "damage_mult": 1.0})
	boss.boss_brain.set_physics_process(true)
	_heal_player()
	_player.global_position = Vector3(-5, 0.1, 5)
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	await _seconds(1.2)
	var after_ticks := _hurt()
	_check(after_ticks > 0.0, "a hazard pool burns a player standing in it")
	await _seconds(1.0)
	_check(boss.boss_brain._hazards.is_empty(), "the pool goes away after its duration")
	boss.free()

	# CHARGE: rushes at the player and hits once.
	boss = await _caster({"id": "charge", "kind": Kind.CHARGE, "telegraph": 0.2, "damage_mult": 1.0, "max_range": 14.0})
	boss.set_physics_process(true)
	_heal_player()
	_player.global_position = boss.global_position + Vector3(0, 0, 8)
	var start := boss.global_position
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	_check(boss.global_position.distance_to(start) > 5.0, "a charge carries the boss forward (%.1f m)" % boss.global_position.distance_to(start))
	_check(_hurt() > 0.0, "a charge hits the player in its path")
	boss.free()

	# VOLLEY: a fan of projectiles.
	boss = await _caster({"id": "volley", "kind": Kind.VOLLEY, "telegraph": 0.2, "count": 5, "damage_mult": 1.0})
	_player.global_position = boss.global_position + Vector3(0, 0, 10)
	var before := _arena.get_children().filter(func(n): return n is Projectile).size()
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	var fired := _arena.get_children().filter(func(n): return n is Projectile).size() - before
	_check(fired == 5, "a volley fires its count of projectiles (%d)" % fired)
	boss.free()

	# SUMMON: adds, capped.
	boss = await _caster({"id": "adds", "kind": Kind.SUMMON, "telegraph": 0.2, "count": 2, "unit_id": "hollowed_shambler"})
	var enemies_before := get_tree().get_nodes_in_group("enemy").size()
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	await _frames(2)
	_check(get_tree().get_nodes_in_group("enemy").size() - enemies_before == 2, "a summon brings in its adds")
	for n in boss.boss_brain._summoned:
		n.queue_free()
	boss.free()

	# PULL: drags the player in, then slams.
	boss = await _caster({"id": "pull", "kind": Kind.PULL, "telegraph": 0.2, "radius": 4.0, "damage_mult": 1.0, "max_range": 16.0})
	_player.set_physics_process(true)
	_heal_player()
	_player.global_position = boss.global_position + Vector3(0, 0, 11)
	var far := _player.global_position.distance_to(boss.global_position)
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	var near := _player.global_position.distance_to(boss.global_position)
	_check(near < far - 5.0, "a pull drags the player toward the boss (%.1f -> %.1f m)" % [far, near])
	_check(_hurt() > 0.0, "and the slam after it lands")
	_player.set_physics_process(false)
	boss.free()

	# LEAP and BLINK: the boss lands on the player's spot.
	for kind in [Kind.LEAP, Kind.BLINK]:
		boss = await _caster({"id": "jump", "kind": kind, "telegraph": 0.3, "radius": 3.0, "damage_mult": 1.0})
		_heal_player()
		_player.global_position = boss.global_position + Vector3(0, 0, 14)
		await boss.boss_brain.cast(boss.boss_brain.abilities[0])
		_check(BossBrain._flat_distance(boss.global_position, _player.global_position) < 1.0, "kind %d: the boss lands on the player" % kind)
		_check(_hurt() > 0.0, "kind %d: and hits on landing" % kind)
		boss.free()

	# WAVE: marches onto a player who stands still.
	boss = await _caster({"id": "wave", "kind": Kind.WAVE, "telegraph": 0.3, "radius": 2.5, "count": 6, "damage_mult": 1.0})
	_heal_player()
	_player.global_position = boss.global_position + Vector3(0, 0, 14)
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	_check(_hurt() > 0.0, "a wave reaches a player standing still")
	boss.free()

	# LANCE: aimed at the cast, so a sidestep dodges it.
	boss = await _caster({"id": "lance", "kind": Kind.LANCE, "telegraph": 0.3, "radius": 1.2, "damage_mult": 1.0})
	_heal_player()
	_player.global_position = boss.global_position + Vector3(0, 0, 18)
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	_check(_hurt() > 0.0, "a lance hits down its line")
	_heal_player()
	var sidestep := func():
		await _seconds(0.1)
		_player.global_position += Vector3(3, 0, 0)
	sidestep.call()
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	_check(_hurt() == 0.0, "sidestepping a lance dodges it")
	boss.free()
	await _frames(2)

	# SHOCKWAVE: the ring reaches a grounded player.
	boss = await _caster({"id": "ring", "kind": Kind.SHOCKWAVE, "telegraph": 0.2, "radius": 10.0, "speed": 20.0, "count": 1, "damage_mult": 1.0})
	_heal_player()
	_player.global_position = boss.global_position + Vector3(0, 0, 5)
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	await _seconds(0.5)
	_check(_hurt() > 0.0, "a shockwave ring hits a grounded player")
	boss.free()
	await _frames(2)

	# ERUPTION: everywhere but the safe circles.
	boss = await _caster({"id": "erupt", "kind": Kind.ERUPTION, "telegraph": 0.2, "radius": 10.0, "count": 0, "damage_mult": 1.0})
	_heal_player()
	_player.global_position = boss.global_position + Vector3(0, 0, 4)
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	_check(_hurt() > 0.0, "an eruption hits a player outside any safe circle")
	_heal_player()
	boss.boss_brain.abilities = [BossAbility.make({"id": "erupt_safe", "kind": Kind.ERUPTION, "telegraph": 0.2, "radius": 10.0, "count": 1, "safe_radius": 30.0, "damage_mult": 1.0})]
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	_check(_hurt() == 0.0, "an eruption spares a player in a safe circle")
	boss.free()
	await _frames(2)

	# RAYS: the first beam is aimed at the player.
	boss = await _caster({"id": "rays", "kind": Kind.RAYS, "telegraph": 0.2, "radius": 1.0, "reach": 18.0, "count": 3, "waves": 2, "damage_mult": 1.0})
	_heal_player()
	_player.global_position = boss.global_position + Vector3(4, 0, 6)
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	_check(_hurt() > 0.0, "a ray hits the player it was aimed at")
	boss.free()
	await _frames(2)

	# MINES: one lands by the player's feet and goes off.
	boss = await _caster({"id": "mines", "kind": Kind.MINES, "telegraph": 0.2, "radius": 3.0, "count": 3, "duration": 10.0, "damage_mult": 1.0})
	_heal_player()
	_player.global_position = boss.global_position + Vector3(0, 0, 8)
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	_check(boss.boss_brain.mine_count() > 0, "mines are laid")
	for i in 30:
		boss.boss_brain._tick_mines(0.05)
	_check(_hurt() > 0.0, "a mine by the player's feet goes off")
	boss.free()
	await _frames(2)

	# BARRIER: broken, the boss is stunned; held, it bursts.
	boss = await _caster({"id": "barrier", "kind": Kind.BARRIER, "duration": 0.6, "radius": 6.0, "shield_share": 0.1, "damage_mult": 1.0})
	_heal_player()
	_player.global_position = boss.global_position + Vector3(0, 0, 3)
	var breaker := func():
		await _frames(3)
		boss.take_damage(boss.health.max_health, Constants.DamageType.FIRE, true)
	breaker.call()
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	_check(boss.status_effects.is_stunned() and boss.ability_shield == 0.0, "breaking a barrier stuns the boss")
	_check(_hurt() == 0.0 and boss.health.is_alive(), "the shield took the hit and nothing burst")
	boss.free()
	await _frames(2)
	boss = await _caster({"id": "barrier", "kind": Kind.BARRIER, "duration": 0.4, "radius": 6.0, "shield_share": 0.1, "damage_mult": 1.0})
	_heal_player()
	_player.global_position = boss.global_position + Vector3(0, 0, 3)
	await boss.boss_brain.cast(boss.boss_brain.abilities[0])
	_check(_hurt() > 0.0 and boss.ability_shield == 0.0, "a held barrier bursts around the boss")
	boss.free()
	await _frames(2)
	_finished += 1

func _test_phases() -> void:
	var boss := _boss("threshold_knight")
	await _frames(2)
	var brain := boss.boss_brain
	_player.global_position = boss.global_position + Vector3(0, 0, 40)  # out of range: no casts
	boss.health.current_health = boss.health.max_health * 0.4
	await _frames(2)
	_check(brain.phase == 2, "dropping past half health starts phase 2")
	_check(boss.invulnerable and brain.casting, "the transition makes the boss briefly invulnerable")
	var hp := boss.health.current_health
	boss.take_damage(500.0, Constants.DamageType.KINETIC)
	_check(is_equal_approx(boss.health.current_health, hp), "hits during the transition deal nothing")
	await _seconds(BossBrain.PHASE_TRANSITION_SEC + 0.3)
	_check(not boss.invulnerable, "the boss is hittable again after the roar")
	_check(not brain.is_ready(brain.find("pale_ruin")) or brain.casting, "the phase opens with its signature ability")
	boss.free()
	await _frames(2)
	_finished += 1

func _test_fragments() -> void:
	var boss := _boss("exarch")
	await _frames(2)
	var pickups_before := _arena.get_children().filter(func(n): return n is LootPickup and Pinnacle.is_fragment(n.currency_id)).size()
	boss._on_died()
	await _frames(1)
	var fragments := _arena.get_children().filter(func(n): return n is LootPickup and Pinnacle.is_fragment(n.currency_id))
	_check(fragments.size() - pickups_before == 1, "a Figment boss drops one Maw Fragment")
	for n in _arena.get_children():
		if n is LootPickup:
			n.queue_free()
	var inv := SlotInventory.new()
	for id in Pinnacle.FRAGMENT_IDS.slice(0, 3):
		inv.add(id)
	_check(Pinnacle.missing_fragments(inv) == [Pinnacle.FRAGMENT_IDS[3]] and not Pinnacle.consume_set(inv), "three pieces aren't a set")
	inv.add(Pinnacle.FRAGMENT_IDS[3])
	inv.add(Pinnacle.FRAGMENT_IDS[0])
	_check(Pinnacle.has_full_set(inv) and Pinnacle.consume_set(inv), "four different pieces are a set")
	_check(inv.count_of(Pinnacle.FRAGMENT_IDS[0]) == 1 and inv.count_of(Pinnacle.FRAGMENT_IDS[3]) == 0, "opening spends one of each")
	_check(Pinnacle.FRAGMENT_IDS.all(func(id): return CurrencyText.name_of(id).begins_with("Maw Fragment")), "fragments have names")
	_finished += 1

func _test_reality_engine() -> void:
	var engine := RealityEngine.new()
	var saved := GameState.inventory
	GameState.inventory = SlotInventory.new()
	var free := Pinnacle.free_entry
	Pinnacle.free_entry = true
	_check(engine._pinnacle_entries().all(func(e): return e["cost_text"] == "Free (testing)"), "free entry shows on the Reality Engine")
	Pinnacle.free_entry = false
	var entries := engine._pinnacle_entries()
	_check(entries.size() == Pinnacle.offered_bosses().size(), "the Reality Engine lists every offered Pinnacle boss")
	_check(not Pinnacle.offered_bosses().has("lord_of_the_elements") and Pinnacle.offered_bosses().has("aurelia"), "Aurelia replaces the Lord of the Elements there")
	_check(entries.all(func(e): return e["cost_text"] == "0/4 Fragments"), "and how many fragments you hold")
	_check(not entries[0]["on_buy"].call(), "it won't open without a full set")
	Pinnacle.free_entry = free
	GameState.inventory = saved
	engine.free()
	_finished += 1

func _test_pinnacle_arena() -> void:
	_arena.queue_free()
	_player = null
	await _frames(2)
	for boss_id in Pinnacle.BOSSES:
		GameState.pending_pinnacle = boss_id
		var arena: PinnacleArena = load(ARENA).instantiate()
		add_child(arena)
		await _frames(3)
		var boss := arena.boss
		var expected: String = Pinnacle.BOSSES[boss_id]["name"]
		_check(boss is PinnacleBoss and boss.get_display_name().contains(expected), "%s: the arena spawns the chosen boss (%s)" % [boss_id, boss.get_display_name()])
		_check(GameState.pending_pinnacle == "", "%s: the choice is used up" % boss_id)
		# Each later phase opens with an ability and unlocks new ones (Ataras
		# has two phases; the others three).
		var phases: int = boss.boss_brain.phase_thresholds.size() + 1
		_check(phases >= 2 and boss.boss_brain.phase_openers.size() == phases - 1, "%s: %d phases, each later one opening with an ability" % [boss_id, phases])
		_check(boss.boss_brain.abilities.any(func(a): return a.min_phase == phases), "%s: the last phase unlocks new abilities" % boss_id)
		boss.health.apply_damage(boss.health.max_health * 2.0)
		await _frames(3)
		var portal := arena.get_children().filter(func(n): return n is Portal)
		_check(portal.size() == 1, "%s: killing it opens a portal home" % boss_id)
		var loot := arena.get_children().filter(func(n): return n is LootPickup)
		_check(loot.size() >= 1, "%s: it drops loot (no guaranteed Unique any more)" % boss_id)
		arena.queue_free()
		await _frames(3)
	_check(Pinnacle.BOSSES["herald_of_the_maw"]["name"] == "Herald of the Maw", "Xalatath goes by a placeholder name")
	_finished += 1

## Lord of the Elements: hovers in the bay, wide body, orbs become sigils
## that cut the damage of other elements and raise his current one.
## A boss landing a lucky hit on the test's player used to kill it, and the
## death screen paused the tree, stalling every timed check after it.
func _sturdy_player() -> void:
	get_tree().paused = false
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		player.health.max_health = 1.0e7
		player.health.current_health = 1.0e7

func _test_lord_sigils() -> void:
	GameState.pending_pinnacle = "lord_of_the_elements"
	var arena: PinnacleArena = load(ARENA).instantiate()
	add_child(arena)
	await _frames(3)
	_sturdy_player()
	var lord := arena.boss as LordOfTheElements
	_check(lord != null and lord.immovable, "the Lord hovers in place")
	var bay := arena.to_global(PinnacleArena.BAY_SPAWN_LOCAL)
	_check(lord.global_position.distance_to(bay) < 0.5, "he floats in the crescent's empty bay")
	_check(lord.body_radius >= LordOfTheElements.BODY_RADIUS, "his body is wide enough to reach from the edge")
	var edge := arena.to_global(Vector3(0, 0, PinnacleArena.CUT_OFFSET - PinnacleArena.CUT_RADIUS - 0.5))
	_check(lord.distance_to_body(edge) < 2.0, "melee standing on the edge is within reach (%.2f m)" % lord.distance_to_body(edge))
	var start := lord.global_position
	lord.apply_knockback(Vector3(30, 0, 0))
	await _frames(10)
	_check(lord.global_position.distance_to(start) < 0.05, "he can't be knocked around")
	_check(lord._orbs.size() == 3, "his three planets are the elements")
	await _seconds(LordOfTheElements.ORB_FLIGHT + 0.6)
	var sigils := get_tree().get_nodes_in_group("element_sigil")
	_check(sigils.size() == 3, "the orbs land as three sigils (%d)" % sigils.size())
	var elements := sigils.map(func(s): return s.element)
	_check(elements.has(Constants.DamageType.FIRE) and elements.has(Constants.DamageType.COLD) and elements.has(Constants.DamageType.LIGHTNING), "one sigil per element")
	var floor_ok := true
	for s in sigils:
		var local := arena.to_local(s.global_position)
		var outer := Vector2(local.x, local.z).length()
		var from_cut := Vector2(local.x, local.z - PinnacleArena.CUT_OFFSET).length()
		floor_ok = floor_ok and outer + ElementSigil.RADIUS <= PinnacleArena.OUTER_RADIUS + 0.5 and from_cut - ElementSigil.RADIUS >= PinnacleArena.CUT_RADIUS - 0.5
	_check(floor_ok, "every sigil sits on the crescent")
	_check(lord.get_cast_origin().distance_to(lord.global_position) > 1.0, "spells leave from the active orb")
	var player := get_tree().get_first_node_in_group("player") as Player
	player.set_physics_process(false)
	var brain := lord.boss_brain
	brain.set_physics_process(false)  # every cast below is driven by hand
	# The cycle and the orb you can hurt.
	lord._set_element(Constants.DamageType.FIRE)
	_check(lord.element_after(1) == Constants.DamageType.COLD and lord.element_after(2) == Constants.DamageType.LIGHTNING, "the cycle runs Fire, Cold, Lightning")
	var fire_orb: ElementOrb = lord._orbs[Constants.DamageType.FIRE]["body"]
	var cold_orb: ElementOrb = lord._orbs[Constants.DamageType.COLD]["body"]
	_check(fire_orb != null and cold_orb != null, "every orb has a body to hit")
	_check(fire_orb.is_exposed() and not cold_orb.is_exposed(), "only the active element's orb is exposed")
	_check(not cold_orb.take_damage(1.0e6, Constants.DamageType.KINETIC), "a hidden orb ignores hits")
	var lord_life := lord.health.current_health
	fire_orb.take_damage(fire_orb.integrity_max + 1.0, Constants.DamageType.KINETIC)
	_check(lord.is_overloaded(Constants.DamageType.FIRE), "enough damage overloads the orb")
	_check(lord.status_effects.has_effect("stun"), "the backlash stuns him")
	_check(is_equal_approx(lord.health.current_health, lord_life), "hitting the orb doesn't hurt his Life")
	_check(lord.current_element != Constants.DamageType.FIRE and lord.element_after(1) != Constants.DamageType.FIRE and lord.element_after(2) != Constants.DamageType.FIRE, "Fire drops out of the cycle")
	var second: ElementOrb = lord._orbs[lord.current_element]["body"]
	second.take_damage(second.integrity_max + 1.0, Constants.DamageType.KINETIC)
	_check(lord._enabled_elements().size() == 1 and not lord.is_orb_exposed(lord.current_element), "the last element left can't be overloaded")
	lord._overloaded_until.clear()
	lord.status_effects.clear_all_effects()
	# Reactions between his own spells.
	var reactions: ElementReactions = lord.reactions
	_check(reactions != null, "he has a reaction tracker")
	var burst := brain.find("elemental_burst")
	var spot: Vector3 = sigils[0].global_position
	var pool := brain.find("conflagration")
	brain._hazards.append({"node": BossTelegraph.circle(arena, spot, pool.radius, 0.01, Color.RED), "center": spot, "ability": pool, "left": 6.0, "tick": 1.0})
	lord._strike_elements[spot] = Constants.DamageType.COLD
	brain.ground_struck.emit(burst, spot, burst.radius)
	_check(brain.hazard_count() == 0 and reactions.steam.size() == 1, "cold on a fire pool puts it out as steam")
	_check(reactions.frost.size() == 1, "cold leaves chilled ground")
	player.global_position = spot
	_check(lord.player_hidden() and not lord.can_use_ability(burst), "he can't aim at you inside the steam")
	_check(lord.can_use_ability(brain.find("cataclysm")), "Cataclysm still comes")
	player.global_position = spot + Vector3(30, 0, 0)
	# Lightning on chilled ground near him chains into him.
	var near_lord: Vector3 = lord.global_position + (arena.to_global(PinnacleArena.band_midpoint(0.0)) - lord.global_position).normalized() * 4.0
	near_lord.y = spot.y
	lord._strike_elements[near_lord] = Constants.DamageType.COLD
	brain.ground_struck.emit(burst, near_lord, burst.radius)
	var before: float = lord.health.current_health + lord._ward_current
	lord._strike_elements[near_lord] = Constants.DamageType.LIGHTNING
	brain.ground_struck.emit(burst, near_lord, burst.radius)
	_check(lord.health.current_health + lord._ward_current < before, "lightning running along chilled ground by him hurts him (%.0f)" % (before - lord.health.current_health - lord._ward_current))
	var frost_before := reactions.frost.size()
	lord.status_effects.clear_all_effects()
	before = lord.health.current_health + lord._ward_current
	lord._strike_elements[near_lord] = Constants.DamageType.FIRE
	brain.ground_struck.emit(burst, near_lord, burst.radius)
	_check(reactions.frost.size() < frost_before and lord.health.current_health + lord._ward_current < before, "fire shatters chilled ground and the shards hit him")
	lord.status_effects.clear_all_effects()
	# Cataclysm: only the sigil two casts ahead shelters you.
	var cataclysm := brain.find("cataclysm")
	cataclysm.telegraph = 0.3
	lord._set_element(Constants.DamageType.LIGHTNING)  # Cataclysm itself will be Fire, so Lightning is safe
	var safe_sigil: ElementSigil = sigils.filter(func(s): return s.element == Constants.DamageType.LIGHTNING)[0]
	var wrong_sigil: ElementSigil = sigils.filter(func(s): return s.element == Constants.DamageType.COLD)[0]
	player.health.current_health = player.health.max_health
	player.ward.current_ward = 0.0
	player.global_position = safe_sigil.global_position + Vector3(0, 0.1, 0)
	await lord._cataclysm(cataclysm)
	_check(lord.cataclysm_safe == Constants.DamageType.LIGHTNING, "the safe sigil is the element two casts after Cataclysm")
	_check(not lord.last_cataclysm_struck and player.health.current_health == player.health.max_health, "inside the safe sigil Cataclysm does nothing")
	player.global_position = wrong_sigil.global_position + Vector3(0, 0.1, 0)
	player.parry_handler.is_invulnerable = true  # it's lethal: a death screen would pause the test
	player.parry_handler._invuln_timer = 5.0
	lord._set_element(Constants.DamageType.LIGHTNING)
	await lord._cataclysm(cataclysm)
	_check(lord.last_cataclysm_struck, "any other sigil doesn't save you")
	player.parry_handler.is_invulnerable = false
	player.health.current_health = player.health.max_health
	# Phase 3: he comes down and fights up close.
	brain.phase = 3
	await lord._descend()
	_check(lord.descended and not lord.immovable, "in phase 3 he lands on the crescent and walks")
	_check(lord.global_position.distance_to(arena.lord_landing_spot()) < 0.5, "he lands at the crescent's middle")
	_check(not lord.can_use_ability(burst) and not lord.is_orb_exposed(lord.current_element), "down here no ranged spells, and the orbs are fused")
	# Hold him still with his ordinary melee off: only the combos under test may hit.
	lord.set_physics_process(false)
	lord.get_node("MeleeAttack").set_physics_process(false)
	lord.status_effects.clear_all_effects()
	lord._set_element(Constants.DamageType.LIGHTNING)
	_check(lord.can_use_ability(brain.find("fire_combo")) and not lord.can_use_ability(brain.find("cold_strike")), "the combo follows the cycle")
	player.global_position = lord.global_position + Vector3(0, 0, 0) + (player.global_position - lord.global_position).normalized() * 3.0
	player.global_position.y = lord.global_position.y + 0.1
	player.global_position = lord.global_position + Vector3(0, 0.1, 0) + (lord.global_position - arena.to_global(PinnacleArena.BAY_SPAWN_LOCAL)).normalized() * 3.0
	var cold := brain.find("cold_strike")
	cold.telegraph = 0.2
	player.health.current_health = player.health.max_health
	await lord.cast_custom(cold)
	_check(player.health.current_health < player.health.max_health and player.status_effects.has_effect("freeze"), "an unparried Cold Strike freezes you")
	player.status_effects.clear_all_effects()
	lord.composure.end_broken_state()
	lord.stance.reset()
	var stance_before: float = lord.stance.current_stance
	player.parry_handler.parry_window_seconds = 5.0
	player.parry_handler.start_parry_window()
	player.health.current_health = player.health.max_health
	await lord.cast_custom(cold)
	_check(player.health.current_health == player.health.max_health and lord.stance.current_stance < stance_before, "a parried blow does nothing to you and costs him Composure")
	player.parry_handler.parry_window_seconds = 0.18
	var feint := brain.find("lightning_feint")
	player.health.current_health = player.health.max_health
	player.parry_handler.start_parry_window()  # an early parry, timed to the feint
	await lord.cast_custom(feint)
	_check(player.health.current_health < player.health.max_health, "parrying the feint too early lets the late strike land")
	var old := sigils.duplicate()
	lord.boss_brain.phase_changed.emit(2)
	await _seconds(LordOfTheElements.ORB_FLIGHT + 1.0)
	var moved := get_tree().get_nodes_in_group("element_sigil")
	_check(moved.size() == 3 and not moved.any(func(s): return old.has(s)), "a new phase moves the sigils")
	lord.health.apply_damage(lord.health.max_health * 2.0)
	await _seconds(0.8)
	_check(get_tree().get_nodes_in_group("element_sigil").is_empty(), "the sigils fade when he dies")
	arena.queue_free()
	await _frames(2)
	_finished += 1

## Herald of the Maw: her round arena over the void, its plates, the Anchor
## pylons, the Maw opening in phase 3, and death off the edge.
func _test_maw_arena() -> void:
	GameState.pending_pinnacle = "herald_of_the_maw"
	var arena: PinnacleArena = load(ARENA).instantiate()
	add_child(arena)
	await _frames(3)
	_sturdy_player()
	var maw := arena.maw
	var herald := arena.boss as Xalatath
	_check(maw != null and herald != null, "the Herald gets the Maw arena")
	if maw == null or herald == null:
		arena.queue_free()
		return
	_check(arena.get_node_or_null("Boundary") == null, "there's no wall at the edge")
	_check(maw.dais_plates.size() == 4 and maw.inner_plates.size() == 8 and maw.outer_plates.size() == 8, "dais, inner and outer rings of plates")
	_check(maw.pylons.size() == 4 and maw.pylons_standing() == 4, "four Anchor pylons")
	_check(is_equal_approx(herald._model_root.scale.x, 1.4), "she's sized up")
	var player := get_tree().get_first_node_in_group("player") as Player
	_player = player
	_check(maw.plate_at(player.global_position) != null and maw.plate_at(herald.global_position) != null, "both start on the floor")
	_check(herald.arena() == maw, "she finds her arena")
	player.set_physics_process(false)
	herald.set_physics_process(false)
	herald.boss_brain.set_physics_process(false)
	for n in ["MeleeAttack", "RangedAttack"]:
		herald.get_node(n).set_physics_process(false)
	herald.boss_brain._player = player

	# Her melee lands from as far as it starts (it used to whiff from her stop distance).
	var melee := herald.get_node("MeleeAttack") as EnemyMeleeAttack
	var hit_sphere := herald.attack_hitbox.get_node("CollisionShape3D").shape as SphereShape3D
	_check(hit_sphere.radius >= melee.attack_range, "her strike sphere reaches her melee range (%.1f >= %.1f)" % [hit_sphere.radius, melee.attack_range])
	var plate_spot := maw.to_global(maw.inner_plates[4].center_local())
	herald.global_position = plate_spot + Vector3(0, 0.05, 0)
	player.global_position = herald.global_position + Vector3(herald.stop_distance + 0.4, 0.05, 0)
	_heal_player()
	melee.set_physics_process(true)
	await _seconds(melee.telegraph_duration + melee.strike_duration + 0.3)
	melee.set_physics_process(false)
	melee.interrupt()
	_check(_hurt() > 0.0, "her Void Lash hits a player just past her stop distance")
	# Channels hold the channel clip and root her; a summon at the cap isn't picked.
	herald.begin_channel(1.0)
	_check(herald.is_attack_locked() and String(herald._anim_controller._state_machine.get_current_node()) == "Attack", "a channel plays and roots her")
	var hollow := herald.boss_brain.find("call_the_hollow")
	var full: Array[Node] = []
	for i in BossBrain.SUMMON_CAP:
		var dummy := EnemyRoster.create_unit("maw_touched_soldier")
		arena.add_child(dummy)
		dummy.process_mode = Node.PROCESS_MODE_DISABLED
		dummy.global_position = maw.to_global(Vector3(0, 0.1, -15.0))
		full.append(dummy)
	herald.boss_brain._summoned = full
	herald.boss_brain.phase = 2
	var picked_hollow := false
	for i in 40:
		herald.boss_brain._cooldowns.clear()
		var pick := herald.boss_brain._pick(10.0)
		picked_hollow = picked_hollow or pick == hollow
	_check(not picked_hollow, "at the summon cap Call the Hollow isn't cast")
	for dummy in full:
		dummy.queue_free()
	herald.boss_brain._summoned.clear()
	herald.boss_brain.phase = 1
	await _frames(2)

	# Void Rift running out cracks the floor; a hit drops cracked outer plates only.
	var rift := herald.boss_brain.find("void_rift")
	var outer: MawPlate = maw.outer_plates[2]
	var inner: MawPlate = maw.inner_plates[2]
	for plate in [outer, inner]:
		herald.boss_brain.hazard_ended.emit(rift, maw.to_global(plate.center_local()), rift.radius)
	_check(outer.state == MawPlate.State.CRACKED and inner.state == MawPlate.State.CRACKED, "an expired Void Rift cracks the plates under it")
	_check(maw.dais_plates.all(func(p): return p.state == MawPlate.State.INTACT), "the dais doesn't crack")
	for plate in [outer, inner]:
		herald.boss_brain.ground_struck.emit(rift, maw.to_global(plate.center_local()), 2.0)
	_check(outer.state == MawPlate.State.FALLING, "a hit on a cracked outer plate drops it")
	_check(inner.state == MawPlate.State.CRACKED, "inner plates never fall")
	await _seconds(MawArena.STRIKE_FALL_WARNING + 0.2)
	var shapes_off := outer.get_children().filter(func(c): return c is CollisionShape3D).all(func(c): return c.disabled)
	_check(outer.state == MawPlate.State.GONE and shapes_off, "the fallen plate is gone, collision and all")

	# Standing on a cracked plate builds Entropic stacks; stepping off clears them.
	player.global_position = maw.to_global(inner.center_local()) + Vector3(0, 0.1, 0)
	_heal_player()
	await _seconds(2.1)
	_check(maw.entropy_stacks >= 1.5, "stacks build on a cracked plate (%.1f)" % maw.entropy_stacks)
	_check(_hurt() > 0.0, "and they hurt")
	player.global_position = maw.to_global(maw.inner_plates[5].center_local()) + Vector3(0, 0.1, 0)
	await _frames(2)
	_check(maw.entropy_stacks == 0.0, "stepping off an intact plate clears them")

	# Pylons: shelter against the pull, stun a Lunge, raise the Lens odds.
	var storm: MawPylon = maw.pylons[1]
	player.global_position = storm.global_position + Vector3(-2.0, 0.1, 0)
	_check(herald.is_player_anchored(player), "a pylon anchors a player beside it")
	player.global_position = storm.global_position + Vector3(-6.0, 0.1, 0)
	_check(not herald.is_player_anchored(player), "but not one out of its reach")
	var reach := herald.body_radius + MawPylon.RADIUS + 0.2
	herald.global_position = storm.global_position + Vector3(0, 0.05, reach)
	# Void Beam: a standing pylon cuts it short.
	var blocked := herald.beam_length(herald.global_position, Vector3(0, 0, -1))
	_check(absf(blocked - (reach - MawPylon.RADIUS)) < 0.1, "a pylon blocks the Void Beam (%.2f m)" % blocked)
	_check(is_equal_approx(herald.beam_length(herald.global_position, Vector3(0, 0, 1)), Xalatath.BEAM_LENGTH), "an open line lets the beam reach full length")
	var turns: Array[float] = []
	for p in [1, 2, 3]:
		herald.boss_brain.phase = p
		turns.append(herald.beam_turn_deg_per_sec())
	_check(turns == [20.0, 40.0, 60.0], "the Void Beam turns 20 degrees a second faster each phase (%s)" % [turns])
	# Shadow Lunge's spin slash: phases 2 and 3 only.
	var lunge: BossAbility = herald.boss_brain.abilities.filter(func(ab: BossAbility): return ab.id == "shadow_lunge")[0]
	player.ward.current_ward = 0.0
	var hp_before := player.health.current_health
	player.global_position = herald.global_position + Vector3(2.5, 0.1, 0)
	herald.boss_brain.phase = 1
	herald.on_charge_end(lunge)
	await get_tree().create_timer(Xalatath.LUNGE_SLASH_TELEGRAPH + 0.2).timeout
	_check(is_equal_approx(player.health.current_health, hp_before), "no spin slash after a phase 1 Lunge")
	herald.boss_brain.phase = 2
	herald.on_charge_end(lunge)
	await get_tree().create_timer(Xalatath.LUNGE_SLASH_TELEGRAPH + 0.2).timeout
	_check(player.health.current_health < hp_before, "a phase 2 Lunge ends in a spin slash that hits all round her")
	herald.boss_brain.phase = 1
	_check(not herald.blocks_charge(Vector3(0, 0, 1)), "lunging away from a pylon goes on")
	_check(herald.blocks_charge(Vector3(0, 0, -1)) and herald.status_effects.is_stunned(), "lunging into a pylon stuns her")
	_check(herald.composure.is_broken, "slamming into a pylon opens a Riposte window")
	herald.composure.end_broken_state()
	herald.status_effects.clear_all_effects()
	_check(Pinnacle.maw_lens_chance(4) > Pinnacle.maw_lens_chance(3) and Pinnacle.maw_lens_chance(0) > 0.0, "each standing pylon raises the Lens chance")

	# A summoned Maw-touched soldier walks to a pylon and shatters it with a channel.
	var unit := EnemyRoster.create_unit("maw_touched_soldier")
	arena.add_child(unit)
	unit.global_position = maw.to_global(Vector3(0, 0.1, -15.0))
	await _frames(2)
	unit.set_physics_process(false)
	herald.on_unit_summoned(unit)
	var channels := unit.get_children().filter(func(c): return c is MawChannel)
	var ash: MawPylon = maw.pylons[0]
	_check(channels.size() == 1 and channels[0].pylon == ash and unit.move_target == ash, "a Maw-touched soldier heads for the nearest pylon")
	var attack: Node = unit.get_node_or_null("MeleeAttack") if unit.has_node("MeleeAttack") else unit.get_node_or_null("RangedAttack")
	_check(attack != null and not attack.is_physics_processing(), "and doesn't fight on the way")
	if channels.size() == 1:
		channels[0].progress = 0.95
		await _seconds(0.6)
	_check(not ash.alive and maw.pylons_standing() == 3, "a finished channel shatters the pylon")
	_check(maw.outer_plates[0].state == MawPlate.State.FALLING and maw.outer_plates[7].state == MawPlate.State.FALLING, "the plates beside it give way")
	await _frames(2)
	_check(unit.move_target == maw.pylons[3] or unit.move_target == maw.pylons[1], "the soldier moves on to another pylon")
	unit.health.apply_damage(unit.health.max_health * 10.0)
	await _frames(2)

	# Phase 3: the dais falls into the Maw, and Unmaking pulls toward it.
	herald.global_position = maw.to_global(Vector3(-9.5, 0.05, 0))
	herald.boss_brain.phase_changed.emit(3)
	_check(maw.maw_open and maw.dais_plates.all(func(p): return p.state == MawPlate.State.FALLING), "phase 3 opens the Maw")
	_check(herald.get_pull_center().distance_to(maw.maw_center()) < 0.01, "Unmaking pulls to the Maw")
	await _seconds(MawArena.MAW_OPEN_WARNING + 0.2)
	_check(maw.dais_plates.all(func(p): return p.state == MawPlate.State.GONE), "the dais is gone")
	var unmaking := herald.boss_brain.find("unmaking")
	_heal_player()
	player.global_position = maw.to_global(Vector3(11.5, 0.1, 0))
	herald.boss_brain.cast(unmaking)
	await _seconds(unmaking.telegraph + 0.1)
	_check(player._impulse.x < -1.0, "an unanchored player is dragged toward the Maw")
	await _seconds(1.0)
	_heal_player()
	player.global_position = storm.global_position + Vector3(-2.0, 0.1, 0)
	herald.boss_brain.cast(unmaking)
	await _seconds(unmaking.telegraph + 0.1)
	_check(player._impulse.length() < 0.01, "an anchored player holds")
	await _seconds(1.0)
	var bitten := maw.bite()
	_check(bitten != null and bitten.state == MawPlate.State.FALLING, "the open Maw eats an outer plate")
	# Knocked back over the open Maw she clings to the lip, and hits land harder.
	player.global_position = maw.to_global(Vector3(-12.0, 0.1, 0))
	herald.global_position = maw.to_global(Vector3(-7.0, 0.05, 0))
	var life_before: float = herald.health.current_health + herald._ward_current
	herald._knock_back()
	_check(maw.is_clinging() and herald.status_effects.is_stunned(), "with no floor behind her she clings to the lip")
	_check(maw.plate_at(herald.global_position) != null, "she hangs on to solid floor")
	await _seconds(MawArena.CLING_SEC + 0.2)
	_check(not maw.is_clinging() and herald.health.current_health + herald._ward_current < life_before, "the Maw drags at her before she climbs back")
	herald.status_effects.clear_all_effects()
	# Feed the Maw: hitting her hard enough breaks it.
	var feed := herald.boss_brain.find("feed_the_maw")
	_check(herald.can_use_ability(feed), "she can feed the open Maw")
	feed.telegraph = 0.6
	var standing_before := maw.outer_plates.filter(func(p): return p.is_solid()).size()
	herald.cast_custom(feed)
	await _seconds(0.7)
	EventBus.damage_dealt.emit(player, herald, herald.health.max_health, Constants.DamageType.KINETIC, false, false)
	await _seconds(0.8)
	_check(maw.outer_plates.filter(func(p): return p.is_solid()).size() == standing_before, "a broken feeding takes no plates")
	herald.status_effects.clear_all_effects()
	herald.cast_custom(feed)
	await _seconds(1.4)
	await _seconds(1.0)
	_check(maw.outer_plates.filter(func(p): return p.is_solid()).size() <= standing_before - MawArena.FEED_PLATES, "an unbroken feeding takes two plates at once")

	# The void: the Herald is put back on the inner ring, anything else dies.
	herald.global_position = maw.to_global(Vector3(0, -20, 0))
	await _frames(2)
	_check(herald.global_position.y > -1.0 and maw.plate_at(herald.global_position) in maw.inner_plates, "the Herald is pulled back from the void")
	player.global_position = maw.to_global(Vector3(30, -20, 0))
	await _frames(2)
	_check(not player.health.is_alive(), "falling off the edge kills")
	get_tree().paused = false  # the death screen pauses
	arena.queue_free()
	await _frames(3)
	_finished += 1

## Ataras's sand: traps and quicksand wedges hurt and slow the player.
func _test_sand_arena() -> void:
	GameState.pending_pinnacle = "ataras"
	var arena: PinnacleArena = load(ARENA).instantiate()
	add_child(arena)
	await _frames(3)
	_sturdy_player()
	var sand := arena.sand
	var boss := arena.boss
	var player := get_tree().get_first_node_in_group("player") as Player
	_check(sand != null and boss is Ataras, "Ataras gets the sand arena")
	if sand == null:
		arena.queue_free()
		return
	boss.set_physics_process(false)
	boss.boss_brain.set_physics_process(false)
	boss.global_position = sand.to_global(Vector3(0, 0.05, -20))
	player.set_physics_process(false)
	player.global_position = sand.to_global(Vector3(0, 0.1, 8))
	await _frames(2)
	var before := player.health.current_health
	sand.add_trap(player.global_position, 2.0)
	await _seconds(SandArena.TICK * 3.0)
	_check(player.health.current_health < before, "a sand trap hurts the player (%.0f -> %.0f)" % [before, player.health.current_health])
	_check(player.status_effects.has_effect("slow"), "a sand trap slows the player")
	sand.traps.clear()
	player.status_effects.clear_all_effects()
	sand.wedges_active = true
	sand.wedges_dangerous = true
	sand.safe_wedge = (sand.wedge_of(player.global_position) + 1) % SandArena.WEDGES
	before = player.health.current_health
	await _seconds(SandArena.TICK * 3.0)
	_check(player.health.current_health < before, "quicksand hurts the player (%.0f -> %.0f)" % [before, player.health.current_health])
	_check(player.status_effects.has_effect("slow"), "quicksand slows the player")
	sand.end_wedges()
	# Range answer: only once engaged; a far-off player fills its timer and gets Mirage Step.
	var brain := boss.boss_brain
	brain._player = player
	boss.global_position = Vector3(sand.global_position.x, boss.global_position.y, sand.global_position.z)
	player.global_position = boss.global_position + Vector3(15, 0, 0)
	brain.engaged = false
	brain._far_time = 0.0
	brain._tick_range_answer(1.0)
	_check(brain._far_time == 0.0, "a boss that isn't engaged doesn't answer range")
	brain.engaged = true
	brain._tick_range_answer(1.0)
	_check(brain._far_time > 0.0, "a far-off player fills the range answer timer")
	_check(brain._take_range_answer().kind == BossAbility.Kind.BLINK, "Ataras answers range with Mirage Step")
	arena.queue_free()
	await _frames(3)
	_finished += 1
