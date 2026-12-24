extends RefCounted
class_name GameSettings
## Player options, kept in their own file so New Game (which deletes the
## save) doesn't reset them. Values live on GameState; this loads, saves
## and applies them. Control bindings are saved here too (section
## "controls"), one key or mouse button per remappable action.

const PATH := "user://settings.cfg"
const SECTION := "settings"
const CONTROLS := "controls"
const NAMEPLATES := "nameplates"
const GRAPHICS := "graphics"
const TOGGLES := "toggles"
const DEFAULT_SENSITIVITY := 0.0035
## GameState options saved as they are, under their own names.
const PLAIN := ["aim_sensitivity", "scope_sensitivity", "invert_look", "pause_unfocused", "mute_unfocused"]
## [HeldActions option, label] for the Controls tab.
const TOGGLE_OPTIONS := [["sprint", "Sprint"], ["crouch", "Crouch"], ["aim", "Aim (ranged weapons)"], ["stance", "Stance, Block and Shield"]]

## Remappable actions and their labels (saved and loaded in this order);
## CONTROL_GROUPS lays them out on the Controls tab.
const REMAPPABLE := [
	["move_forward", "Move Forward"], ["move_backward", "Move Back"],
	["move_left", "Move Left"], ["move_right", "Move Right"],
	["jump", "Jump"], ["sprint", "Sprint / Dash"], ["crouch", "Crouch / Slide"],
	["attack", "Attack"], ["stance", "Stance / Aim / Shield"], ["parry", "Parry"],
	["reload", "Reload"], ["gun_bash", "Gun Bash"], ["offhand_attack", "Offhand Attack (mixed dual wield)"], ["weapon_swap", "Swap Weapons / Stance Page"], ["weapon_swap_scroll", "Swap Weapons (scroll)"],
	["ability_1", "Spell 1"], ["ability_2", "Spell 2"], ["ability_3", "Spell 3"], ["ability_4", "Spell 4"],
	["use_health_potion", "Drink Healing Draught"], ["use_mana_potion", "Drink Aether Draught"],
	["interact", "Interact / Pick Up"], ["toggle_lantern", "Hip Lantern"], ["return_to_hub", "Portal to Hub"], ["wait_time", "Wait (open world)"],
	["open_inventory", "Inventory"], ["open_character", "Character"], ["open_abilities", "Abilities"],
	["open_fate_board", "Fate Board"], ["open_map", "Map"], ["open_figment_tree", "Figment Tree"], ["open_damage_meter", "Damage Meter"], ["open_menu", "Menu (open / close)"], ["menu_prev", "Previous Menu Page"], ["menu_next", "Next Menu Page"],
	["mark_trash", "Mark Item as Junk"], ["mark_favored", "Mark Item as Favored"], ["mark_salvage", "Mark Item for Salvage"], ["drop_item", "Drop Hovered Item"],
	["fate_board_rotate", "Rotate Slate"], ["fate_board_flip", "Flip Slate"], ["toggle_tooltips", "Hide / Show Tooltips"],
]

## The Controls tab, by where in the game each binding is used: [heading, [action ids]].
## A key may repeat across areas that are never active together (Q drinks in
## the field and drops the hovered item in the inventory).
const CONTROL_GROUPS := [
	["Movement", ["move_forward", "move_backward", "move_left", "move_right", "jump", "sprint", "crouch"]],
	["Combat", ["attack", "stance", "parry", "reload", "gun_bash", "offhand_attack", "weapon_swap", "weapon_swap_scroll"]],
	["Spells", ["ability_1", "ability_2", "ability_3", "ability_4"]],
	["Consumables", ["use_health_potion", "use_mana_potion"]],
	["World", ["interact", "toggle_lantern", "return_to_hub", "wait_time"]],
	["Screens", ["open_inventory", "open_character", "open_abilities", "open_fate_board", "open_map", "open_figment_tree", "open_damage_meter", "open_menu", "menu_prev", "menu_next", "toggle_tooltips"]],
	["Inventory", ["mark_trash", "mark_favored", "mark_salvage", "drop_item"]],
	["Fate Board", ["fate_board_rotate", "fate_board_flip"]],
]

static func label_of(action: String) -> String:
	for entry in REMAPPABLE:
		if entry[0] == action:
			return entry[1]
	return action

