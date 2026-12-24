class_name DeparturesScreen
extends CanvasLayer
## The board at a rail station's ticket window: every stop on the line in
## order, with how far it is, the Area Level there and the fare. Picking one
## pays and boards (WorldRail.board).

var _rail: WorldRail
var _is_open := false
var _title: Label
var _coin: Label
var _note: Label
var _rows: VBoxContainer

static func open_for(tree: SceneTree, rail: WorldRail, stop: WorldRail.Stop) -> DeparturesScreen:
	var screen := tree.get_first_node_in_group("departures_screen") as DeparturesScreen
	if screen == null:
		screen = DeparturesScreen.new()
		rail.add_child(screen)
	screen._show(rail, stop)
	return screen

func _ready() -> void:
	layer = AetherStyle.SCREEN_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("departures_screen")
	add_to_group("blocking_menu")
	var dim := ColorRect.new()
	dim.color = Color(TerminalStyle.VEIL, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(720, 0)
	box.add_theme_constant_override("separation", 8)
	centre.add_child(box)
	_title = Label.new()
	box.add_child(_title)
	_coin = _label("", TerminalStyle.TEXT_DIM, 16)
	box.add_child(_coin)
	box.add_child(HSeparator.new())
	var head := _row(["STOP", "DISTANCE", "AREA LEVEL", "FARE"], TerminalStyle.TEXT_DIM, 14)
	head.add_child(_cell("", 110))
	box.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 460)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)
	_note = _label("", TerminalStyle.AMBER, 16)
	box.add_child(_note)
	var leave := Button.new()
	leave.text = "Close"
	leave.pressed.connect(close)
	box.add_child(leave)
	TerminalStyle.style_screen(self)
	TerminalStyle.title_label(_title, 26)
	TerminalStyle.wrap(box, 24)

func is_open() -> bool:
	return _is_open

func _show(rail: WorldRail, stop: WorldRail.Stop) -> void:
	_rail = rail
	_is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_title.text = "%s   ·   %s" % [str(stop.line.stations[stop.index].name), stop.line.name]
	_coin.text = "You have %s" % Coin.format(GameState.coin)
	_note.text = ""
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var here := false
	for d in rail.departures(stop):
		if not here and (d.stop as WorldRail.Stop).index > stop.index:
			here = true
			_rows.add_child(_label("—   you are here   —", TerminalStyle.AMBER, 15))
		var row := _row([d.name, "%.0f km" % (d.metres / 1000.0), str(d.level), Coin.format(d.fare)], TerminalStyle.TEXT, 18)
		var go := Button.new()
		go.text = "Board"
		go.custom_minimum_size = Vector2(110, 0)
		go.tooltip_text = rail.refusal(d.stop)
		go.disabled = go.tooltip_text != ""
		go.pressed.connect(_board.bind(d.stop))
		row.add_child(go)
		_rows.add_child(row)
	if not here:
		_rows.add_child(_label("—   you are here   —", TerminalStyle.AMBER, 15))

func _board(to: WorldRail.Stop) -> void:
	var why := _rail.refusal(to)
	if why != "":
		_note.text = why
		return
	close()
	_rail.board(to)

func close() -> void:
	_is_open = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if _is_open and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		close()
		get_viewport().set_input_as_handled()

static func _row(texts: Array, color: Color, size_px: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	for i in texts.size():
		var l := _cell(str(texts[i]), [0, 110, 120, 110][i])
		l.add_theme_color_override("font_color", color)
		l.add_theme_font_size_override("font_size", size_px)
		if i == 0:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
	return row

static func _cell(text: String, width: float) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(width, 0)
	return l

static func _label(text: String, color: Color, size_px: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", size_px)
	return l
