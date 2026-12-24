extends VBoxContainer
class_name GraphicsTab
## The Settings panel's Graphics tab: the window, the picture, and quality by
## preset or option by option (GraphicsOptions). Emits changed after each one.

signal changed

const Level := GraphicsOptions.Level
const AntiAliasing := GraphicsOptions.AntiAliasing
const Display := GraphicsOptions.Display
const FRAME_LIMITS := [0, 30, 60, 75, 90, 120, 144, 165, 240]
const WINDOW_SIZES := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3440, 1440), Vector2i(3840, 2160)]
const CHOICE_WIDTH := 210.0

var _list := VBoxContainer.new()
## Every row's "show the current value", for presets and resets.
var _refreshers: Array[Callable] = []

func _init(width: float, height: float) -> void:
	name = "Graphics"
	add_theme_constant_override("separation", 8)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(width, height)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 12)
	scroll.add_child(pad)
	_list.add_theme_constant_override("separation", 6)
	pad.add_child(_list)
	_build()
	var reset := Button.new()
	reset.text = "Reset to Defaults"
	reset.tooltip_text = "Picture and quality go back to High. The display mode, monitor and window size stay."
	reset.pressed.connect(func():
		GraphicsOptions.reset()
		GameState.vsync = true
		GameState.cel_shading = false
		_commit())
	add_child(reset)
	_refresh()

func _build() -> void:
	_list.add_child(SettingsPanel.heading("Display", false))
	_choice("Display Mode", "display", [["Windowed", Display.WINDOWED], ["Borderless Fullscreen", Display.BORDERLESS], ["Exclusive Fullscreen", Display.EXCLUSIVE]],
		"Borderless switches to other windows faster. Exclusive can run a little smoother.")
	var screens := DisplayServer.get_screen_count()
	if screens > 1:
		var monitors := [["Automatic", -1]]
		for i in screens:
			var size := DisplayServer.screen_get_size(i)
			monitors.append(["%d (%d x %d)" % [i + 1, size.x, size.y], i])
		_choice("Monitor", "monitor", monitors)
	var sizes := [["Automatic", Vector2i.ZERO]]
	var room := DisplayServer.screen_get_size() if screens > 0 else Vector2i.ZERO
	for size: Vector2i in WINDOW_SIZES:
		if (size.x <= room.x and size.y <= room.y) or size == GraphicsOptions.get_value("window_size"):
			sizes.append(["%d x %d" % [size.x, size.y], size])
	_choice("Window Size", "window_size", sizes, "Used in Windowed mode. In fullscreen, lower Render Scale instead.")
	_toggle("V-Sync", func() -> bool: return GameState.vsync, func(on: bool): GameState.vsync = on)
	_choice("Frame Rate Limit", "max_fps", FRAME_LIMITS.map(func(n: int) -> Array: return ["Unlimited" if n == 0 else "%d" % n, n]))
	_slider("Brightness", "brightness", 0.7, 1.5)

	_list.add_child(SettingsPanel.heading("Picture", true))
	_slider("Render Scale", "render_scale", 0.5, 1.5, "The resolution the world is drawn at. Lower runs much faster and looks softer; menus stay sharp.")
	_choice("Anti-Aliasing", "anti_aliasing", [["Off", AntiAliasing.OFF], ["FXAA (fastest)", AntiAliasing.FXAA], ["SMAA", AntiAliasing.SMAA],
		["MSAA 2x", AntiAliasing.MSAA_2X], ["MSAA 4x (slowest)", AntiAliasing.MSAA_4X]], "Smooths jagged edges.")
	_toggle("Cel Shading", func() -> bool: return GameState.cel_shading, func(on: bool): GameState.cel_shading = on)

	_list.add_child(SettingsPanel.heading("Quality", true))
	_preset_row()
	_levels("Shadows", "shadows", [Level.LOW, Level.MEDIUM, Level.HIGH, Level.ULTRA])
	_levels("Grass", "grass", [Level.OFF, Level.LOW, Level.MEDIUM, Level.HIGH], "Open world only.")
	_levels("View Distance", "view_distance", [Level.LOW, Level.MEDIUM, Level.HIGH], "How far off the open world draws trees, rocks and undergrowth.")
	_levels("Ambient Occlusion", "ambient_occlusion", [Level.OFF, Level.LOW, Level.HIGH, Level.ULTRA], "Soft shading in corners and where things touch.")
	_levels("Water Reflections", "reflections", [Level.OFF, Level.LOW, Level.HIGH, Level.ULTRA], "Open world only.")
	_levels("Volumetric Fog", "volumetric_fog", [Level.OFF, Level.LOW, Level.HIGH, Level.ULTRA], "Haze that catches the light in Figments and dungeons.")
	_toggle("Bloom", func() -> bool: return GraphicsOptions.get_value("bloom"), func(on: bool): GameState.graphics["bloom"] = on)

func _preset_row() -> void:
	var button := _option_row("Preset", "Sets every option below.")
	for i in GraphicsOptions.PRESETS.size():
		button.add_item(GraphicsOptions.PRESETS[i][0], i)
	var custom := GraphicsOptions.PRESETS.size()
	button.add_item("Custom", custom)
	button.set_item_disabled(custom, true)
	button.item_selected.connect(func(i: int):
		GraphicsOptions.use_preset(i)
		_commit())
	_refreshers.append(func():
		var now := GraphicsOptions.current_preset()
		button.select(now if now >= 0 else custom))

func _levels(label: String, key: String, levels: Array, tip := "") -> void:
	_choice(label, key, levels.map(func(l: int) -> Array: return [GraphicsOptions.LEVEL_NAMES[l], l]), tip)

## A row picking one of `choices` ([text, value]).
func _choice(label: String, key: String, choices: Array, tip := "") -> void:
	var button := _option_row(label, tip)
	for c: Array in choices:
		button.add_item(c[0])
	button.item_selected.connect(func(i: int):
		GameState.graphics[key] = choices[i][1]
		_commit())
	_refreshers.append(func():
		var now: Variant = GraphicsOptions.get_value(key)
		button.select(maxi(choices.find_custom(func(c: Array) -> bool: return c[1] == now), 0)))

func _option_row(label: String, tip: String) -> OptionButton:
	var row := _row(label, tip)
	var button := OptionButton.new()
	button.custom_minimum_size = Vector2(CHOICE_WIDTH, 0)
	button.tooltip_text = tip
	row.add_child(button)
	return button

func _row(label: String, tip: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var text := Label.new()
	text.text = label
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.tooltip_text = tip
	text.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(text)
	_list.add_child(row)
	return row

func _slider(label: String, key: String, least: float, most: float, tip := "") -> void:
	var row := _row(label, tip)
	var readout := Label.new()
	row.add_child(readout)
	var slider := HSlider.new()
	slider.min_value = least
	slider.max_value = most
	slider.step = 0.05
	slider.tooltip_text = tip
	slider.value_changed.connect(func(v: float):
		GameState.graphics[key] = v
		_commit())
	_list.add_child(slider)
	_refreshers.append(func():
		var now := float(GraphicsOptions.get_value(key))
		slider.set_value_no_signal(now)
		readout.text = "%d%%" % roundi(now * 100.0))

func _toggle(label: String, getter: Callable, setter: Callable) -> void:
	var box := CheckBox.new()
	box.text = label
	box.toggled.connect(func(on: bool):
		setter.call(on)
		_commit())
	_list.add_child(box)
	_refreshers.append(func(): box.set_pressed_no_signal(getter.call()))

func _refresh() -> void:
	for r in _refreshers:
		r.call()

func _commit() -> void:
	_refresh()
	changed.emit()
