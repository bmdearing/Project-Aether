extends Node3D
class_name GearShop
## Hub interactable, same proximity+E pattern as RealityEngine, opens the
## VendorScreen. Stock is ItemRoller.roll()'d and kept (GameState.shop_stock,
## saved) until the player levels up or RESTOCK_SECONDS of play pass, or
## rerolled on demand via "Reroll Stock" (REROLL_COST Copper).
##
## Also sells Tomes of the basic skills (TOME_ABILITY_IDS) the player
## doesn't own yet, so those don't hang on a rare drop; buying one learns it.
##
## Gold is an invented currency, no doc-sourced economy exists.
## COST_BY_RARITY/REROLL_COST are loosely modeled after ItemRoller/
## FigmentRoller's own invented tuning.

enum Trade { GEAR, GENERAL, INN, APOTHECARY }
const TITLES := ["Gear Shop", "General Store", "The Brass Inn", "Apothecary"]
const REST_COST := 10
var trade := Trade.GEAR
var guest: Player

const STOCK_SIZE := 6
## Basic, self-explanatory skills the shop sells. Auras, curses, minions,
## channels and limit-based skills stay drop-only.
const TOME_ABILITY_IDS := ["spark", "cinder_lance", "thunder_javelin", "ice_pulse", "nova",
	"puncture", "rake", "manasaber", "booming_blade", "blink", "battle_cry", "frost_armor", "mage_armor"]
## Tomes in stock at once, and their price before AreaLevel.gold_scale().
const TOME_STOCK := 3
const TOME_PRICE := 600
const REROLL_COST := 150
## Four hours of play.
const RESTOCK_SECONDS := 4.0 * 3600.0
const COST_BY_RARITY := {
	0: 200,   # Constants.ItemRarity.COMMON
	1: 500,   # UNCOMMON
	2: 1200,  # RARE
}
## Selling pays a fraction of what that rarity would cost to buy.
const SELL_PRICE_BY_RARITY := {
	0: 50,    # COMMON
	1: 120,   # UNCOMMON
	2: 300,   # RARE
	3: 750,   # UNIQUE
	4: 1500,  # MYTHIC
}

@onready var prompt_label: Label3D = $PromptLabel

## Town market (TownMarket) for materials and monster loot sold here.
## market_level 0 follows the player's level; plentiful / scarce are
## material categories or loot ids this town has plenty of or lacks.
@export var market_id: StringName = &"nexus"
@export var market_level: int = 0
@export var plentiful: Array[StringName] = []
@export var scarce: Array[StringName] = []

var _player_in_range: bool = false
## The stock as a grid (STOCK_GRID cells), shown by the VendorScreen.
var _stock: SlotInventory
const STOCK_GRID := Vector2i(12, 8)

func _ready() -> void:
	var area: Area3D = $ProximityArea
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	prompt_label.visible = false
	if trade == Trade.GEAR:
		_refresh_stock()
	else:
		var front := preload("res://entities/interactables/gear_shop/ShopFront.gd").new()
		add_child(front)
		front.build(TITLES[trade], trade)
		prompt_label.text = "Press E to visit " + TITLES[trade]
		prompt_label.position = Vector3(0, 1.93, .52)

## No Map-tier context in the Hub - player level stands in instead, floored
## at MIN_SHOP_ITEM_LEVEL so a level-1/standalone session (Hub launched
## directly, no save) still gets a full pool instead of 0-2 items. Matches
## GameState.initialize_standalone()'s player_level so standalone-shop
## items are never above what the player can actually equip.
const MIN_SHOP_ITEM_LEVEL := 5
## UniqueCatalog ids kept in stock at TEST_STOCK_COST when Dev.enabled (none
## right now; the Unique Catalogue has them all).
const TEST_STOCK := []
const TEST_STOCK_COST := 1
## Dev: this many Monster Infrequents (random perks) join the stock at TEST_STOCK_COST.
const TEST_MI_STOCK := 6

