extends CanvasLayer
class_name VendorScreen
## The standard NPC shop: the vendor's stock as a grid on the left, your
## inventory on the right. Right-click stock to buy it, right-click your
## items to sell them. What you sell goes into the stock at the price you
## got (buyback) until the shop closes. Nothing can be dragged between the
## two grids.
##
## A vendor opens it with VendorScreen.open_for(tree, config). config:
##   title: String
##   stock: SlotInventory - the vendor's goods, kept by the vendor between visits
##   buy_price: Callable(content) -> int - Copper to buy one
##   sell_price: Callable(content) -> int - Copper paid for it; 0 = won't buy it
##   sell_stack: Callable(content, count) -> int - sells a whole stack and
##     returns the Copper (town demand); stack_quote(content, count) -> int
##     prices it without selling; stack_note(content) -> String adds to the hint
##   on_bought: Callable(content) (optional) - after a purchase
##   infinite: bool (optional) - buying never draws the stock down (counts hidden);
##     shift + right-click buys INFINITE_BULK of a currency at once
##   action: {label, cost, on_action} (optional) - one button under the stock (e.g. Reroll)
##   actions: Array of the same (optional) - more buttons, after action
##   notice: String (optional) - a line under the Gold total

const STOCK_CELL := 36
const INFINITE_BULK := 10

var config: Dictionary = {}
var _is_open := false
var _title: Label
var _gold: CoinLabel
var _notice: Label
var _hint: Label
var _stock_label: Label
var _stock_view: InventoryGridView
var _inventory_view: InventoryGridView
var _pouch_view: InventoryGridView
var _pouch_title: Label
var _action_row: HFlowContainer
## Sold this visit: content -> the price it sold for (its buyback price).
var _buyback: Dictionary = {}

## The scene's VendorScreen, created on first use.
static func open_for(tree: SceneTree, p_config: Dictionary) -> VendorScreen:
	var screen := tree.get_first_node_in_group("vendor_screen") as VendorScreen
	if screen == null:
		screen = VendorScreen.new()
		tree.current_scene.add_child(screen)
	screen.open_with(p_config)
	return screen

func _ready() -> void:
	layer = AetherStyle.SCREEN_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group("vendor_screen")
	add_to_group("blocking_menu")
	_build()

func is_open() -> bool:
	return _is_open

func open() -> void:
	if not config.is_empty():
		open_with(config)

func open_with(p_config: Dictionary) -> void:
	config = p_config
	_buyback.clear()
	_title.text = config.get("title", "Shop")
	var infinite: bool = config.get("infinite", false)
	_stock_view.hide_counts = infinite
	_stock_view.set_inventory(config["stock"])
	_stock_label.text = "For sale - right-click to buy%s" % (", shift + right-click for %d" % INFINITE_BULK if infinite else "")
	_inventory_view.set_inventory(GameState.inventory)
	_pouch_view.set_inventory(GameState.pouch)
	_pouch_title.text = MaterialsPouch.title()
	set_notice(config.get("notice", ""))
	_set_hint("")
	_build_action()
	_refresh_gold()
	_is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close() -> void:
	# Unsold buyback leaves with the vendor.
	var stock: SlotInventory = config.get("stock")
	if stock:
		for content in _buyback:
			stock.remove_content(content)
	_buyback.clear()
	_is_open = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func set_notice(text: String) -> void:
	_notice.text = text
	_notice.visible = text != ""

func _unhandled_input(event: InputEvent) -> void:
	if _is_open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

## ---- Prices ---------------------------------------------------------------

func price_to_buy(content) -> int:
	if _buyback.has(content):
		return _buyback[content]
	var price: Callable = config.get("buy_price", Callable())
	return price.call(content) if price.is_valid() else 0

func price_to_sell(content) -> int:
	if content is Item and (content as Item).mark == Item.Mark.FAVORED:
		return 0
	var price: Callable = config.get("sell_price", Callable())
	return price.call(content) if price.is_valid() else 0

## ---- Buying and selling ---------------------------------------------------

