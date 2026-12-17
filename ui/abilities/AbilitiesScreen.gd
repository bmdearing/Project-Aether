extends CanvasLayer
class_name AbilitiesScreen
## Spells screen (open_abilities, K). Every owned spell is an icon in a grid:
## - left click opens that spell's page: level up, its card and the space
##   for its skill web (SkillWebView, not designed yet);
## - right click pops up a small diagram of the Spell Page (keys 1-4) and the
##   Stance Page (cast while holding RMB with a Spell Library conduit); the
##   next click on one of its slots puts the spell there.
## - drag it onto a Spell Page or Stance Page slot.
## The loadout rows under the grid show both pages; clicking a slot empties
## it, and slots can be dragged onto each other to swap. On a spell's web
## page its icon can be dragged too, and clicking a slot puts it there.
##
## Owned spells are scanned from data/abilities/instances/, filtered to
## GameState.owned_ability_ids. Leveling costs Gold + Crystallized Aether.

const ABILITY_INSTANCE_DIR := "res://data/abilities/instances/"
const ICON_SIZE := 88.0
const GRID_COLUMNS := 12
## The loadout column beside the library and spell pages.
const LOADOUT_WIDTH := 380.0
const SLOT_SIZE := 78.0
const MINI_SLOT_SIZE := 46.0

var _is_open: bool = false
var _ability_loadout: AbilityLoadoutComponent
var _owned_abilities: Array[Ability] = []

var _library: VBoxContainer
var _grid: GridContainer
var _skill_grid: GridContainer
var _skill_header: Control
var _spell_header: Control
var _empty_label: Label
var _page_slots: Array[ItemSlotButton] = []
var _currency_label: Label
var _coin_label: CoinLabel
var _status: Label

var _web_page: VBoxContainer
var _web_ability: Ability
var _web_title: Label
var _web_level: Label
var _web_upgrade: Button
var _web_card_holder: Control
var _web_view: SkillWebView
var _web_icon: SpellIcon
var _slot_hint: Label

## Right-click assign popup: covers the screen so a click anywhere else closes it.
var _assign_layer: Control
var _assign_panel: PanelContainer
var _assign_slots: Array[ItemSlotButton] = []
var _assigning: Ability

