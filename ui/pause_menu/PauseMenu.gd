extends CanvasLayer
class_name PauseMenu
## Owns pause/menu/mouse-mode state exclusively - Player.gd no longer
## touches Input.mouse_mode or listens for ui_cancel itself.
##
## Inventory/Fate Board/Abilities/Character/Map are deliberately
## NOT buttons here - user preference: they're hotkey-only (P/B/N/C/M),
## same as they always partly were (P/B worked from anywhere even before
## this), just no longer duplicated as buttons too.

## Hub.tscn's PauseMenu instance sets this false - "Return to Hub" is
## meaningless (and slightly confusing) while already standing in the Hub.
@export var show_return_to_hub: bool = true

@onready var resume_button: Button = $CenterContainer/VBoxContainer/ResumeButton
@onready var return_to_hub_button: Button = $CenterContainer/VBoxContainer/ReturnToHubButton
@onready var main_menu_button: Button = $CenterContainer/VBoxContainer/MainMenuButton
@onready var quit_button: Button = $CenterContainer/VBoxContainer/QuitButton

var _is_open: bool = false
var _settings_center: CenterContainer
var _wiki_center: CenterContainer
var _wiki: Wiki
var _fate_board_editor: FateBoardEditor
var _inventory_screen: InventoryScreen
var _abilities_screen: AbilitiesScreen
var _character_screen: CharacterScreen
var _map_screen: Node  # MapScreen, or WorldMapScreen in the Campaign world
var _tab_strip: MenuTabStrip

func _ready() -> void:
	layer = AetherStyle.SCREEN_LAYER  # above the HUD
	AetherStyle.style_screen(self)
	add_to_group("full_screen_menu")
	add_to_group("pause_menu")
	AetherStyle.wrap_in_plate($CenterContainer/VBoxContainer, 40)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_fate_board_editor = get_tree().get_first_node_in_group("fate_board_editor")
	_inventory_screen = get_tree().get_first_node_in_group("inventory_screen")
	_abilities_screen = get_tree().get_first_node_in_group("abilities_screen")
	_character_screen = get_tree().get_first_node_in_group("character_screen")
	_map_screen = get_tree().get_first_node_in_group("map_screen")
	resume_button.pressed.connect(close)
	return_to_hub_button.pressed.connect(_on_return_to_hub_pressed)
	return_to_hub_button.visible = show_return_to_hub
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	_build_settings()
	_compose_menu()
	for page in [["story_screen", "Story", MenuShellPage.STORY_TEXT], ["achievements_screen", "Achievements", MenuShellPage.ACHIEVEMENTS_TEXT]]:
		if get_tree().get_first_node_in_group(page[0]) == null:
			add_sibling.call_deferred(MenuShellPage.make(page[0], page[1], page[2]))
	_tab_strip = MenuTabStrip.new()
	_tab_strip.tab_chosen.connect(_switch_to_tab)
	add_sibling.call_deferred(_tab_strip)  # its own layer, not hidden with this menu

func _build_settings() -> void:
	var settings_button := Button.new()
	settings_button.text = "Settings"
	settings_button.pressed.connect(_show_settings.bind(true))
	var menu := resume_button.get_parent()
	menu.add_child(settings_button)
	menu.move_child(settings_button, return_to_hub_button.get_index() + 1)
	_settings_center = CenterContainer.new()
	_settings_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_center.visible = false
	add_child(_settings_center)
	var panel := SettingsPanel.new()
	panel.back_pressed.connect(_show_settings.bind(false))
	_settings_center.add_child(panel)
	_build_wiki(menu, settings_button)

## Big buttons in three groups (play, options, leave) under a large title,
## with key hints at the foot.
func _compose_menu() -> void:
	var menu := resume_button.get_parent() as VBoxContainer
	menu.custom_minimum_size.x = 400
	menu.add_theme_constant_override("separation", 10)
	var title := menu.get_node("TitleLabel") as Label
	AetherStyle.title_label(title, 40)
	title.add_theme_color_override("font_color", AetherStyle.GOLD_BRIGHT)
	var rule := AetherStyle.section_divider()
	menu.add_child(rule)
	menu.move_child(rule, title.get_index() + 1)
	for child in menu.get_children():
		if child is Button:
			child.custom_minimum_size.y = 52
			child.add_theme_font_size_override("font_size", 21)
	var settings_button := menu.get_child(menu.get_node("WikiButton").get_index() - 1)
	for button in [settings_button, main_menu_button]:
		var gap := AetherStyle.section_divider(true)
		menu.add_child(gap)
		menu.move_child(gap, button.get_index())
	main_menu_button.add_theme_color_override("font_hover_color", AetherStyle.DANGER.lightened(0.3))
	quit_button.add_theme_color_override("font_hover_color", AetherStyle.DANGER.lightened(0.3))
	var hints := AetherStyle.key_hints([["Esc", "Resume"], ["Tab", "Menus"]])
	hints.alignment = FlowContainer.ALIGNMENT_CENTER
	var foot := AetherStyle.section_divider(true)
	menu.add_child(foot)
	menu.add_child(hints)

