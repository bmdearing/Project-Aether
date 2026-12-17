extends CanvasLayer
class_name WorkshopScreen
## A hub crafting station's screen (overhaul Phase D; Phase G polishes it).
##   craft: pick a known style, a material per slot, an optional Damascus
##     metal and folds, fuel and gems; see the tier and failure odds; craft.
##   process: Smelter, Tannery and Refinery recipes.
##   salvage: break crafted gear back into materials.
## Materials come from the inventory, then the stash; results go back there.

var station: StringName = &"forge"
var _is_open := false
var _title: Label
var _sigils: HBoxContainer
var _backdrop: StationBackdrop
var _info: Label
var _status: Label
var _upgrades: HBoxContainer
var _body: HBoxContainer
var _panel: PanelContainer
var _scroll: ScrollContainer

static func open_for(tree: SceneTree, id: StringName) -> WorkshopScreen:
	var screen := tree.get_first_node_in_group("workshop_screen") as WorkshopScreen
	if screen == null:
		screen = WorkshopScreen.new()
		tree.current_scene.add_child(screen)
	screen.open(id)
	return screen

func _ready() -> void:
	layer = AetherStyle.SCREEN_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group("workshop_screen")
	add_to_group("blocking_menu")
	_build()

func is_open() -> bool:
	return _is_open

func open(id: StringName) -> void:
	station = id
	_status.text = ""
	craft_view = null
	_refresh()
	_is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close() -> void:
	_is_open = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if _is_open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

func _progress() -> CraftingProgress:
	return GameState.crafting

func _kind() -> StringName:
	return StyleCatalog.STATIONS.get(station, {}).get("kind", &"craft")

## ---- Layout ---------------------------------------------------------------

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.75)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", AetherStyle.panel_box(18.0))
	center.add_child(_panel)
	_backdrop = StationBackdrop.new()
	_panel.add_child(_backdrop)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	_panel.add_child(root)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 6)
	root.add_child(title_row)
	_sigils = HBoxContainer.new()
	_sigils.add_theme_constant_override("separation", 4)
	title_row.add_child(_sigils)
	_title = _label("", 26, AetherStyle.GOLD_BRIGHT)
	_title.add_theme_font_override("font", AetherStyle.title())
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(_title)
	_info = _label("", 14, AetherStyle.TEXT_DIM)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_info)
	_upgrades = HBoxContainer.new()
	_upgrades.add_theme_constant_override("separation", 8)
	root.add_child(_upgrades)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_scroll)
	_body = HBoxContainer.new()
	_body.add_theme_constant_override("separation", 24)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	_status = _label("", 15, AetherStyle.GOLD)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_status)
	var close_button := Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(140, 34)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.pressed.connect(close)
	root.add_child(close_button)

## Gear stations get the big three-column frame; the rest stay compact.
const CRAFT_SIZE := Vector2(1440, 860)
const COMPACT_SIZE := Vector2(1080, 640)

func _refresh() -> void:
	_refresh_header()
	var big := _kind() == &"craft"
	_panel.custom_minimum_size = CRAFT_SIZE if big else COMPACT_SIZE
	# The craft view lays out its own scrolling areas.
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if big else ScrollContainer.SCROLL_MODE_AUTO
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	match _kind():
		&"craft": _build_craft()
		&"process": _build_process()
		&"salvage": _build_salvage()
		&"recombine":
			_body.add_child(_label("Use the Recombinator by the east platform.", 16, AetherStyle.TEXT))
		_: _build_extract()

func _refresh_header() -> void:
	_title.text = StyleText.station_name(station)
	if _backdrop.station != station:
		var backdrop := StationBackdrop.new(station)
		_panel.add_child(backdrop)
		_panel.move_child(backdrop, 0)
		_backdrop.queue_free()
		_backdrop = backdrop
	for child in _sigils.get_children():
		child.queue_free()
	for key in ProfessionSigil.keys_for_station(station):
		var sigil := ProfessionSigil.new(key, 52.0)
		sigil.mouse_filter = Control.MOUSE_FILTER_STOP
		sigil.tooltip_text = StyleText.profession_name(key) if StyleCatalog.PROFESSIONS.has(key) else StyleText.station_name(key)
		_sigils.add_child(sigil)
	var lines: Array[String] = [StyleText.get_instance().station_descriptions.get(String(station), "")]
	var profession := _station_profession()
	if profession != &"" and _kind() != &"craft":
		lines.append("%s expertise: %d / %d" % [StyleText.profession_name(profession), _progress().expertise(profession), Constants.EXPERTISE_MAX_LEVEL])
	lines.append("Gold: %d" % GameState.gold)
	_info.text = "  ·  ".join(lines)
	_build_upgrades()

