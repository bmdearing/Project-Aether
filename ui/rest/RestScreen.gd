class_name RestScreen
extends CanvasLayer
## Pick an hour to wait or sleep until (WorldRest).

var _rest: WorldRest
var _bed := false
var _cost := 0
var _is_open := false
var _title: Label
var _now: Label
var _about: Label
var _rows: VBoxContainer

static func open_for(rest: WorldRest, bed: bool, cost: int) -> RestScreen:
	var screen := rest.get_tree().get_first_node_in_group("rest_screen") as RestScreen
	if screen == null:
		screen = RestScreen.new()
		rest.add_child(screen)
	screen._show(rest, bed, cost)
	return screen

func _ready() -> void:
	layer = AetherStyle.SCREEN_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("rest_screen")
	add_to_group("blocking_menu")
	var dim := ColorRect.new()
	dim.color = Color(TerminalStyle.VEIL, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(420, 0)
	box.add_theme_constant_override("separation", 8)
	centre.add_child(box)
	_title = Label.new()
	box.add_child(_title)
	_now = _label(TerminalStyle.AMBER, 18)
	box.add_child(_now)
	_about = _label(TerminalStyle.TEXT_DIM, 16)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_about)
	box.add_child(HSeparator.new())
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	box.add_child(_rows)
	var leave := Button.new()
	leave.text = "Close"
	leave.pressed.connect(close)
	box.add_child(leave)
	TerminalStyle.style_screen(self)
	TerminalStyle.title_label(_title, 26)
	TerminalStyle.wrap(box, 24)

func is_open() -> bool:
	return _is_open

func _show(rest: WorldRest, bed: bool, cost: int) -> void:
	_rest = rest
	_bed = bed
	_cost = cost
	_is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_title.text = "Sleep until" if bed else "Wait until"
	_now.text = "Day %d   ·   %s" % [GameState.world_day, rest.clock_text()]
	_about.text = "Passes the time and nothing else."
	if bed:
		_about.text = "Restores Life and Mana. Shops restock.\nRested: %s for %d minutes.\nA bed costs %s; you have %s." % [
			Consumables.def_of(&"rested")["text"], roundi(WorldRest.RESTED_SECONDS / 60.0), Coin.format(cost), Coin.format(GameState.coin)]
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	for hour: Array in WorldRest.HOURS:
		var b := Button.new()
		b.text = "%s   ·   %s   ·   in %d h" % [hour[0], WorldRest.text_of(hour[1]), maxi(roundi(rest.span_to(hour[1]) * 24.0), 1)]
		b.disabled = bed and GameState.coin < cost
		b.pressed.connect(pick.bind(hour[1]))
		_rows.add_child(b)

func pick(time: float) -> void:
	close()
	if _bed:
		_rest.sleep_until(time, _cost)
	else:
		_rest.wait_until(time)

func close() -> void:
	_is_open = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if _is_open and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("wait_time")):
		close()
		get_viewport().set_input_as_handled()

static func _label(color: Color, size_px: int) -> Label:
	var l := Label.new()
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", size_px)
	return l
