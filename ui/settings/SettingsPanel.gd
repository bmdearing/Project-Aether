extends VBoxContainer
class_name SettingsPanel
## Options shared by the title screen and the pause menu, in five tabs:
## General (sliders and toggles), Graphics (GraphicsTab), Audio, Controls (mouse, hold or
## toggle, and bindings: click one, then press a
## key or mouse button; Esc cancels) and Nameplates. Changes apply and save
## immediately; Back emits back_pressed.

signal back_pressed

const WIDTH := 460.0
const CONTROLS_HEIGHT := 440.0

var _general: VBoxContainer
var _audio: VBoxContainer
## Where _add_slider and _add_toggle put their rows.
var _target: VBoxContainer
var _bind_buttons: Dictionary = {}  # action -> Button
## The action waiting for a new key, or "".
var _capturing: String = ""

func _ready() -> void:
	custom_minimum_size = Vector2(WIDTH, 0)
	add_theme_constant_override("separation", 10)
	alignment = BoxContainer.ALIGNMENT_CENTER

	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	add_child(title)

	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(WIDTH, 0)
	add_child(tabs)
	_general = VBoxContainer.new()
	_general.name = "General"
	_general.add_theme_constant_override("separation", 10)
	tabs.add_child(_general)
	var graphics := GraphicsTab.new(WIDTH, CONTROLS_HEIGHT)
	graphics.changed.connect(_commit)
	tabs.add_child(graphics)
	_audio = VBoxContainer.new()
	_audio.name = "Audio"
	_audio.add_theme_constant_override("separation", 10)
	tabs.add_child(_audio)
	tabs.add_child(_build_controls_tab())
	tabs.add_child(_build_nameplates_tab())

	var percent := func(v: float) -> String: return "%d%%" % int(round(v * 100.0))
	_target = _audio
	_add_slider("Master Volume", 0.0, 1.0, 0.01, GameState.master_volume,
		func(v: float): GameState.master_volume = v, percent)
	for entry in AudioManager.VOLUME_BUSES:
		var bus := String(entry[0])
		_add_slider(String(entry[1]), 0.0, 1.0, 0.01, float(GameState.bus_volumes.get(bus, 1.0)),
			func(v: float): GameState.bus_volumes[bus] = v, percent)
	_add_toggle("Mute When in Another Window", GameState.mute_unfocused, func(on: bool): GameState.mute_unfocused = on)

	_target = _general
	_add_slider("Field of View", 60.0, 110.0, 1.0, GameState.field_of_view,
		func(v: float): GameState.field_of_view = v, func(v: float): return "%d" % int(v))
	_add_toggle("Always Show Item Sockets", GameState.always_show_sockets, func(on: bool): GameState.always_show_sockets = on)
	_add_toggle("Hide Item Sockets", GameState.hide_sockets, func(on: bool): GameState.hide_sockets = on)
	_add_toggle("Pause When Switching to Another Window", GameState.pause_unfocused, func(on: bool): GameState.pause_unfocused = on)
	_add_toggle("Camera Bob and Sway", GameState.camera_motion, func(on: bool): GameState.camera_motion = on)
	_add_toggle("Reduce Hole Patterns (Pale maps)", GameState.reduce_hole_patterns, func(on: bool): GameState.reduce_hole_patterns = on)

	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(func():
		_capturing = ""
		back_pressed.emit())
	add_child(back)

func _build_controls_tab() -> Control:
	var tab := VBoxContainer.new()
	tab.name = "Controls"
	tab.add_theme_constant_override("separation", 8)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDTH, CONTROLS_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tab.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	var feel := VBoxContainer.new()
	list.add_child(feel)
	_build_feel(feel)
	for group in GameSettings.CONTROL_GROUPS:
		list.add_child(heading(group[0], list.get_child_count() > 0))
		for action: String in group[1]:
			_add_binding_row(list, action)
	var reset := Button.new()
	reset.text = "Reset to Defaults"
	reset.pressed.connect(func():
		_capturing = ""
		GameSettings.reset_controls()
		for child in feel.get_children():
			child.free()
		_build_feel(feel)
		_refresh_bindings()
		_commit())
	tab.add_child(reset)
	_refresh_bindings()
	return tab

## How the mouse turns the view, and which held keys a press switches instead.
func _build_feel(box: VBoxContainer) -> void:
	_target = box
	var percent := func(v: float) -> String: return "%d%%" % roundi(v * 100.0)
	box.add_child(heading("Mouse", false))
	_add_slider("Mouse Sensitivity", 0.001, 0.01, 0.0005, GameState.mouse_sensitivity,
		func(v: float): GameState.mouse_sensitivity = v, func(v: float): return "%.1f" % (v * 1000.0))
	_add_slider("Aiming Sensitivity", 0.2, 2.0, 0.05, GameState.aim_sensitivity,
		func(v: float): GameState.aim_sensitivity = v, percent)
	_add_slider("Scope Sensitivity", 0.2, 2.0, 0.05, GameState.scope_sensitivity,
		func(v: float): GameState.scope_sensitivity = v, percent)
	_add_toggle("Invert Vertical Look", GameState.invert_look, func(on: bool): GameState.invert_look = on)
	box.add_child(heading("Hold or Toggle", true))
	for option in GameSettings.TOGGLE_OPTIONS:
		var row := HBoxContainer.new()
		var label := Label.new()
		label.text = option[1]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var pick := OptionButton.new()
		pick.custom_minimum_size = Vector2(170, 0)
		pick.add_item("Hold")
		pick.add_item("Toggle")
		pick.select(1 if GameState.toggles.get(option[0], false) else 0)
		pick.item_selected.connect(func(i: int):
			GameState.toggles[option[0]] = i == 1
			_commit())
		row.add_child(pick)
		box.add_child(row)

