extends CanvasLayer
class_name InventoryScreen
## Slot inventory (GameState.inventory, see SlotInventory) + paper-doll
## equipment diagram + a stats column shown with C (StatSummaryBuilder, shared
## with CharacterScreen). Right-clicking an item equips it; clicking a
## paper-doll slot unequips into the inventory if there's room. Right-click
## Tempering or the Stone of Vharos to pick it up, then click the item to use
## it on. Equipped items live on EquipmentComponent, not in the inventory.

const EMPTY_SLOT_COLOR := Color(0.55, 0.45, 0.28, 0.5)
const EMPTY_GRID_COLOR := Color(0.55, 0.45, 0.28, 0.3)
## Pixels between paper doll slots. Each doll row's "cells" places its slot
## in inventory cells (x, y, wide, tall): weapons flank the body column.
const DOLL_GAP := 4

@onready var offense_list: VBoxContainer = $HBox/StatsPanel/StatsScroll/StatsList/OffenseList
@onready var defense_list: VBoxContainer = $HBox/StatsPanel/StatsScroll/StatsList/DefenseList
@onready var misc_list: VBoxContainer = $HBox/StatsPanel/StatsScroll/StatsList/MiscList
@onready var inventory_grid: InventoryGridView = $HBox/SidePanel/InventoryPanel/InventoryScroll/InventoryGrid
@onready var inventory_panel: VBoxContainer = $HBox/SidePanel/InventoryPanel
@onready var status_label: Label = $HBox/SidePanel/StatusLabel
@onready var stats_panel: VBoxContainer = $HBox/StatsPanel
@onready var hint_label: Label = $HBox/SidePanel/HintLabel

@onready var slot_primary_weapon: ItemSlotButton = $HBox/SidePanel/PaperDoll/PrimaryWeapon
@onready var slot_ring_left: ItemSlotButton = $HBox/SidePanel/PaperDoll/RingLeft
@onready var slot_helmet: ItemSlotButton = $HBox/SidePanel/PaperDoll/Helmet
@onready var slot_amulet: ItemSlotButton = $HBox/SidePanel/PaperDoll/Amulet
@onready var slot_body_armour: ItemSlotButton = $HBox/SidePanel/PaperDoll/BodyArmour
@onready var slot_belt: ItemSlotButton = $HBox/SidePanel/PaperDoll/Belt
@onready var slot_gloves: ItemSlotButton = $HBox/SidePanel/PaperDoll/Gloves
@onready var slot_boots: ItemSlotButton = $HBox/SidePanel/PaperDoll/Boots
@onready var slot_offhand: ItemSlotButton = $HBox/SidePanel/PaperDoll/Offhand
@onready var slot_ring_right: ItemSlotButton = $HBox/SidePanel/PaperDoll/RingRight

@onready var side_panel: VBoxContainer = $HBox/SidePanel
@onready var paper_doll: Control = $HBox/SidePanel/PaperDoll
var _weapon_set_label: Label
var _weapon_set_button: Button
## Equipment / Stances tabs at the top left of the paper doll. Stances
## swaps the doll for per-weapon settings: which stance RMB uses, and
## whether RMB raises an equipped shield instead.
var _equipment_tab: Button
var _behaviors_tab: Button
var _behaviors_panel: VBoxContainer

