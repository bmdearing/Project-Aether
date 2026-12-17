extends Node
## Non-gear item tagging (Figments/tomes were read as Helmets), crafting
## stones as stackable currency, and selling to the Gear Shop.
## Run: Godot --headless --path . res://tests/items/test_items.tscn --quit-after 3000

var _checks := 0
var _failures := 0

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _old_item(id: String) -> Item:
	var item := Item.new()
	item.item_id = id
	item.display_name = id
	return item

func _ready() -> void:
	GameState.reset_to_defaults()
	var card: Node = load("res://ui/item_card/ItemCard.tscn").instantiate()
	var fig := FigmentRoller.roll(1)
	_check(not card._item_type_line(fig).contains("Helmet"), "figments aren't labelled Helmet")
	var tome := SkillTome.new()
	_check(card._item_type_line(tome) == "Skill Tome", "skill tomes are labelled Skill Tome")
	var ring := Item.new()
	ring.equip_slot = Constants.EquipmentSlot.RING
	_check(ring.is_equipment() and ring.get_item_type() == &"ring", "rings are still equipment")
	var helm := Armor.new()
	helm.equip_slot = Constants.EquipmentSlot.HELMET
	_check(helm.get_item_type() == &"helmet", "real helmets are still helmets")
	card.free()

	# Crafting stones are currency stacks.
	var inv := SlotInventory.new()
	for id in Constants.CRAFTING_CONSUMABLE_IDS:
		_check(CurrencyText.name_of(StringName(id)) != id, "%s has a display name" % id)
		_check(CurrencyText.description_of(StringName(id)) != "", "%s has a description" % id)
	inv.add(&"shard_of_tharsis", 3)
	inv.add(_old_item("shard_of_tharsis"))
	_check(inv.count_of(&"shard_of_tharsis") == 4, "a Stone as an Item joins the currency stack")
	_check(inv.get_entries().size() == 1, "shards share one stack")
	var buckler := (load("res://data/shields/instances/gen_buckler_crude_buckler.tres") as Item).duplicate(true)
	buckler.item_id = "gen_buckler_crude_buckler_rolled_42"
	var reloaded := ItemSerializer.from_dict(ItemSerializer.to_dict(buckler)) as Shield
	_check(reloaded != null and reloaded.base_line_id == buckler.base_line_id and reloaded.evasion_value == buckler.evasion_value, "a saved shield keeps its base line and defences")

	# Selling
	var sold := Item.new()
	sold.item_id = "test_ring"
	sold.display_name = "Test Ring"
	sold.equip_slot = Constants.EquipmentSlot.RING
	sold.rarity = Constants.ItemRarity.RARE
	_check(GameState.add_to_inventory(sold), "ring goes in the inventory")
	var gold_before := GameState.gold
	var screen: ShopScreen = load("res://ui/shop/ShopScreen.tscn").instantiate()
	add_child(screen)
	var entry := {"label": sold.display_name, "price": GearShop.sell_price(sold), "item": sold,
		"on_sell": func(): return GameState.remove_from_inventory(sold)}
	screen.open_with("Test", [], {}, [entry])
	var sell_button: Button = null
	for row in screen.list.get_children():
		if row is HBoxContainer and (row.get_child(2) as Button).text == "Sell":
			sell_button = row.get_child(2)
	_check(sell_button != null, "shop lists inventory items to sell")
	if sell_button:
		sell_button.pressed.emit()
	_check(not GameState.get_inventory_items().has(sold), "selling removes the item")
	_check(GameState.gold == gold_before + GearShop.sell_price(sold), "selling pays gold")
	if sell_button:
		sell_button.pressed.emit()
	_check(GameState.gold == gold_before + GearShop.sell_price(sold), "a sold row can't be sold twice")
	screen.close()

	print("item tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)
