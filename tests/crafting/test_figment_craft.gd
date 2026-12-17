extends Node
## Figment crafting (overhaul Phase F): Dust of Dreams and Hellscapes.
## Run: Godot --headless --path . res://tests/crafting/test_figment_craft.tscn
## Exits 0 when every check passes.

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
	_test_dust()
	_test_hellscape()
	GameState.active_map = null
	print("figment craft tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _signature(f: FigmentItem) -> String:
	var parts: Array[String] = []
	for a in f.affixes:
		parts.append("%s=%.2f" % [a.stat_key, a.value])
	parts.sort()
	return ",".join(parts)

func _test_dust() -> void:
	var fig := FigmentRoller.roll(12)
	var tier := fig.tier
	var span: Vector2i = FigmentMods.MOD_COUNT[FigmentMods.band_of(tier)]
	var changed := 0
	var in_span := true
	for i in 20:
		var before := _signature(fig)
		var out := InventoryScreen.use_consumable(&"dust_of_dreams", fig)
		if not out["success"]:
			_check(false, "Dust works on a Tier Figment (%s)" % out["message"])
			return
		if _signature(fig) != before:
			changed += 1
		var n := fig.affixes.size()
		in_span = in_span and n >= span.x and n <= span.y + int(FigmentTree.effect("figment_extra_mod"))
		for a in fig.affixes:
			if not FigmentMods.ids_for_tier(tier).has(a.stat_key):
				_check(false, "Dust only rolls mods open at the Tier")
				return
	_check(changed >= 18, "Dust rerolls the mods (%d/20 changed)" % changed)
	_check(in_span, "Dust rolls the Tier's mod count")
	_check(fig.tier == tier, "Dust keeps the Tier")
	var pack := 0.0
	for a in fig.affixes:
		pack += FigmentMods.MODS[a.stat_key].get("pack_size", 0.0)
	_check(is_equal_approx(fig.pack_size_multiplier, 1.0 + pack / 100.0), "Dust recomputes the rewards from the new mods")
	_check(not InventoryScreen.use_consumable(&"dust_of_dreams", FigmentRoller.roll_depth(5))["success"], "Dust is refused on a shallow Figment")
	_check(not InventoryScreen.use_consumable(&"dust_of_dreams", ItemRoller.roll(10, 1.0))["success"], "Dust is refused on gear")

func _test_hellscape() -> void:
	var plain := FigmentRoller.roll(12)
	var hell := plain.duplicate(true) as FigmentItem
	var rarity_before := hell.loot_rarity_multiplier
	var out := InventoryScreen.use_consumable(&"shard_of_tharsis", hell)
	_check(out["success"] and hell.is_hellscape and hell.is_corrupted, "the Stone makes a Hellscape (%s)" % out["message"])
	_check(is_equal_approx(hell.loot_rarity_multiplier, rarity_before + Constants.HELLSCAPE_RARITY_BONUS / 100.0), "a Hellscape adds HELLSCAPE_RARITY_BONUS")
	_check(is_equal_approx(hell.monster_life_mult(), plain.monster_life_mult() * 1.5) and is_equal_approx(hell.monster_damage_mult(), plain.monster_damage_mult() * 1.5), "a Hellscape has x1.5 monster Life and damage")
	# Applied to an enemy in the Map.
	var e := Enemy.new()
	GameState.active_map = plain
	var move_plain := e.get_map_move_speed_multiplier()
	var cast_plain := e.get_cast_speed_multiplier()
	var dmg_plain := e.get_outgoing_damage_multiplier()
	var drop_plain: float = Loot.multipliers()["rarity"]
	GameState.active_map = hell
	_check(is_equal_approx(e.get_map_move_speed_multiplier(), move_plain * 1.2) and is_equal_approx(e.get_cast_speed_multiplier(), cast_plain * 1.2), "Hellscape monsters are x1.2 faster")
	_check(is_equal_approx(e.get_outgoing_damage_multiplier(), dmg_plain * 1.5), "Hellscape monsters deal x1.5 damage")
	var drop_hell: float = Loot.multipliers()["rarity"]
	_check(is_equal_approx(drop_hell, drop_plain + Constants.HELLSCAPE_RARITY_BONUS / 100.0), "Hellscape drops roll at higher rarity (%.2f -> %.2f)" % [drop_plain, drop_hell])
	var wins := 0
	for i in 2000:
		if Loot.roll_rarity(drop_hell) > Loot.roll_rarity(drop_plain):
			wins += 1
		elif Loot.roll_rarity(drop_plain) > Loot.roll_rarity(drop_hell):
			wins -= 1
	_check(wins > 0, "Hellscape drop rolls land higher more often")
	GameState.active_map = null
	e.free()
	# Locked afterwards, and saved.
	_check(not InventoryScreen.use_consumable(&"dust_of_dreams", hell)["success"], "Dust is refused on a Hellscape")
	_check(not InventoryScreen.use_consumable(&"shard_of_tharsis", hell)["success"], "a Hellscape can't be corrupted again")
	_check(not CraftingSystem.empower_figment(hell)["success"], "a Hellscape can't be empowered")
	_check(not InventoryScreen.use_consumable(&"shard_of_tharsis", FigmentRoller.roll_depth(5))["success"], "a shallow Figment can't become a Hellscape")
	var back := ItemSerializer.from_dict(ItemSerializer.to_dict(hell)) as FigmentItem
	_check(back != null and back.is_hellscape and back.is_corrupted and is_equal_approx(back.loot_rarity_multiplier, hell.loot_rarity_multiplier), "a Hellscape survives a save")