var _is_open: bool = false
var _equipment: EquipmentComponent
var _doll_rows: Array[Dictionary] = []
## The hip lantern's slot, below the main hand beside the gloves.
const LANTERN_CELLS := Rect2i(0, 4, 1, 2)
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
const POUCH_CELL := 42
const HINT := "Right-click or drag an item onto its slot to equip it; click an equipped slot, or drag it back to the grid, to unequip. Right-click a potion, oil or elixir to use it. Right-click Tempering or the Stone of Vharos to pick it up, then click an item to use it. Right-click a Lens to pick it up, then click a Slate to set it. C shows the character sheet. Hold Alt over an item for details."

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
		{"button": slot_helmet, "slot": Constants.EquipmentSlot.HELMET, "label": "Helmet", "cells": Rect2i(3, 0, 2, 2), "ghost": &"helmet"},
		{"button": slot_body_armour, "slot": Constants.EquipmentSlot.BODY_ARMOUR, "label": "Body Armour", "cells": Rect2i(3, 2, 2, 3), "ghost": &"body_armour"},
		{"button": slot_gloves, "slot": Constants.EquipmentSlot.GLOVES, "label": "Gloves", "cells": Rect2i(1, 4, 2, 2), "ghost": &"gloves"},
		{"button": slot_boots, "slot": Constants.EquipmentSlot.BOOTS, "label": "Boots", "cells": Rect2i(5, 4, 2, 2), "ghost": &"boots"},
		{"button": slot_primary_weapon, "slot": Constants.EquipmentSlot.PRIMARY_WEAPON, "label": "Primary Weapon", "cells": Rect2i(0, 0, 2, 4), "ghost": &"shortsword"},
		{"button": slot_offhand, "slot": Constants.EquipmentSlot.OFFHAND, "label": "Offhand", "cells": Rect2i(6, 0, 2, 4), "ghost": &"kite_shield"},
		{"button": slot_amulet, "slot": Constants.EquipmentSlot.AMULET, "label": "Amulet", "cells": Rect2i(5, 2, 1, 1), "ghost": &"amulet"},
		{"button": slot_belt, "slot": Constants.EquipmentSlot.BELT, "label": "Belt", "cells": Rect2i(3, 5, 2, 1), "ghost": &"belt"},
		{"button": slot_ring_left, "slot": Constants.EquipmentSlot.RING, "ring_index": 0, "label": "Ring 1", "cells": Rect2i(2, 3, 1, 1), "ghost": &"ring"},
		{"button": slot_ring_right, "slot": Constants.EquipmentSlot.RING, "ring_index": 1, "label": "Ring 2", "cells": Rect2i(5, 3, 1, 1), "ghost": &"ring"},
	]
	for row in _doll_rows:
		(row["button"] as ItemSlotButton).pressed.connect(_on_doll_slot_pressed.bind(row))
		(row["button"] as ItemSlotButton).gui_input.connect(_on_doll_slot_input.bind(row))
		_wire_doll_drag(row)
	inventory_grid.accepts_external = func(data) -> bool: return data is Dictionary and data.has("doll_row")
	inventory_grid.external_drop = _unequip_to_cell
	inventory_grid.cell_size = 52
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
	hint_label.text = HINT + " Hover an item and press %s to mark it Trash (sold automatically at the Gear Shop) or %s to mark it Favored (never sold), or %s to drop it on the ground." % [GameSettings.key_name("mark_trash"), GameSettings.key_name("mark_favored"), GameSettings.key_name("drop_item")]
	# Fixed height: craft messages come and go, and the doll and grid below
	# mustn't move with them.
	status_label.max_lines_visible = STATUS_LINES
	status_label.custom_minimum_size.y = status_label.get_line_height() * STATUS_LINES
	stats_panel.visible = false
	_build_record_section()
	inventory_grid.drop_failed.connect(func(): status_label.text = "That doesn't fit there.")
	_build_pouch_panel()
	# Messages and the hint sit under the grid, so the doll and grid never move.
	side_panel.move_child(status_label, -1)
	side_panel.move_child(hint_label, -1)
	hint_label.add_theme_color_override("font_color", AetherStyle.TEXT_DIM)
	# The long hint stays as the tooltip of a compact row of key hints.
	hint_label.visible = false
	var hints := AetherStyle.key_hints([
		["RMB", "Equip, or pick up currency"],
		["LMB", "Use it on an item"],
		["LMB", "Unequip"],
		["Alt", "Details"],
		[GameSettings.key_name("mark_trash"), "Trash"],
		[GameSettings.key_name("mark_favored"), "Favored"],
		[GameSettings.key_name("drop_item"), "Drop"],
		[GameSettings.key_name("open_character"), "Sheet"],
	])
	hints.mouse_filter = Control.MOUSE_FILTER_PASS
	hints.tooltip_text = hint_label.text
	side_panel.add_child(hints)
	_dress_panels()

var _record_list: VBoxContainer
var _record_title: Label
var _header: CharacterHeader
var _stats_plate: PanelContainer
var _side_plate: PanelContainer
var _stats_title: Label

## Deaths, kills and Pinnacle clears, below the stat columns.
func _build_record_section() -> void:
	_stats_title = $HBox/StatsPanel/StatsTitle
	var list: VBoxContainer = $HBox/StatsPanel/StatsScroll/StatsList
	_record_title = Label.new()
	_record_title.text = "Record"
	_record_title.add_theme_font_size_override("font_size", 16)
	list.add_child(_record_title)
	_record_list = VBoxContainer.new()
	list.add_child(_record_list)