## Wiki button under Settings: the same Wiki as the main menu, with
## odds from the live character's Magic Find.
func _build_wiki(menu: Node, after: Button) -> void:
	var wiki_button := Button.new()
	wiki_button.text = "Wiki"
	wiki_button.name = "WikiButton"
	wiki_button.pressed.connect(_show_wiki.bind(true))
	menu.add_child(wiki_button)
	menu.move_child(wiki_button, after.get_index() + 1)
	_wiki_center = CenterContainer.new()
	_wiki_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wiki_center.visible = false
	add_child(_wiki_center)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", AetherStyle.panel_box(28))
	_wiki_center.add_child(frame)
	_wiki = Wiki.new()
	_wiki.back_pressed.connect(_show_wiki.bind(false))
	frame.add_child(_wiki)

func _show_wiki(open_wiki: bool) -> void:
	_wiki_center.visible = open_wiki
	resume_button.get_parent().get_parent().visible = not open_wiki
	if open_wiki:
		_wiki.refresh_character()

func _show_settings(open_settings: bool) -> void:
	_settings_center.visible = open_settings
	resume_button.get_parent().get_parent().visible = not open_settings

## Tab opens the menu on Equipment, or closes whatever page is open; Q / E
## (menu_prev / menu_next) step through the pages. Read in _input: GUI focus
## would eat Tab otherwise.
func _input(event: InputEvent) -> void:
	if _is_open and (_settings_center.visible or _wiki_center.visible):
		return
	var current := MenuTabStrip.open_index(get_tree())
	if event.is_action_pressed("open_menu"):
		get_viewport().set_input_as_handled()
		if current < 0:
			_switch_to_tab(0)
		else:
			_close_page(current)
		return
	if current < 0 or event.is_echo():
		return
	var step := 0
	if event.is_action_pressed("menu_prev"):
		step = -1
	elif event.is_action_pressed("menu_next"):
		step = 1
	if step == 0 or _page_claims(current, event):
		return
	get_viewport().set_input_as_handled()
	# Skip pages this level doesn't have.
	var target := current
	for _i in MenuTabStrip.SCREENS.size():
		target = posmod(target + step, MenuTabStrip.SCREENS.size())
		if get_tree().get_first_node_in_group(MenuTabStrip.SCREENS[target][0]):
			break
	_switch_to_tab(target)

## True when the open page uses this key itself (Q drops a hovered item,
## flips a Slate on the Fate Board), or a text box is being typed in.
func _page_claims(index: int, event: InputEvent) -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return true
	var screen := get_tree().get_first_node_in_group(MenuTabStrip.SCREENS[index][0])
	if screen is CharacterScreen:
		screen = _inventory_screen
	return screen != null and screen.has_method("claims_key") and screen.claims_key(event)

func _close_page(index: int) -> void:
	var screen := get_tree().get_first_node_in_group(MenuTabStrip.SCREENS[index][0])
	if screen is CharacterScreen or screen is InventoryScreen:
		_inventory_screen.close()
	elif screen:
		screen.close()

func _switch_to_tab(index: int) -> void:
	var screen := get_tree().get_first_node_in_group(MenuTabStrip.SCREENS[index][0])
	if screen == null:
		return
	# Inventory and Character are one screen with and without the bag.
	if screen is InventoryScreen or screen is CharacterScreen:
		var inv := _inventory_screen
		if inv:
			var keep_mouse := _mouse_to_keep()
			if not inv.is_open():
				for menu in get_tree().get_nodes_in_group("blocking_menu"):
					if menu != inv and menu.is_open():
						menu.close()
				close()
			inv.set_panels(screen is CharacterScreen, screen is InventoryScreen)
			_restore_mouse(keep_mouse)
		return
	if not screen.is_open():
		_toggle_screen(screen)