## A section heading over a rule, with a gap above it unless it is the first.
static func heading(text: String, gap: bool) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	if gap:
		var spacer := Control.new()
		spacer.custom_minimum_size = Vector2(0, 8)
		box.add_child(spacer)
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", AetherStyle.serif())
	label.add_theme_font_size_override("font_size", 19)
	label.add_theme_color_override("font_color", AetherStyle.GOLD)
	box.add_child(label)
	var rule := ColorRect.new()
	rule.color = Color(AetherStyle.GOLD, 0.35)
	rule.custom_minimum_size = Vector2(0, 1)
	box.add_child(rule)
	return box

func _add_binding_row(list: VBoxContainer, action: String) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = GameSettings.label_of(action)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var button := Button.new()
	button.custom_minimum_size = Vector2(170, 0)
	button.pressed.connect(_start_capture.bind(action))
	row.add_child(button)
	list.add_child(row)
	_bind_buttons[action] = button

func _build_nameplates_tab() -> Control:
	var tab := VBoxContainer.new()
	tab.name = "Nameplates"
	tab.add_theme_constant_override("separation", 10)
	var note := Label.new()
	note.text = "Unhurt enemies show only their name; once hurt they show their health bar."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(WIDTH - 20.0, 0)
	note.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	tab.add_child(note)
	var rows := [
		["bar_when_unhurt", "Health Bar on Unhurt Enemies"],
		["name_when_hurt", "Keep Name Under the Health Bar"],
		["show_level", "Monster Level"],
		["show_life_text", "Life Numbers on the Bar"],
		["show_affixes", "Rare Monster Affixes"],
		["show_status_icons", "Status Icons"],
		["show_allies", "Ally Plates"],
		["show_all_nearby", "Plates on All Nearby Enemies (not just engaged or aimed at)"],
	]
	var boxes: Array[CheckBox] = []
	for row in rows:
		var key: String = row[0]
		var box := CheckBox.new()
		box.text = row[1]
		box.button_pressed = NameplateOptions.flag(key)
		box.toggled.connect(func(on: bool):
			GameState.nameplates[key] = on
			_commit())
		tab.add_child(box)
		boxes.append(box)
	var size_row := HBoxContainer.new()
	var size_label := Label.new()
	size_label.text = "Plate Size"
	size_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_row.add_child(size_label)
	var readout := Label.new()
	size_row.add_child(readout)
	tab.add_child(size_row)
	var slider := HSlider.new()
	slider.min_value = 0.6
	slider.max_value = 1.6
	slider.step = 0.05
	slider.value = float(NameplateOptions.get_value("scale"))
	readout.text = "%d%%" % roundi(slider.value * 100.0)
	slider.value_changed.connect(func(v: float):
		GameState.nameplates["scale"] = v
		readout.text = "%d%%" % roundi(v * 100.0)
		_commit())
	tab.add_child(slider)
	var reset := Button.new()
	reset.text = "Reset to Defaults"
	reset.pressed.connect(func():
		NameplateOptions.reset()
		for i in rows.size():
			boxes[i].set_pressed_no_signal(NameplateOptions.flag(rows[i][0]))
		slider.set_value_no_signal(float(NameplateOptions.get_value("scale")))
		readout.text = "%d%%" % roundi(slider.value * 100.0)
		_commit())
	tab.add_child(reset)
	return tab

func _start_capture(action: String) -> void:
	_capturing = action
	_refresh_bindings()
	_bind_buttons[action].text = "Press a key..."

func _refresh_bindings() -> void:
	for action in _bind_buttons:
		_bind_buttons[action].text = GameSettings.key_name(action)

## Takes the next key or mouse press as the new binding. The click that
## started capturing is a release by the time it arrives here, so it's skipped.
func _input(event: InputEvent) -> void:
	if _capturing == "" or not is_visible_in_tree():
		return
	var chosen: InputEvent = null
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			_capturing = ""
			_refresh_bindings()
			get_viewport().set_input_as_handled()
			return
		var key := InputEventKey.new()
		key.physical_keycode = (event as InputEventKey).physical_keycode
		chosen = key
	elif event is InputEventMouseButton and event.pressed:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = (event as InputEventMouseButton).button_index
		chosen = mouse
	if chosen == null:
		return
	get_viewport().set_input_as_handled()
	GameSettings.bind(_capturing, chosen)
	_capturing = ""
	_refresh_bindings()
	_commit()

func _add_slider(label_text: String, min_v: float, max_v: float, step: float, value: float, setter: Callable, fmt: Callable) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = label_text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var readout := Label.new()
	readout.text = fmt.call(value)
	row.add_child(readout)
	_target.add_child(row)
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step
	slider.value = value
	slider.value_changed.connect(func(v: float):
		setter.call(v)
		readout.text = fmt.call(v)
		_commit())
	_target.add_child(slider)

func _add_toggle(label_text: String, value: bool, setter: Callable) -> void:
	var box := CheckBox.new()
	box.text = label_text
	box.button_pressed = value
	box.toggled.connect(func(on: bool):
		setter.call(on)
		_commit())
	_target.add_child(box)

func _commit() -> void:
	GameSettings.apply()
	GameSettings.save()
