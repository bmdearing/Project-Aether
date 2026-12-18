extends Control
class_name MaterialStorageView
## The stash's Materials tab as a Guild Wars 2 material storage: every
## material has its own slot, grouped by category (Metals, Leather, Gems...),
## faded when none is stored. A Trophy gets a slot per grade held. Monster
## loot follows in its own group. Inside a group: name then grade, or grade
## then name (Stash.material_sort). Storage is still the stash's MATERIAL
## SlotInventory; this only shows it.
## Click a slot to take a stack (Shift: as much as fits); drop materials from
## the inventory or pouch anywhere on it to store them.

signal slot_clicked(key: StringName, take_all: bool)
signal material_dropped(data: Dictionary)

const SLOT := 44.0
const PITCH := 49.0
const PAD := 14.0
const HEADER := 26.0
const COLUMNS := 14

var inventory: SlotInventory
var sort_mode: Stash.MaterialSort = Stash.MaterialSort.NAME
## Optional (key) -> bool: true fades the slot (a stash search miss).
var dimmed: Callable
var _slots: Dictionary = {}  # key -> StorageSlot
var _headers: Array = []  # [y, title]
var _signature := ""

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

func set_inventory(inv: SlotInventory) -> void:
	inventory = inv
	refresh()

## Groups of keys in display order: [[title, [keys...]], ...].
func groups() -> Array:
	var held: Array[StringName] = []
	if inventory:
		for e in inventory.get_entries():
			if e.is_currency() and not held.has(e.content):
				held.append(e.content)
	var result: Array = []
	for cat in MaterialDef.Category.values():
		var keys: Array[StringName] = []
		for def in MaterialCatalog.of_category(cat):
			if def.is_trophy():
				var graded := held.filter(func(k: StringName) -> bool: return MaterialCatalog.is_material(k) and MaterialCatalog.id_of(k) == def.id)
				if graded.is_empty():
					keys.append(def.id)
				else:
					keys.append_array(graded)
			else:
				keys.append(def.id)
		if keys.is_empty():
			continue
		keys.sort_custom(func(a: StringName, b: StringName) -> bool: return Stash.material_less(a, b, sort_mode))
		result.append([MaterialText.category_name(MaterialDef.CATEGORY_KEYS[cat]), keys])
	var loot := held.filter(func(k: StringName) -> bool: return MonsterLoot.is_loot(k))
	if not loot.is_empty():
		loot.sort_custom(func(a: StringName, b: StringName) -> bool: return Stash.material_less(a, b, sort_mode))
		result.append(["Monster Loot", loot])
	return result

## Rebuilds the slots when the set of keys changes, then updates counts.
func refresh() -> void:
	var layout := groups()
	var signature := str(layout) + str(sort_mode)
	if signature != _signature:
		_signature = signature
		_layout(layout)
	for key in _slots:
		var slot: StorageSlot = _slots[key]
		slot.count = inventory.count_of(key) if inventory else 0
		slot.modulate.a = 0.3 if dimmed.is_valid() and dimmed.call(key) else 1.0

func _layout(layout: Array) -> void:
	for slot in _slots.values():
		slot.queue_free()
	_slots.clear()
	_headers.clear()
	var y := PAD
	for group in layout:
		_headers.append([y, group[0]])
		y += HEADER
		var keys: Array = group[1]
		for i in keys.size():
			var slot := StorageSlot.new()
			slot.view = self
			slot.key = keys[i]
			slot.position = Vector2(PAD + (i % COLUMNS) * PITCH, y + floori(float(i) / COLUMNS) * PITCH)
			slot.size = Vector2(SLOT, SLOT)
			add_child(slot)
			_slots[keys[i]] = slot
		y += ceili(float(keys.size()) / COLUMNS) * PITCH + 8.0
	custom_minimum_size = Vector2(PAD * 2.0 + COLUMNS * PITCH - (PITCH - SLOT), y + PAD)
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, custom_minimum_size)
	draw_rect(rect, Color(0.035, 0.04, 0.05, 0.95))
	draw_rect(rect.grow(-3), Color(AetherStyle.GOLD_DIM, 0.6), false, 1.5)
	for h in _headers:
		var title := AetherStyle.spaced(String(h[1]).to_upper())
		AetherStyle.text(self, AetherStyle.serif(), Vector2(PAD, h[0] + 16.0), title, 13, AetherStyle.GOLD)
		var w := AetherStyle.serif().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_line(Vector2(PAD + w + 10.0, h[0] + 11.0), Vector2(rect.size.x - PAD, h[0] + 11.0), Color(AetherStyle.GOLD_FAINT, 0.5), 1.0)

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary and data.has("grid_entry")):
		return false
	var entry: SlotInventory.Entry = data["grid_entry"]
	return inventory != null and inventory.accepts_content(entry.content)

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	material_dropped.emit(data)

class StorageSlot extends Button:
	var view: MaterialStorageView
	var key: StringName
	var count: int = -1:
		set(value):
			if value == count:
				return
			count = value
			if _icon:
				_icon.modulate.a = 1.0 if count > 0 else 0.22
			if _label:
				_label.text = CurrencyTabView.short_count(count) if count > 0 else ""
			tooltip_text = "%s x%d" % [CurrencyText.name_of(key), count]
	var _icon: ItemIcon
	var _label: Label

	func _ready() -> void:
		focus_mode = Control.FOCUS_NONE
		var color := MaterialCatalog.color_of(key) if MaterialCatalog.is_material(key) else MonsterLoot.color_of(key)
		AetherStyle.style_slot_button(self, color)
		_icon = ItemIcon.fill(self)
		_icon.content = key
		_icon.offset_left = 4
		_icon.offset_top = 4
		_icon.offset_right = -4
		_icon.offset_bottom = -4
		_label = Label.new()
		_label.position = Vector2(3, -1)
		_label.add_theme_font_override("font", AetherStyle.numbers())
		_label.add_theme_font_size_override("font_size", 14)
		_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
		_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_label.add_theme_constant_override("outline_size", 4)
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_label)
		var c := count
		count = -1
		count = maxi(c, 0)

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			if count > 0:
				view.slot_clicked.emit(key, event.shift_pressed or event.ctrl_pressed)
			accept_event()

	func _make_custom_tooltip(_for_text: String) -> Object:
		var card: ItemCard = ItemSlotButton.new_item_card()
		card.display_currency(key, count, "Click to take a stack. Shift-click to take as much as fits." if count > 0 else "None stored.")
		return card

	func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
		return view._can_drop_data(at_position, data)

	func _drop_data(at_position: Vector2, data: Variant) -> void:
		view._drop_data(at_position, data)