func buy(entry: SlotInventory.Entry) -> bool:
	var stock: SlotInventory = config["stock"]
	var content = entry.content
	var infinite: bool = config.get("infinite", false)
	var amount := INFINITE_BULK if infinite and entry.is_currency() and Input.is_key_pressed(KEY_SHIFT) else 1
	var price := price_to_buy(content) * amount
	if GameState.coin < price:
		_set_hint("Need %s" % Coin.format(price))
		return false
	if entry.is_currency():
		var left := GameState.carry(content, amount)
		if left == amount:
			_set_hint("No room in your inventory")
			return false
		price -= price_to_buy(content) * left
		if not infinite:
			stock.remove_currency(content, amount - left)
	else:
		if not GameState.add_to_inventory(content):
			_set_hint("No room in your inventory")
			return false
		stock.remove(entry)
	GameState.coin -= price
	_buyback.erase(content)
	var on_bought: Callable = config.get("on_bought", Callable())
	if on_bought.is_valid():
		on_bought.call(content)
	_set_hint("Bought for %s" % Coin.format(price))
	_after_trade()
	return true

## Selling one of the last materials, or gear made with one, takes a second
## click.
var _sure_of: SlotInventory.Entry = null

func _not_sure(entry: SlotInventory.Entry) -> bool:
	if _sure_of == entry or not LastOf.holds(entry.content):
		_sure_of = null
		return false
	_sure_of = entry
	_set_hint("Nothing in the world replaces this. Right-click again to sell it")
	return true

func sell(entry: SlotInventory.Entry, from: SlotInventory = GameState.inventory) -> bool:
	var content = entry.content
	if entry.is_currency():
		return _sell_stack(entry, from)
	var price := price_to_sell(content)
	if price <= 0:
		_set_hint("Favored - unmark it to sell" if content is Item and content.mark == Item.Mark.FAVORED else "The vendor won't buy that")
		return false
	if _not_sure(entry):
		return false
	from.remove(entry)
	GameState.coin += price
	var stock: SlotInventory = config["stock"]
	if stock.add(content) == 0:
		_buyback[content] = price
	_set_hint("Sold for %s" % Coin.format(price))
	_after_trade()
	return true

## A stack the vendor buys (monster loot) sells whole.
func _sell_stack(entry: SlotInventory.Entry, from: SlotInventory) -> bool:
	if _stack_quote(entry) <= 0:
		_set_hint("The vendor doesn't buy currency")
		return false
	if _not_sure(entry):
		return false
	var seller: Callable = config.get("sell_stack", Callable())
	var price: int = seller.call(entry.content, entry.count) if seller.is_valid() else price_to_sell(entry.content) * entry.count
	from.remove(entry)
	GameState.coin += price
	_set_hint("Sold %d for %s" % [entry.count, Coin.format(price)])
	_after_trade()
	return true

func _after_trade() -> void:
	_stock_view.refresh()
	_inventory_view.refresh()
	_pouch_view.refresh()
	_pouch_title.text = MaterialsPouch.title()
	_refresh_gold()

