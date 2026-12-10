class_name WorldMapScreen
extends CanvasLayer
## M in the Campaign world: the whole world map (data/world/map.png) with you
## on it. It opens fitted to the panel and centred on the map; wheel zooms,
## drag pans within the map, clicking land warps you there. Joins "map_screen" so the pause menu's M key and tab open it.

const MAP_TEX := "res://data/world/map.png"
const MAX_ZOOM := 8.0

var world_node: CampaignWorld
var _is_open := false
var _view: _MapView
var _status: Label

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
	_view = _MapView.new()
	_view.screen = self
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.offset_top = 84
	_view.offset_bottom = -44
	_view.offset_left = 24
	_view.offset_right = -24
	_view.clip_contents = true
	add_child(_view)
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
	_view.fit.call_deferred()

func close() -> void:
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

func set_status(text: String) -> void:
	_status.text = text

func warp(pixel: Vector2) -> void:
	close()
	world_node.warp_to_pixel(pixel)


## The map picture, zoomed and panned. Positions are in world map pixels.
class _MapView extends Control:
	var screen: WorldMapScreen
	var tex: Texture2D
	var zoom := 1.0
	var origin := Vector2.ZERO        ## screen position of world pixel (0, 0)
	var _dragging := false
	var _drag_moved := 0.0

	func _ready() -> void:
		tex = load(WorldMapScreen.MAP_TEX)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _world() -> WorldData:
		return screen.world_node.world

	## Screen pixels per world map pixel.
	func _scale() -> float:
		return zoom * float(tex.get_width()) / _world().width if tex else zoom

	## The whole map in the panel, centred.
	func fit() -> void:
		if tex == null:
			return
		zoom = 0.0
		_clamp()
		queue_redraw()

	## The map stays in view: centred on an axis where it is smaller than the
	## panel, otherwise no empty band at either edge. Never smaller than fitted.
	func _clamp() -> void:
		var fit_zoom := minf(size.x / float(tex.get_width()), size.y / float(tex.get_height()))
		zoom = clampf(zoom, fit_zoom, WorldMapScreen.MAX_ZOOM)
		var dims := Vector2(_world().width, _world().height) * _scale()
		for axis in 2:
			if dims[axis] <= size[axis]:
				origin[axis] = (size[axis] - dims[axis]) * 0.5
			else:
				origin[axis] = clampf(origin[axis], size[axis] - dims[axis], 0.0)

	func _process(_delta: float) -> void:
		if is_visible_in_tree():
			queue_redraw()

	func _draw() -> void:
		if tex == null or _world() == null:
			return
		var s := _scale()
		var w := _world().width * s
		var h := _world().height * s
		draw_texture_rect(tex, Rect2(origin, Vector2(w, h)), false)
		# You: an arrow along your facing.
		_arrow(origin + screen.world_node.player_pixel() * s, screen.world_node.player_yaw())
		var px := _pixel_at(get_local_mouse_position())
		var world := _world()
		if Rect2(Vector2.ZERO, Vector2(world.width, world.height)).has_point(px) and Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position()):
			var wp := world.from_pixel(px)
			var g := world.ground_at(wp.x, wp.z)
			var wet := world.water_at(wp.x, wp.z) - g > CampaignWorld.WADE_DEPTH
			var style := MapTileset.display_name_of(world.style_at(wp))
			screen.set_status("%s   ·   %d m   ·   %s      Wheel zoom  ·  drag pan  ·  Esc close" % [
				"Deep water" if wet else (style if style != "" else "Land"), roundi(g),
				"can't warp here" if wet else "click to warp here"])
		AetherStyle.corner_frame(self, Rect2(Vector2.ZERO, size), AetherStyle.GOLD_DIM, 0.08, 2.0)

	func _arrow(at: Vector2, yaw: float) -> void:
		var fwd := Vector2(-sin(yaw), -cos(yaw))
		var side := Vector2(-fwd.y, fwd.x)
		var pts := PackedVector2Array([at + fwd * 11.0, at - fwd * 7.0 + side * 7.0, at - fwd * 3.0, at - fwd * 7.0 - side * 7.0])
		draw_colored_polygon(pts, Color.WHITE)
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0, 0, 0, 0.8), 1.5)

	func _pixel_at(local: Vector2) -> Vector2:
		return (local - origin) / _scale()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				if mb.pressed:
					var f := 1.2 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2
					var nz := clampf(zoom * f, 0.01, WorldMapScreen.MAX_ZOOM)
					origin = mb.position - (mb.position - origin) * (nz / zoom)
					zoom = nz
					_clamp()
					accept_event()
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_dragging = true
					_drag_moved = 0.0
				else:
					_dragging = false
					if _drag_moved < 6.0:
						_click(mb.position)
				accept_event()
		elif event is InputEventMouseMotion and _dragging:
			var mm := event as InputEventMouseMotion
			origin += mm.relative
			_clamp()
			_drag_moved += mm.relative.length()
			accept_event()

	func _click(local: Vector2) -> void:
		var px := _pixel_at(local)
		if px.y < 0 or px.y >= _world().height or px.x < 0 or px.x >= _world().width:
			return
		var wp := _world().from_pixel(px)
		if _world().water_at(wp.x, wp.z) - _world().ground_at(wp.x, wp.z) > CampaignWorld.WADE_DEPTH:
			return
		screen.warp(px)
