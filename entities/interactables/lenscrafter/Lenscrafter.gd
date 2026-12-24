extends Node3D
class_name Lenscrafter
## Hub NPC who deals in Lenses. Press E for the VendorScreen: a stock of
## rolled Lenses to buy, and carried Lenses to sell. "Lens Services" lists
## the carried Lenses with three crafts (each re-seeds the Lens's Star sites,
## see FateStars.lens_seed()):
##   Recut   - rerolls the radius modifier (and its tag and value)
##   Regrind - rerolls the jewel modifiers, same rarity
##   Polish  - raises rarity by one (up to Rare), adding a jewel modifier
## All prices are placeholders, in Copper.

const STOCK_SIZE := 6
const STOCK_GRID := Vector2i(12, 8)
const BUY_PRICE := {Constants.ItemRarity.COMMON: 400, Constants.ItemRarity.UNCOMMON: 900, Constants.ItemRarity.RARE: 2000}
const SELL_PRICE := {Constants.ItemRarity.COMMON: 80, Constants.ItemRarity.UNCOMMON: 200, Constants.ItemRarity.RARE: 500}
const RECUT_COST := 600
const REGRIND_COST := 800
const POLISH_COST := {Constants.ItemRarity.COMMON: 1200, Constants.ItemRarity.UNCOMMON: 3000}
## Loot rarity multiplier for the stock: better odds of Uncommon/Rare than drops.
const STOCK_RARITY := 2.0

const BENCH := preload("res://assets/models/doodads/memory/nx_lens_bench.glb")
const FIGURE := preload("res://assets/models/doodads/memory/nx_lenscrafter.glb")

## Kept for the session; rerolled on level-up.
static var _stock: SlotInventory
static var _stock_level := -1

var _prompt: Label3D
var _player_in_range := false

func _ready() -> void:
	_build()

## ---- Look ---------------------------------------------------------------

func _build() -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.0, 0.9)
	shape.shape = box
	shape.position = Vector3(0, 0.5, 0.6)
	body.add_child(shape)
	# A clockwork artisan behind the bench (tools/blender/build_nexus.py).
	var bench := BENCH.instantiate() as Node3D
	bench.position.z = 0.6
	add_child(bench)
	var figure := FIGURE.instantiate() as Node3D
	figure.position = Vector3(0.24, 0, -0.05)
	add_child(figure)
	var area := Area3D.new()
	area.monitorable = false
	var sphere := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 2.6
	sphere.shape = s
	sphere.position.y = 1.0
	area.add_child(sphere)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	_prompt = Label3D.new()
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.font_size = 42
	_prompt.outline_size = 8
	_prompt.text = "Press E to see the Lenscrafter"
	_prompt.position = Vector3(0, 2.4, 0.5)
	_prompt.visible = false
	add_child(_prompt)

## ---- Shop ---------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if _player_in_range and event.is_action_pressed("interact") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		_open_shop()

func _refresh_stock() -> void:
	if _stock == null or _stock_level != GameState.player_level:
		_roll_stock()

func _roll_stock() -> void:
	_stock = SlotInventory.new(STOCK_GRID.x, STOCK_GRID.y)
	_stock_level = GameState.player_level
	for i in STOCK_SIZE:
		_stock.add(LensRoller.roll(maxi(GameState.player_level, 1), STOCK_RARITY))

func _open_shop() -> void:
	_refresh_stock()
	VendorScreen.open_for(get_tree(), {
		"title": "Lenscrafter",
		"stock": _stock,
		"buy_price": func(content) -> int: return BUY_PRICE.get((content as Lens).rarity, 400) if content is Lens else 0,
		"sell_price": func(content) -> int: return SELL_PRICE.get((content as Lens).rarity, 80) if content is Lens else 0,
		"action": {"label": "Lens Services", "cost": 0, "on_action": _open_services},
		"notice": "Buys Lenses only.",
	})

func _open_services() -> void:
	var vendor := get_tree().get_first_node_in_group("vendor_screen") as VendorScreen
	if vendor and vendor.is_open():
		vendor.close()
	_open_services_list.call_deferred()

func _open_services_list() -> void:
	var screen := get_tree().get_first_node_in_group("shop_screen") as ShopScreen
	if screen == null:
		return
	var entries: Array = []
	for content in GameState.get_inventory_items():
		var lens := content as Lens
		# Corrupted Lenses (the Lodestar) can't be changed.
		if lens == null or lens.is_corrupted:
			continue
		var color: Color = Constants.ITEM_RARITY_COLOR.get(lens.rarity, Color.WHITE)
		entries.append(_service_row("Recut: %s" % _lens_label(lens), lens, RECUT_COST, "Recut", color, recut.bind(lens)))
		if LensRoller.mod_count(lens) > 0:
			entries.append(_service_row("Regrind: %s" % _lens_label(lens), lens, REGRIND_COST, "Regrind", color, regrind.bind(lens)))
		if POLISH_COST.has(lens.rarity):
			entries.append(_service_row("Polish: %s" % _lens_label(lens), lens, POLISH_COST[lens.rarity], "Polish", color, polish.bind(lens)))
	screen.open_with("Lens Services", entries)
	screen.set_notice("Recut rerolls the radius modifier, Regrind the other modifiers, Polish raises rarity. Any change moves the Lens's Star bonuses." if not entries.is_empty() else "Carry a Lens to have it worked.")

func _service_row(label: String, lens: Lens, cost: int, button: String, color: Color, on_buy: Callable) -> Dictionary:
	return {"label": label, "item": lens, "cost": cost, "button_label": button, "color": color, "free_in_dev": true,
		"on_buy": func() -> bool:
			on_buy.call()
			_reopen_services.call_deferred()
			return true}

func _lens_label(lens: Lens) -> String:
	return "%s - %s" % [lens.display_name, lens.radius_text()]

func _reopen_services() -> void:
	var screen := get_tree().get_first_node_in_group("shop_screen") as ShopScreen
	if screen and screen.is_open():
		screen.close()
		_open_services_list()

static func recut(lens: Lens, rng: RandomNumberGenerator = null) -> void:
	rng = _rng(rng)
	var fresh := LensRoller.roll(lens.item_level, 1.0, rng)
	lens.radius_mod = fresh.radius_mod
	lens.radius_value = fresh.radius_value
	lens.radius_tag = fresh.radius_tag
	EventBus.item_stats_changed.emit(lens)

static func regrind(lens: Lens, rng: RandomNumberGenerator = null) -> void:
	rng = _rng(rng)
	lens.affixes.clear()
	LensRoller.add_random_modifiers(lens, LensRoller.mod_count(lens), rng)
	EventBus.item_stats_changed.emit(lens)

static func polish(lens: Lens, rng: RandomNumberGenerator = null) -> void:
	if lens.rarity >= Constants.ItemRarity.RARE:
		return
	rng = _rng(rng)
	lens.rarity = (lens.rarity + 1) as Constants.ItemRarity
	var want: int = LensRoller.mod_count(lens)
	LensRoller.add_random_modifiers(lens, maxi(want - lens.affixes.size(), 0), rng)
	EventBus.item_stats_changed.emit(lens)

static func _rng(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	return rng

func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		_player_in_range = true
		GameSettings.refresh_interact_prompt(_prompt)
		_prompt.visible = true

func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		_player_in_range = false
		_prompt.visible = false