func _unhandled_input(event: InputEvent) -> void:
	# P/B/N/C/M jump straight to the target screen (closing whatever else
	# was open), or close it if already showing. Not gated by ui_cancel below.
	if event.is_action_pressed("open_fate_board"):
		_toggle_screen(_fate_board_editor)
		get_viewport().set_input_as_handled()
		return
	# B and C switch the one screen between the bag view and the character view.
	if event.is_action_pressed("open_inventory"):
		_toggle_half(false)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("open_abilities"):
		_toggle_screen(_abilities_screen)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("open_character"):
		_toggle_half(true)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("open_map"):
		_toggle_screen(_map_screen)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("open_figment_tree"):
		_toggle_screen(get_tree().get_first_node_in_group("figment_tree_screen"))
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("open_damage_meter"):
		_toggle_screen(get_tree().get_first_node_in_group("damage_meter_screen"))
		get_viewport().set_input_as_handled()
		return
	if show_return_to_hub and event.is_action_pressed("return_to_hub"):
		get_viewport().set_input_as_handled()
		var map := get_tree().current_scene as GeneratedMap
		if map:
			map.open_portal()
		else:
			_on_return_to_hub_pressed()
		return

	# Other menu screens also listen for ui_cancel globally - don't toggle
	# the pause menu open when one of them is handling Esc. Every such
	# screen joins "blocking_menu" and exposes is_open().
	for menu in get_tree().get_nodes_in_group("blocking_menu"):
		if menu.is_open():
			return
	if event.is_action_pressed("ui_cancel"):
		if _is_open and (_settings_center.visible or _wiki_center.visible):
			_show_settings(false)
			_show_wiki(false)
			get_viewport().set_input_as_handled()
			return
		toggle()

func _toggle_half(stats: bool) -> void:
	if _inventory_screen == null:
		return
	if _inventory_screen.is_open():
		if stats:
			_inventory_screen.toggle_stats()
		else:
			_inventory_screen.toggle_items()
		return
	var keep_mouse := _mouse_to_keep()
	for menu in get_tree().get_nodes_in_group("blocking_menu"):
		if menu.is_open():
			menu.close()
	close()
	_inventory_screen.open(stats, not stats)
	_restore_mouse(keep_mouse)

## Opens `screen`, closing this pause menu and any other open blocking_menu
## screen first - or closes `screen` if it's already the one open.
func _toggle_screen(screen: Node) -> void:
	if screen == null:
		return
	if screen.is_open():
		screen.close()
		return
	var keep_mouse := _mouse_to_keep()
	for menu in get_tree().get_nodes_in_group("blocking_menu"):
		if menu != screen and menu.is_open():
			menu.close()
	close()
	screen.open()
	_restore_mouse(keep_mouse)

## Switching between open screens leaves the cursor where it was: closing one
## recaptures the mouse and opening the next would otherwise centre it.
## Returns (-1, -1) when no screen is open.
func _mouse_to_keep() -> Vector2:
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		return Vector2(-1, -1)
	return Vector2(DisplayServer.mouse_get_position() - DisplayServer.window_get_position())

func _restore_mouse(pos: Vector2) -> void:
	if pos.x < 0.0:
		return
	Input.warp_mouse(pos)
	(func(): Input.warp_mouse(pos)).call_deferred()

func toggle() -> void:
	close() if _is_open else open()

func open() -> void:
	_show_settings(false)
	_show_wiki(false)
	_is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close() -> void:
	_is_open = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## get_tree().paused must be cleared before changing scenes - it's a
## SceneTree-level flag that otherwise carries over and leaves the next
## scene's Player/Enemies frozen.
func _on_return_to_hub_pressed() -> void:
	var map := get_tree().current_scene as GeneratedMap
	if map:
		# Same as stepping through a portal on the spot - the map stays open.
		map.open_portal()
		map.leave_through_portal()
		return
	SaveManager.save_game()
	get_tree().paused = false
	LoadingScreen.change_scene(GameState.HUB_SCENE)

func _on_main_menu_pressed() -> void:
	SaveManager.save_game()
	get_tree().paused = false
	LoadingScreen.change_scene(GameState.MAIN_MENU_SCENE)

func _on_quit_pressed() -> void:
	SaveManager.save_game()
	get_tree().quit()