static func load_and_apply() -> void:
	Dev.load_saved()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		GameState.mouse_sensitivity = float(cfg.get_value(SECTION, "mouse_sensitivity", GameState.mouse_sensitivity))
		GameState.master_volume = float(cfg.get_value(SECTION, "master_volume", GameState.master_volume))
		for bus in GameState.bus_volumes.keys():
			GameState.bus_volumes[bus] = float(cfg.get_value(SECTION, "volume_" + String(bus).to_lower(), GameState.bus_volumes[bus]))
		GameState.field_of_view = float(cfg.get_value(SECTION, "field_of_view", GameState.field_of_view))
		GameState.vsync = bool(cfg.get_value(SECTION, "vsync", GameState.vsync))
		GameState.always_show_sockets = bool(cfg.get_value(SECTION, "always_show_sockets", GameState.always_show_sockets))
		GameState.hide_sockets = bool(cfg.get_value(SECTION, "hide_sockets", GameState.hide_sockets))
		GameState.reduce_hole_patterns = bool(cfg.get_value(SECTION, "reduce_hole_patterns", GameState.reduce_hole_patterns))
		GameState.camera_motion = bool(cfg.get_value(SECTION, "camera_motion", GameState.camera_motion))
		GameState.cel_shading = bool(cfg.get_value(SECTION, "cel_shading", GameState.cel_shading))
		for key: String in PLAIN:
			GameState.set(key, cfg.get_value(SECTION, key, GameState.get(key)))
		# Tests press and hold; the player's own choice must not change what they do.
		for option in TOGGLE_OPTIONS:
			GameState.toggles[option[0]] = not SaveManager._launched_from_tests() and bool(cfg.get_value(TOGGLES, option[0], false))
		NameplateOptions.load_from(cfg, NAMEPLATES)
		GraphicsOptions.load_from(cfg, GRAPHICS)
		# Before the Graphics tab, fullscreen was a plain switch.
		if not cfg.has_section(GRAPHICS) and bool(cfg.get_value(SECTION, "fullscreen", false)):
			GameState.graphics["display"] = GraphicsOptions.Display.BORDERLESS
		for entry in REMAPPABLE:
			var saved: Variant = cfg.get_value(CONTROLS, entry[0]) if cfg.has_section_key(CONTROLS, entry[0]) else null
			if saved is Dictionary:
				var event := event_from_dict(saved)
				if event:
					bind(entry[0], event)
	apply()

static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(SECTION, "mouse_sensitivity", GameState.mouse_sensitivity)
	cfg.set_value(SECTION, "master_volume", GameState.master_volume)
	for bus in GameState.bus_volumes.keys():
		cfg.set_value(SECTION, "volume_" + String(bus).to_lower(), GameState.bus_volumes[bus])
	cfg.set_value(SECTION, "field_of_view", GameState.field_of_view)
	cfg.set_value(SECTION, "vsync", GameState.vsync)
	cfg.set_value(SECTION, "always_show_sockets", GameState.always_show_sockets)
	cfg.set_value(SECTION, "hide_sockets", GameState.hide_sockets)
	cfg.set_value(SECTION, "reduce_hole_patterns", GameState.reduce_hole_patterns)
	cfg.set_value(SECTION, "camera_motion", GameState.camera_motion)
	cfg.set_value(SECTION, "cel_shading", GameState.cel_shading)
	for key: String in PLAIN:
		cfg.set_value(SECTION, key, GameState.get(key))
	for option in TOGGLE_OPTIONS:
		cfg.set_value(TOGGLES, option[0], GameState.toggles.get(option[0], false))
	NameplateOptions.save_to(cfg, NAMEPLATES)
	GraphicsOptions.save_to(cfg, GRAPHICS)
	# The hidden Dev switch (Dev.toggle()) lives in this file too; keep it.
	var old := ConfigFile.new()
	if old.load(PATH) == OK and old.has_section_key(Dev.SECTION, Dev.KEY):
		cfg.set_value(Dev.SECTION, Dev.KEY, old.get_value(Dev.SECTION, Dev.KEY))
	for entry in REMAPPABLE:
		var event := current_event(entry[0])
		if event and not _is_default(entry[0], event):
			cfg.set_value(CONTROLS, entry[0], event_to_dict(event))
	cfg.save(PATH)

static func apply() -> void:
	AudioManager.set_bus_volume(&"Master", GameState.master_volume)
	for bus in GameState.bus_volumes.keys():
		AudioManager.set_bus_volume(StringName(bus), GameState.bus_volumes[bus])
	# Deferred: a set made this early in boot can be lost before the renderer is ready.
	RenderingServer.global_shader_parameter_set.call_deferred(&"pale_pit_strength", 0.25 if GameState.reduce_hole_patterns else 1.0)
	if DisplayServer.get_name() != "headless":
		_apply_window()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if GameState.vsync else DisplayServer.VSYNC_DISABLED)
	EventBus.settings_changed.emit()

