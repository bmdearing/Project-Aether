extends CanvasLayer
class_name SlateBenchScreen
## The Recombinator's and the Slate Splitter's screen: input boxes and output
## boxes on the left, your inventory on the right.
##   Recombine: two Slates of the same kind in, press the button, one out.
##   Split: one Slate in, press the button, its two halves out.
## Put a Slate in by dragging it onto a box or right-clicking it in your
## inventory; click a box to take its Slate back. Closing returns anything
## left on the bench (inventory first, then the stash). The rules and prices
## are SlateRecombinator's.

enum Mode { RECOMBINE, SPLIT, GEAR }

const SLOT_SIZE := 132
const CELL := 36

var mode: Mode = Mode.RECOMBINE
var _is_open := false
var _inputs: Array[BenchSlot] = []
var _outputs: Array[BenchSlot] = []
var _title: Label
var _gold: Label
var _notice: Label
var _hint: Label
var _bench: HBoxContainer
var _craft_button: Button
var _inventory_view: InventoryGridView
var _mode_tabs: HBoxContainer

## The scene's screen, created on first use.
static func open_for(tree: SceneTree, p_mode: Mode) -> SlateBenchScreen:
	var screen := tree.get_first_node_in_group("slate_bench_screen") as SlateBenchScreen
	if screen == null:
		screen = SlateBenchScreen.new()
		tree.current_scene.add_child(screen)
	screen.open(p_mode)
	return screen

func _ready() -> void:
	layer = AetherStyle.SCREEN_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group("slate_bench_screen")
	add_to_group("blocking_menu")
	_build()

func is_open() -> bool:
	return _is_open

func open(p_mode: Mode) -> void:
	_clear_bench()
	mode = p_mode
	_build_bench()
	_title.text = "Slate Splitter" if mode == Mode.SPLIT else "Recombinator"
	match mode:
		Mode.SPLIT:
			_notice.text = "Split a Slate with two or more crafted modifiers into two Slates, the modifiers dealt between them. Split Slates can't be split again."
		Mode.GEAR:
			_notice.text = "Combine two items of the same type. The result is the base item; the donor gives only its perks. Each perk survives at %d%% (at least one always does, two at most). Both items are used up." % roundi(GearRecombinator.KEEP_CHANCE * 100.0)
		_:
			_notice.text = "Merge two Slates of the same kind into one. A modifier both have keeps its better roll; each other modifier survives at %d%%." % roundi(SlateRecombinator.KEEP_CHANCE * 100.0)
	_mode_tabs.visible = mode != Mode.SPLIT
	_inventory_view.set_inventory(GameState.inventory)
	_set_hint("Drag %s onto the bench, or right-click it in your inventory." % ("an item" if mode == Mode.GEAR else "a Slate"))
	_refresh()
	_is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close() -> void:
	_clear_bench()
	_is_open = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## Returns anything left on the bench (inventory first, then the stash).
func _clear_bench() -> void:
	for slot in _inputs + _outputs:
		if slot.content:
			_stow(slot.content)
			slot.content = null

func _unhandled_input(event: InputEvent) -> void:
	if _is_open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

## ---- Bench --------------------------------------------------------------

func cost() -> int:
	match mode:
		Mode.SPLIT: return SlateRecombinator.SPLIT_COST
		Mode.GEAR: return GearRecombinator.COST
	return SlateRecombinator.RECOMBINE_COST

## Whether `content` can go on the bench in this mode.
func accepts(content: Resource) -> bool:
	if mode == Mode.GEAR:
		return content is Item and (content as Item).is_equipment()
	return content is Slate

## Why the button can't be pressed right now, or "" when it can.
func craft_error() -> String:
	for slot in _outputs:
		if slot.content:
			return "Take the finished result first."
	for slot in _inputs:
		if slot.content == null:
			match mode:
				Mode.SPLIT: return "Place a Slate."
				Mode.GEAR: return "Place a base item and a donor of the same type."
			return "Place two Slates of the same kind."
	var error := ""
	match mode:
		Mode.SPLIT: error = SlateRecombinator.split_error(_inputs[0].slate)
		Mode.GEAR: error = GearRecombinator.error(_inputs[0].item, _inputs[1].item)
		_: error = SlateRecombinator.recombine_error(_inputs[0].slate, _inputs[1].slate)
	if error != "":
		return error
	if GameState.gold < cost() and not Residue.is_free():
		return "Need %d Gold." % cost()
	return ""

