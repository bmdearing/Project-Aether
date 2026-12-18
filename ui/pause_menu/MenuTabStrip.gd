extends CanvasLayer
class_name MenuTabStrip
## The Tab menu's tab strip (Dispatch Terminal): three groups, the open
## group's pages spelled out beside it. Shown across the top while any page
## is open. Click a group or page to switch; Q / E (menu_prev / menu_next)
## step through every page; Tab opens Equipment or closes the menu
## (PauseMenu handles the keys).

signal tab_chosen(index: int)

const GROUPS := ["Character", "World", "Records"]
## [group (node group), label, open action ("" = no key), GROUPS index] per
## page, in stepping order. Equipment is the default page.
const SCREENS := [
	["character_screen", "Equipment", "open_character", 0],
	["inventory_screen", "Inventory", "open_inventory", 0],
	["abilities_screen", "Abilities", "open_abilities", 0],
	["fate_board_editor", "Fate Board", "open_fate_board", 0],
	["map_screen", "Map", "open_map", 1],
	["story_screen", "Story", "", 1],
	["figment_tree_screen", "Figment Tree", "open_figment_tree", 1],
	["achievements_screen", "Achievements", "", 2],
	["damage_meter_screen", "Damage", "open_damage_meter", 2],
]

var _buttons: Array[Button] = []
var _row: HBoxContainer
var _shown := -2

func _ready() -> void:
	layer = AetherStyle.SCREEN_LAYER + 1
	AetherStyle.style_screen(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	# A dark band across the top with a gold rule under it; screens start
	# below AetherStyle.MENU_TOP.
	var band := Bar.new()
	band.set_anchors_preset(Control.PRESET_TOP_WIDE)
	band.offset_bottom = AetherStyle.MENU_TOP - 10
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(band)
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(holder)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 6)
	holder.add_child(_row)
	var terminal := TerminalStyle.theme()
	band.theme = terminal

## Index of the open screen in SCREENS, or -1.
static func open_index(tree: SceneTree) -> int:
	for i in SCREENS.size():
		var screen := tree.get_first_node_in_group(SCREENS[i][0])
		# The inventory screen counts only on its Inventory page; its
		# Equipment page is character_screen.
		if screen and (screen.is_showing_items() if screen is InventoryScreen else screen.is_open()):
			return i
	return -1

func _process(_delta: float) -> void:
	var active := open_index(get_tree())
	visible = active >= 0
	if visible and active != _shown:
		_shown = active
		_rebuild(active)
	elif not visible:
		_shown = -2

## Q badge, the groups (the open one followed by its pages), E badge, then
## the Tab-to-close hint.
func _rebuild(active: int) -> void:
	for child in _row.get_children():
		child.queue_free()
	_buttons.clear()
	_row.add_child(TerminalStyle.key_badge(key_name("menu_prev")))
	var group: int = SCREENS[active][3]
	for g in GROUPS.size():
		var head := Button.new()
		head.text = GROUPS[g].to_upper()
		head.focus_mode = Control.FOCUS_NONE
		head.toggle_mode = true
		head.button_pressed = g == group
		head.theme_type_variation = &"TerminalGroup"
		var first := _first_page(g)
		head.pressed.connect(func(): tab_chosen.emit(first))
		_row.add_child(head)
		if g != group:
			continue
		for i in SCREENS.size():
			if SCREENS[i][3] != g:
				continue
			var b := Button.new()
			var key := key_name(SCREENS[i][2]) if SCREENS[i][2] != "" else ""
			b.text = SCREENS[i][1] if key == "" or key == "-" else "%s  %s" % [SCREENS[i][1], key]
			b.toggle_mode = true
			b.button_pressed = i == active
			b.focus_mode = Control.FOCUS_NONE
			b.theme_type_variation = &"TerminalPage"
			b.pressed.connect(func(): tab_chosen.emit(i))
			_row.add_child(b)
			_buttons.append(b)
	_row.add_child(TerminalStyle.key_badge(key_name("menu_next")))
	var gap := Control.new()
	gap.custom_minimum_size.x = 24
	_row.add_child(gap)
	var close_hint := TerminalStyle.key_hint(key_name("open_menu"), "Close")
	_row.add_child(close_hint)

static func _first_page(group: int) -> int:
	for i in SCREENS.size():
		if SCREENS[i][3] == group:
			return i
	return 0

## The key bound to an action, as a label ("K").
static func key_name(action: String) -> String:
	for event in InputMap.action_get_events(action):
		var key := event as InputEventKey
		if key:
			return OS.get_keycode_string(key.keycode if key.keycode != KEY_NONE else key.physical_keycode)
	return "-"

class Bar extends Control:
	func _draw() -> void:
		TerminalStyle.band(self, Rect2(Vector2.ZERO, size))