func _station_profession() -> StringName:
	for def in StyleCatalog.for_station(station):
		return def.profession
	for id in ProcessingRecipes.for_station(station):
		var p: StringName = ProcessingRecipes.RECIPES[id].get("profession", &"")
		if p != &"":
			return p
	return &""

func _build_upgrades() -> void:
	for child in _upgrades.get_children():
		child.queue_free()
	if StyleCatalog.has_master(station):
		_upgrades.add_child(_upgrade_button(station, "Master's upgrade", Constants.MASTER_UPGRADE_COST))
	if station == &"refinery":
		_upgrades.add_child(_upgrade_button(StyleCatalog.CONDENSER, "Rime Tar Condenser", Constants.CONDENSER_UPGRADE_COST))
	if Dev.enabled:
		var dev := Button.new()
		dev.text = "Dev: +50 of every material, learn every style"
		dev.pressed.connect(_dev_fill)
		_upgrades.add_child(dev)

func _upgrade_button(id: StringName, label: String, cost: int) -> Button:
	var button := Button.new()
	if _progress().has_upgrade(id):
		button.text = "%s installed" % label
		button.disabled = true
	else:
		button.text = "Buy %s (%d Gold)" % [label, cost]
		button.disabled = GameState.gold < cost and not Dev.free_crafting()
		button.pressed.connect(func() -> void:
			if not Dev.free_crafting():
				GameState.gold -= cost
			_progress().add_upgrade(id)
			_status.text = "%s installed." % label
			_refresh())
	return button

func _dev_fill() -> void:
	var tab := GameState.stash.get_tab(SlotInventory.Accepts.MATERIAL) if GameState.stash else null
	var list: Array[SlotInventory] = []
	list.append(tab if tab else GameState.inventory)
	var source := MaterialSource.of(list)
	for id in MaterialCatalog.IDS:
		if not MaterialCatalog.get_def(id).is_trophy():
			source.add(id, 50)
		else:
			source.add(MaterialCatalog.stack_key(id, 3, &"dire_wolf"), 50)
	for id in StyleCatalog.IDS:
		_progress().learn(id)
	_status.text = "Dev: materials added and styles learned."
	_refresh()

## ---- Style crafting (CraftView) ------------------------------------------------

var craft_view: CraftView

func _build_craft() -> void:
	craft_view = CraftView.for_station(station)
	craft_view.status.connect(func(text: String) -> void:
		_status.text = text
		_refresh_header())
	_body.add_child(craft_view)

func _list(d: Dictionary) -> String:
	var parts: Array[String] = []
	for key in d:
		parts.append("%d %s" % [d[key], MaterialCatalog.name_of(key)])
	return ", ".join(parts) if not parts.is_empty() else "nothing"

## ---- Processing -----------------------------------------------------------

## The Tannery has its own screen; the other processing stations use the list.
var tannery_view: TanneryView