func craft() -> bool:
	if craft_error() != "":
		return false
	if not Residue.is_free():
		GameState.gold -= cost()
	var results: Array[Resource] = []
	match mode:
		Mode.SPLIT:
			results.append_array(SlateRecombinator.split(_inputs[0].slate))
		Mode.GEAR:
			results.append(GearRecombinator.recombine(_inputs[0].item, _inputs[1].item))
		_:
			results.append(SlateRecombinator.recombine(_inputs[0].slate, _inputs[1].slate))
	for slot in _inputs:
		slot.content = null
	for i in results.size():
		_outputs[i].content = results[i]
	_set_hint("Split in two." if mode == Mode.SPLIT else "Recombined.")
	_refresh()
	if mode == Mode.GEAR and MonsterInfrequent.is_fused(results[0] as Item):
		_fused_flourish(_outputs[0])
	return true

## Two perks survived: the result box flashes green and pops, with a chime.
func _fused_flourish(slot: BenchSlot) -> void:
	_set_hint("Fused - both perks held.")
	AudioManager.play_2d(SoundLib.library.craft_apply, -2.0)
	get_tree().create_timer(0.14).timeout.connect(func(): AudioManager.play_2d(SoundLib.library.craft_apply, -6.0))
	slot.pivot_offset = slot.size * 0.5
	slot.modulate = Constants.MONSTER_INFREQUENT_COLOR.lightened(0.6) * 1.6
	slot.scale = Vector2.ONE * 1.15
	var tween := slot.create_tween().set_parallel()
	tween.tween_property(slot, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(slot, "modulate", Color.WHITE, 0.6)

## Moves a Slate or item from the inventory onto an input box (the first
## empty one when `index` is -1). Whatever was there goes back.
func place(content: Resource, index: int = -1) -> bool:
	if not accepts(content):
		return false
	if index < 0:
		for i in _inputs.size():
			if _inputs[i].content == null:
				index = i
				break
	if index < 0 or index >= _inputs.size():
		_set_hint("The bench is full - click a box to take it back.")
		return false
	if not GameState.remove_from_inventory(content):
		return false
	var old := _inputs[index].content
	_inputs[index].content = content
	if old:
		_stow(old)
	_set_hint("")
	_refresh()
	return true

## Takes a box's Slate or item back into the inventory.
func take(slot: BenchSlot) -> void:
	if slot.content == null:
		return
	if not GameState.add_to_inventory(slot.content):
		_set_hint("No room in your inventory.")
		return
	slot.content = null
	_set_hint("")
	_refresh()

## Inventory first, then the stash's Slate tab for Slates, then any stash tab.
func _stow(content: Resource) -> void:
	if GameState.add_to_inventory(content):
		return
	var slate_tab := GameState.stash.get_tab(GridInventory.Accepts.SLATE) if content is Slate else null
	if slate_tab and slate_tab.add(content) == 0:
		return
	for tab in GameState.stash.tabs:
		if tab.add(content) == 0:
			return
	push_warning("SlateBenchScreen: nowhere to put %s" % content.get("display_name"))

func _refresh() -> void:
	_inventory_view.refresh()
	_gold.text = "Your coin: %s" % Coin.format(GameState.coin)
	var error := craft_error()
	_craft_button.text = "%s (%d Gold)" % ["Split" if mode == Mode.SPLIT else "Recombine", cost()]
	_craft_button.disabled = error != ""
	_craft_button.tooltip_text = error
	for slot in _inputs + _outputs:
		slot.refresh_caption()

## ---- UI -----------------------------------------------------------------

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

	_title = _label("", 26, AetherStyle.GOLD_BRIGHT)
	_title.add_theme_font_override("font", AetherStyle.title())
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_title)
	_gold = _label("", 16, AetherStyle.GOLD)
	_gold.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_gold)
	_notice = _label("", 14, AetherStyle.TEXT_DIM)
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.custom_minimum_size = Vector2(760, 0)
	root.add_child(_notice)
	_mode_tabs = HBoxContainer.new()
	_mode_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	_mode_tabs.add_theme_constant_override("separation", 8)
	for tab in [["Slates", Mode.RECOMBINE], ["Gear", Mode.GEAR]]:
		var button := Button.new()
		button.text = tab[0]
		button.custom_minimum_size = Vector2(120, 32)
		var target: Mode = tab[1]
		button.pressed.connect(func(): if mode != target: open(target))
		_mode_tabs.add_child(button)
	root.add_child(_mode_tabs)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 36)
	root.add_child(columns)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 18)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.custom_minimum_size = Vector2(540, 0)
	columns.add_child(left)
	_bench = HBoxContainer.new()
	_bench.alignment = BoxContainer.ALIGNMENT_CENTER
	_bench.add_theme_constant_override("separation", 14)
	left.add_child(_bench)
	_craft_button = Button.new()
	_craft_button.custom_minimum_size = Vector2(260, 46)
	_craft_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_craft_button.add_theme_font_size_override("font_size", 19)
	_craft_button.pressed.connect(craft)
	left.add_child(_craft_button)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	columns.add_child(right)
	right.add_child(_label("Your inventory - right-click to place on the bench", 15, AetherStyle.TEXT))
	_inventory_view = InventoryGridView.new()
	_inventory_view.cell_size = CELL
	_inventory_view.allow_drop = true
	_inventory_view.entry_right_clicked.connect(func(_v, entry: GridInventory.Entry):
		if accepts(entry.content):
			place(entry.content)
		else:
			_set_hint("Only gear goes on the bench here." if mode == Mode.GEAR else "Only Slates go on the bench."))
	_inventory_view.entry_hovered.connect(func(_v, entry: GridInventory.Entry):
		_set_hint("Right-click or drag to place it" if accepts(entry.content) else ""))
	right.add_child(_inventory_view)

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

