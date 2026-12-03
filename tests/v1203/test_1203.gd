extends Node
## 2026-12-03 batch: gems, tierless modifier ranges, typed flat damage,
## the corruption overhaul and Strongboxes.
## Run: Godot --headless --path . res://tests/v1203/test_1203.tscn --quit-after 3000

const TEST_COUNT := 8
var _checks := 0
var _failures := 0
var _finished := 0

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _run() -> void:
	GameState.game_started = false
	_gems()
	_tierless()
	_flat_damage()
	_corruption()
	await _strongbox()
	_jump_puzzle()
	_covenants()
	_bounty_and_creatures()
	_check(_finished == TEST_COUNT, "every test ran to the end (%d/%d)" % [_finished, TEST_COUNT])
	print("TEST_1203 %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _gems() -> void:
	var ruby := Gem.make(Gem.Kind.RUBY, 3)
	_check(ruby.display_name == "Ruby", "middle grade keeps the plain name (%s)" % ruby.display_name)
	_check(Gem.make(Gem.Kind.RUBY, 1).display_name == "Cracked Ruby", "grade 1 is Cracked")
	var ring := ItemRoller.roll(40, 1.0, func(b: Item) -> bool: return b.equip_slot == Constants.EquipmentSlot.RING)
	var helm := ItemRoller.roll(40, 1.0, func(b: Item) -> bool: return b.equip_slot == Constants.EquipmentSlot.HELMET)
	_check(ring != null and helm != null, "rolled a ring and a helmet")
	if ring and helm:
		_check(ruby.affixes_for(helm)[0].stat_key == "increased_fire_damage", "ruby in gear: increased Fire damage (%s)" % ruby.affixes_for(helm)[0].stat_key)
		_check(ruby.affixes_for(ring)[0].stat_key == "added_fire_damage" and ruby.affixes_for(ring)[0].value_high > 0.0, "ruby in jewellery: flat Fire to attacks")
		helm.sockets = 1
		helm.socketed.append(Gem.make(Gem.Kind.EMERALD, 5))
		_check(helm.get_effective_affixes().any(func(a: ItemAffix): return a.stat_key == "crit_chance_increased"), "emerald in a helmet gives crit chance")
	var round_trip := ItemSerializer.from_dict(ItemSerializer.to_dict(ruby))
	_check(round_trip is Gem and (round_trip as Gem).kind == Gem.Kind.RUBY and (round_trip as Gem).grade == 3, "gem saves and loads")
	for k in Gem.Kind.size():
		_check(Gem.make(k, 5).bonus(true).description != "" and Gem.make(k, 5).bonus(false).description != "", "gem %d has both bonuses" % k)
	_finished += 1

func _tierless() -> void:
	var bad := 0
	var rolled := 0
	for i in 60:
		var item := ItemRoller.roll(70, 1.0, func(b: Item) -> bool: return b.equip_slot == Constants.EquipmentSlot.BODY_ARMOUR, Constants.ItemRarity.RARE)
		if item == null:
			continue
		for a in item.affixes:
			if a.is_implicit or a.tier <= 0:
				continue
			rolled += 1
			if a.description.contains("(Tier") or a.value < a.value_min - 0.6 or a.value > a.value_max + 0.6:
				bad += 1
				print("  bad: ", a.description, " ", a.value, " [", a.value_min, "-", a.value_max, "]")
	_check(rolled > 50 and bad == 0, "tierless rolls sit in their item-level range, no tier text (%d rolled, %d bad)" % [rolled, bad])
	# Low item level caps lower than high item level.
	var low := ModRange.bands(_res_affix(), -1)
	_check(not low.is_empty(), "resistance has bands")
	_finished += 1

func _res_affix() -> ItemAffix:
	var a := ItemAffix.new()
	a.stat_key = "fire_resistance"
	a.tier = 3
	a.value = 30.0
	return a

func _flat_damage() -> void:
	var lightning_low := FlatDamage.range_at(Constants.DamageType.LIGHTNING, 1, false)
	var lightning_top := FlatDamage.range_at(Constants.DamageType.LIGHTNING, 83, false)
	_check(lightning_top["hi_max"] > lightning_low["hi_max"] * 10.0, "lightning grows wild with level")
	var cold := FlatDamage.range_at(Constants.DamageType.COLD, 83, false)
	_check(cold["hi_max"] / cold["lo_min"] < lightning_top["hi_max"] / lightning_top["lo_min"], "cold is tighter than lightning")
	var affix := FlatDamage.roll(Constants.DamageType.FIRE, 60, true)
	_check(affix.value_high > affix.value and affix.stat_key == "local_added_fire_damage", "rolled local fire: %s" % affix.description)
	var weapon := ItemRoller.roll(60, 1.0, func(b: Item) -> bool: return b is Weapon and not (b as Weapon).is_conduit) as Weapon
	if weapon:
		var before := weapon.get_damage_range()
		weapon.affixes.append(affix)
		_check(weapon.get_damage_range().y > before.y, "local typed flat adds to the weapon's range")
		var shares := weapon.typed_damage_shares(null)
		_check(shares.has(Constants.DamageType.FIRE) and float(shares[Constants.DamageType.FIRE]) > 0.0, "fire share of the hit")
	_finished += 1

func _corruption() -> void:
	var counts := {}
	for i in 200:
		var item := ItemRoller.roll(70, 1.0, func(b: Item) -> bool: return b.equip_slot == Constants.EquipmentSlot.BODY_ARMOUR, Constants.ItemRarity.RARE)
		if item == null:
			continue
		var explicits := item.affixes.filter(func(a: ItemAffix): return not a.is_implicit).size()
		var outcome := CorruptionSystem.corrupt(item, 70)
		counts[outcome.tier] = int(counts.get(outcome.tier, 0)) + 1
		if outcome.tier == CorruptionSystem.OutcomeTier.OVERFLOW:
			_check(item.affixes.filter(func(a: ItemAffix): return not a.is_implicit).size() == explicits + 1, "overflow adds one modifier")
		if outcome.tier == CorruptionSystem.OutcomeTier.RESOCKET:
			_check(item.sockets >= 1 and item.sockets <= 4, "resocket within 1-4 on body armour (%d)" % item.sockets)
	print("  corruption tiers: ", counts)
	_check(counts.size() == 4, "all four corruption results happen")
	_finished += 1

func _strongbox() -> void:
	var box := Strongbox.new()
	box.kind = Strongbox.Kind.GEMCUTTER
	add_child(box)
	await get_tree().process_frame
	_check(box.roll_scale > 1.0, "gemcutter box rolls more than a chest")
	_check(Strongbox.roll_kind() in Strongbox.KINDS, "roll_kind gives a kind")
	box.queue_free()
	_finished += 1

func _jump_puzzle() -> void:
	_check(absf(JumpReach.apex() - 2.49) < 0.1, "jump apex about 2.5 m (%.2f)" % JumpReach.apex())
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for difficulty in [0.0, 0.5, 1.0]:
		var builder := JumpPuzzleBuilder.new()
		var holder := Node3D.new()
		add_child(holder)
		builder.build(holder, Vector3.ZERO, 0.0, 10, difficulty, rng)
		var ok := builder.platforms.size() == 11
		for hop: Dictionary in builder.hops:
			ok = ok and float(hop["limit"]) > 0.0 and float(hop["gap"]) < float(hop["limit"])
		_check(ok, "difficulty %.1f puzzle: 10 hops, every gap within reach" % difficulty)
		holder.queue_free()
	_finished += 1

func _covenants() -> void:
	GameState.covenants = {}
	var id := "ember_vigil"
	_check(Covenants.rank(id) == 0 and Covenants.recipes(id).is_empty(), "a new order starts unranked")
	Covenants.turn_in(id, 30)
	_check(Covenants.rank(id) == 2 and Covenants.recipes(id).size() == 2, "300 rep reaches rank 2 with two recipes")
	_check(not Covenants.take_keystone(id, "ash_mantle"), "no keystone before an Ascendancy")
	Covenants.choose_ascendancy(id, "pyrewarden")
	_check(not Covenants.take_keystone(id, "ash_mantle"), "no keystone without a trial point")
	for t in [1, 2, 2, 3, 4]:
		Covenants.complete_trial(id, t)
	_check(Covenants.keystone_points(id) == 4, "four trials give four points")
	for k in ["ash_mantle", "kindled_guard", "last_ember", "hearth_ward"]:
		Covenants.take_keystone(id, k)
	_check(not Covenants.take_keystone(id, "cinder_step"), "a fifth keystone is refused")
	_check(not Covenants.take_keystone(id, "pyre_chain"), "another Ascendancy's keystone is refused")
	for order: String in Covenants.ORDERS:
		for asc: String in Covenants.ORDERS[order]["ascendancies"]:
			var n: int = (Covenants.ORDERS[order]["ascendancies"][asc]["keystones"] as Array).size()
			_check(n >= 6 and n <= 10, "%s has 6-10 keystones (%d)" % [asc, n])
	GameState.covenants = {}
	_finished += 1

func _bounty_and_creatures() -> void:
	var ghoul: EnemyDefinition = load("res://data/enemies/definitions/hollowed_ghoul.tres")
	var golem: EnemyDefinition = load("res://data/enemies/definitions/synod_aether_golem.tres")
	_check(CreatureType.of(ghoul) == CreatureType.UNDEAD, "hollowed are undead")
	_check(CreatureType.of(golem) == CreatureType.AETHERIAL, "synod golems override to aetherial")
	var sheet := StatSheet.new()
	sheet.misc_bonus["damage_vs_undead"] = 50.0
	_check(is_equal_approx(CreatureType.damage_multiplier(sheet, ghoul), 1.5), "50% vs undead is x1.5 on a ghoul")
	_check(is_equal_approx(CreatureType.damage_multiplier(sheet, golem), 1.0), "and nothing on a golem")
	GameState.bounties = []
	var item := ItemRoller.roll(20)
	var bounty := BountyBoard.offer(item)
	_check(not bounty.is_empty() and GameState.bounties.size() == 1, "offering an item posts a bounty")
	bounty["type"] = CreatureType.UNDEAD
	bounty["kills"] = 2
	BountyBoard.record_kill(ghoul)
	var done := BountyBoard.record_kill(ghoul)
	_check(done.size() == 1 and GameState.bounties.is_empty(), "two undead kills finish a 2-kill undead bounty")
	GameState.bounties = []
	_finished += 1