func _build_process() -> void:
	if station == &"tannery":
		tannery_view = TanneryView.new(station)
		tannery_view.status.connect(func(text: String) -> void:
			_status.text = text
			_refresh_header())
		_body.add_child(tannery_view)
		return
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(col)
	var source := MaterialSource.player()
	for id in ProcessingRecipes.for_station(station):
		var recipe: Dictionary = ProcessingRecipes.RECIPES[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var ins: Array[String] = []
		for input in recipe["inputs"]:
			var want := String(input[0])
			var name := "any %s" % MaterialText.category_name(StringName(want.substr(1))) if want.begins_with("@") else MaterialText.name_of(StringName(want))
			ins.append("%d %s" % [input[1], name])
		var text := "%s: %s" % [StyleText.recipe_name(id), " + ".join(ins)]
		if recipe.get("master", false):
			text += " (Master's upgrade)"
		var label := _label(text, 15, AetherStyle.TEXT)
		label.custom_minimum_size = Vector2(560, 0)
		row.add_child(label)
		for times in [1, 10]:
			var button := Button.new()
			button.text = "Make %d" % times
			var why := ProcessingRecipes.error(id, _progress(), source, times)
			button.disabled = why != ""
			button.tooltip_text = why
			button.pressed.connect(func() -> void:
				var r := ProcessingRecipes.process(id, _progress(), MaterialSource.player(), times)
				_status.text = "Made %s." % _list(r["made"]) if r["ok"] else r["error"]
				_refresh())
			row.add_child(button)
		col.add_child(row)

## ---- Salvage ----------------------------------------------------------------

func _build_salvage() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(col)
	col.add_child(_label("Gear in your inventory. Each material comes back on its own roll.", 15, AetherStyle.TEXT_DIM))
	var any := false
	for entry in GameState.inventory.get_entries():
		if not Salvage.can_salvage(entry.content):
			continue
		any = true
		var item := entry.content as Item
		var row := HBoxContainer.new()
		var text := item.display_name
		if item.craft_materials.is_empty():
			text += " (not crafted: returns nothing)"
		else:
			text += " (%d%% per material)" % roundi(Salvage.chance(item, _progress()) * 100.0)
		var label := _label(text, 15, item.display_color())
		label.custom_minimum_size = Vector2(620, 0)
		row.add_child(label)
		var button := Button.new()
		button.text = "Salvage"
		button.pressed.connect(func() -> void: _confirm_salvage(item))
		row.add_child(button)
		col.add_child(row)
	if not any:
		col.add_child(_label("No gear to salvage.", 15, AetherStyle.TEXT))

func _confirm_salvage(item: Item) -> void:
	if item.perks.is_empty():
		_salvage(item)
		return
	var dialog := ConfirmationDialog.new()
	dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	dialog.dialog_text = "%s carries a Monster Infrequent perk. Salvaging it destroys the perk. Salvage anyway?" % item.display_name
	dialog.confirmed.connect(func() -> void: _salvage(item))
	add_child(dialog)
	dialog.popup_centered()

func _salvage(item: Item) -> void:
	if not GameState.inventory.remove_content(item):
		return
	var back := Salvage.salvage(item, _progress())
	var source := MaterialSource.player()
	for key in back:
		source.add(key, back[key])
	_status.text = "Salvaged %s: got %s." % [item.display_name, _list(back)]
	_refresh()

## ---- Extractor ----------------------------------------------------------------

var _extract_source: Item
var _extract_target: Item

func _build_extract() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(col)
	col.add_child(_label("Rips every perk out of a Monster Infrequent and moves them onto another item from your inventory. The infrequent is destroyed. Costs %d Gold." % Constants.EXTRACT_COST, 15, AetherStyle.TEXT_DIM))
	var sources: Array[Item] = []
	var targets: Array[Item] = []
	for entry in GameState.inventory.get_entries():
		if entry.content is Item and not entry.content is PerkOrb and (entry.content as Item).is_equipment():
			targets.append(entry.content)
			if not (entry.content as Item).perks.is_empty():
				sources.append(entry.content)
	if not sources.has(_extract_source):
		_extract_source = null
	if not targets.has(_extract_target):
		_extract_target = null
	col.add_child(_item_row("Infrequent", sources, _extract_source, func(item: Item) -> void: _extract_source = item))
	col.add_child(_item_row("Target", targets, _extract_target, func(item: Item) -> void: _extract_target = item))
	var why := Extractor.error(_extract_source, _extract_target)
	if why == "" and GameState.gold < Constants.EXTRACT_COST and not Dev.free_crafting():
		why = "Need %d Gold." % Constants.EXTRACT_COST
	col.add_child(_label(why, 15, AetherStyle.DANGER if why != "" else AetherStyle.TEXT))
	var button := Button.new()
	button.text = "Extract"
	button.custom_minimum_size = Vector2(220, 42)
	button.disabled = why != ""
	button.pressed.connect(_extract)
	col.add_child(button)

func _item_row(text: String, items: Array[Item], current: Item, on_pick: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := _label(text, 15, AetherStyle.TEXT)
	label.custom_minimum_size = Vector2(160, 0)
	row.add_child(label)
	var pick := OptionButton.new()
	pick.custom_minimum_size = Vector2(520, 0)
	pick.add_item("None")
	for item in items:
		pick.add_item(item.display_name)
		if item == current:
			pick.select(pick.item_count - 1)
	pick.item_selected.connect(func(i: int) -> void:
		on_pick.call(items[i - 1] if i > 0 else null)
		_refresh())
	row.add_child(pick)
	return row

func _extract() -> void:
	var source := _extract_source
	var target := _extract_target
	if not Extractor.extract(source, target):
		return
	if not Dev.free_crafting():
		GameState.gold -= Constants.EXTRACT_COST
	GameState.inventory.remove_content(source)
	_extract_source = null
	_status.text = "Moved the perks onto %s." % target.display_name
	_refresh()

func _label(text: String, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	return label
