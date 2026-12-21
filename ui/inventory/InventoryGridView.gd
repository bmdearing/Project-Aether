extends Control
class_name InventoryGridView
## Draws one SlotInventory: the slots plus one button per entry. Supports drag and drop within and between views; hovering an
## item or Slate shows its ItemCard.

signal changed
signal entry_clicked(view: InventoryGridView, entry: SlotInventory.Entry)
signal entry_right_clicked(view: InventoryGridView, entry: SlotInventory.Entry)
signal entry_hovered(view: InventoryGridView, entry: SlotInventory.Entry)
signal drop_failed
## A left click on a cell no item covers.
signal empty_clicked(view: InventoryGridView)

const CELL_COLOR := Color(0.033, 0.031, 0.029, 0.88)
const LINE_COLOR := Color(0.55, 0.45, 0.28, 0.28)
const CURRENCY_COLOR := Color(0.62, 0.5, 0.22)
const LOCKED_COLOR := Color(0.0, 0.0, 0.0, 0.62)

@export var cell_size: int = 52
var inventory: SlotInventory
## Optional (entry) -> Color: a coloured border marks an active Brand or the
## currency waiting to be used. Transparent = no border.
var highlight: Callable
## Optional (entry) -> String: usage hint at the bottom of a currency tooltip.
var currency_hint: Callable
## Optional (entry) -> bool: true fades the entry (a stash search miss).
var dimmed: Callable
## Optional (entry) -> String: a price drawn on the block's bottom edge (shops).
var price_text: Callable
## False on a shop's stock: its entries can't be dragged out, nor anything dropped in.
## Infinite vendor stock: currency names without a count.
var hide_counts := false
var allow_drag := true
var allow_drop := true
var _blocks: Dictionary = {}  # SlotInventory.Entry -> EntryBlock

func set_inventory(inv: SlotInventory) -> void:
	inventory = inv
	refresh()

## Updates the blocks in place: an entry that's still there keeps its block
## (restyled, moved, new icon/count), so the one under the cursor keeps its
## hover and tooltip through a craft instead of being torn down and rebuilt.
func refresh() -> void:
	if inventory == null:
		for block in _blocks.values():
			block.queue_free()
		_blocks.clear()
		return
	custom_minimum_size = Vector2(inventory.width, inventory.height) * cell_size
	var live := {}
	for entry in inventory.get_entries():
		var block: EntryBlock = _blocks.get(entry)
		if block == null or not is_instance_valid(block):
			block = _make_block(entry)
			add_child(block)
			_blocks[entry] = block
		else:
			_update_block(block)
		live[entry] = true
	for entry in _blocks.keys():
		if not live.has(entry):
			_blocks[entry].queue_free()
			_blocks.erase(entry)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		empty_clicked.emit(self)

func _draw() -> void:
	if inventory == null:
		return
	# Slots past the capacity are shut; on a bagged board (sections) the
	# slots past each bag's end are left blank, as in GW2.
	var bagged := not inventory.sections.is_empty()
	for y in inventory.height:
		for x in inventory.width:
			var cell := Rect2(Vector2(x, y) * cell_size, Vector2.ONE * cell_size)
			var usable := inventory.is_usable(Vector2i(x, y))
			if not usable and bagged:
				continue
			draw_rect(cell, CELL_COLOR)
			draw_rect(cell, LINE_COLOR, false, 1.0)
			if not usable:
				draw_rect(cell.grow(-1.0), LOCKED_COLOR)

func _make_block(entry: SlotInventory.Entry) -> EntryBlock:
	var block := EntryBlock.new()
	block.view = self
	block.entry = entry
	block.item_icon = ItemIcon.fill(block)
	block.mark_overlay = Control.new()
	block.mark_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(block.mark_overlay)
	block.mark_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	block.mark_overlay.draw.connect(_draw_mark.bind(block))
	block.pressed.connect(func(): entry_clicked.emit(self, entry))
	block.mouse_entered.connect(func(): entry_hovered.emit(self, entry))
	_update_block(block)
	return block