## The character header, gold section headings and a framed plate around
## each half. The plates follow their panel's visibility (_sync_plates()).
func _dress_panels() -> void:
	_stats_title.visible = false
	($HBox/StatsPanel/StatsScroll/StatsList as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header = CharacterHeader.new()
	stats_panel.add_child(_header)
	stats_panel.move_child(_header, 0)
	var views := HBoxContainer.new()
	var group := ButtonGroup.new()
	_basic_tab = _make_toggle("Basic", group, true)
	_basic_tab.tooltip_text = "Your main offence, defence and other totals."
	_basic_tab.pressed.connect(_show_stat_view.bind(false))
	_advanced_tab = _make_toggle("Advanced", group, false)
	_advanced_tab.tooltip_text = "Every stat your gear, Slates and Lenses change, and where each comes from."
	_advanced_tab.pressed.connect(_show_stat_view.bind(true))
	views.add_child(_basic_tab)
	views.add_child(_advanced_tab)
	stats_panel.add_child(views)
	stats_panel.move_child(views, 1)
	_stats_scroll = $HBox/StatsPanel/StatsScroll
	_stat_details = StatDetailsPanel.new()
	_stat_details.visible = false
	stats_panel.add_child(_stat_details)
	var list := "HBox/StatsPanel/StatsScroll/StatsList/"
	for label in [get_node(list + "OffenseTitle"), get_node(list + "DefenseTitle"), get_node(list + "MiscTitle"), _record_title,
			$HBox/SidePanel/TitleLabel, $HBox/SidePanel/InventoryPanel/InventoryTitle]:
		_ornate(label)
	_build_stat_columns()
	_stats_plate = AetherStyle.wrap_in_plate(stats_panel)
	_side_plate = AetherStyle.wrap_in_plate(side_panel)
	_sync_plates()

func _ornate(label: Label) -> void:
	var header := AetherStyle.section_header(label.text)
	label.get_parent().add_child(header)
	label.get_parent().move_child(header, label.get_index())
	label.visible = false

func _sync_plates() -> void:
	if _stats_plate:
		_stats_plate.visible = stats_panel.visible
	if _side_plate:
		_side_plate.visible = side_panel.visible
	if _stats_plate and _side_plate:
		_apply_sheet_width()

## Sizes the doll slots from inventory cells so equipped icons match the grid.
func _layout_doll() -> void:
	var pitch := inventory_grid.cell_size + DOLL_GAP
	var extent := Vector2i.ZERO
	for row in _doll_rows:
		var cells: Rect2i = row["cells"]
		var button: ItemSlotButton = row["button"]
		button.position = Vector2(cells.position * pitch)
		button.size = Vector2(cells.size * pitch - Vector2i(DOLL_GAP, DOLL_GAP))
		button.ghost_key = row["ghost"]
		extent = extent.max(cells.end)
	if _lantern_slot == null:
		_lantern_slot = LanternSlot.new()
		paper_doll.add_child(_lantern_slot)
	_lantern_slot.position = Vector2(LANTERN_CELLS.position * pitch)
	_lantern_slot.size = Vector2(LANTERN_CELLS.size * pitch - Vector2i(DOLL_GAP, DOLL_GAP))
	extent = extent.max(LANTERN_CELLS.end)
	paper_doll.custom_minimum_size = Vector2(extent * pitch - Vector2i(DOLL_GAP, DOLL_GAP))

## Label and toggle showing which weapon set is active.
func _build_weapon_set_indicator() -> void:
	var row := HBoxContainer.new()
	var tabs := ButtonGroup.new()
	_equipment_tab = _make_toggle("Equipment", tabs, true)
	_equipment_tab.pressed.connect(_show_tab.bind(false))
	_behaviors_tab = _make_toggle("Stances", tabs, false)
	_behaviors_tab.pressed.connect(_show_tab.bind(true))
	row.add_child(_equipment_tab)
	row.add_child(_behaviors_tab)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_weapon_set_label = Label.new()
	_weapon_set_button = Button.new()
	_weapon_set_button.text = "Swap Weapon Set (X)"
	_weapon_set_button.pressed.connect(_on_weapon_set_toggle_pressed)
	row.add_child(_weapon_set_label)
	row.add_child(_weapon_set_button)
	side_panel.add_child(row)
	side_panel.move_child(row, paper_doll.get_index())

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
	_behaviors_panel.visible = false
	side_panel.add_child(_behaviors_panel)
	side_panel.move_child(_behaviors_panel, paper_doll.get_index() + 1)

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

## The screen has two halves: the character sheet on the left (C) and the
## paper doll and grid on the right (B); either or both can show. The game
## pauses while it's open.
func open(show_stats: bool = false, show_items: bool = true) -> void:
	_is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_equipment = GameState.player_equipment
	if _equipment and not _equipment.equip_failed.is_connected(_on_equip_failed):
		_equipment.equip_failed.connect(_on_equip_failed)
	_held = null
	_armed = &""
	stats_panel.visible = show_stats
	side_panel.visible = show_items
	status_label.text = ""
	_sync_plates()
	_build_inventory_grid()
	_refresh_doll()
	_refresh_stats()

func close() -> void:
	_is_open = false
	visible = false
	_armed = &""
	_held = null
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## C: shows or hides the character sheet; closes the screen when neither
## half is left.
func toggle_stats() -> void:
	set_panels(not stats_panel.visible, side_panel.visible)

## B: shows or hides the paper doll and grid, likewise.
func toggle_items() -> void:
	set_panels(stats_panel.visible, not side_panel.visible)

func set_panels(show_stats: bool, show_items: bool) -> void:
	if not show_stats and not show_items:
		close()
		return
	if not _is_open:
		open(show_stats, show_items)
		return
	stats_panel.visible = show_stats
	side_panel.visible = show_items
	_sync_plates()
	_refresh_stats()

func is_showing_stats() -> bool:
	return _is_open and stats_panel.visible

func is_showing_items() -> bool:
	return _is_open and side_panel.visible

func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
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
	if pouch_grid:
		pouch_grid.set_inventory(GameState.pouch)
		_refresh_pouch_title()

## ---- Materials pouch ---------------------------------------------------------

var pouch_grid: InventoryGridView
var _pouch_title: Label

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

func _refresh_pouch_title() -> void:
	_pouch_title.text = MaterialsPouch.title()
	_pouch_title.add_theme_color_override("font_color", MaterialsPouch.color_of(GameState.pouch_grade))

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
	var name := StyleText.style_name(recipe.style_id)
	if not GameState.crafting.learn(recipe.style_id):
		status_label.text = "You already know %s." % name
		return
	GameState.inventory.remove_content(recipe)
	status_label.text = "Learned %s. Craft it at the %s." % [name, StyleText.station_name(StyleCatalog.get_def(recipe.style_id).station)]
	_build_inventory_grid()

func _install_master(plans: MasterPlans) -> void:
	var bench := StyleText.station_name(plans.station)
	if GameState.crafting.has_upgrade(plans.station):
		status_label.text = "Your %s already has its Master's workbench." % bench
		return
	GameState.crafting.add_upgrade(plans.station)
	GameState.inventory.remove_content(plans)
	status_label.text = "Installed the %s's Master's workbench." % bench
	_build_inventory_grid()

func _empower_figment(figment: FigmentItem) -> void:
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
	if _equipment == null:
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
	if _equipment == null:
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

## Basic: the stat columns. Advanced: every changed stat with its sources.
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
	_stats_title.text = GameState.player_name if GameState.player_name != "" else "Character"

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

## The stat sections in columns: one column beside the inventory, three
## across the screen when the sheet shows alone.
var _stat_grid: GridContainer
var _stat_cols: Array[VBoxContainer] = []
var _stat_sections := {}
const STAT_SECTIONS := ["Offense", "Defense", "Misc", "Record"]

func _build_stat_columns() -> void:
	var list: VBoxContainer = $HBox/StatsPanel/StatsScroll/StatsList
	_stat_grid = GridContainer.new()
	_stat_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stat_grid.add_theme_constant_override("h_separation", 48)
	for i in 3:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 10)
		_stat_grid.add_child(col)
		_stat_cols.append(col)
	var titles := [list.get_node("OffenseTitle"), list.get_node("DefenseTitle"), list.get_node("MiscTitle"), _record_title]
	for i in STAT_SECTIONS.size():
		var section := VBoxContainer.new()
		section.add_theme_constant_override("separation", 4)
		_stat_sections[STAT_SECTIONS[i]] = section
		# Each title's ornate header sits just before it, its rows just after.
		var title: Label = titles[i]
		var nodes := [list.get_child(title.get_index() - 1), title, list.get_child(title.get_index() + 1)]
		for node in nodes:
			node.reparent(section, false)
	list.add_child(_stat_grid)
	_layout_stat_columns(false)

func _layout_stat_columns(wide: bool) -> void:
	var column := {"Offense": 0, "Defense": 1 if wide else 0, "Misc": 2 if wide else 0, "Record": 0}
	for key in STAT_SECTIONS:
		var section: VBoxContainer = _stat_sections[key]
		var col: VBoxContainer = _stat_cols[column[key]]
		if section.get_parent() == null:
			col.add_child(section)
		elif section.get_parent() != col:
			section.reparent(col, false)
		col.move_child(section, -1)
	_stat_grid.columns = 3 if wide else 1
	_stat_cols[1].visible = wide
	_stat_cols[2].visible = wide

## The sheet alone fills the screen; beside the inventory it's one column.
func _apply_sheet_width() -> void:
	var wide := stats_panel.visible and not side_panel.visible
	_layout_stat_columns(wide)
	_stats_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_FILL
	($HBox/Spacer as Control).visible = not wide
	_header.custom_minimum_size.x = 640.0 if wide else 0.0
	_header.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if wide else Control.SIZE_FILL
	_stat_details.custom_minimum_size.x = 1000.0 if wide else 0.0
	_stat_details.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if wide else Control.SIZE_FILL
