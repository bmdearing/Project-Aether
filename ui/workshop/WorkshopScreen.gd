extends CanvasLayer
class_name WorkshopScreen
## A hub crafting station's screen (overhaul Phase D; Phase G polishes it).
##   craft: pick a known style, a material per slot, an optional Damascus
##     metal and folds, fuel and gems; see the tier and failure odds; craft.
##   process: Smelter, Tannery and Refinery recipes (ProcessView).
##   salvage: break crafted gear back into materials (SalvageView).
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
	_making = false
	var auto := _auto_salvage() if _kind() == &"salvage" else ""
	_refresh()
	_status.text = auto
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

## Showing the gear side of a processing station that also crafts (Tannery).
var _making := false

func _kind() -> StringName:
	if _making and _also_crafts():
		return &"craft"
	return StyleCatalog.STATIONS.get(station, {}).get("kind", &"craft")

func _also_crafts() -> bool:
	return bool(StyleCatalog.STATIONS.get(station, {}).get("crafts", false))

func set_making(on: bool) -> void:
	_making = on
	_status.text = ""
	_refresh()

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
## Processing stations and the Salvage Station: room for a scene and a row of tags.
const PROCESS_SIZE := Vector2(1240, 680)

func _refresh() -> void:
	_refresh_header()
	var big := _kind() == &"craft"
	var staged := _kind() == &"process" or _kind() == &"salvage"
	_panel.custom_minimum_size = CRAFT_SIZE if big else (PROCESS_SIZE if staged else COMPACT_SIZE)
	# The craft and salvage views lay out their own scrolling areas.
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if big or _kind() == &"salvage" else ScrollContainer.SCROLL_MODE_AUTO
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
	lines.append("Coin: %s" % Coin.format(GameState.coin))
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
	if _also_crafts():
		for making in [false, true]:
			var tab := Button.new()
			tab.text = "Make armour" if making else "Tan hides"
			tab.toggle_mode = true
			tab.button_pressed = _making == making
			tab.custom_minimum_size = Vector2(130, 32)
			tab.pressed.connect(set_making.bind(making))
			_upgrades.add_child(tab)
	if StyleCatalog.has_master(station):
		var master := Label.new()
		master.text = "Master's workbench installed" if _progress().has_upgrade(station) else "No Master's workbench: find the %s's Master's Plans" % StyleText.station_name(station)
		master.add_theme_color_override("font_color", AetherStyle.GOLD if _progress().has_upgrade(station) else AetherStyle.TEXT_DIM)
		_upgrades.add_child(master)
		if Dev.enabled and not _progress().has_upgrade(station):
			_upgrades.add_child(_upgrade_button(station, "Dev: Master's workbench", 0))
	if station == &"refinery":
		_upgrades.add_child(_upgrade_button(StyleCatalog.CONDENSER, "Rime Tar Condenser", Constants.CONDENSER_UPGRADE_COST))
	if Dev.enabled:
		var dev := Button.new()
		dev.text = "Dev: +50 of every material, every style at top grade"
		dev.pressed.connect(_dev_fill)
		_upgrades.add_child(dev)

func _upgrade_button(id: StringName, label: String, cost: int) -> Button:
	var button := Button.new()
	if _progress().has_upgrade(id):
		button.text = "%s installed" % label
		button.disabled = true
	else:
		button.text = "Buy %s (%s)" % [label, Coin.format(cost)] if cost > 0 else label
		button.disabled = GameState.coin < cost and not Dev.free_crafting()
		button.pressed.connect(func() -> void:
			if not Dev.free_crafting():
				GameState.coin -= cost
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
		while _progress().raise_grade(id):
			pass
	_status.text = "Dev: materials added, styles learned at their top grade."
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

var process_view: ProcessView

func _build_process() -> void:
	process_view = ProcessView.new(station)
	process_view.status.connect(func(text: String) -> void:
		_status.text = text
		_refresh_header())
	_body.add_child(process_view)

## ---- Salvage ----------------------------------------------------------------

var salvage_view: SalvageView

## Breaks down everything marked for Salvage; the status line it leaves.
func _auto_salvage() -> String:
	var done := Salvage.salvage_marked(GameState.crafting)
	if int(done["items"]) == 0:
		return ""
	var parts: Array[String] = []
	for key in done["materials"]:
		parts.append("%d %s" % [done["materials"][key], MaterialCatalog.name_of(key)])
	return "Broke down %d marked item%s: got %s." % [done["items"], "" if int(done["items"]) == 1 else "s", ", ".join(parts) if not parts.is_empty() else "nothing"]

func _build_salvage() -> void:
	salvage_view = SalvageView.new()
	salvage_view.status.connect(func(text: String) -> void:
		_status.text = text
		_refresh_header())
	_body.add_child(salvage_view)

## ---- Extractor ----------------------------------------------------------------

var _extract_source: Item
var _extract_target: Item

func _build_extract() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(col)
	col.add_child(_label("Rips every perk out of a Monster Infrequent and moves them onto another item from your inventory. The infrequent is destroyed. Costs %s." % Coin.format(Constants.EXTRACT_COST), 15, AetherStyle.TEXT_DIM))
	var sources: Array[Item] = []
	var targets: Array[Item] = []
	for entry in GameState.inventory.get_entries():
		if entry.content is Item and (entry.content as Item).is_equipment():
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
	if why == "" and GameState.coin < Constants.EXTRACT_COST and not Dev.free_crafting():
		why = "Need %s." % Coin.format(Constants.EXTRACT_COST)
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
		GameState.coin -= Constants.EXTRACT_COST
	GameState.inventory.remove_content(source)
	var kept := LastOf.kept(source.craft_materials)
	for key in kept:
		MaterialSource.player().add(key, int(kept[key]))
	_extract_source = null
	_status.text = "Moved the perks onto %s." % target.display_name
	_refresh()

func _label(text: String, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	return label