func _update_block(block: EntryBlock) -> void:
	var entry := block.entry
	block.position = Vector2(entry.position) * cell_size + Vector2.ONE
	block.size = Vector2(entry.size) * cell_size - Vector2(2, 2)
	block.tooltip_text = describe(entry, not hide_counts)
	var border: Color = highlight.call(entry) if highlight.is_valid() else Color.TRANSPARENT
	_style(block, _color_for(entry), border)
	block.item_icon.content = entry.content
	block.item_icon.count = entry.count
	block.mark_overlay.queue_redraw()
	block.modulate.a = 0.22 if dimmed.is_valid() and dimmed.call(entry) else 1.0

static func describe(entry: SlotInventory.Entry, show_count: bool = true) -> String:
	if entry.is_currency():
		var text := "%s x%d" % [CurrencyText.name_of(entry.content), entry.count] if show_count else CurrencyText.name_of(entry.content)
		var desc := CurrencyText.description_of(entry.content)
		return text if desc == "" else "%s\n%s" % [text, desc]
	var lines: Array[String] = [entry.content.display_name]
	var t := CraftTarget.wrap(entry.content)
	if t != null:
		if not t.is_slate:
			lines.append("Quality %d" % t.get_quality())
		for a in t.get_explicits():
			lines.append(("[Anchored] " if a.anchored else "") + a.description)
	return "\n".join(lines)

func _color_for(entry: SlotInventory.Entry) -> Color:
	if entry.is_currency():
		return MaterialCatalog.color_of(entry.content) if MaterialCatalog.is_material(entry.content) else (MonsterLoot.color_of(entry.content) if MonsterLoot.is_loot(entry.content) else CURRENCY_COLOR)
	if entry.content is Slate:
		return Constants.SLATE_RARITY_COLOR.get(entry.content.rarity, Color.GRAY)
	return (entry.content as Item).display_color() if entry.content is Item else Constants.ITEM_RARITY_COLOR.get(entry.content.rarity, Color.GRAY)

func _style(button: Button, color: Color, border: Color = Color.TRANSPARENT) -> void:
	# Dark glass with the rarity as the border; a highlight (active Brand,
	# picked-up currency) takes over the border and thickens it.
	AetherStyle.style_slot_button(button, color)
	if border.a > 0.0:
		for state in ["normal", "hover", "pressed"]:
			var box := AetherStyle.slot_box(border, state != "normal")
			box.set_border_width_all(3)
			button.add_theme_stylebox_override(state, box)

const TRASH_COLOR := Color(0.9, 0.25, 0.2)
const FAVORED_COLOR := Color(1.0, 0.8, 0.3)
const SALVAGE_COLOR := Color(0.62, 0.78, 0.92)

