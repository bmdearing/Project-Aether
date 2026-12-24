extends CanvasLayer
class_name InventoryScreen
## The character screen and the bag in one. The character panel has the
## header (portrait, level, XP), the paper doll in the middle with Offense
## and Record on its left, Defense on its right and Misc under the doll. The
## bag (the slot grid, GameState.inventory, and the materials pouch) is a
## compact panel beside it. B opens both; C opens the character panel alone.
## Right-clicking an item equips it; clicking a paper-doll slot unequips into
## the bag if there's room. Right-click Tempering or the Stone of Vharos to
## pick it up, then click the item to use it on. Equipped items live on
## EquipmentComponent, not in the inventory.

const EMPTY_SLOT_COLOR := Color(0.55, 0.45, 0.28, 0.5)
const EMPTY_GRID_COLOR := Color(0.55, 0.45, 0.28, 0.3)
## Paper doll slots are laid out in cells of DOLL_CELL pixels with DOLL_GAP
## between them. Each doll row's "cells" is (x, y, wide, tall): weapons flank
## the body column.
const DOLL_CELL := 50
const DOLL_GAP := 4
const BAG_CELL := 62
const GEAR_CELL := 46
const POUCH_CELL := 51

const BODY := "Root/CharacterPanel/Body/"
@onready var offense_list: VBoxContainer = get_node(BODY + "OffenseScroll/OffenseBox/OffenseList")
@onready var defense_list: VBoxContainer = get_node(BODY + "DefenseScroll/DefenseBox/DefenseList")
@onready var misc_list: VBoxContainer = get_node(BODY + "DollColumn/MiscScroll/MiscBox/MiscList")
@onready var inventory_grid: InventoryGridView = $Root/BagPanel/InventoryScroll/InventoryGrid
@onready var inventory_panel: VBoxContainer = $Root/BagPanel
@onready var status_label: Label = $Root/BagPanel/StatusLabel
@onready var character_panel: VBoxContainer = $Root/CharacterPanel
@onready var hint_label: Label = $Root/BagPanel/HintLabel

@onready var _body: HBoxContainer = get_node(BODY)
@onready var paper_doll: Control = get_node(BODY + "DollColumn/PaperDoll")
@onready var doll_column: VBoxContainer = get_node(BODY + "DollColumn")
@onready var slot_primary_weapon: ItemSlotButton = paper_doll.get_node("PrimaryWeapon")
@onready var slot_ring_left: ItemSlotButton = paper_doll.get_node("RingLeft")
@onready var slot_helmet: ItemSlotButton = paper_doll.get_node("Helmet")
@onready var slot_amulet: ItemSlotButton = paper_doll.get_node("Amulet")
@onready var slot_body_armour: ItemSlotButton = paper_doll.get_node("BodyArmour")
@onready var slot_belt: ItemSlotButton = paper_doll.get_node("Belt")
@onready var slot_gloves: ItemSlotButton = paper_doll.get_node("Gloves")
@onready var slot_boots: ItemSlotButton = paper_doll.get_node("Boots")
@onready var slot_offhand: ItemSlotButton = paper_doll.get_node("Offhand")
@onready var slot_ring_right: ItemSlotButton = paper_doll.get_node("RingRight")

var _weapon_set_label: Label
var _weapon_set_button: Button
## Equipment / Stances tabs above the paper doll. Stances swaps the doll for
## per-weapon settings: which stance RMB uses, and whether RMB raises an
## equipped shield instead.
var _equipment_tab: Button
var _behaviors_tab: Button
var _behaviors_panel: VBoxContainer
var _weapon_set_row: HBoxContainer

var _is_open: bool = false
var _equipment: EquipmentComponent
var _doll_rows: Array[Dictionary] = []
## The hip lantern's slot, below the main hand beside the gloves.
const LANTERN_CELLS := Rect2(8.5, 9, 1, 1)
## The Hero panel's figure between the armour and weapon columns.
const PORTRAIT_CELLS := Rect2(2.15, 0, 5.7, 9)
var _portrait: HeroPortrait
var _lantern_slot: LanternSlot


## Currency picked up with right-click; the next item clicked receives it.
var _armed: StringName = &""
## A Lens to socket into a Slate, picked up with right-click.
var _held: Item
const ARMED_BORDER := Color(1.0, 0.82, 0.3)
## The picked-up currency, Lens or orb rides on the cursor until it's used or
## put back.
const CURSOR_ICON_SIZE := 46.0
var _cursor_icon: ItemIcon
const STATUS_LINES := 2
const HINT := "Right-click or drag an item onto its slot to equip it; click an equipped slot, or drag it back to the grid, to unequip. Right-click a potion, oil or elixir to use it. Right-click Tempering or the Stone of Vharos to pick it up, then click an item to use it. Right-click a Lens to pick it up, then click a Slate to set it. Hold Alt over an item for details."

func _ready() -> void:
	layer = AetherStyle.SCREEN_LAYER  # above the HUD
	AetherStyle.style_screen(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cursor_icon = ItemIcon.new()
	_cursor_icon.size = Vector2.ONE * CURSOR_ICON_SIZE
	_cursor_icon.visible = false
	add_child(_cursor_icon)
	visible = false
	add_to_group("inventory_screen")
	add_to_group("blocking_menu")
	_doll_rows = [
		{"button": slot_helmet, "slot": Constants.EquipmentSlot.HELMET, "label": "Helmet", "cells": Rect2(0, 0, 2, 2), "ghost": &"helmet"},
		{"button": slot_body_armour, "slot": Constants.EquipmentSlot.BODY_ARMOUR, "label": "Body Armour", "cells": Rect2(0, 2, 2, 3), "ghost": &"body_armour"},
		{"button": slot_gloves, "slot": Constants.EquipmentSlot.GLOVES, "label": "Gloves", "cells": Rect2(0, 5, 2, 2), "ghost": &"gloves"},
		{"button": slot_boots, "slot": Constants.EquipmentSlot.BOOTS, "label": "Boots", "cells": Rect2(0, 7, 2, 2), "ghost": &"boots"},
		{"button": slot_primary_weapon, "slot": Constants.EquipmentSlot.PRIMARY_WEAPON, "label": "Primary Weapon", "cells": Rect2(8, 0, 2, 4), "ghost": &"shortsword"},
		{"button": slot_offhand, "slot": Constants.EquipmentSlot.OFFHAND, "label": "Offhand", "cells": Rect2(8, 4, 2, 4), "ghost": &"kite_shield"},
		{"button": slot_amulet, "slot": Constants.EquipmentSlot.AMULET, "label": "Amulet", "cells": Rect2(4.5, 9, 1, 1), "ghost": &"amulet"},
		{"button": slot_belt, "slot": Constants.EquipmentSlot.BELT, "label": "Belt", "cells": Rect2(0, 9, 2, 1), "ghost": &"belt"},
		{"button": slot_ring_left, "slot": Constants.EquipmentSlot.RING, "ring_index": 0, "label": "Ring 1", "cells": Rect2(3.5, 9, 1, 1), "ghost": &"ring"},
		{"button": slot_ring_right, "slot": Constants.EquipmentSlot.RING, "ring_index": 1, "label": "Ring 2", "cells": Rect2(5.5, 9, 1, 1), "ghost": &"ring"},
	]
	for row in _doll_rows:
		(row["button"] as ItemSlotButton).pressed.connect(_on_doll_slot_pressed.bind(row))
		(row["button"] as ItemSlotButton).gui_input.connect(_on_doll_slot_input.bind(row))
		_wire_doll_drag(row)
	inventory_grid.accepts_external = func(data) -> bool: return data is Dictionary and data.has("doll_row")
	inventory_grid.external_drop = _unequip_to_cell
	inventory_grid.cell_size = BAG_CELL
	_layout_doll()
	_build_weapon_set_indicator()
	_build_behaviors_panel()
	inventory_grid.entry_clicked.connect(_on_entry_clicked)
	# Clicking empty space puts whatever is held back.
	inventory_grid.empty_clicked.connect(func(_view): _drop_held())
	$DimBackground.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_drop_held())
	inventory_grid.entry_right_clicked.connect(_on_entry_right_clicked)
	inventory_grid.entry_hovered.connect(_on_entry_hovered)
	inventory_grid.highlight = _highlight_for
	inventory_grid.currency_hint = _hint_for
	hint_label.text = HINT + " Hover an item and press %s to mark it Junk (sold automatically at the Gear Shop), %s to mark it for Salvage (broken down automatically at the Salvage Station) or %s to mark it Favored (never sold), or %s to drop it on the ground." % [GameSettings.key_name("mark_trash"), GameSettings.key_name("mark_salvage"), GameSettings.key_name("mark_favored"), GameSettings.key_name("drop_item")]
	# Fixed height: craft messages come and go, and the grid above mustn't move.
	status_label.max_lines_visible = STATUS_LINES
	status_label.custom_minimum_size.y = status_label.get_line_height() * STATUS_LINES
	_build_record_section()
	inventory_grid.drop_failed.connect(func(): status_label.text = "That doesn't fit there.")
	_build_pouch_panel()
	_build_bag_window()
	# Messages and the hints sit at the foot of the bag.
	inventory_panel.move_child(status_label, -1)
	inventory_panel.move_child(hint_label, -1)
	hint_label.add_theme_color_override("font_color", AetherStyle.TEXT_DIM)
	# The long hint stays as the tooltip of a compact row of key hints.
	hint_label.visible = false
	var hints := AetherStyle.key_hints([
		["RMB", "Equip / use"],
		["LMB", "Unequip"],
		["Alt", "Details"],
		[GameSettings.key_name("mark_trash"), "Junk"],
		[GameSettings.key_name("mark_salvage"), "Salvage"],
		[GameSettings.key_name("mark_favored"), "Favored"],
		[GameSettings.key_name("drop_item"), "Drop"],
	])
	hints.mouse_filter = Control.MOUSE_FILTER_PASS
	hints.tooltip_text = hint_label.text
	inventory_panel.add_child(hints)
	_dress_panels()