## The window options as last applied: any other option changing must not undo a
## window the player has dragged, resized or maximised since.
static var _window: Array = []

static func _apply_window() -> void:
	var mode := int(GraphicsOptions.get_value("display"))
	var monitor := int(GraphicsOptions.get_value("monitor"))
	var size: Vector2i = GraphicsOptions.get_value("window_size")
	var wanted := [mode, monitor, size]
	if wanted == _window:
		return
	# Test and capture scenes choose their own window.
	if SaveManager._launched_from_tests():
		monitor = -1
		size = Vector2i.ZERO
	var moved := monitor >= 0 and monitor < DisplayServer.get_screen_count() and monitor != DisplayServer.window_get_current_screen()
	if moved or mode == GraphicsOptions.Display.WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	if moved:
		DisplayServer.window_set_current_screen(monitor)
	if mode == GraphicsOptions.Display.WINDOWED:
		if size != Vector2i.ZERO:
			DisplayServer.window_set_size(size)
			var area := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
			DisplayServer.window_set_position(area.position + (area.size - size).max(Vector2i.ZERO) / 2)
	elif mode == GraphicsOptions.Display.EXCLUSIVE:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_window = wanted

## ---- Controls ------------------------------------------------------------

## Makes event the action's only binding. Another action already on that
## key loses it (gets the old key instead), so two actions never share one.
static func bind(action: String, event: InputEvent) -> void:
	var previous := current_event(action)
	for entry in REMAPPABLE:
		var other: String = entry[0]
		if other != action and InputMap.action_has_event(other, event) and previous:
			InputMap.action_erase_events(other)
			InputMap.action_add_event(other, previous)
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)

## Everything on the Controls tab.
static func reset_controls() -> void:
	GameState.mouse_sensitivity = DEFAULT_SENSITIVITY
	GameState.aim_sensitivity = 1.0
	GameState.scope_sensitivity = 1.0
	GameState.invert_look = false
	GameState.toggles = {}
	for entry in REMAPPABLE:
		InputMap.action_erase_events(entry[0])
		for event in default_events(entry[0]):
			InputMap.action_add_event(entry[0], event)

static func current_event(action: String) -> InputEvent:
	var events := InputMap.action_get_events(action)
	return events[0] if not events.is_empty() else null

static func default_events(action: String) -> Array:
	var setting: Variant = ProjectSettings.get_setting("input/" + action)
	return setting.get("events", []) if setting is Dictionary else []

static func _is_default(action: String, event: InputEvent) -> bool:
	var defaults := default_events(action)
	return defaults.size() == 1 and (defaults[0] as InputEvent).is_match(event)

## "E", "Left Mouse"... for prompts and the Controls tab.
static func key_name(action: String) -> String:
	return event_name(current_event(action))

static func event_name(event: InputEvent) -> String:
	if event is InputEventKey:
		var key := event as InputEventKey
		var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		if key.physical_keycode != KEY_NONE and DisplayServer.get_name() != "headless":
			code = DisplayServer.keyboard_get_keycode_from_physical(code)  # the label on this keyboard layout
		return OS.get_keycode_string(code)
	if event is InputEventMouseButton:
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT: return "Left Mouse"
			MOUSE_BUTTON_RIGHT: return "Right Mouse"
			MOUSE_BUTTON_MIDDLE: return "Middle Mouse"
			MOUSE_BUTTON_XBUTTON1: return "Mouse 4"
			MOUSE_BUTTON_XBUTTON2: return "Mouse 5"
			var other: return "Mouse %d" % other
	return "Unbound"

static func event_to_dict(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key := event as InputEventKey
		return {"type": "key", "physical": int(key.physical_keycode), "keycode": int(key.keycode)}
	if event is InputEventMouseButton:
		return {"type": "mouse", "button": int((event as InputEventMouseButton).button_index)}
	return {}

static func event_from_dict(d: Dictionary) -> InputEvent:
	match d.get("type", ""):
		"key":
			var key := InputEventKey.new()
			key.physical_keycode = int(d.get("physical", 0)) as Key
			key.keycode = int(d.get("keycode", 0)) as Key
			return key
		"mouse":
			var mouse := InputEventMouseButton.new()
			mouse.button_index = int(d.get("button", 1)) as MouseButton
			return mouse
	return null

## Rewrites a 3D "Press E ..." prompt for the current Interact key. The
## scene's original text is kept as the template, so later rebinds show too.
static func refresh_interact_prompt(label: Label3D) -> void:
	if not label.has_meta(&"prompt_template"):
		label.set_meta(&"prompt_template", label.text)
	label.text = String(label.get_meta(&"prompt_template")).replace("Press E", "Press " + key_name("interact"))