## The saved stock, rerolled once the player has levelled or enough play time passed.
func _refresh_stock() -> void:
	var stale := GameState.shop_stock == null or GameState.shop_stock_level != GameState.player_level \
		or GameState.play_time - GameState.shop_stock_time >= RESTOCK_SECONDS
	if stale:
		_roll_stock()
	else:
		_stock = GameState.shop_stock
		# A Tome whose skill was learned since (a drop) is dead stock.
		for entry in _stock.get_entries().duplicate():
			if entry.content is SkillTome and GameState.owned_ability_ids.has((entry.content as SkillTome).ability_id):
				_stock.remove(entry)

## Bag grades (CraftedRarity) the shop always sells.
const SHOP_BAG_GRADES: Array[int] = [0, 1, 2, 3, 4]

func _roll_stock() -> void:
	_stock = SlotInventory.new(STOCK_GRID.x, STOCK_GRID.y)
	var shop_item_level := maxi(GameState.player_level, MIN_SHOP_ITEM_LEVEL)
	for i in range(STOCK_SIZE):
		var item := ItemRoller.roll(shop_item_level, 1.0)
		if item:
			_stock.add(item)
	for pair in consumable_stock():
		_stock.add(pair[0], pair[1])
	# Bags up to Epic are always in stock; bigger ones come from the Tannery.
	for grade in SHOP_BAG_GRADES:
		_stock.add(InventoryBag.make(grade))
	var tome_ids := TOME_ABILITY_IDS.filter(func(id: String) -> bool: return not GameState.owned_ability_ids.has(id))
	tome_ids.shuffle()
	for id: String in tome_ids.slice(0, TOME_STOCK):
		var tome := TomeRoller.make_for(id)
		if tome:
			_stock.add(tome)
	for id in (TEST_STOCK if Dev.enabled else []):
		for def in UniqueCatalog.DEFS:
			if def["id"] == id:
				_stock.add(UniqueRoller.build(def, shop_item_level))
	if Dev.enabled:
		var ids: Array = PerkCatalog.PERKS.keys()
		ids.shuffle()
		for id in ids.slice(0, TEST_MI_STOCK):
			var mi := MonsterInfrequent.roll_perk(id, shop_item_level)
			if mi:
				_stock.add(mi)
	GameState.shop_stock = _stock
	GameState.shop_stock_level = GameState.player_level
	GameState.shop_stock_time = GameState.play_time

func _unhandled_input(event: InputEvent) -> void:
	if _player_in_range and event.is_action_pressed("interact") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		_open_shop()

func _open_shop() -> void:
	if trade in [Trade.INN, Trade.APOTHECARY]:
		_open_supplies()
		return
	_refresh_stock()
	var sold := sell_trash()
	VendorScreen.open_for(get_tree(), {
		"title": TITLES[trade],
		"stock": _stock,
		"buy_price": buy_price,
		"on_bought": _on_bought,
		"sell_price": func(content) -> int: return sell_price(content) if content is Item else (market().unit_price(content) if TownMarket.sells(content) else (Consumables.sell_price(content) if Consumables.is_consumable(content) else 0)),
		"sell_stack": func(content, count: int) -> int: return market().sell(content, count) if TownMarket.sells(content) else (Consumables.sell_price(content) * count if Consumables.is_consumable(content) else 0),
		"stack_quote": func(content, count: int) -> int: return market().quote(content, count) if TownMarket.sells(content) else (Consumables.sell_price(content) * count if Consumables.is_consumable(content) else 0),
		"stack_note": func(content) -> String: return "demand %d%%" % market().demand_percent(content) if TownMarket.sells(content) else "",
		"action": {"label": "Reroll Stock", "cost": REROLL_COST, "on_action": _reroll_and_reopen},
		"actions": [MaterialsPouch.shop_action(_on_pouch_bought)],
		"notice": "Sold %d Junk item%s for %s." % [sold.x, "" if sold.x == 1 else "s", Coin.format(sold.y)] if sold.x > 0 else "",
	})

## This shop's town market: the hub trades at the player's level.
func market() -> TownMarket:
	return TownMarket.make(market_id, market_level, plentiful, scarce)

func buy_price(content) -> int:
	if Consumables.is_consumable(content):
		return Consumables.price(content)
	var item := content as Item
	if item == null:
		return 0
	if item is SkillTome:
		return tome_price()
	if item is InventoryBag:
		return Constants.BAG_PRICES[(item as InventoryBag).grade]
	return TEST_STOCK_COST if TEST_STOCK.has(item.unique_id) or (Dev.enabled and MonsterInfrequent.is_mi(item)) else COST_BY_RARITY.get(item.rarity, 200)

