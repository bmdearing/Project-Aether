class_name WorldMapScreen
extends CanvasLayer
## M in the Campaign world: the world as a 3D map (WorldMapView) with you on
## it, opening centred on you. Clicking land warps you there. _Overlay draws
## your marker and the hover readout over the 3D view. Joins "map_screen" so the pause menu's
## M key and tab open it. WorldMapNodeLayer draws the Connections nodes; in
## Dev mode the Node editor button (or F6) turns on placing and editing them.

const OPEN_DIST := 700.0

var world_node: CampaignWorld
var _is_open := false
var _view: WorldMapView
var _overlay: _Overlay
var _status: Label
var _nodes: WorldMapNodeLayer
var _panel: NodeEditorPanel
var _edit_btn: Button

func _init(owner_world: CampaignWorld) -> void:
	world_node = owner_world
	name = "WorldMapScreen"

func _ready() -> void:
	layer = AetherStyle.SCREEN_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group("map_screen")
	add_to_group("blocking_menu")
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.025, 0.04, 0.92)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_view = WorldMapView.new()
	_view.clicked.connect(_on_clicked)
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.offset_top = 84
	_view.offset_bottom = -44
	_view.offset_left = 24
	_view.offset_right = -24
	_view.clip_contents = true
	add_child(_view)
	_overlay = _Overlay.new()
	_overlay.screen = self
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["offset_top", "offset_bottom", "offset_left", "offset_right"]:
		_overlay.set(side, _view.get(side))
	add_child(_overlay)
	_nodes = WorldMapNodeLayer.new()
	_nodes.view = _view
	_nodes.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["offset_top", "offset_bottom", "offset_left", "offset_right"]:
		_nodes.set(side, _view.get(side))
	add_child(_nodes)
	_view.input_hook = _nodes.handle_input
	_panel = NodeEditorPanel.new()
	_panel.layer = _nodes
	_panel.visible = false
	_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_panel.offset_left = -420
	_panel.offset_right = -32
	_panel.offset_top = 92
	_panel.offset_bottom = -52
	_panel.save_requested.connect(save_nodes)
	add_child(_panel)
	_nodes.selection_changed.connect(func(_id: String) -> void: _panel.refresh(), CONNECT_DEFERRED)
	_nodes.data_changed.connect(func() -> void: _panel.refresh(), CONNECT_DEFERRED)
	_edit_btn = Button.new()
	_edit_btn.text = "Node editor  (F6)"
	_edit_btn.toggle_mode = true
	_edit_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_edit_btn.offset_left = -260
	_edit_btn.offset_right = -24
	_edit_btn.offset_top = -40
	_edit_btn.offset_bottom = -6
	_edit_btn.toggled.connect(set_editing)
	add_child(_edit_btn)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", AetherStyle.TEXT_DIM)
	_status.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_status.offset_top = -36
	_status.offset_left = 28
	add_child(_status)

func is_open() -> bool:
	return _is_open

func open() -> void:
	_is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_view.build(world_node.world)
	_view.look_at_pixel(world_node.player_pixel(), OPEN_DIST)
	if _nodes.data == null:
		_nodes.data = WorldNodes.load_file()
		_panel.data = _nodes.data
	_edit_btn.visible = Dev.enabled
	if not Dev.enabled:
		set_editing(false)

func close() -> void:
	if _nodes.editing and _nodes.data.dirty:
		save_nodes()
	_is_open = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_F6 and Dev.enabled:
		_edit_btn.button_pressed = not _nodes.editing
	elif not _nodes.editing:
		return
	elif key.physical_keycode == KEY_DELETE:
		_panel.delete_selected()
	elif key.physical_keycode == KEY_Z and key.ctrl_pressed:
		if _nodes.data.undo():
			if _nodes.data.find(_nodes.selected) < 0:
				_nodes.select("")
			_panel.refresh()
	elif key.physical_keycode == KEY_S and key.ctrl_pressed:
		save_nodes()
	else:
		return
	get_viewport().set_input_as_handled()