func _ready() -> void:
	layer = AetherStyle.SCREEN_LAYER  # above the HUD
	AetherStyle.style_screen(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group("abilities_screen")
	add_to_group("blocking_menu")
	_build()

func is_open() -> bool:
	return _is_open

func open() -> void:
	_is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var player := get_tree().get_first_node_in_group("player") as Player
	_ability_loadout = player.ability_loadout if player else null
	if _ability_loadout and not _ability_loadout.loadout_changed.is_connected(_refresh_loadout):
		_ability_loadout.loadout_changed.connect(_refresh_loadout)
	_status.text = ""
	_close_assign()
	_show_library()
	_build_grid()
	_refresh_loadout()

func close() -> void:
	_is_open = false
	visible = false
	_close_assign()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		if _assign_layer.visible:
			_close_assign()
		elif _web_page.visible:
			_show_library()
		else:
			close()
		get_viewport().set_input_as_handled()

## ---- Layout ----------------------------------------------------------------

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.03, 0.84)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var frame := MarginContainer.new()
	AetherStyle.menu_margins(frame)
	add_child(frame)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	frame.add_child(root)
	AetherStyle.wrap_in_plate(root, 24)

	var title := Label.new()
	title.text = "Abilities"
	AetherStyle.title_label(title, 30)
	root.add_child(title)

	# Left: the spell library, or one spell's page. Right: the loadout.
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 28)
	root.add_child(body)
	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 10)
	body.add_child(main)
	body.add_child(VSeparator.new())
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = LOADOUT_WIDTH
	side.add_theme_constant_override("separation", 10)
	body.add_child(side)

	_library = VBoxContainer.new()
	_library.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_library.add_theme_constant_override("separation", 10)
	main.add_child(_library)
	_library.add_child(_build_filters())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = ICON_SIZE * 3 + 40.0
	_library.add_child(scroll)
	var lists := VBoxContainer.new()
	lists.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lists.add_theme_constant_override("separation", 10)
	scroll.add_child(lists)
	# Skills swing your melee weapon; Spells are cast.
	_skill_header = AetherStyle.section_header("Known Skills")
	lists.add_child(_skill_header)
	_skill_grid = _new_grid()
	lists.add_child(_skill_grid)
	_spell_header = AetherStyle.section_header("Known Spells")
	lists.add_child(_spell_header)
	_grid = _new_grid()
	lists.add_child(_grid)
	_empty_label = _dim_label("You don't know any spells yet. Skill Tomes drop in Figments.")
	_library.add_child(_empty_label)

	_build_web_page(main)

	side.add_child(AetherStyle.section_header("Spell Page"))
	side.add_child(_dim_label("Cast with keys 1-4."))
	side.add_child(_slot_row(0))
	side.add_child(AetherStyle.section_header("Stance Page"))
	side.add_child(_dim_label("Cast while holding RMB with a Spell Library conduit."))
	side.add_child(_slot_row(AbilityLoadoutComponent.SLOT_COUNT))
	_slot_hint = _dim_label("")
	side.add_child(_slot_hint)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(spacer)
	side.add_child(AetherStyle.section_header("Purse"))
	_coin_label = CoinLabel.new()
	_coin_label.font = AetherStyle.numbers()
	_coin_label.font_size = 20
	_coin_label.color = AetherStyle.GOLD_BRIGHT
	side.add_child(_coin_label)
	_currency_label = Label.new()
	_currency_label.add_theme_font_override("font", AetherStyle.numbers())
	_currency_label.add_theme_font_size_override("font_size", 20)
	_currency_label.add_theme_color_override("font_color", AetherStyle.GOLD_BRIGHT)
	side.add_child(_currency_label)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_color_override("font_color", AetherStyle.GOLD)
	side.add_child(_status)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 16)
	root.add_child(footer)
	var hints := AetherStyle.key_hints([["LMB", "Open a spell's page"], ["RMB", "Choose its slot"], ["LMB", "Drag onto a slot"], ["Esc", "Back / close"]])
	hints.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(hints)
	var close_button := Button.new()
	close_button.text = "Close (Esc)"
	close_button.custom_minimum_size.x = 180
	close_button.pressed.connect(close)
	footer.add_child(close_button)

	_build_assign_popup()

func _dim_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", AetherStyle.TEXT_DIM)
	return label

func _section_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", AetherStyle.GOLD)
	return label