## Recombine: [in] + [in] -> [out]. Split: [in] -> [out] [out].
func _build_bench() -> void:
	for child in _bench.get_children():
		child.queue_free()
	_inputs.clear()
	_outputs.clear()
	var in_count := 1 if mode == Mode.SPLIT else 2
	var out_count := 2 if mode == Mode.SPLIT else 1
	for i in in_count:
		if i > 0:
			_bench.add_child(_glyph("+"))
		_inputs.append(_add_slot(false, i))
	_bench.add_child(_glyph("→"))
	for i in out_count:
		_outputs.append(_add_slot(true, i))

func _add_slot(output: bool, index: int) -> BenchSlot:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	var slot := BenchSlot.new()
	slot.bench = self
	slot.is_output = output
	slot.index = index
	slot.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	AetherStyle.style_slot_button(slot, AetherStyle.GOLD if output else AetherStyle.TEXT_DIM)
	column.add_child(slot)
	slot.caption = _label("", 13, AetherStyle.TEXT_DIM)
	slot.caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot.caption.custom_minimum_size = Vector2(SLOT_SIZE, 0)
	slot.caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(slot.caption)
	_bench.add_child(column)
	return slot

func _glyph(text: String) -> Label:
	var label := _label(text, 34, AetherStyle.GOLD)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return label

func _set_hint(text: String) -> void:
	_hint.text = text

func _label(text: String, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	return label

## One box on the bench: shows its Slate (with the card on hover), takes
## Slates dragged from the inventory (inputs only), and gives its Slate back
## when clicked.
class BenchSlot extends ItemSlotButton:
	var bench: SlateBenchScreen
	var is_output := false
	var index := 0
	var caption: Label
	## The Slate or gear item in this box.
	var content: Resource:
		get:
			return slate if slate else item
		set(value):
			slate = value as Slate
			item = value as Item

	func _init() -> void:
		tooltip_text = " "
		focus_mode = Control.FOCUS_NONE
		pressed.connect(func(): bench.take(self))

	func refresh_caption() -> void:
		if slate:
			caption.text = slate.display_name
			caption.add_theme_color_override("font_color", Constants.SLATE_RARITY_COLOR.get(slate.rarity, Color.WHITE))
		elif item:
			caption.text = item.display_name
			caption.add_theme_color_override("font_color", item.display_color())
		else:
			var empty := "Slate"
			if bench.mode == SlateBenchScreen.Mode.GEAR:
				empty = "Base" if index == 0 else "Donor (perks only)"
			caption.text = "Result" if is_output else empty
			caption.add_theme_color_override("font_color", AetherStyle.TEXT_DIM)

	func _gui_input(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
			bench.take(self)
			accept_event()

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return not is_output and data is Dictionary and data.has("grid_entry") \
			and bench.accepts((data["grid_entry"] as GridInventory.Entry).content)

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		bench.place((data["grid_entry"] as GridInventory.Entry).content, index)
