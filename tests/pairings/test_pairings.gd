extends Node
## Named material pairings (Pairings, PairingEffects): what makes one, saving,
## discovery, and each effect against live enemies.
## Run: Godot --headless --path . res://tests/pairings/test_pairings.tscn --quit-after 6000

var _checks := 0
var _failures := 0
var _player: Player
var _arena: Node3D

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	_test_crafting()
	_test_discovery()
	_test_text()
	var hub: Node = load("res://levels/hub/Hub.tscn").instantiate()
	add_child(hub)
	for i in 5:
		await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player") as Player
	_arena = Node3D.new()
	add_child(_arena)
	await _test_weapon_effects()
	await _test_player_effects()
	print("pairing tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _plan(style: StringName, picks: Dictionary, gems: Array[StringName] = [], fuel: StringName = &"", piece := -1) -> CraftPlan:
	var plan := CraftPlan.new()
	plan.style = StyleCatalog.get_def(style)
	plan.level = 100
	plan.picks = picks
	plan.gems = gems
	plan.fuel = fuel
	if piece >= 0:
		plan.piece = piece
	return plan

func _build(plan: CraftPlan) -> Item:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return CraftResolver.build_item(plan, rng)

func _test_crafting() -> void:
	var plans := {
		&"moonwound": _plan(&"blade", {&"main": &"silver", &"secondary": &"oak", &"trim": &"copper"}, [&"bloodstone"]),
		&"thunderhead": _plan(&"blade", {&"main": &"copper", &"secondary": &"oak", &"trim": &"linen"}, [&"topaz"]),
		&"brimstone": _plan(&"hafted", {&"main": &"iron", &"secondary": &"oak", &"trim": &"sulfur"}),
		&"cold_quench": _plan(&"blade", {&"main": &"steel", &"secondary": &"oak", &"trim": &"linen"}, [], &"frost_cordite"),
		&"nightfall": _plan(&"blade", {&"main": &"darksteel", &"secondary": &"black_dragonhide", &"trim": &"linen"}),
		&"rootbound": _plan(&"kite_shield", {&"main": &"steel", &"secondary": &"stormhide", &"liner": &"linen", &"trim": &"oak"}, [&"moss_agate"]),
		&"burial_shroud": _plan(&"cloth_robe", {&"main": &"linen", &"secondary": &"linen", &"trim": &"salt"}),
		&"stormsail": _plan(&"cloth_robe", {&"main": &"canvas", &"secondary": &"stormhide", &"trim": &"linen"}),
	}
	for id: StringName in plans:
		var plan: CraftPlan = plans[id]
		if plan.style == null:
			_check(false, "%s: style exists" % id)
			continue
		for role: StringName in plan.picks:
			var slot: Dictionary = plan.style.get_slot(role)
			_check(not slot.is_empty() and plan.style.allows(role, MaterialCatalog.get_def(plan.picks[role])), "%s: %s fits %s of %s" % [id, plan.picks[role], role, plan.style.id])
		_check(plan.gems.size() <= CraftResolver.socket_count(plan.style, plan.level, plan.piece), "%s: has the sockets" % id)
		var item := _build(plan)
		_check(item != null and item.pairing == id, "%s is made (%s)" % [id, item.pairing if item else &"no item"])
		if item:
			_check(is_equal_approx(Pairings.value_of(item), Pairings.PAIRS[id]["max"] * (float(CraftResolver.PIECE_SHARE.get(item.equip_slot, 1.0)) if Pairings.PAIRS[id]["kind"] == "armour" else 1.0)), "%s: full strength at level 100" % id)
			var back := ItemSerializer.from_dict(ItemSerializer.to_dict(item))
			_check(back.pairing == id, "%s survives a save" % id)
	_check(Pairings.matches(_plan(&"kite_shield", {&"main": &"iron", &"trim": &"sulfur"})).is_empty(), "a weapon pairing does nothing in a shield")
	var both := _plan(&"blade", {&"main": &"copper", &"secondary": &"silver", &"trim": &"linen"}, [&"topaz", &"bloodstone"])
	_check(Pairings.matches(both).size() == 2, "two pairings can match")
	both.pairing = &"thunderhead"
	_check(_build(both).pairing == &"thunderhead", "the player's choice wins")

func _test_discovery() -> void:
	var p := CraftingProgress.new()
	p.note_material(&"silver")
	_check(not p.pairing_found(&"moonwound"), "one material isn't enough")
	p.note_material(&"bloodstone")
	_check(p.pairing_found(&"moonwound") and p.pairings.size() == 1, "owning both teaches it")
	var back := CraftingProgress.from_dict(p.to_dict())
	_check(back.pairing_found(&"moonwound") and back.seen_materials.has(&"silver"), "discoveries are saved")
	var plan := _plan(&"blade", {&"main": &"silver"})
	_check(Pairings.completes(plan, &"gem0", &"bloodstone", p) == &"moonwound", "the partner is marked")
	_check(Pairings.completes(plan, &"gem0", &"bloodstone", CraftingProgress.new()) == &"", "but not before it's found")
	plan.gems = [&"bloodstone"]
	_check(Pairings.completes(plan, &"trim", &"bloodstone", p) == &"", "and not once it's in")
	GameState.carry(&"iron", 1)
	GameState.carry(&"sulfur", 1)
	_check(GameState.crafting.pairing_found(&"brimstone"), "picking materials up counts")

func _text_in(node: Node) -> String:
	var texts: Array[String] = []
	for c in node.find_children("*", "", true, false):
		if c.get("text") is String:
			texts.append(c.get("text"))
	return " | ".join(texts)

func _card(content: Variant) -> String:
	var card: ItemCard = load("res://ui/item_card/ItemCard.tscn").instantiate()
	add_child(card)
	if content is Item:
		card.display_item(content)
	else:
		card.display_currency(content, 1)
	var text := _text_in(card)
	card.free()
	return text

func _wiki() -> String:
	var wiki := CraftingWiki.new()
	add_child(wiki)
	var text := _text_in(wiki)
	wiki.free()
	return text

func _test_text() -> void:
	GameState.crafting = CraftingProgress.new()
	# The Iron and Sulfur still carried from _test_discovery teach Brimstone.
	var item := _build(_plan(&"blade", {&"main": &"silver", &"secondary": &"oak", &"trim": &"copper"}, [&"bloodstone"]))
	_check(_card(&"silver").contains("Pairs with a dark green gem, in a weapon."), "a clue on Silver")
	_check(_card(&"bloodstone").contains("Pairs with a pale metal, in a weapon."), "a clue on Bloodstone")
	_check(not _card(&"ruby").contains("Pairs with"), "nothing on a material without one")
	_check(not _card(item).contains("Moonwound"), "an unfound pairing stays secret on gear")
	_check(_wiki().contains("1 of 8 found") and not _wiki().contains("Moonwound"), "the wiki lists only found ones")
	GameState.crafting.find_pairing(&"moonwound")
	_check(_card(&"silver").contains("Moonwound: with Bloodstone"), "found: the card names it")
	_check(_card(item).contains("restore Life equal to 4% of the damage"), "found: the item shows its number")
	_check(_wiki().contains("2 of 8 found") and _wiki().contains("Moonwound"), "found: the wiki lists it")

func _enemy(offset: Vector3) -> Enemy:
	var enemy := EnemyRoster.create_unit("hollowed_shambler")
	_arena.add_child(enemy)
	enemy.set_physics_process(false)
	enemy.global_position = _player.global_position + offset
	enemy.evasion_value = 0.0
	enemy.armor_value = 0.0
	enemy.health.max_health = 100000.0
	enemy.health.current_health = 100000.0
	enemy.status_effects.threshold_scale = 0.0
	return enemy

func _wear(id: StringName) -> void:
	var item := Item.new()
	item.pairing = id
	item.item_level = 100
	item.equip_slot = Constants.EquipmentSlot.BODY_ARMOUR
	var items: Array[Item] = [item]
	_player.pairing_effects.refresh(items)

func _bare() -> void:
	var none: Array[Item] = []
	_player.pairing_effects.refresh(none)

func _hit(enemy: Enemy, crit := false) -> float:
	var before := enemy.health.current_health
	enemy.take_damage(100.0, Constants.DamageType.KINETIC)
	var lost := before - enemy.health.current_health
	EventBus.damage_dealt.emit(_player, enemy, lost, Constants.DamageType.KINETIC, false, crit)
	return lost

func _with_ward_down(enemy: Enemy) -> bool:
	var full := enemy._ward_current
	enemy._ward_current = 0.0
	var none := is_equal_approx(_player.pairing_effects.hit_multiplier(enemy), 1.0)
	enemy._ward_current = full
	return none and _player.pairing_effects.hit_multiplier(enemy) > 1.0

func _settle() -> void:
	for i in 3:
		await get_tree().process_frame

func _test_weapon_effects() -> void:
	_player.health.max_health = 10000.0
	_player.health.current_health = 5000.0
	var a := _enemy(Vector3(0, 0, -3))
	var b := _enemy(Vector3(2, 0, -3))
	await _settle()
	# Nightfall: only against full Life.
	a._ward_current = 0.0
	var plain := _hit(a)
	a.health.current_health = a.health.max_health
	a._ward_current = a.get_ward_max()
	_wear(&"nightfall")
	_check(a.get_ward_max() <= 0.0 or _with_ward_down(a), "Nightfall: missing Ward counts as hurt")
	a._ward_current = 0.0
	a._ward_pool = 0.0
	_wear(&"nightfall")
	_check(is_equal_approx(_hit(a), plain * 1.5), "Nightfall: 50% more on an unhurt enemy")
	_check(is_equal_approx(_hit(a), plain), "Nightfall: nothing on a hurt one")
	# Moonwound: only against Bleeding.
	_wear(&"moonwound")
	var life := _player.health.current_health
	_hit(a)
	_check(is_equal_approx(_player.health.current_health, life), "Moonwound: no Life without Bleed")
	a.status_effects.apply_effect("bleed", _player, 1.0)
	var dealt := _hit(a)
	_check(is_equal_approx(_player.health.current_health, life + dealt * 0.04), "Moonwound: 4% of the hit as Life")
	# Cold Quench: only on critical hits.
	_wear(&"cold_quench")
	_hit(a)
	_check(not a.status_effects.has_effect("chill"), "Cold Quench: not on normal hits")
	_hit(a, true)
	_check(a.status_effects.has_effect("chill"), "Cold Quench: critical hits Chill")
	# Thunderhead: arcs once, and the arc doesn't bounce back.
	_wear(&"thunderhead")
	var b_life := b.health.current_health
	a.status_effects.apply_effect("shock", _player, 0.0)
	await _settle()
	_check(b.status_effects.has_effect("shock") and b.health.current_health < b_life, "Thunderhead: Shocks and hurts the enemy nearby")
	var after := b.health.current_health
	a.status_effects.apply_effect("shock", _player, 0.0)
	await _settle()
	_check(is_equal_approx(b.health.current_health, after), "Thunderhead: at most once a second")
	# Brimstone: only when the enemy dies Ignited.
	_wear(&"brimstone")
	var c := _enemy(Vector3(1, 0, -4))
	var d := _enemy(Vector3(1, 0, -2))
	await _settle()
	b_life = b.health.current_health
	d.take_damage(1000000.0, Constants.DamageType.KINETIC)
	await _settle()
	_check(is_equal_approx(b.health.current_health, b_life), "Brimstone: nothing without Ignite")
	c.status_effects.apply_effect("ignite", _player, 1.0)
	c.take_damage(1000000.0, Constants.DamageType.KINETIC)
	await _settle()
	_check(b.health.current_health < b_life and b.status_effects.has_effect("ignite"), "Brimstone: bursts and Ignites")
	_bare()
	_arena.queue_free()
	await _settle()

func _test_player_effects() -> void:
	# Rootbound.
	_wear(&"rootbound")
	_player.health.current_health = 5000.0
	var fx := _player.pairing_effects
	_player.shield_block.is_raised = false
	fx._physics_process(1.0)
	_check(is_equal_approx(_player.health.current_health, 5000.0), "Rootbound: nothing with the shield down")
	_player.shield_block.is_raised = true
	fx._physics_process(1.0)
	_check(absf(_player.health.current_health - 5000.0 - _player.health.max_health * 0.03) < 1.0, "Rootbound: 3% Life a second while raised")
	_player.shield_block.is_raised = false
	# Burial Shroud: 45% shorter Ailments, other effects untouched.
	var status := _player.status_effects
	_bare()
	var lengths := {}
	for worn in [false, true]:
		if worn:
			_wear(&"burial_shroud")
		for id in ["shock", "ignite", "slow"]:
			status._timers.erase(id)
			status.apply_forced(id, null, 10.0)
			lengths[[id, worn]] = status._timers.get(id, 0.0)
			status._timers.erase(id)
	for id in ["shock", "ignite"]:
		_check(lengths[[id, false]] > 0.0 and absf(lengths[[id, true]] / lengths[[id, false]] - 0.55) < 0.01, "Burial Shroud: %s is 45%% shorter" % id)
	_check(is_equal_approx(lengths[["slow", true]], lengths[["slow", false]]), "Burial Shroud: only Ailments")
	# Stormsail.
	_wear(&"stormsail")
	var slow := _player.get_move_speed_multiplier()
	_player.dashed.emit(Vector3.FORWARD)
	_check(is_equal_approx(_player.get_move_speed_multiplier(), slow * 1.25), "Stormsail: 25% faster after a dash")
	fx._fast_until_msec = 0
	_check(is_equal_approx(_player.get_move_speed_multiplier(), slow), "Stormsail: and it ends")
	_bare()
	await _settle()
