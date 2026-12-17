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
var _info: Label
var _status: Label
var _upgrades: HBoxContainer
var _body: HBoxContainer
var _plan: CraftPlan
var _summary: Label
var _craft_button: Button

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
	_plan = null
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
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", AetherStyle.panel_box(18.0))
	panel.custom_minimum_size = Vector2(1080, 640)
	center.add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	panel.add_child(root)
	_title = _label("", 26, AetherStyle.GOLD_BRIGHT)
	_title.add_theme_font_override("font", AetherStyle.title())
	root.add_child(_title)
	_info = _label("", 14, AetherStyle.TEXT_DIM)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_info)
	_upgrades = HBoxContainer.new()
	_upgrades.add_theme_constant_override("separation", 8)
	root.add_child(_upgrades)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_body = HBoxContainer.new()
	_body.add_theme_constant_override("separation", 24)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_body)
	_status = _label("", 15, AetherStyle.GOLD)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_status)
	var close_button := Button.new()
	close_button.text = "Close"
	close_button.custom_minimum_size = Vector2(140, 34)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.pressed.connect(close)
	root.add_child(close_button)

func _refresh() -> void:
	_title.text = StyleText.station_name(station)
	var lines: Array[String] = [StyleText.get_instance().station_descriptions.get(String(station), "")]
	var profession := _station_profession()
	if profession != &"":
		lines.append("%s expertise: %d / %d" % [StyleText.profession_name(profession), _progress().expertise(profession), Constants.EXPERTISE_MAX_LEVEL])
	lines.append("Gold: %d" % GameState.gold)
	_info.text = "\n".join(lines)
	_build_upgrades()
	for child in _body.get_children():
		child.queue_free()
	match _kind():
		&"craft": _build_craft()
		&"process": _build_process()
		&"salvage": _build_salvage()
		&"recombine":
			_body.add_child(_label("Use the Recombinator by the east platform.", 16, AetherStyle.TEXT))
		_: _build_extract()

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

## ---- Style crafting ---------------------------------------------------------

func _build_craft() -> void:
	var styles := StyleCatalog.for_station(station).filter(func(d: StyleDef) -> bool: return _progress().knows(d.id))
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(220, 0)
	list.add_child(_label("Known styles", 16, AetherStyle.GOLD))
	if styles.is_empty():
		var none := _label("None yet. Styles are found as Style recipes: right-click one in your inventory to learn it.", 14, AetherStyle.TEXT_DIM)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.custom_minimum_size = Vector2(220, 0)
		list.add_child(none)
	for def: StyleDef in styles:
		var button := Button.new()
		button.text = StyleText.style_name(def.id)
		button.toggle_mode = true
		button.button_pressed = _plan != null and _plan.style == def
		button.pressed.connect(func() -> void:
			_plan = CraftPlan.make(def, maxi(GameState.player_level, def.min_level))
			_refresh())
		list.add_child(button)
	_body.add_child(list)
	if _plan == null or not styles.has(_plan.style):
		return
	var form := VBoxContainer.new()
	form.add_theme_constant_override("separation", 6)
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_child(form)
	var level_row := HBoxContainer.new()
	level_row.add_child(_label("Item level", 15, AetherStyle.TEXT))
	var level := SpinBox.new()
	level.min_value = _plan.style.min_level
	level.max_value = maxi(GameState.player_level, _plan.style.min_level)
	level.value = _plan.level
	level.value_changed.connect(func(v: float) -> void:
		_plan.level = int(v)
		_update_summary())
	level_row.add_child(level)
	form.add_child(level_row)
	var source := MaterialSource.player()
	for slot in _plan.style.material_slots():
		var role: StringName = slot["role"]
		var allowed: Array = slot["allowed_categories"]
		form.add_child(_material_row("%s (x%s, share %.1f)" % [StyleText.role_name(role), _count_text(slot), float(slot["share"])],
			source.material_keys(func(d: MaterialDef) -> bool: return allowed.has(d.category_key())),
			_plan.picks.get(role, &""), func(key: StringName) -> void: _plan.picks[role] = key))
	var main_allowed: Array = _plan.style.get_slot(&"main").get("allowed_categories", [])
	if main_allowed.has(&"metal"):
		form.add_child(_material_row("Damascus second metal (optional)", source.material_keys(func(d: MaterialDef) -> bool: return main_allowed.has(d.category_key())),
			_plan.damascus, func(key: StringName) -> void: _plan.damascus = key))
		var fold_row := HBoxContainer.new()
		fold_row.add_child(_label("Folds", 15, AetherStyle.TEXT))
		var folds := SpinBox.new()
		folds.max_value = Constants.DAMASCUS_MAX_FOLDS
		folds.value = _plan.folds
		folds.value_changed.connect(func(v: float) -> void:
			_plan.folds = int(v)
			_update_summary())
		fold_row.add_child(folds)
		form.add_child(fold_row)
	form.add_child(_material_row("Fuel (optional)", source.material_keys(func(d: MaterialDef) -> bool: return d.category == MaterialDef.Category.FUEL),
		_plan.fuel, func(key: StringName) -> void: _plan.fuel = key))
	var gems := source.material_keys(func(d: MaterialDef) -> bool: return d.category == MaterialDef.Category.GEM)
	for i in CraftResolver.socket_count(_plan.style, _plan.level):
		var index := i
		form.add_child(_material_row("Gem socket %d (optional)" % (i + 1), gems, _plan.gems[i] if i < _plan.gems.size() else &"",
			func(key: StringName) -> void: _set_gem(index, key)))
	_summary = _label("", 15, AetherStyle.TEXT)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.custom_minimum_size = Vector2(520, 0)
	form.add_child(_summary)
	_craft_button = Button.new()
	_craft_button.text = "Craft"
	_craft_button.custom_minimum_size = Vector2(220, 42)
	_craft_button.pressed.connect(_craft)
	form.add_child(_craft_button)
	_update_summary()