## ---- UI -------------------------------------------------------------------

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	center.add_child(root)

	_title = _label("Shop", 24, AetherStyle.GOLD_BRIGHT)
	_title.add_theme_font_override("font", AetherStyle.title())
	_title.uppercase = true
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_title)
	_gold = CoinLabel.new()
	_gold.align = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_gold)
	_notice = _label("", 14, AetherStyle.GOLD)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_notice)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	root.add_child(columns)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	columns.add_child(left)
	_stock_label = _label("For sale - right-click to buy", 15, AetherStyle.TEXT)
	left.add_child(_stock_label)
	_stock_view = InventoryGridView.new()
	_stock_view.cell_size = STOCK_CELL
	_stock_view.allow_drag = false
	_stock_view.allow_drop = false
	_stock_view.price_text = func(entry: SlotInventory.Entry) -> String: return Coin.format(price_to_buy(entry.content))
	_stock_view.entry_right_clicked.connect(func(_v, entry): buy(entry))
	_stock_view.entry_hovered.connect(func(_v, entry): _set_hint("Right-click to buy: %s%s" % [Coin.format(price_to_buy(entry.content)), " (buyback)" if _buyback.has(entry.content) else ""]))
	left.add_child(_stock_view)
	_action_row = HFlowContainer.new()
	_action_row.add_theme_constant_override("h_separation", 6)
	_action_row.custom_minimum_size.x = STOCK_CELL * 10
	left.add_child(_action_row)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	columns.add_child(right)
	right.add_child(_label("Your inventory - right-click to sell", 15, AetherStyle.TEXT))
	_inventory_view = InventoryGridView.new()
	_inventory_view.cell_size = STOCK_CELL
	_inventory_view.allow_drop = true
	_inventory_view.entry_right_clicked.connect(func(_v, entry): sell(entry))
	_inventory_view.entry_hovered.connect(_hover_own)
	right.add_child(_inventory_view)
	_pouch_title = _label("", 14, AetherStyle.TEXT)
	right.add_child(_pouch_title)
	_pouch_view = InventoryGridView.new()
	_pouch_view.cell_size = STOCK_CELL
	_pouch_view.allow_drop = true
	_pouch_view.entry_right_clicked.connect(func(_v, entry): sell(entry, GameState.pouch))
	_pouch_view.entry_hovered.connect(_hover_own)
	right.add_child(_pouch_view)

	_hint = _label("", 15, AetherStyle.TEXT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.custom_minimum_size = Vector2(0, 22)
	root.add_child(_hint)
	var close_button := Button.new()
	close_button.text = "Close (Esc)"
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(close)
	root.add_child(close_button)
	AetherStyle.wrap_in_plate(root, 24)

## What the whole stack would sell for now.
func _stack_quote(entry: SlotInventory.Entry) -> int:
	var quote: Callable = config.get("stack_quote", Callable())
	return quote.call(entry.content, entry.count) if quote.is_valid() else price_to_sell(entry.content) * entry.count

func _hover_own(_view: InventoryGridView, entry: SlotInventory.Entry) -> void:
	if entry.is_currency():
		var total := _stack_quote(entry)
		if total <= 0:
			_set_hint("The vendor doesn't buy currency")
			return
		var note_fn: Callable = config.get("stack_note", Callable())
		var note: String = note_fn.call(entry.content) if note_fn.is_valid() else ""
		_set_hint("Right-click to sell %d: +%s%s" % [entry.count, Coin.format(total), "  (%s)" % note if note != "" else ""])
		return
	var price := price_to_sell(entry.content)
	_set_hint("Right-click to sell: +%s" % Coin.format(price) if price > 0 else ("Favored - unmark it to sell" if entry.content is Item and entry.content.mark == Item.Mark.FAVORED else "The vendor won't buy that"))

func _build_action() -> void:
	for child in _action_row.get_children():
		child.queue_free()
	var list: Array = []
	if not config.get("action", {}).is_empty():
		list.append(config["action"])
	for action in config.get("actions", []):
		if not action.is_empty():
			list.append(action)
	_action_row.visible = not list.is_empty()
	for action: Dictionary in list:
		_action_row.add_child(_make_action_button(action))

func _make_action_button(action: Dictionary) -> Button:
	var button := Button.new()
	var cost: int = action.get("cost", 0)
	button.text = "%s (%s)" % [action.get("label", "Action"), Coin.format(cost)] if cost > 0 else action.get("label", "Action")
	button.pressed.connect(func():
		if GameState.coin < cost:
			_set_hint("Need %s" % Coin.format(cost))
			return
		GameState.coin -= cost
		var on_action: Callable = action.get("on_action", Callable())
		if on_action.is_valid():
			on_action.call()
		_stock_view.refresh()
		_refresh_gold())
	return button

func _refresh_gold() -> void:
	_gold.set_amount("Your coin:", GameState.coin)

func _set_hint(text: String) -> void:
	_hint.text = text

func _label(text: String, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	return label
