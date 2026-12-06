extends Node
## 2026-12-06 batch: nameplate options, PerkOrb extract/apply/save, gems in
## the Currency tab, base unlock levels, settings and wiki pages build.
## Run: Godot --headless --path . res://tests/v1206/test_v1206.tscn --quit-after 600

var _checks := 0
var _failures := 0

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _run() -> void:
	GameState.game_started = false
	# Nameplates: unhurt shows a name only, hurt shows the bar.
	var bar := EnemyHealthBar.new()
	add_child(bar)
	bar.set_enemy_name("Brigand")
	bar.set_health(100.0, 100.0)
	_check(not bar._show_bar and bar._name_label.visible, "unhurt plate is name only")
	bar.set_health(60.0, 100.0)
	_check(bar._show_bar and not bar._name_label.visible, "hurt plate shows the bar without the name")
	GameState.nameplates["name_when_hurt"] = true
	GameState.nameplates["scale"] = 1.3
	bar.set_health(60.0, 100.0)
	_check(bar._name_label.visible and is_equal_approx(bar.scale.x, 1.3), "options apply")
	NameplateOptions.reset()
	var panel := SettingsPanel.new()
	add_child(panel)
	panel.queue_free()

	# PerkOrb: extract from an MI, apply to another item of the slot, save round trip.
	GameState.inventory = GridInventory.new()
	var perk: StringName = PerkCatalog.PERKS.keys().filter(func(p): return not PerkCatalog.is_boss(p))[0]
	var mi := MonsterInfrequent.roll_perk(perk, 40)
	_check(mi != null, "MI rolls")
	if mi:
		var out := InventoryScreen.use_consumable(&"extraction", mi)
		_check(out["success"] and mi.perks.is_empty(), "extraction takes the perk: %s" % out["message"])
		var orb: PerkOrb = out.get("orb")
		_check(orb != null and orb.perk_id() == perk, "orb holds the perk")
		if orb:
			var back := ItemSerializer.from_dict(ItemSerializer.to_dict(orb))
			_check(back is PerkOrb and (back as PerkOrb).source_slot == orb.source_slot and back.perks == orb.perks, "orb saves")
			var applied := orb.apply_to(mi)
			_check(applied["success"] and mi.perks.has(String(perk)), "orb applies: %s" % applied["message"])
			_check(not orb.apply_to(mi)["success"], "same perk twice refused")
		var bad := InventoryScreen.use_consumable(&"extraction", ItemRoller.roll(40, 1.0, Callable(), Constants.ItemRarity.RARE))
		_check(not bad["success"], "extraction needs an MI")

	# Gems in the Currency tab.
	var stash := Stash.create_default()
	var tab := stash.get_tab(GridInventory.Accepts.CURRENCY)
	var gem := Gem.make(Gem.Kind.RUBY, 2)
	_check(Stash.categories_of(gem)[0] == "currency", "gems are currency")
	_check(tab.add(gem) == 0, "currency tab stores a gem")
	var view := CurrencyTabView.new()
	add_child(view)
	view.set_inventory(tab)
	var slot = view._gem_slots[CurrencyTabView.gem_key(Gem.Kind.RUBY, 2)]
	_check(slot.count == 1, "gem slot counts it")
	_check(view._gem_slots.size() == Gem.Kind.size() * Gem.GRADE_COUNT, "a slot per kind and grade")
	# Old saves' bench item is moved into a tab.
	var saved := stash.to_dict()
	saved["bench"] = {"item": ItemSerializer.to_dict(Gem.make(Gem.Kind.ONYX, 1))}
	var loaded := Stash.from_dict(saved)
	var found := false
	for t in loaded.tabs:
		for e in t.get_entries():
			if e.content is Gem and e.content.kind == Gem.Kind.ONYX:
				found = true
	_check(found, "bench item survives load")

	# Base unlocks.
	_check(BaseUnlocks.line_level("machine_gun_line1") == 36 and BaseUnlocks.line_level("dagger_line3") == 13, "line levels")
	for i in 300:
		var item := ItemRoller.roll(3, 1.0)
		if item and item.base_line_id != "":
			_check(BaseUnlocks.line_level(item.base_line_id) <= 3, "AL3 drop %s is unlocked" % item.base_line_id)
	var wiki := BaseTypeWiki.new()
	add_child(wiki)

	print("v1206: %d checks, %d failures" % [_checks, _failures])
	print("V1206_DONE")
	get_tree().quit(1 if _failures > 0 else 0)