func _count_text(slot: Dictionary) -> String:
	return str(StyleDef.count_for(slot, _plan.level))

func _set_gem(index: int, key: StringName) -> void:
	var gems: Array[StringName] = []
	for i in maxi(_plan.gems.size(), index + 1):
		gems.append(_plan.gems[i] if i < _plan.gems.size() else &"")
	gems[index] = key
	_plan.gems = gems.filter(func(g: StringName) -> bool: return g != &"")

func _material_row(text: String, keys: Array[StringName], current: StringName, on_pick: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := _label(text, 15, AetherStyle.TEXT)
	label.custom_minimum_size = Vector2(300, 0)
	row.add_child(label)
	var pick := OptionButton.new()
	pick.custom_minimum_size = Vector2(300, 0)
	pick.add_item("None")
	var source := MaterialSource.player()
	for key in keys:
		pick.add_item("%s (%d)" % [MaterialCatalog.name_of(key), source.count(key)])
		pick.set_item_metadata(pick.item_count - 1, key)
		if key == current:
			pick.select(pick.item_count - 1)
	pick.item_selected.connect(func(i: int) -> void:
		on_pick.call(StringName(pick.get_item_metadata(i)) if i > 0 else &"")
		_update_summary())
	row.add_child(pick)
	return row

func _update_summary() -> void:
	if _summary == null or _plan == null:
		return
	var score := CraftResolver.score(_plan)
	var t := CraftResolver.tier(_plan)
	var lines: Array[String] = []
	lines.append("Rarity score %.1f: %s (benefits x%.2f)" % [score, RarityText.crafted_name(t), RarityScore.multiplier(score)])
	var failure := CraftResolver.failure_chance(_plan, _progress())
	lines.append("Failure chance: %d%%" % roundi(failure * 100.0))
	if failure > 0.0:
		var scope := CraftResolver.loss_scope(t)
		lines.append("A failure destroys %s." % ("every material" if scope >= 1.0 else "%d%% of each material" % roundi(scope * 100.0)))
	var need := CraftResolver.needed(_plan)
	var parts: Array[String] = []
	for key in need:
		parts.append("%d %s" % [need[key], MaterialCatalog.name_of(key)])
	if not parts.is_empty():
		lines.append("Uses: " + ", ".join(parts))
	var stats := CraftResolver.stats(_plan)
	for key in stats:
		lines.append(StatText.describe(key, stats[key]))
	var why := CraftResolver.error(_plan, _progress(), MaterialSource.player())
	if why != "":
		lines.append(why)
	_summary.text = "\n".join(lines)
	_craft_button.disabled = why != ""

func _craft() -> void:
	var result := CraftResolver.craft(_plan, _progress(), MaterialSource.player())
	if not result.get("ok", false):
		_status.text = result.get("error", "")
		return
	if result["failed"]:
		_status.text = "The craft failed. Lost: %s." % _list(result["lost"])
	else:
		var item: Item = result["item"]
		if not GameState.add_to_inventory(item):
			GameState.stash.store_anywhere(item)
		_status.text = "Made %s (%s)." % [item.display_name, RarityText.crafted_name(item.crafted_rarity)]
	_refresh()

func _list(d: Dictionary) -> String:
	var parts: Array[String] = []
	for key in d:
		parts.append("%d %s" % [d[key], MaterialCatalog.name_of(key)])
	return ", ".join(parts) if not parts.is_empty() else "nothing"

## ---- Processing -----------------------------------------------------------

func _build_process() -> void:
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