var _record_list: VBoxContainer
var _record_title: Label
var _header: CharacterHeader
var _appearance_overlay: ColorRect
var _character_plate: PanelContainer
var _bag_plate: PanelContainer

func _inspect_character() -> void:
	if _appearance_overlay or GameState.player_portrait.is_empty():
		return
	_appearance_overlay = ColorRect.new()
	_appearance_overlay.color = Color(0.01, 0.02, 0.04, 0.84)
	add_child(_appearance_overlay)
	_appearance_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_appearance_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", AetherStyle.panel_box(24))
	center.add_child(frame)
	var box := VBoxContainer.new()
	frame.add_child(box)
	var title := Label.new()
	title.text = GameState.player_name
	title.add_theme_color_override("font_color", AetherStyle.GOLD)
	box.add_child(title)
	var preview := preload("res://ui/character_screen/AvatarPreview.gd").new()
	box.add_child(preview)
	preview.display(GameState.player_portrait, _equipment)
	var dismiss := Button.new()
	dismiss.text = "Back to equipment"
	dismiss.pressed.connect(_dismiss_appearance)
	box.add_child(dismiss)
	dismiss.grab_focus()

func _dismiss_appearance() -> void:
	if _appearance_overlay:
		_appearance_overlay.queue_free()
		_appearance_overlay = null

## Deaths, kills and Pinnacle clears, under Offense.
func _build_record_section() -> void:
	var box: VBoxContainer = get_node(BODY + "OffenseScroll/OffenseBox")
	_record_title = Label.new()
	_record_title.text = "Record"
	_record_title.add_theme_font_size_override("font_size", 16)
	box.add_child(_record_title)
	_record_list = VBoxContainer.new()
	_record_list.add_theme_constant_override("separation", 4)
	box.add_child(_record_list)

## The header row (portrait, name, XP, and the Basic/Advanced toggle), gold
## section headings and a framed plate around the character panel and the bag.
func _dress_panels() -> void:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	_header = CharacterHeader.new()
	_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_header)
	if not GameState.player_portrait.is_empty():
		var inspect := Button.new()
		inspect.text = "View 3D"
		inspect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		inspect.pressed.connect(_inspect_character)
		top.add_child(inspect)
	var views := HBoxContainer.new()
	views.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var group := ButtonGroup.new()
	_basic_tab = _make_toggle("Basic", group, true)
	_basic_tab.tooltip_text = "Your main offence, defence and other totals."
	_basic_tab.pressed.connect(_show_stat_view.bind(false))
	_advanced_tab = _make_toggle("Advanced", group, false)
	_advanced_tab.tooltip_text = "Every stat your gear, Slates and Lenses change, and where each comes from."
	_advanced_tab.pressed.connect(_show_stat_view.bind(true))
	views.add_child(_basic_tab)
	views.add_child(_advanced_tab)
	top.add_child(views)
	character_panel.add_child(top)
	character_panel.move_child(top, 0)
	_stats_scroll = get_node(BODY + "OffenseScroll")
	_stat_details = StatDetailsPanel.new()
	_stat_details.visible = false
	_stat_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stat_details.custom_minimum_size.x = 620.0
	_body.add_child(_stat_details)
	for path in ["OffenseScroll/OffenseBox/OffenseTitle", "DefenseScroll/DefenseBox/DefenseTitle", "DollColumn/MiscScroll/MiscBox/MiscTitle"]:
		_ornate(get_node(BODY + path))
	_ornate(_record_title)
	_ornate($Root/BagPanel/InventoryTitle)
	_character_plate = TerminalStyle.wrap(character_panel)
	_bag_plate = TerminalStyle.wrap(inventory_panel)
	_centre_gap = Control.new()
	_centre_gap.name = "CentreGap"
	_centre_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_centre_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$Root.add_child(_centre_gap)
	$Root.move_child(_centre_gap, _bag_plate.get_index())
	$Root.theme = TerminalStyle.theme()
	$DimBackground.color = TerminalStyle.VEIL
	_build_lock_banners(top)
	_bag_plate.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_merge_stat_columns()

## Hero panel: every stat group in one column beside the figure (Offense,
## Defense, Misc, then the Record).
func _merge_stat_columns() -> void:
	var column: VBoxContainer = _body.get_node("OffenseScroll/OffenseBox")
	for path in ["DefenseScroll/DefenseBox", "DollColumn/MiscScroll/MiscBox"]:
		var box := _body.get_node(path) as Control
		var scroll := box.get_parent() as Control
		box.reparent(column, false)
		scroll.visible = false
	for node in [_record_title.get_parent().get_child(_record_title.get_index() - 1), _record_title, _record_list]:
		column.move_child(node, -1)
	(_stats_scroll as Control).custom_minimum_size.x = 330.0
	_body.move_child(_stats_scroll, doll_column.get_index() + 1)
	_build_gear_list()

func _ornate(label: Label) -> void:
	var header := TerminalStyle.header(label.text)
	label.get_parent().add_child(header)
	label.get_parent().move_child(header, label.get_index())
	label.visible = false