## A Trash cross or Favored star in the block's top-right corner.
func _draw_mark(block: EntryBlock) -> void:
	if price_text.is_valid():
		var text: String = price_text.call(block.entry)
		if text != "":
			var font := get_theme_default_font()
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			block.mark_overlay.draw_rect(Rect2(Vector2(block.size.x - w - 6.0, block.size.y - 16.0), Vector2(w + 6.0, 16.0)), Color(0, 0, 0, 0.7))
			block.mark_overlay.draw_string(font, Vector2(block.size.x - w - 3.0, block.size.y - 4.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, AetherStyle.GOLD)
	var item: Item = null if block.entry.is_currency() else block.entry.content as Item
	if item == null or item.mark == Item.Mark.NONE:
		return
	var c := Vector2(block.size.x - 10.0, 10.0)
	var ci := block.mark_overlay
	ci.draw_circle(c, 8.0, Color(0, 0, 0, 0.75))
	if item.mark == Item.Mark.TRASH:
		ci.draw_line(c + Vector2(-4, -4), c + Vector2(4, 4), TRASH_COLOR, 2.5)
		ci.draw_line(c + Vector2(-4, 4), c + Vector2(4, -4), TRASH_COLOR, 2.5)
	elif item.mark == Item.Mark.SALVAGE:
		# A cog: a ring with four teeth.
		ci.draw_arc(c, 3.8, 0.0, TAU, 16, SALVAGE_COLOR, 2.2)
		for i in 4:
			var d := Vector2.from_angle(i * PI / 2.0 + PI / 4.0)
			ci.draw_line(c + d * 4.5, c + d * 6.8, SALVAGE_COLOR, 2.4)
	else:
		var star := PackedVector2Array()
		for i in 10:
			var r := 6.5 if i % 2 == 0 else 2.8
			star.append(c + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * r)
		ci.draw_colored_polygon(star, FAVORED_COLOR)

## Hover an item and press mark_trash / mark_favored / mark_salvage to toggle that mark,
## or drop_item to drop it (the player's own inventory only).
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("drop_item") and (inventory == GameState.inventory or inventory == GameState.pouch) and allow_drag:
		_drop_hovered()
		return
	if not (event.is_action_pressed("mark_trash") or event.is_action_pressed("mark_favored") or event.is_action_pressed("mark_salvage")):
		return
	var block := _hovered_block()
	if block == null or block.entry.is_currency() or not block.entry.content is Item:
		return
	var item: Item = block.entry.content
	var mark := Item.Mark.TRASH if event.is_action_pressed("mark_trash") else (Item.Mark.SALVAGE if event.is_action_pressed("mark_salvage") else Item.Mark.FAVORED)
	if mark == Item.Mark.SALVAGE and not Salvage.can_salvage(item):
		return
	item.mark = Item.Mark.NONE if item.mark == mark else mark
	_update_block(block)
	get_viewport().set_input_as_handled()

func _drop_hovered() -> void:
	var block := _hovered_block()
	var player := get_tree().get_first_node_in_group("player") as Player
	if block == null or player == null:
		return
	var entry := block.entry
	inventory.remove(entry)
	player.drop_to_ground(entry.content, entry.count)
	refresh()
	changed.emit()
	get_viewport().set_input_as_handled()

func _hovered_block() -> EntryBlock:
	var mouse := get_global_mouse_position()
	for block in _blocks.values():
		if is_instance_valid(block) and block.get_global_rect().has_point(mouse):
			return block
	return null

## Top-left cell for a drag that grabbed the block at grab_offset.
func cell_for(local_pos: Vector2, grab_offset: Vector2) -> Vector2i:
	var p := local_pos - grab_offset + Vector2(cell_size, cell_size) * 0.5
	return Vector2i(floori(p.x / cell_size), floori(p.y / cell_size))

## Optional drops from outside the grid (an item dragged off the paper doll):
## accepts_external(data) -> bool, external_drop(data, cell).
var accepts_external: Callable
var external_drop: Callable

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if allow_drop and accepts_external.is_valid() and accepts_external.call(data):
		return true
	return allow_drop and data is Dictionary and data.has("grid_entry")

func _drop_data(at_position: Vector2, data: Variant) -> void:
	if accepts_external.is_valid() and external_drop.is_valid() and accepts_external.call(data):
		external_drop.call(data, cell_for(at_position, Vector2(cell_size, cell_size) * 0.5))
		return
	var source: InventoryGridView = data["view"]
	var cell := cell_for(at_position, data["grab_offset"])
	if source.inventory.transfer(data["grid_entry"], inventory, cell):
		source.refresh()
		if source != self:
			refresh()
		changed.emit()
		if source != self:
			source.changed.emit()
	else:
		drop_failed.emit()

class EntryBlock extends Button:
	var view: InventoryGridView
	var entry: SlotInventory.Entry
	var item_icon: ItemIcon
	var mark_overlay: Control

	func _get_drag_data(at_position: Vector2) -> Variant:
		if not view.allow_drag:
			return null
		var preview := ItemIcon.new()
		preview.content = entry.content
		preview.count = entry.count
		preview.modulate.a = 0.8
		preview.size = size
		preview.position = -at_position
		var holder := Control.new()
		holder.add_child(preview)
		set_drag_preview(holder)
		return {"grid_entry": entry, "view": view, "grab_offset": at_position}

	func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
		return view._can_drop_data(at_position + position, data)

	func _drop_data(at_position: Vector2, data: Variant) -> void:
		view._drop_data(at_position + position, data)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			view.entry_right_clicked.emit(view, entry)
			accept_event()

	func _make_custom_tooltip(_for_text: String) -> Object:
		var card: ItemCard = ItemSlotButton.new_item_card()
		if entry.is_currency():
			card.display_currency(entry.content, entry.count, view.currency_hint.call(entry) if view.currency_hint.is_valid() else "")
			return card
		if entry.content is Slate:
			if not (entry.content as Slate).lenses.is_empty():
				card.footer_lines.append("Ctrl+right-click in the inventory to take its Lenses out.")
			card.display_slate(entry.content)
			return card
		card.compare_against = ItemCompare.equipped_for(entry.content)
		card.display_item(entry.content)
		return ItemCompare.wrap(card, entry.content)