func editing() -> bool:
	return _nodes.editing

## Turns the Dev-mode node editor on or off. Turning it off saves.
func set_editing(on: bool) -> void:
	if not on and _nodes.editing and _nodes.data != null and _nodes.data.dirty:
		save_nodes()
	_nodes.editing = on
	_panel.visible = on
	_edit_btn.set_pressed_no_signal(on)
	if not on:
		_nodes.select("")
	elif _panel.data != null:
		_panel.refresh()

func save_nodes() -> void:
	var err := _nodes.data.save()
	if err != OK:
		push_warning("WorldMapScreen: couldn't save %s (%s)" % [WorldNodes.PATH, error_string(err)])

func set_status(text: String) -> void:
	_status.text = text

func warp(pixel: Vector2) -> void:
	close()
	world_node.warp_to_pixel(pixel)

func view() -> WorldMapView:
	return _view

func _on_clicked(pixel: Vector2) -> void:
	if _nodes.editing:
		_nodes.select("")
		return
	var world := world_node.world
	var wp := world.from_pixel(pixel)
	if world.water_at(wp.x, wp.z) - world.ground_at(wp.x, wp.z) > CampaignWorld.WADE_DEPTH or _view.painted_water(pixel):
		return
	warp(pixel)


## Drawn over the 3D map: you, and the hover readout in the status line.
class _Overlay extends Control:
	var screen: WorldMapScreen

	func _process(_delta: float) -> void:
		if is_visible_in_tree():
			queue_redraw()

	func _draw() -> void:
		var v := screen.view()
		if v.camera == null:
			return
		var me := screen.world_node.player_pixel()
		var at := v.screen_of(me)
		if at != Vector2.INF:
			var yaw := screen.world_node.player_yaw()
			var ahead := v.screen_of(me + Vector2(-sin(yaw), -cos(yaw)) * 6.0)
			var fwd := (ahead - at).normalized() if ahead != Vector2.INF and ahead != at else Vector2.UP
			_arrow(at, fwd)
		var mouse := get_local_mouse_position()
		var world := screen.world_node.world
		var px := v.pick(mouse) if Rect2(Vector2.ZERO, size).has_point(mouse) else Vector2.INF
		var hint := "Wheel zoom  ·  drag / WASD pan  ·  right-drag turn  ·  Esc close"
		if screen.editing():
			hint = "Ctrl+click place  ·  Shift+click link  ·  Del delete  ·  Ctrl+Z undo  ·  Ctrl+S save  ·  " + hint
		if px == Vector2.INF or px.y < 0.0 or px.y >= world.height:
			screen.set_status(hint)
		else:
			var wp := world.from_pixel(px)
			var g := world.ground_at(wp.x, wp.z)
			# Secret land reads as sea here, like the painted map.
			var wet := world.water_at(wp.x, wp.z) - g > CampaignWorld.WADE_DEPTH or v.painted_water(px)
			var style := MapTileset.display_name_of(world.style_at(wp))
			screen.set_status("%s   ·   %d m   ·   %s      %s" % [
				"Deep water" if wet else (style if style != "" else "Land"), 0 if wet and g > 0.0 else roundi(g),
				"" if screen.editing() else ("can't warp here" if wet else "click to warp here"), hint])
		AetherStyle.corner_frame(self, Rect2(Vector2.ZERO, size), AetherStyle.GOLD_DIM, 0.08, 2.0)

	func _arrow(at: Vector2, fwd: Vector2) -> void:
		var side := Vector2(-fwd.y, fwd.x)
		var pts := PackedVector2Array([at + fwd * 13.0, at - fwd * 8.0 + side * 8.0, at - fwd * 3.0, at - fwd * 8.0 - side * 8.0])
		draw_colored_polygon(pts, Color.WHITE)
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0, 0, 0, 0.85), 2.0)