func _slot_row(first: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for i in AbilityLoadoutComponent.SLOT_COUNT:
		var button := _make_slot_button(SLOT_SIZE, str(i + 1) if first == 0 else "RMB %d" % (i + 1))
		(button as SpellSlot).slot_index = first + i
		button.pressed.connect(_on_loadout_slot_pressed.bind(first + i))
		row.add_child(button)
		_page_slots.append(button)
	return row

## A spell slot with a small key caption in its corner. Spells can be
## dropped on it, and it can be dragged to another slot.
func _make_slot_button(side: float, caption: String) -> ItemSlotButton:
	var button := SpellSlot.new()
	button.screen = self
	button.custom_minimum_size = Vector2(side, side)
	var key := Label.new()
	key.text = caption
	key.add_theme_font_override("font", AetherStyle.numbers())
	key.add_theme_font_size_override("font_size", 14)
	key.add_theme_color_override("font_color", AetherStyle.GOLD_BRIGHT)
	key.position = Vector2(4, 1)
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(key)
	return button

## ---- Spell grid ------------------------------------------------------------

func _scan_owned_abilities() -> void:
	_owned_abilities = []
	var dir := DirAccess.open(ABILITY_INSTANCE_DIR)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name := dir.get_next().trim_suffix(".remap")
	while file_name != "":
		if file_name.ends_with(".tres"):
			var ability: Ability = load(ABILITY_INSTANCE_DIR + file_name) as Ability
			if ability and GameState.owned_ability_ids.has(ability.ability_id):
				_owned_abilities.append(ability)
		file_name = dir.get_next().trim_suffix(".remap")
	dir.list_dir_end()
	_owned_abilities.sort_custom(func(a: Ability, b: Ability): return a.display_name < b.display_name)

func _build_grid() -> void:
	for child in _grid.get_children() + _skill_grid.get_children():
		child.queue_free()
	_scan_owned_abilities()
	_empty_label.visible = _owned_abilities.is_empty()
	var shown := _owned_abilities.filter(_passes_filters)
	if not _owned_abilities.is_empty() and shown.is_empty():
		_empty_label.text = "No abilities match these filters."
		_empty_label.visible = true
	else:
		_empty_label.text = "You don't know any spells yet. Skill Tomes drop in Figments."
	for ability: Ability in shown:
		var icon := SpellIcon.new()
		icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
		icon.ability = ability
		icon.tooltip_text = ability.display_name
		icon.ability_hint = "LMB  Open its page      RMB  Choose its slot"
		AetherStyle.style_slot_button(icon, SpellArt.colour_of(ability))
		icon.left_clicked.connect(_open_web.bind(ability))
		icon.right_clicked.connect(_open_assign.bind(ability))
		(_skill_grid if ability.is_skill else _grid).add_child(icon)
	_skill_header.visible = shown.any(func(a: Ability): return a.is_skill)
	_skill_grid.visible = _skill_header.visible
	_spell_header.visible = shown.any(func(a: Ability): return not a.is_skill)
	_grid.visible = _spell_header.visible
	_refresh_currency()

## ---- Filters ---------------------------------------------------------------

const KIND_FILTERS := ["All kinds", "Spells", "Skills", "Auras"]
const LEVEL_FILTERS := ["Any level", "Levelled", "Not levelled"]

var _kind_filter: OptionButton
var _type_filter: OptionButton
var _level_filter: OptionButton
## Type option index -> [&"tag", StringName] or [&"damage", int]; index 0 is "All types".
var _type_keys: Array = [[]]

func _build_filters() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var label := _dim_label("Filter:")
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(label)
	_kind_filter = _filter_option(KIND_FILTERS)
	row.add_child(_kind_filter)
	var types := ["All types"]
	for tag in Ability.TAG_NAMES:
		types.append(Ability.TAG_NAMES[tag])
		_type_keys.append([&"tag", tag])
	for t in Constants.DAMAGE_TYPE_NAME:
		types.append(Constants.DAMAGE_TYPE_NAME[t])
		_type_keys.append([&"damage", t])
	_type_filter = _filter_option(types)
	row.add_child(_type_filter)
	_level_filter = _filter_option(LEVEL_FILTERS)
	row.add_child(_level_filter)
	return row

func _filter_option(labels: Array) -> OptionButton:
	var option := OptionButton.new()
	for text in labels:
		option.add_item(text)
	option.select(0)
	option.item_selected.connect(func(_i: int) -> void: _build_grid())
	return option

func _passes_filters(ability: Ability) -> bool:
	match _kind_filter.selected:
		1:
			if ability.is_skill:
				return false
		2:
			if not ability.is_skill:
				return false
		3:
			if not ability.has_tag(Ability.TAG_AURA):
				return false
	if _type_filter.selected > 0:
		var key: Array = _type_keys[_type_filter.selected]
		if key[0] == &"tag" and not ability.has_tag(key[1]):
			return false
		if key[0] == &"damage" and (not ability.deals_damage() or ability.damage_type != key[1]):
			return false
	match _level_filter.selected:
		1:
			if ability.level <= 1:
				return false
		2:
			if ability.level > 1:
				return false
	return true

func _new_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = GRID_COLUMNS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	return grid

func _refresh_loadout() -> void:
	if _ability_loadout == null:
		return
	for i in _page_slots.size():
		_style_slot(_page_slots[i], _ability_loadout.slots[i])
	for i in _assign_slots.size():
		_style_slot(_assign_slots[i], _ability_loadout.slots[i])
	for icon in _grid.get_children() + _skill_grid.get_children():
		if icon is SpellIcon:
			icon.refresh_marks()

func _style_slot(button: ItemSlotButton, ability: Ability) -> void:
	button.ability = ability
	button.text = ""
	button.tooltip_text = ability.display_name if ability else ""
	AetherStyle.style_slot_button(button, SpellArt.colour_of(ability) if ability else AetherStyle.GOLD_FAINT)

## Library: empties the slot. On a web page: puts that spell there (or
## takes it back out if it's already there).
func _on_loadout_slot_pressed(slot_index: int) -> void:
	if _ability_loadout == null:
		return
	if _web_ability and _ability_loadout.slots[slot_index] != _web_ability:
		put_in_slot(_web_ability, slot_index)
		return
	_ability_loadout.unequip(slot_index)
	GameState.sync_ability_loadout(_ability_loadout)

## Drag and drop: a spell onto a slot. A spell dragged from another slot
## swaps with what's there.
func drop_on_slot(ability: Ability, slot_index: int, from_slot: int = -1) -> void:
	if _ability_loadout == null or ability == null:
		return
	if from_slot >= 0 and from_slot != slot_index:
		var there: Ability = _ability_loadout.slots[slot_index]
		_ability_loadout.unequip(from_slot)
		if there:
			put_in_slot(there, from_slot)
	put_in_slot(ability, slot_index)

func _update_slot_hint() -> void:
	if _slot_hint:
		_slot_hint.text = ("Click a slot to put %s there, or drag its icon. Click it again to take it out." % _web_ability.display_name) if _web_ability else "Drag spells onto the slots, or drag slots onto each other to swap. Click a slot to empty it."

func _refresh_currency() -> void:
	_coin_label.set_amount("", GameState.coin)
	_currency_label.text = "%s: %d%s" % [CurrencyText.name_of(Ability.AETHER_CURRENCY), _aether_available(), " (with stash)" if _in_hub() else ""]

## ---- Spell page (skill web) -----------------------------------------------

func _build_web_page(root: VBoxContainer) -> void:
	_web_page = VBoxContainer.new()
	_web_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_web_page.add_theme_constant_override("separation", 10)
	_web_page.visible = false
	root.add_child(_web_page)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	_web_page.add_child(header)
	var back := Button.new()
	back.text = "< All Abilities"
	back.pressed.connect(_show_library)
	header.add_child(back)
	_web_icon = SpellIcon.new()
	_web_icon.custom_minimum_size = Vector2(48, 48)
	_web_icon.tooltip_text = "Drag onto a slot below, or click a slot"
	header.add_child(_web_icon)
	_web_title = Label.new()
	AetherStyle.title_label(_web_title, 22)
	header.add_child(_web_title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)
	_web_level = Label.new()
	header.add_child(_web_level)
	_web_upgrade = Button.new()
	_web_upgrade.pressed.connect(func():
		if _web_ability:
			_on_upgrade_pressed(_web_ability))
	header.add_child(_web_upgrade)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	_web_page.add_child(body)
	_web_card_holder = VBoxContainer.new()
	_web_card_holder.custom_minimum_size.x = 300
	body.add_child(_web_card_holder)
	_web_view = SkillWebView.new()
	_web_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_web_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_web_view.custom_minimum_size = Vector2(760, 520)
	_web_view.changed.connect(_refresh_web)
	body.add_child(_web_view)

func _show_library() -> void:
	_web_ability = null
	_web_page.visible = false
	_library.visible = true
	_update_slot_hint()

func _open_web(ability: Ability) -> void:
	_close_assign()
	_web_ability = ability
	_library.visible = false
	_web_page.visible = true
	_web_view.ability = ability
	_web_icon.ability = ability
	AetherStyle.style_slot_button(_web_icon, SpellArt.colour_of(ability))
	_update_slot_hint()
	_refresh_web()

func _refresh_web() -> void:
	if _web_ability == null:
		return
	_web_view.queue_redraw()
	_web_title.text = _web_ability.display_name
	_web_level.text = "Level %d/%d" % [_web_ability.level, Ability.MAX_LEVEL]
	if _web_ability.can_upgrade():
		_web_upgrade.text = "Level Up (%s, %d %s)" % [Coin.format(_web_ability.get_upgrade_gold_cost()), _web_ability.get_upgrade_aether_cost(), CurrencyText.name_of(Ability.AETHER_CURRENCY)]
		_web_upgrade.disabled = not _can_afford(_web_ability)
	else:
		_web_upgrade.text = "Max Level"
		_web_upgrade.disabled = true
	for child in _web_card_holder.get_children():
		child.queue_free()
	var card: ItemCard = ItemSlotButton.new_item_card()
	var player := get_tree().get_first_node_in_group("player") as Player
	# Shown as its web makes it (Molten Core's Comet is Fire).
	card.display_ability(PlayerAbilityCast.web_variant(_web_ability), player.stat_sheet if player else null)
	_web_card_holder.add_child(card)

## Crystallized Aether you can spend: the inventory's, plus the stash's in the Hub.
func _aether_available() -> int:
	var total := GameState.inventory.count_of(Ability.AETHER_CURRENCY)
	if _in_hub():
		for tab in GameState.stash.tabs:
			total += tab.count_of(Ability.AETHER_CURRENCY)
	return total

## Takes from the inventory first, then the stash tabs (Hub only).
func _spend_aether(amount: int) -> void:
	var from_inventory := mini(amount, GameState.inventory.count_of(Ability.AETHER_CURRENCY))
	GameState.inventory.remove_currency(Ability.AETHER_CURRENCY, from_inventory)
	amount -= from_inventory
	for tab in GameState.stash.tabs:
		if amount <= 0:
			break
		var taken := mini(amount, tab.count_of(Ability.AETHER_CURRENCY))
		tab.remove_currency(Ability.AETHER_CURRENCY, taken)
		amount -= taken

func _in_hub() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path == GameState.HUB_SCENE

func _can_afford(ability: Ability) -> bool:
	return GameState.coin >= ability.get_upgrade_gold_cost() and _aether_available() >= ability.get_upgrade_aether_cost()

func _on_upgrade_pressed(ability: Ability) -> void:
	if ability.can_upgrade() and _can_afford(ability):
		GameState.coin -= ability.get_upgrade_gold_cost()
		_spend_aether(ability.get_upgrade_aether_cost())
		ability.level += 1
		GameState.ability_levels[ability.ability_id] = ability.level
	_refresh_currency()
	_refresh_web()
	_refresh_loadout()

## ---- Right-click assign popup ---------------------------------------------

func _build_assign_popup() -> void:
	_assign_layer = Control.new()
	_assign_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_assign_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_assign_layer.visible = false
	_assign_layer.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			_close_assign())
	add_child(_assign_layer)
	_assign_panel = PanelContainer.new()
	_assign_panel.add_theme_stylebox_override("panel", AetherStyle.glass_box(AetherStyle.GOLD, AetherStyle.GLASS_SOLID, 1, 10.0))
	_assign_layer.add_child(_assign_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_assign_panel.add_child(box)
	box.add_child(_section_label("Spell Page"))
	box.add_child(_assign_row(0))
	box.add_child(_section_label("Stance Page"))
	box.add_child(_assign_row(AbilityLoadoutComponent.SLOT_COUNT))

func _assign_row(first: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for i in AbilityLoadoutComponent.SLOT_COUNT:
		var button := _make_slot_button(MINI_SLOT_SIZE, str(i + 1))
		button.pressed.connect(_assign_to.bind(first + i))
		row.add_child(button)
		_assign_slots.append(button)
	return row

func _open_assign(ability: Ability) -> void:
	if _ability_loadout == null:
		_status.text = "No character to equip spells on here."
		return
	_assigning = ability
	_refresh_loadout()
	_assign_layer.visible = true
	_assign_panel.reset_size()
	var view := _assign_layer.get_viewport_rect().size
	var at := _assign_layer.get_local_mouse_position() + Vector2(12, 12)
	at.x = minf(at.x, view.x - _assign_panel.size.x - 8.0)
	at.y = minf(at.y, view.y - _assign_panel.size.y - 8.0)
	_assign_panel.position = at

func _close_assign() -> void:
	_assigning = null
	if _assign_layer:
		_assign_layer.visible = false

func _assign_to(slot_index: int) -> void:
	if _assigning:
		put_in_slot(_assigning, slot_index)
	_close_assign()

## Puts the spell in a slot. It leaves any other slot on that page, so a
## page never holds the same spell twice.
func put_in_slot(ability: Ability, slot_index: int) -> void:
	if _ability_loadout == null or ability == null:
		return
	var first := 0 if slot_index < AbilityLoadoutComponent.SLOT_COUNT else AbilityLoadoutComponent.SLOT_COUNT
	for i in range(first, first + AbilityLoadoutComponent.SLOT_COUNT):
		if i != slot_index and _ability_loadout.slots[i] == ability:
			_ability_loadout.unequip(i)
	_ability_loadout.equip(ability, slot_index)
	GameState.sync_ability_loadout(_ability_loadout)
	_status.text = "%s set to %s slot %d." % [ability.display_name, "Spell Page" if first == 0 else "Stance Page", slot_index - first + 1]

## A spell in the grid: left and right clicks are separate signals, and a
## small mark shows which pages it's on.
class SpellIcon extends ItemSlotButton:
	signal left_clicked
	signal right_clicked

	var _marks: Control

	func _ready() -> void:
		super._ready()
		pressed.connect(func(): left_clicked.emit())
		_marks = Control.new()
		_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_marks.draw.connect(_draw_marks)
		add_child(_marks)

	## Spells drag out of the grid (and the web page header) onto slots.
	func _get_drag_data(_at_position: Vector2) -> Variant:
		if ability == null:
			return null
		set_drag_preview(SpellIcon.preview(ability))
		return {"spell": ability}

	static func preview(spell: Ability) -> Control:
		var icon := ItemSlotButton.new()
		icon.custom_minimum_size = Vector2(56, 56)
		icon.size = Vector2(56, 56)
		icon.ability = spell
		icon.modulate = Color(1, 1, 1, 0.8)
		AetherStyle.style_slot_button(icon, SpellArt.colour_of(spell))
		return icon

	func refresh_marks() -> void:
		if _marks:
			_marks.queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			right_clicked.emit()
			accept_event()

	func _draw_marks() -> void:
		var player: Player = get_tree().get_first_node_in_group("player") as Player
		if player == null or player.ability_loadout == null or ability == null:
			return
		var slots := player.ability_loadout.slots
		var on_bar := slots.slice(0, AbilityLoadoutComponent.SLOT_COUNT).has(ability)
		var on_stance := slots.slice(AbilityLoadoutComponent.SLOT_COUNT).has(ability)
		if on_bar:
			_marks.draw_circle(Vector2(size.x - 9, 9), 4.5, AetherStyle.GOLD_BRIGHT)
		if on_stance:
			_marks.draw_circle(Vector2(size.x - 9, 21), 4.5, AetherStyle.AETHER)

## A Spell Page / Stance Page slot: spells drop onto it, and a filled slot
## can be dragged onto another to swap.
class SpellSlot extends ItemSlotButton:
	var screen: Node
	var slot_index: int = -1

	func _get_drag_data(_at_position: Vector2) -> Variant:
		if ability == null or slot_index < 0:
			return null
		set_drag_preview(SpellIcon.preview(ability))
		return {"spell": ability, "from_slot": slot_index}

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return slot_index >= 0 and data is Dictionary and data.has("spell")

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		screen.drop_on_slot(data["spell"], slot_index, int(data.get("from_slot", -1)))