## Potions always; two oils and an elixir picked each restock: [id, count].
static func consumable_stock() -> Array:
	var out := [[&"potion_health", 20], [&"potion_mana", 20]]
	var oils := Consumables.ids_of_kind("oil")
	oils.shuffle()
	for id in oils.slice(0, 2):
		out.append([id, 3])
	out.append([Consumables.ids_of_kind("elixir").pick_random(), 2])
	return out

static func tome_price() -> int:
	return roundi(TOME_PRICE * AreaLevel.gold_scale(GameState.player_level))

## A bought Tome is read on the spot, like picking one up.
func _on_bought(content) -> void:
	var tome := content as SkillTome
	if tome == null:
		return
	GameState.remove_from_inventory(tome)
	if not GameState.owned_ability_ids.has(tome.ability_id):
		GameState.owned_ability_ids.append(tome.ability_id)
	EventBus.tome_picked_up.emit(tome)

## Sells every carried item marked Junk (Mark.TRASH). Returns (items sold, Gold gained).
static func sell_trash() -> Vector2i:
	var sold := Vector2i.ZERO
	for content in GameState.get_inventory_items():
		var item := content as Item
		if item and item.mark == Item.Mark.TRASH and not LastOf.holds(item) and GameState.remove_from_inventory(item):
			sold += Vector2i(1, sell_price(item))
	GameState.coin += sold.y
	return sold

static func sell_price(item: Item) -> int:
	if item is InventoryBag:
		return floori(Constants.BAG_PRICES[(item as InventoryBag).grade] / 4.0)
	return SELL_PRICE_BY_RARITY.get(item.rarity, 50)

## A fresh stock grid, reopened so the screen shows it.
## Reopens so the button offers the next pouch up.
func _on_pouch_bought() -> void:
	_open_shop()
	var screen := get_tree().get_first_node_in_group("vendor_screen") as VendorScreen
	if screen:
		screen.set_notice("Your materials now go in the %s (%d slots)." % [MaterialsPouch.name_of(GameState.pouch_grade), GameState.pouch_size()])

func _reroll_and_reopen() -> void:
	_roll_stock()
	_open_shop()

func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		guest = body
		_player_in_range = true
		GameSettings.refresh_interact_prompt(prompt_label)
		prompt_label.visible = true

func _on_body_exited(body: Node3D) -> void:
	if body is Player:
		guest = null
		_player_in_range = false
		prompt_label.visible = false

func _open_supplies() -> void:
	var stock := SlotInventory.new(STOCK_GRID.x, STOCK_GRID.y)
	var kinds := ["potion", "oil", "elixir"] if trade == Trade.APOTHECARY else ["potion"]
	for kind in kinds:
		for id in Consumables.ids_of_kind(kind):
			stock.add(id, 1)
	var config := {"title": TITLES[trade], "stock": stock, "infinite": true, "buy_price": Consumables.price}
	if trade == Trade.INN:
		if WorldRest.here(get_tree()):
			config["action"] = {"label": "Take a Bed", "on_action": _take_bed}
		elif guest.health.current_health < guest.health.max_health or guest.mana.current_mana < guest.mana.max_mana:
			config["action"] = {"label": "Rest · Restore Life and Mana", "cost": REST_COST, "on_action": _rest}
		else:
			config["notice"] = "Life and Mana are full."
	VendorScreen.open_for(get_tree(), config)

func _rest() -> void:
	guest.health.current_health = guest.health.max_health
	guest.health.health_changed.emit(guest.health.current_health, guest.health.max_health)
	guest.mana.current_mana = guest.mana.max_mana
	guest.mana.mana_changed.emit(guest.mana.current_mana, guest.mana.max_mana)
	_open_supplies()

## Out in the world a bed is a night's sleep (WorldRest); the fee is paid on picking the hour.
func _take_bed() -> void:
	(get_tree().get_first_node_in_group("vendor_screen") as VendorScreen).close()
	WorldRest.here(get_tree()).open_bed()