## Sizes the doll slots from DOLL_CELL so the doll keeps its shape whatever
## size the bag's cells are.
func _layout_doll() -> void:
	var pitch := DOLL_CELL + DOLL_GAP
	var extent := Vector2.ZERO
	var gap := Vector2(DOLL_GAP, DOLL_GAP)
	if _portrait == null:
		var niche := HeroPortrait.Niche.new()
		paper_doll.add_child(niche)
		paper_doll.move_child(niche, 0)
		_portrait = HeroPortrait.new()
		paper_doll.add_child(_portrait)
		paper_doll.move_child(_portrait, 1)
		for c: Control in [niche, _portrait]:
			c.position = PORTRAIT_CELLS.position * pitch
			c.size = PORTRAIT_CELLS.size * pitch - gap
		extent = extent.max(PORTRAIT_CELLS.end)
	for row in _doll_rows:
		var cells: Rect2 = row["cells"]
		var button: ItemSlotButton = row["button"]
		button.position = cells.position * pitch
		button.size = cells.size * pitch - gap
		button.ghost_key = row["ghost"]
		extent = extent.max(cells.end)
	if _lantern_slot == null:
		_lantern_slot = LanternSlot.new()
		paper_doll.add_child(_lantern_slot)
	_lantern_slot.position = LANTERN_CELLS.position * pitch
	_lantern_slot.size = LANTERN_CELLS.size * pitch - gap
	extent = extent.max(LANTERN_CELLS.end)
	paper_doll.custom_minimum_size = extent * pitch - gap

## Equipment / Stances tabs above the doll; the weapon set and its swap
## button under it.
func _build_weapon_set_indicator() -> void:
	var tabs_row := HBoxContainer.new()
	tabs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var tabs := ButtonGroup.new()
	_equipment_tab = _make_toggle("Equipment", tabs, true)
	_equipment_tab.pressed.connect(_show_tab.bind(false))
	_behaviors_tab = _make_toggle("Stances", tabs, false)
	_behaviors_tab.pressed.connect(_show_tab.bind(true))
	tabs_row.add_child(_equipment_tab)
	tabs_row.add_child(_behaviors_tab)
	doll_column.add_child(tabs_row)
	doll_column.move_child(tabs_row, 0)
	_weapon_set_row = HBoxContainer.new()
	_weapon_set_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_weapon_set_row.add_theme_constant_override("separation", 12)
	_weapon_set_label = Label.new()
	_weapon_set_label.add_theme_color_override("font_color", AetherStyle.TEXT_DIM)
	_weapon_set_button = Button.new()
	_weapon_set_button.text = "Swap Weapons (%s)" % GameSettings.key_name("weapon_swap")
	_weapon_set_button.pressed.connect(_on_weapon_set_toggle_pressed)
	_weapon_set_row.add_child(_weapon_set_label)
	_weapon_set_row.add_child(_weapon_set_button)
	doll_column.add_child(_weapon_set_row)
	doll_column.move_child(_weapon_set_row, paper_doll.get_index() + 1)

func _make_toggle(text: String, group: ButtonGroup, pressed: bool) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.button_group = group
	button.button_pressed = pressed
	return button

func _build_behaviors_panel() -> void:
	_behaviors_panel = VBoxContainer.new()
	_behaviors_panel.custom_minimum_size = paper_doll.custom_minimum_size
	_behaviors_panel.add_theme_constant_override("separation", 8)
	_behaviors_panel.custom_minimum_size.x = paper_doll.custom_minimum_size.x
	_behaviors_panel.visible = false
	doll_column.add_child(_behaviors_panel)
	doll_column.move_child(_behaviors_panel, paper_doll.get_index() + 1)

func _show_tab(behaviors: bool) -> void:
	paper_doll.visible = not behaviors
	_behaviors_panel.visible = behaviors
	if behaviors:
		_refresh_behaviors()

func _refresh_behaviors() -> void:
	if _behaviors_panel == null or not _behaviors_panel.visible:
		return
	for child in _behaviors_panel.get_children():
		child.queue_free()
	var weapon: Weapon = _equipment.primary_weapon if _equipment else null
	_add_heading("Main Hand - %s" % (weapon.display_name if weapon else "empty"))
	if weapon == null:
		_add_text("No weapon equipped.")
	elif weapon.is_conduit:
		_add_conduit_text(weapon, "Hold RMB (Stance A)")
	elif weapon.is_ranged and StanceInfo.RANGED_B.has(weapon.weapon_type):
		_add_text("Hold RMB to aim with the selected stance. Holding X in combat also switches.")
		_add_page_choices(weapon)
	elif weapon.is_ranged:
		var aim := StanceInfo.for_weapon(weapon, 0)
		if aim.is_empty():
			_add_text("Hold RMB to aim. No aim stance is designed for %s yet." % weapon.weapon_type)
		else:
			_add_text("Hold RMB to aim - %s: %s" % [aim["name"], aim["desc"]])
	elif _dual_kind() == "melee":
		_add_text("Dual wielding: 10% more attack speed. LMB swings left, right, left, then both blades. Hold RMB for the selected stance.")
		_add_page_choices(weapon, true)
	elif not StanceInfo.MELEE.has(weapon.weapon_type):
		_add_text("No stances are designed for %s yet." % weapon.weapon_type)
	else:
		_add_text("Hold RMB to enter the selected stance. Holding X in combat also switches.")
		_add_page_choices(weapon)

	match _dual_kind():
		"guns":
			_add_text("Dual wielding guns: 10%% more attack speed. Shots alternate between the guns and one reload refills both, but aim is worse (+%d degrees spread, aiming helps less)." % roundi(PlayerRangedAttack.DUAL_SPREAD_DEG))
		"mixed":
			_add_text("Blade and gun: 10%% more attack speed. LMB and RMB use your main hand. %s uses the offhand weapon." % GameSettings.key_name("offhand_attack"))
	var off_conduit: Weapon = _equipment.offhand as Weapon if _equipment else null
	if off_conduit and off_conduit.is_conduit:
		_add_heading("Off Hand - %s" % off_conduit.display_name)
		_add_conduit_text(off_conduit, "Hold X to switch to Stance B, then hold RMB")
		return
	var shield: Shield = _equipment.offhand as Shield if _equipment else null
	_add_heading("Off Hand - %s" % (shield.display_name if shield else "no shield"))
	if shield == null:
		_add_text("Equip a shield to block with right mouse.")
		return
	_add_text("Right mouse with a shield:")
	var row := HBoxContainer.new()
	var rmb := ButtonGroup.new()
	var raise := _make_toggle("Raise Shield", rmb, GameState.shield_on_rmb)
	raise.pressed.connect(func(): GameState.shield_on_rmb = true)
	var stance := _make_toggle("Weapon Stance", rmb, not GameState.shield_on_rmb)
	stance.pressed.connect(func(): GameState.shield_on_rmb = false)
	row.add_child(raise)
	row.add_child(stance)
	_behaviors_panel.add_child(row)
	_add_text("A raised shield stops every hit from the front, but holding it and taking hits drains Composure (the bar under the crosshair). When it runs out your guard breaks and you're stunned for a second.")

func _dual_kind() -> String:
	var player := get_tree().get_first_node_in_group("player") as Player
	return player.dual_wield_kind() if player else ""

func _add_page_choices(weapon: Weapon, dual: bool = false) -> void:
	var group := ButtonGroup.new()
	for page in 2:
		var info := StanceInfo.for_weapon(weapon, page, dual)
		var button := _make_toggle("Stance %s - %s" % ["A" if page == 0 else "B", info["name"]], group, GameState.stance_page == page)
		button.pressed.connect(_on_stance_page_chosen.bind(page))
		_behaviors_panel.add_child(button)
		_add_text(info["desc"])

