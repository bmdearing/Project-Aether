extends Node
## Potions, weapon oils, elixirs and loot barrels.
## Run: Godot --headless --path . res://tests/consumables/test_consumables.tscn --quit-after 3000
## Exits 0 when every check passes.

var _checks := 0
var _failures := 0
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

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	_arena = Node3D.new()
	add_child(_arena)
	_player = load("res://entities/player/Player.tscn").instantiate()
	_arena.add_child(_player)
	await _frames(3)
	_player.set_physics_process(false)
	var fx := _player.consumables

	# Potions: refused at full Life, flow in over time, one at a time.
	GameState.add_to_inventory(&"potion_health", 2)
	_check(fx.drink_potion("life") != "", "no drinking at full Life")
	_player.health.current_health = _player.health.max_health * 0.3
	_check(fx.drink_potion("life") == "", "drinks when hurt")
	_check(GameState.inventory.count_of(&"potion_health") == 1, "a potion is used up")
	_check(fx.drink_potion("life") == "Still drinking", "one at a time")
	await get_tree().create_timer(2.8).timeout
	_check(_player.health.current_health >= _player.health.max_health * 0.6, "35%% of Life flowed in (%.0f / %.0f)" % [_player.health.current_health, _player.health.max_health])
	_check(fx.drink_potion("mana").begins_with("No "), "no mana potion carried")

	# Oils: flat damage and ailment chance; the clock runs only in combat.
	GameState.add_to_inventory(&"oil_searing", 1)
	fx.use_from_inventory(&"oil_searing")
	await _frames(2)
	_check(_player.stat_sheet.get_misc_bonus("added_fire_damage") > 0.0, "the oil adds Fire damage")
	_check(_player.stat_sheet.get_misc_bonus("ailment_chance_ignite") > 0.0, "the oil adds Ignite chance")
	var left := float(GameState.consumable_oil["left"])
	await get_tree().create_timer(0.6).timeout
	_check(is_equal_approx(float(GameState.consumable_oil["left"]), left), "out of combat the oil keeps")
	fx._last_hit_msec = Time.get_ticks_msec()
	await get_tree().create_timer(0.8).timeout
	_check(float(GameState.consumable_oil["left"]) < left, "in combat the oil runs down")
	GameState.consumable_oil["left"] = 0.01
	await _frames(3)
	_check(GameState.consumable_oil.is_empty() and _player.stat_sheet.get_misc_bonus("added_fire_damage") == 0.0, "a spent oil comes off")

	# Elixirs: an hour of a niche bonus.
	var before: float = Loot.multipliers(null, {})["rarity"]
	GameState.add_to_inventory(&"elixir_fortune", 1)
	fx.use_from_inventory(&"elixir_fortune")
	_check(Loot.multipliers(null, {})["rarity"] > before, "Elixir of Fortune raises Item Rarity")
	_check(is_equal_approx(float(GameState.consumable_elixirs["elixir_fortune"]), Consumables.ELIXIR_SECONDS), "an hour on the clock")

	# Barrels: one blow breaks them.
	var barrel := LootBarrel.new()
	_arena.add_child(barrel)
	barrel.strike()
	_check(barrel.is_broken, "a struck barrel breaks")
	var drops := 0
	for i in 60:
		if LootBarrel._roll_contents() != &"":
			drops += 1
	_check(drops > 5 and drops < 50, "barrels hold something some of the time (%d / 60)" % drops)

	# The Gear Shop stocks them.
	var stock := GearShop.consumable_stock()
	_check(stock.size() == 5 and Consumables.price(stock[0][0]) > 0, "the Gear Shop stocks consumables")
	print("consumable tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)