func _add_conduit_text(conduit: Weapon, how: String) -> void:
	var info := StanceInfo.for_conduit(conduit)
	if info.is_empty():
		_add_text("No stance is designed for this conduit yet.")
	elif conduit.get_conduit_stance_type() == "passive":
		_add_text("%s: %s" % [info["name"], info["desc"]])
	else:
		_add_text("%s - %s: %s" % [how, info["name"], info["desc"]])

func _on_stance_page_chosen(page: int) -> void:
	GameState.stance_page = page
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		player.weapon_stance.set_stance_page(page as WeaponStance.StancePage)

func _add_heading(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	_behaviors_panel.add_child(label)

func _add_text(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_behaviors_panel.add_child(label)

func _refresh_weapon_set_label() -> void:
	if _equipment == null or _weapon_set_label == null:
		return
	var set_name := "A" if _equipment.active_weapon_set == 0 else "B"
	_weapon_set_label.text = "Weapon Set: %s (worn)" % set_name

func _on_weapon_set_toggle_pressed() -> void:
	if _equipment == null:
		return
	_equipment.toggle_weapon_set()
	GameState.sync_weapon_sets(_equipment)
	_refresh_doll()
	_refresh_stats()

func is_open() -> bool:
	return _is_open

## Two pages of the Tab menu: Inventory (B, the bags) or Equipment (C, the
## Hero panel). The game pauses while either is open; in combat, gear and
## crafting are locked (combat_locked()).
func open(show_stats: bool = false, show_items: bool = true) -> void:
	_is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_combat_at_open = _player_in_combat()
	_equipment = GameState.player_equipment
	if _equipment and not _equipment.equip_failed.is_connected(_on_equip_failed):
		_equipment.equip_failed.connect(_on_equip_failed)
	_held = null
	_armed = &""
	status_label.text = ""
	_show_bag(show_items or not show_stats)
	_build_inventory_grid()
	_refresh_doll()
	_refresh_stats()

func close() -> void:
	_dismiss_appearance()
	_is_open = false
	visible = false
	_armed = &""
	_held = null
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## The Equipment page is the Hero panel alone, centred. The Inventory page
## puts the Hero panel (without the gear list, which the bag replaces) on the
## left and the bag down the right, with a gap between them and a lighter veil
## so the fight behind stays in view.
func _show_bag(shown: bool) -> void:
	inventory_panel.visible = shown
	if _bag_plate:
		_bag_plate.visible = shown
		_bag_plate.size_flags_horizontal = Control.SIZE_SHRINK_END
		_bag_plate.size_flags_vertical = Control.SIZE_FILL
		inventory_panel.size_flags_vertical = Control.SIZE_FILL
	character_panel.visible = true
	if _character_plate:
		_character_plate.visible = true
		_character_plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _gear_list:
		_gear_list.visible = not shown
	($Root as BoxContainer).alignment = BoxContainer.ALIGNMENT_BEGIN if shown else BoxContainer.ALIGNMENT_CENTER
	if _centre_gap:
		_centre_gap.visible = shown
	$DimBackground.color = INVENTORY_VEIL if shown else TerminalStyle.VEIL
	_refresh_gear_list()
	_refresh_lock_banners()

## C: switches to the Equipment page, or closes it if that's showing.
func toggle_stats() -> void:
	set_panels(not is_showing_stats(), false)

## B: switches to the Inventory page, or closes it if that's showing.
func toggle_items() -> void:
	set_panels(false, not is_showing_items())

func set_panels(show_stats: bool, show_items: bool) -> void:
	if not show_stats and not show_items:
		close()
		return
	if not _is_open:
		open(show_stats, show_items)
		return
	_show_bag(show_items)
	_refresh_stats()

## The Equipment page.
func is_showing_stats() -> bool:
	return _is_open and not inventory_panel.visible

## The Inventory page.
func is_showing_items() -> bool:
	return _is_open and inventory_panel.visible

func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if _appearance_overlay:
		if event.is_action_pressed("ui_cancel"):
			_dismiss_appearance()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if _armed != &"":
			_disarm()
		elif _held:
			_release_held()
		else:
			close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("weapon_swap") and not event.is_echo():
		# Swaps even onto an empty set, so it can be filled from the doll.
		_on_weapon_set_toggle_pressed()
		_refresh_weapon_set_label()
		get_viewport().set_input_as_handled()

func _build_inventory_grid() -> void:
	inventory_grid.set_inventory(GameState.inventory)
	(inventory_grid.get_parent() as Control).custom_minimum_size = inventory_grid.custom_minimum_size
	var scroll := inventory_grid.get_parent() as ScrollContainer
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(inventory_grid.custom_minimum_size.x + 10.0, minf(inventory_grid.custom_minimum_size.y, BAG_VIEW_MIN_HEIGHT))
	if pouch_grid:
		pouch_grid.set_inventory(GameState.pouch)
		_refresh_pouch_title()
	if _bag_row:
		_refresh_bag_window()
	_refresh_gear_list()

## ---- Combat lock -----------------------------------------------------------------
## The menu still opens and pauses in a fight, but gear, crafting, Lenses,
## bags and menu potions are locked while enemies are on you (the player's
## ConsumableEffects combat state, as of opening). Sorting, moving and
## reading stay free.

var _lock_banners: Array[Label] = []
var _combat_at_open := false
var _hero_status: Label

func combat_locked() -> bool:
	return _combat_at_open

func _player_in_combat() -> bool:
	var player := get_tree().get_first_node_in_group("player") as Player
	return player != null and player.consumables != null and player.consumables.is_in_combat()

## True (and says why) when `what` is locked by combat.
func _locked(what: String) -> bool:
	if not _combat_at_open:
		return false
	status_label.text = "%s is locked in combat." % what
	return true

func _build_lock_banners(header_row: Control) -> void:
	for parent in [header_row, inventory_panel]:
		var banner := Label.new()
		banner.text = "IN COMBAT  //  GEAR LOCKED"
		banner.tooltip_text = "Equipping, crafting, Lenses, bags and potions are locked while enemies are on you. Sorting and reading are not."
		banner.mouse_filter = Control.MOUSE_FILTER_PASS
		banner.add_theme_color_override("font_color", TerminalStyle.LOCKED)
		banner.add_theme_font_size_override("font_size", 18)
		banner.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		banner.visible = false
		parent.add_child(banner)
		_lock_banners.append(banner)
	inventory_panel.move_child(_lock_banners[1], 1)
	# The Equipment page's own message line (status_label is on the Inventory page).
	_hero_status = Label.new()
	_hero_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hero_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hero_status.custom_minimum_size = Vector2(paper_doll.custom_minimum_size.x, 48)
	_hero_status.add_theme_color_override("font_color", TerminalStyle.AMBER)
	doll_column.add_child(_hero_status)

func _refresh_lock_banners() -> void:
	for banner in _lock_banners:
		banner.visible = _combat_at_open

## Keys the Tab menu leaves alone on this page: drop_item over an item.
func claims_key(event: InputEvent) -> bool:
	return event.is_action_pressed("drop_item") and get_viewport().gui_get_hovered_control() is InventoryGridView.EntryBlock

## ---- Hero panel equipment list --------------------------------------------------
## GW2's Hero: Equipment list: every piece of gear you carry, filtered and
## searchable, left of the figure. Click or right-click one to equip it.
## Shown on the Character view (C); with the inventory open it's redundant.

const GEAR_FILTERS := ["All", "Weapons", "Armour", "Jewellery"]
const GEAR_COLUMNS := 4
var _gear_list: VBoxContainer
var _gear_grid: InventoryGridView
var _gear_filter: OptionButton
var _gear_search: LineEdit

func _build_gear_list() -> void:
	_gear_list = VBoxContainer.new()
	_gear_list.add_theme_constant_override("separation", 6)
	_gear_list.add_child(TerminalStyle.header("Gear"))
	_gear_filter = OptionButton.new()
	for f in GEAR_FILTERS:
		_gear_filter.add_item(f)
	_gear_filter.item_selected.connect(func(_i: int) -> void: _refresh_gear_list())
	_gear_list.add_child(_gear_filter)
	_gear_search = LineEdit.new()
	_gear_search.placeholder_text = "Search"
	_gear_search.clear_button_enabled = true
	_gear_search.text_changed.connect(func(_t: String) -> void: _refresh_gear_list())
	_gear_list.add_child(_gear_search)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(GEAR_COLUMNS * GEAR_CELL + 10, 0)
	_gear_grid = InventoryGridView.new()
	_gear_grid.cell_size = GEAR_CELL
	_gear_grid.allow_drag = false
	_gear_grid.allow_drop = false
	_gear_grid.entry_clicked.connect(_equip_from_gear_list)
	_gear_grid.entry_right_clicked.connect(_equip_from_gear_list)
	scroll.add_child(_gear_grid)
	_gear_list.add_child(scroll)
	_body.add_child(_gear_list)
	_body.move_child(_gear_list, 0)

## The gear list shows copies of the carried entries; equipping goes through
## the real entry so a swapped piece lands where the new one was.
func _equip_from_gear_list(_view: InventoryGridView, shown: SlotInventory.Entry) -> void:
	for entry in GameState.inventory.get_entries():
		if entry.content == shown.content:
			_equip_from_inventory(entry)
			return

func _gear_matches(item: Item) -> bool:
	if not _is_equippable(item):
		return false
	var jewellery := item.equip_slot in [Constants.EquipmentSlot.RING, Constants.EquipmentSlot.AMULET, Constants.EquipmentSlot.BELT]
	match _gear_filter.selected:
		1:
			if not item is Weapon:
				return false
		2:
			if item is Weapon or jewellery:
				return false
		3:
			if not jewellery:
				return false
	var query := _gear_search.text.strip_edges().to_lower()
	return query == "" or ItemText.of(item).to_lower().contains(query)

func _refresh_gear_list() -> void:
	if _gear_list == null or not _gear_list.visible:
		return
	var list := SlotInventory.new(GEAR_COLUMNS, 1, SlotInventory.Accepts.ANY, true)
	var items: Array = []
	for entry in GameState.inventory.get_entries():
		if entry.content is Item and _gear_matches(entry.content):
			items.append(entry.content)
	items.sort_custom(func(a: Item, b: Item) -> bool: return SlotInventory._compact_key(a) < SlotInventory._compact_key(b))
	for item in items:
		list.add(item)
	_gear_grid.set_inventory(list)

## ---- Inventory window (GW2 style) ---------------------------------------------

## How tall the bags show before scrolling.
const BAG_VIEW_MIN_HEIGHT := 650.0
const INVENTORY_VEIL := Color(0.02, 0.02, 0.025, 0.45)
var _centre_gap: Control
var _bag_row: VBoxContainer
var _bag_search: LineEdit
var _deposit_button: Button
var _coin: CoinLabel
var _count_label: Label

## GW2 layout: the slots-used count, search, Compact and Deposit Materials on
## top; the bag slots in a strip down the left of the grid; coin at the foot.
func _build_bag_window() -> void:
	$Root/BagPanel/InventoryTitle.text = "Inventory"
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 6)
	_count_label = Label.new()
	_count_label.add_theme_color_override("font_color", AetherStyle.TEXT_DIM)
	_count_label.tooltip_text = "Slots used / slots in your Backpack and bags."
	_count_label.mouse_filter = Control.MOUSE_FILTER_PASS
	tools.add_child(_count_label)
	_bag_search = LineEdit.new()
	_bag_search.placeholder_text = "Search"
	_bag_search.clear_button_enabled = true
	_bag_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_search.text_changed.connect(func(_t: String) -> void: _apply_bag_search())
	tools.add_child(_bag_search)
	var compact := Button.new()
	compact.text = "Compact"
	compact.tooltip_text = "Merges stacks and packs everything to the front: gear first, then items, then stacks."
	compact.pressed.connect(func() -> void:
		GameState.inventory.compact()
		GameState.pouch.compact()
		_build_inventory_grid())
	tools.add_child(compact)
	_deposit_button = Button.new()
	_deposit_button.text = "Deposit Materials"
	_deposit_button.pressed.connect(func() -> void:
		status_label.text = MaterialsPouch.deposit_all()
		_build_inventory_grid())
	tools.add_child(_deposit_button)
	inventory_panel.add_child(tools)
	inventory_panel.move_child(tools, inventory_grid.get_parent().get_index())
	_bag_row = VBoxContainer.new()
	_bag_row.add_theme_constant_override("separation", 4)
	for i in Constants.BAG_SLOTS + 1:
		var slot := BagSlot.new()
		slot.screen = self
		slot.index = i
		_bag_row.add_child(slot)
	var scroll := inventory_grid.get_parent()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	inventory_panel.add_child(row)
	inventory_panel.move_child(row, scroll.get_index())
	row.add_child(_bag_row)
	scroll.reparent(row, false)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	_coin = CoinLabel.new()
	foot.add_child(_coin)
	inventory_panel.add_child(foot)

func _refresh_bag_window() -> void:
	for slot in _bag_row.get_children():
		(slot as BagSlot).queue_redraw()
		(slot as BagSlot).update_tip()
	var safe := GameState.in_safe_zone()
	_deposit_button.disabled = not safe
	_deposit_button.tooltip_text = "Sends every crafting material in your pouch and bags to the stash's Materials storage." if safe else "Only at the Hub or in a settlement."
	_coin.set_amount("", GameState.coin)
	var used := GameState.inventory.get_entries().size()
	_count_label.text = "%d/%d" % [used, GameState.inventory.slot_count()]
	_apply_bag_search()

func _apply_bag_search() -> void:
	var query := _bag_search.text.strip_edges().to_lower() if _bag_search else ""
	var miss := func(entry: SlotInventory.Entry) -> bool: return not ItemText.of(entry.content).to_lower().contains(query)
	for grid in [inventory_grid, pouch_grid]:
		if grid:
			grid.dimmed = miss if query != "" else Callable()
			grid.refresh()

## Puts a carried bag in a bag slot (-1: the first free one).
func _equip_bag(bag: InventoryBag, slot: int = -1) -> void:
	if _locked("Changing bags"):
		return
	var why := GameState.equip_bag(bag, slot)
	status_label.text = why if why != "" else "%s equipped: %d more slots." % [bag.display_name, bag.slots()]
	_build_inventory_grid()

func _unequip_bag(slot: int) -> void:
	if _locked("Changing bags"):
		return
	var why := GameState.unequip_bag(slot)
	status_label.text = why
	_build_inventory_grid()

## A bag slot over the inventory: the fixed Backpack (index 0) or a slot for
## an InventoryBag. Drop a bag on it, or right-click a bag in the grid, to
## fill it; click a filled slot to take an empty bag out.
class BagSlot extends Button:
	var screen: InventoryScreen
	var index := 0

	func _ready() -> void:
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(60, 60)
		AetherStyle.style_slot_button(self, AetherStyle.GOLD_DIM)
		pressed.connect(func() -> void:
			if index > 0:
				screen._unequip_bag(index - 1))
		update_tip()

	func grade() -> int:
		return -2 if index == 0 else GameState.bags[index - 1]

	func update_tip() -> void:
		var g := grade()
		if g == -2:
			tooltip_text = "Backpack: %d slots. Always carried." % Constants.BACKPACK_SIZE
		elif g < 0:
			tooltip_text = "Empty bag slot. Drop a bag here, or right-click one in your inventory. Bags: Gear Shop, or the Tannery for Arcana and up."
		else:
			tooltip_text = "%s: %d slots. Click to take it out (it must be empty)." % [InventoryBag.name_of(g), InventoryBag.slots_of(g)]

	func _draw() -> void:
		var g := grade()
		var r := Rect2(Vector2.ZERO, size).grow(-6)
		if g == -1:
			IconArt.draw_ghost(self, &"bag", r, Color(AetherStyle.GOLD_DIM, 0.35))
			return
		var bag := InventoryBag.make(maxi(g, 0))
		IconArt.draw(self, bag, r)
		var n := Constants.BACKPACK_SIZE if g == -2 else bag.slots()
		AetherStyle.text(self, AetherStyle.numbers(), Vector2(4, size.y - 4), str(n), 13, Color(1.0, 0.95, 0.82))

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return index > 0 and data is Dictionary and data.has("grid_entry") and (data["grid_entry"] as SlotInventory.Entry).content is InventoryBag

	func _drop_data(_at: Vector2, data: Variant) -> void:
		screen._equip_bag((data["grid_entry"] as SlotInventory.Entry).content, index - 1)

## ---- Materials pouch ---------------------------------------------------------

var pouch_grid: InventoryGridView
var _pouch_title: Label
var _quest_label: Label

## The pouch under the inventory: drag materials between them, or
## right-click a material to send it across.
func _build_pouch_panel() -> void:
	_pouch_title = Label.new()
	_pouch_title.add_theme_font_size_override("font_size", AetherStyle.MENU_FONT_SMALL)
	_pouch_title.tooltip_text = "Crafting materials go here before the inventory. Bigger pouches: the Gear Shop, or the Tannery."
	_pouch_title.mouse_filter = Control.MOUSE_FILTER_PASS
	inventory_panel.add_child(_pouch_title)
	pouch_grid = InventoryGridView.new()
	pouch_grid.cell_size = POUCH_CELL
	pouch_grid.entry_right_clicked.connect(_on_entry_right_clicked)
	pouch_grid.entry_hovered.connect(_on_entry_hovered)
	pouch_grid.empty_clicked.connect(func(_view): _drop_held())
	pouch_grid.drop_failed.connect(func(): status_label.text = "Only crafting materials go in the pouch.")
	pouch_grid.changed.connect(_refresh_pouch_title)
	inventory_grid.changed.connect(_refresh_pouch_title)
	inventory_panel.add_child(pouch_grid)
	_quest_label = Label.new()
	_quest_label.add_theme_font_size_override("font_size", AetherStyle.MENU_FONT_SMALL)
	_quest_label.add_theme_color_override("font_color", AetherStyle.GOLD_BRIGHT)
	_quest_label.mouse_filter = Control.MOUSE_FILTER_PASS
	inventory_panel.add_child(_quest_label)

func _refresh_pouch_title() -> void:
	_pouch_title.text = MaterialsPouch.title()
	_pouch_title.add_theme_color_override("font_color", MaterialsPouch.color_of(GameState.pouch_grade))
	var quest := QuestItems.carried()
	_quest_label.visible = not quest.is_empty()
	_quest_label.text = "Quest item:  " + ", ".join(quest.map(func(id: StringName) -> String: return QuestItems.ALL[id]["name"]))
	_quest_label.tooltip_text = "\n".join(quest.map(func(id: StringName) -> String: return QuestItems.ALL[id]["text"]))

## A material right-clicked in the inventory goes to the pouch, and one in
## the pouch comes out to the inventory. False when it isn't a material.
func _swap_material(view: InventoryGridView, entry: SlotInventory.Entry) -> bool:
	if not MaterialCatalog.is_material(entry.content):
		return false
	var to := GameState.inventory if view == pouch_grid else GameState.pouch
	if not StashScreen.send(view.inventory, entry, to):
		status_label.text = "No room for that."
	_build_inventory_grid()
	return true

func _is_equippable(item: Item) -> bool:
	return item.is_equipment()

## Left click: uses the picked-up currency on the item; otherwise nothing
## (drag to move).
func _on_entry_clicked(_view: InventoryGridView, entry: SlotInventory.Entry) -> void:
	if _armed != &"" and not entry.is_currency():
		_use_armed_on(entry.content)
	elif _held and not entry.is_currency() and entry.content != _held:
		_use_held_on(entry.content)

func _on_entry_right_clicked(view: InventoryGridView, entry: SlotInventory.Entry) -> void:
	status_label.text = ""
	if entry.is_currency() and _armed == &"" and _swap_material(view, entry):
		return
	if entry.is_currency():
		_on_currency_right_clicked(entry.content)
	elif _armed != &"":
		_use_armed_on(entry.content)
	elif entry.content is Lens:
		_toggle_held(entry.content)
	elif _held:
		_use_held_on(entry.content)
	elif entry.content is Slate and Input.is_key_pressed(KEY_CTRL) and not (entry.content as Slate).lenses.is_empty():
		_take_lenses_out(entry.content)
	elif entry.content is Slate:
		status_label.text = "Slates are placed from the Fate Board. Ctrl+right-click one to take its Lenses out."
	elif entry.content is FigmentItem:
		_empower_figment(entry.content)
	elif entry.content is StyleRecipe:
		_learn_style(entry.content)
	elif entry.content is InventoryBag:
		_equip_bag(entry.content)
	elif entry.content is MasterPlans:
		_install_master(entry.content)
	elif _is_equippable(entry.content):
		_equip_from_inventory(entry)
	else:
		status_label.text = "%s can't be equipped." % entry.content.display_name

## ---- Lenses ------------------------------------

func _toggle_held(held: Item) -> void:
	if _held == held:
		_release_held()
		return
	_armed = &""
	_held = held
	status_label.text = "Click a Slate with a free socket to set the Lens. Esc or right-click it again to put it back."
	inventory_grid.refresh()

func _release_held() -> void:
	_held = null
	status_label.text = ""
	inventory_grid.refresh()

func _use_held_on(target: Resource) -> void:
	if _locked("Setting Lenses"):
		return
	if _held is Lens:
		_lens_into(_held as Lens, target)

## A Lens goes into a Slate's free socket (in the grid; placed Slates come
## off the board first).
func _lens_into(lens: Lens, target: Resource) -> void:
	if not target is Slate:
		status_label.text = "Lenses go into the sockets of Slates."
		return
	var slate := target as Slate
	if slate.free_sockets() <= 0:
		status_label.text = "%s has no free socket." % slate.display_name if slate.sockets > 0 else "%s has no sockets." % slate.display_name
		return
	GameState.remove_from_inventory(lens)
	slate.lenses.append(lens)
	_held = null
	status_label.text = "Lens set into %s." % slate.display_name
	_build_inventory_grid()

## Lenses come out freely, back into the grid as far as room allows.
func _take_lenses_out(slate: Slate) -> void:
	if _locked("Taking Lenses out"):
		return
	var moved := slate.take_lenses_out()
	status_label.text = "Took %d Lens%s out of %s." % [moved, "" if moved == 1 else "es", slate.display_name]
	if not slate.lenses.is_empty():
		status_label.text += " No room for the rest."
	_build_inventory_grid()

## ---- Crafting -------------------------------------------------------
## Only the physical crafting items are used here (Tempering, the Stone of
## Vharos, Dust of Dreams).

func _is_usable_currency(id: StringName) -> bool:
	return Constants.CRAFTING_CONSUMABLE_IDS.has(String(id))

func _on_currency_right_clicked(id: StringName) -> void:
	if Consumables.is_consumable(id):
		_use_consumable(id)
		return
	if _is_usable_currency(id):
		if _armed == id:
			_disarm()
			return
		_held = null
		_armed = id
		status_label.text = "Click an item to use %s on it. Esc or right-click it again to put it back." % CurrencyText.name_of(id)
	else:
		status_label.text = CurrencyText.description_of(id)
	inventory_grid.refresh()

## Potions, oils and elixirs: right-click drinks or applies one.
func _use_consumable(id: StringName) -> void:
	if _locked("Drinking from the menu"):
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.consumables == null:
		return
	status_label.text = player.consumables.use_from_inventory(id)
	inventory_grid.refresh()

func _drop_held() -> void:
	if _armed != &"":
		_disarm()
	elif _held:
		_release_held()

func _disarm() -> void:
	_armed = &""
	status_label.text = ""
	inventory_grid.refresh()

func _highlight_for(entry: SlotInventory.Entry) -> Color:
	if _held and entry.content == _held:
		return ARMED_BORDER
	if entry.is_currency() and entry.content == _armed:
		return ARMED_BORDER
	return Color.TRANSPARENT

func _hint_for(entry: SlotInventory.Entry) -> String:
	if _is_usable_currency(entry.content):
		return "Right-click to pick up, then click an item to use it."
	return ""

## Uses the picked-up Tempering or Stone on target (a grid or equipped item).
func _use_armed_on(target: Resource) -> void:
	if _locked("Crafting"):
		return
	var id := _armed
	if not target is Item or (target is FigmentItem and not FIGMENT_CONSUMABLES.has(id)) or (id == &"dust_of_dreams" and not target is FigmentItem):
		status_label.text = "%s can't be used on that." % CurrencyText.name_of(id)
		return
	if target.resource_path != "":
		status_label.text = "Unequip this item first to craft on it."
		return
	var outcome := use_consumable(id, target)
	status_label.text = outcome["message"]
	if outcome["success"] and not Dev.free_crafting():
		GameState.inventory.remove_currency(id)
	if GameState.inventory.count_of(id) <= 0:
		_armed = &""
	_after_craft(target)

## Consumables that work on Figments (Dust of Dreams, and the Stone's Hellscape).
const FIGMENT_CONSUMABLES: Array[StringName] = [&"dust_of_dreams", &"shard_of_tharsis"]

static func use_consumable(id: StringName, target: Resource) -> Dictionary:
	if target is FigmentItem:
		match String(id):
			"dust_of_dreams": return CraftingSystem.dust_figment(target)
			"shard_of_tharsis": return CraftingSystem.make_hellscape(target)
		return {"success": false, "message": "That can't be used on a Figment."}
	match String(id):
		"dust_of_dreams":
			return {"success": false, "message": "Dust of Dreams only works on Figments."}
		"tempering":
			return CraftingSystem.temper(target) if target is Item else {"success": false, "message": "Tempering only works on weapons and armour."}
		"shard_of_tharsis":
			if not target is Item:
				return {"success": false, "message": "The Stone of Vharos only corrupts gear."}
			var power_level: int = AreaLevel.current() if AreaLevel.current() > 0 else GameState.player_level
			return CraftingSystem.corrupt(target, power_level)
	return {"success": false, "message": "That can't be used here."}

func _on_entry_hovered(_view: InventoryGridView, _entry: SlotInventory.Entry) -> void:
	pass

func _learn_style(recipe: StyleRecipe) -> void:
	if _locked("Learning styles"):
		return
	var name := StyleText.style_name(recipe.style_id)
	if not GameState.crafting.learn(recipe.style_id):
		if not GameState.crafting.raise_grade(recipe.style_id):
			status_label.text = "This recipe has nothing more to teach you about %s." % name
			return
		GameState.inventory.remove_content(recipe)
		var grade := GameState.crafting.grade(recipe.style_id)
		status_label.text = "%s is now %s grade: %s." % [name, StyleText.grade_name(grade), StyleText.grade_text(grade)]
		_build_inventory_grid()
		return
	GameState.inventory.remove_content(recipe)
	status_label.text = "Learned %s. Craft it at the %s." % [name, StyleText.station_name(StyleCatalog.get_def(recipe.style_id).station)]
	_build_inventory_grid()

func _install_master(plans: MasterPlans) -> void:
	if _locked("Installing plans"):
		return
	var bench := StyleText.station_name(plans.station)
	if GameState.crafting.has_upgrade(plans.station):
		status_label.text = "Your %s already has its Master's workbench." % bench
		return
	GameState.crafting.add_upgrade(plans.station)
	GameState.inventory.remove_content(plans)
	status_label.text = "Installed the %s's Master's workbench." % bench
	_build_inventory_grid()

func _empower_figment(figment: FigmentItem) -> void:
	if _locked("Empowering Figments"):
		return
	if GameState.coin < CraftingSystem.EMPOWER_FIGMENT_GOLD_COST and not Dev.free_crafting():
		status_label.text = "Empowering a Figment costs %s." % Coin.format(CraftingSystem.EMPOWER_FIGMENT_GOLD_COST)
		return
	var result := CraftingSystem.empower_figment(figment)
	if result["success"] and not Dev.free_crafting():
		GameState.coin -= CraftingSystem.EMPOWER_FIGMENT_GOLD_COST
	status_label.text = result["message"]
	_build_inventory_grid()

func _after_craft(target: Resource) -> void:
	if _equipment and _equipment.get_all_equipped_items().has(target):
		_equipment.equipment_changed.emit()
	_build_inventory_grid()
	_refresh_doll()
	_refresh_stats()

## Moves an item from the grid onto the paper doll. Whatever it displaces
## goes back into the grid; if that doesn't fit, the swap is undone.
## ring_index: the ring slot to fill (-1 = first free); to_offhand: a
## one-handed weapon goes in the offhand (also Shift).
func _equip_from_inventory(entry: SlotInventory.Entry, ring_index: int = -1, to_offhand: bool = false) -> void:
	if _locked("Equipping"):
		return
	if _equipment == null:
		return
	var item: Item = entry.content
	var old_position := entry.position
	var before := _equipment.get_all_equipped_items()
	_equipment.preferred_ring = ring_index
	_equipment.equip(item, false, -1, item is Weapon and (to_offhand or Input.is_key_pressed(KEY_SHIFT)))
	_equipment.preferred_ring = -1
	var after := _equipment.get_all_equipped_items()
	if not after.has(item):
		return  # equip_failed already reported why
	GameState.remove_from_inventory(item)

	var stored: Array[Item] = []
	var displaced := before.filter(func(i): return not after.has(i))
	for old in displaced:
		var copy := _inventory_copy(old)
		# The first thing replaced takes the slot the new piece came from.
		if (stored.is_empty() and GameState.inventory.place(copy, old_position) == 0) or GameState.add_to_inventory(copy):
			stored.append(copy)
			continue
		for s in stored:
			GameState.remove_from_inventory(s)
		for d in displaced:
			_equipment.equip(d, true)
		GameState.inventory.place(item, old_position)
		status_label.text = "No room in your inventory for what that would replace."
		break
	_after_equipment_change()

## ---- Drag and drop with the paper doll ---------------------------------
## Drag gear from the grid onto a doll slot it fits to equip it; drag an
## equipped piece back into the grid (onto a cell, or onto a piece that fits
## the same slot to swap them).

func _wire_doll_drag(row: Dictionary) -> void:
	var button := row["button"] as ItemSlotButton
	button.drag_out = func() -> Variant: return _doll_drag_data(row)
	button.accepts = func(data) -> bool: return _doll_accepts(row, data)
	button.dropped = func(data) -> void: _drop_on_doll(row, data)

func _doll_drag_data(row: Dictionary) -> Variant:
	if _equipment == null or _armed != &"" or _held:
		return null
	var item := _equipment.get_equipped(row["slot"], row.get("ring_index", 0))
	return {"doll_row": row, "doll_item": item} if item else null

func _doll_accepts(row: Dictionary, data) -> bool:
	if _equipment == null or not (data is Dictionary and data.has("grid_entry")) or data.get("view") != inventory_grid:
		return false
	var content = (data["grid_entry"] as SlotInventory.Entry).content
	return content is Item and _fits_slot(content, row)

static func _fits_slot(item: Item, row: Dictionary) -> bool:
	if not item.is_equipment():
		return false
	match int(row["slot"]):
		Constants.EquipmentSlot.PRIMARY_WEAPON:
			return item is Weapon
		Constants.EquipmentSlot.OFFHAND:
			return (item.equip_slot == Constants.EquipmentSlot.OFFHAND and not item is Weapon) or (item is Weapon and (item as Weapon).can_dual_wield())
	return item.equip_slot == row["slot"]

func _drop_on_doll(row: Dictionary, data) -> void:
	var entry: SlotInventory.Entry = data["grid_entry"]
	status_label.text = ""
	var is_ring: bool = row["slot"] == Constants.EquipmentSlot.RING
	_equip_from_inventory(entry, int(row.get("ring_index", -1)) if is_ring else -1, row["slot"] == Constants.EquipmentSlot.OFFHAND and entry.content is Weapon)

func _unequip_to_cell(data, cell: Vector2i) -> void:
	if _equipment == null or _locked("Unequipping"):
		return
	var row: Dictionary = data["doll_row"]
	var there := GameState.inventory.entry_at(cell)
	if there and there.content is Item and _fits_slot(there.content, row):
		_drop_on_doll(row, {"grid_entry": there})
		return
	var ring_index: int = row.get("ring_index", 0)
	var item := _equipment.get_equipped(row["slot"], ring_index)
	if item == null:
		return
	var copy := _inventory_copy(item)
	if GameState.inventory.place(copy, cell) != 0 and not GameState.add_to_inventory(copy):
		status_label.text = "No room in your inventory."
		return
	_equipment.unequip(row["slot"], ring_index)
	status_label.text = ""
	_after_equipment_change()

func _on_doll_slot_input(event: InputEvent, row: Dictionary) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
		return
	var item := _equipment.get_equipped(row["slot"], row.get("ring_index", 0)) if _equipment else null
	if item == null:
		return
	if _armed != &"":
		_use_armed_on(item)
	elif _held:
		_use_held_on(item)

func _on_doll_slot_pressed(row: Dictionary) -> void:
	if _equipment == null or _locked("Changing gear"):
		return
	var ring_index: int = row.get("ring_index", 0)
	var item := _equipment.get_equipped(row["slot"], ring_index)
	if item == null:
		return
	if _armed != &"":
		_use_armed_on(item)
		return
	if _held:
		_use_held_on(item)
		return
	var copy := _inventory_copy(item)
	if not GameState.add_to_inventory(copy):
		status_label.text = "No room in your inventory."
		return
	_equipment.unequip(row["slot"], ring_index)
	status_label.text = ""
	_after_equipment_change()

## Hand-authored bases are shared load()-cached Resources; the grid gets its
## own copy so crafting it can't change every other reference.
func _inventory_copy(item: Item) -> Item:
	if item.resource_path == "":
		return item
	return item.duplicate(true) as Item

func _after_equipment_change() -> void:
	GameState.sync_equipment(_equipment)
	GameState.sync_weapon_sets(_equipment)
	_refresh_doll()
	_build_inventory_grid()
	_refresh_stats()

func _refresh_doll() -> void:
	if _equipment == null:
		return
	_refresh_weapon_set_label()
	_refresh_behaviors()
	_portrait.refresh(_equipment)
	for row in _doll_rows:
		var ring_index: int = row.get("ring_index", 0)
		var equipped: Item = _equipment.get_equipped(row["slot"], ring_index)
		var button: ItemSlotButton = row["button"]
		if equipped:
			_style_slot_button(button, equipped)
		else:
			_style_empty_button(button, row["label"])

var _stat_details: StatDetailsPanel
var _basic_tab: Button
var _advanced_tab: Button
var _stats_scroll: Control

## Basic: Offense, Defense and Misc around the doll. Advanced: every changed
## stat with its sources, beside the doll in their place.
func _show_stat_view(advanced: bool) -> void:
	_stats_scroll.visible = not advanced
	_stat_details.visible = advanced
	_advanced_tab.set_pressed_no_signal(advanced)
	_basic_tab.set_pressed_no_signal(not advanced)
	if advanced:
		_stat_details.refresh(get_tree().get_first_node_in_group("player") as Player)

func is_showing_advanced_stats() -> bool:
	return _stat_details != null and _stat_details.visible

func _refresh_stats() -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	StatSummaryBuilder.refresh(offense_list, defense_list, misc_list, player)
	StatSummaryBuilder.refresh_record(_record_list)
	if _header:
		_header.refresh(player)
	if is_showing_advanced_stats():
		_stat_details.refresh(player)

func _style_slot_button(button: ItemSlotButton, item: Item) -> void:
	button.text = ""
	button.tooltip_text = item.display_name  # non-empty just to trigger Godot's tooltip system - ItemCard replaces the actual content
	button.item = item
	button.disabled = false
	_apply_button_color(button, _item_color(item))

func _style_empty_button(button: ItemSlotButton, label: String) -> void:
	button.text = ""
	button.tooltip_text = label
	button.item = null
	_apply_button_color(button, EMPTY_SLOT_COLOR if label != "" else EMPTY_GRID_COLOR)

func _apply_button_color(button: Button, color: Color) -> void:
	AetherStyle.style_slot_button(button, color)
	if color == EMPTY_SLOT_COLOR or color == EMPTY_GRID_COLOR:
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
			button.add_theme_color_override(state, AetherStyle.TEXT_DIM)

## Rarity color, matching ItemCard's border.
func _item_color(item: Item) -> Color:
	return item.display_color()

func _on_equip_failed(reason: String) -> void:
	status_label.text = "Can't equip: %s" % reason

func _process(_delta: float) -> void:
	if _hero_status and _hero_status.text != status_label.text:
		_hero_status.text = status_label.text
	var held: Variant = _held if _held else (_armed if _armed != &"" else null)
	_cursor_icon.visible = _is_open and held != null
	if not _cursor_icon.visible:
		return
	if not is_same(_cursor_icon.content, held):
		_cursor_icon.content = held
	_cursor_icon.count = GameState.inventory.count_of(_armed) if _armed != &"" else 0
	# Held just above-left of the pointer, so the cursor tip stays on the target.
	_cursor_icon.position = get_viewport().get_mouse_position() - Vector2(CURSOR_ICON_SIZE * 0.75, CURSOR_ICON_SIZE * 0.75)
	_cursor_icon.move_to_front()
