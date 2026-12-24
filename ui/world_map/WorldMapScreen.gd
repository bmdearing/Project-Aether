class_name WorldMapScreen
extends CanvasLayer
## M in the Campaign world: the world as a 3D map (WorldMapView) with you on
## it, opening centred on you. Clicking land warps you there. _Overlay draws
## your marker and the hover readout over the 3D view. Joins "map_screen" so the pause menu's
## M key and tab open it. WorldMapNodeLayer draws the Connections nodes; in
## Dev mode the Map editor button (or F6) turns on editing them, and its
## Regions mode (WorldMapRegionLayer) paints and names regions. The Area
## levels button (or V) tints the map by each region's Area Level.

const OPEN_DIST := 700.0

var world_node: CampaignWorld
var _is_open := false
var _view: WorldMapView
var _overlay: _Overlay
var _status: Label
var _nodes: WorldMapNodeLayer
var _rifts: WorldMapRiftLayer
var _sites: WorldMapSiteLayer
var _regions: WorldMapRegionLayer
var _region_data: WorldRegions
var _country_data: WorldRegions
var _panel: NodeEditorPanel
var _edit_btn: Button
var _levels_btn: Button
var _info: NodeInfoPanel
var _tip: WorldMapTip
## The road bake running after a save, or -1.
var _bake := -1
var _bake_again := false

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
	dim.name = "DimBackground"
	dim.color = TerminalStyle.VEIL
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
	_regions = WorldMapRegionLayer.new()
	_regions.view = _view
	_regions.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["offset_top", "offset_bottom", "offset_left", "offset_right"]:
		_regions.set(side, _view.get(side))
	add_child(_regions)
	var rail := WorldMapRailLayer.new()
	rail.view = _view
	rail.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["offset_top", "offset_bottom", "offset_left", "offset_right"]:
		rail.set(side, _view.get(side))
	add_child(rail)
	_nodes = WorldMapNodeLayer.new()
	_nodes.view = _view
	_nodes.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["offset_top", "offset_bottom", "offset_left", "offset_right"]:
		_nodes.set(side, _view.get(side))
	add_child(_nodes)
	_rifts = WorldMapRiftLayer.new()
	_rifts.view = _view
	_rifts.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["offset_top", "offset_bottom", "offset_left", "offset_right"]:
		_rifts.set(side, _view.get(side))
	add_child(_rifts)
	_sites = WorldMapSiteLayer.new()
	_sites.view = _view
	_sites.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["offset_top", "offset_bottom", "offset_left", "offset_right"]:
		_sites.set(side, _view.get(side))
	add_child(_sites)
	_view.input_hook = func(event: InputEvent) -> bool:
		return _regions.handle_input(event) if _regions.active else (_sites.handle_input(event) or _rifts.handle_input(event) or _nodes.handle_input(event))
	_panel = NodeEditorPanel.new()
	_panel.layer = _nodes
	_panel.region_layer = _regions
	_panel.mode_changed.connect(set_mode)
	_regions.node_layer = _nodes
	_regions.territory_changed.connect(func() -> void: _panel.update_legend())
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
	_regions.brush_changed.connect(func() -> void: _panel.refresh(), CONNECT_DEFERRED)
	_info = NodeInfoPanel.new()
	_info.visible = false
	_info.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_info.offset_left = -400
	_info.offset_right = -40
	_info.offset_top = 100
	_info.closed.connect(_close_info)
	add_child(_info)
	_tip = WorldMapTip.new(world_node)
	_tip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tip.offset_top = 96
	add_child(_tip)
	_edit_btn = Button.new()
	_edit_btn.text = "Map editor  (F6)"
	_edit_btn.toggle_mode = true
	_edit_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_edit_btn.offset_left = -260
	_edit_btn.offset_right = -24
	_edit_btn.offset_top = -40
	_edit_btn.offset_bottom = -6
	_edit_btn.toggled.connect(set_editing)
	add_child(_edit_btn)
	_levels_btn = Button.new()
	_levels_btn.text = "Area levels  (V)"
	_levels_btn.toggle_mode = true
	_levels_btn.focus_mode = Control.FOCUS_NONE
	_levels_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_levels_btn.offset_left = 40
	_levels_btn.offset_right = 230
	_levels_btn.offset_top = 100
	_levels_btn.offset_bottom = 134
	_levels_btn.toggled.connect(func(on: bool) -> void: _regions.set_levels(on))
	add_child(_levels_btn)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", TerminalStyle.TEXT_DIM)
	_status.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_status.offset_top = -36
	_status.offset_left = 28
	add_child(_status)
	TerminalStyle.style_screen(self)

func is_open() -> bool:
	return _is_open

func open() -> void:
	_is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_view.build(world_node.world)
	_view.look_at_pixel(world_node.player_pixel(), OPEN_DIST)
	# Shares the place tracker's copies, so editor changes reach the banners.
	var places: WorldPlaceTracker = world_node.get("places")
	if _nodes.data == null:
		_nodes.data = places.nodes if places else WorldNodes.load_file()
		_nodes.roads = WorldRoads.load_file()
		_panel.data = _nodes.data
	if _region_data == null:
		var w := world_node.world
		_region_data = places.regions if places else WorldRegions.load_file(w.width, w.height)
		_country_data = places.countries if places else WorldRegions.load_countries(w.width, w.height)
		_panel.regions = _region_data
		_panel.countries = _country_data
		_regions.data = _region_data
		_regions.sync(true)
	_rifts.rifts = world_node.get("rifts")
	_sites.quest_sites = world_node.get("quest_sites")
	_tip.refresh()
	_edit_btn.visible = Dev.enabled
	if not Dev.enabled:
		set_editing(false)

func close() -> void:
	_close_info()
	if _nodes.editing and _dirty():
		save_nodes()
	_is_open = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		if _info.visible:
			_close_info()
		else:
			close()
		get_viewport().set_input_as_handled()
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_F6 and Dev.enabled:
		_edit_btn.button_pressed = not _nodes.editing
	elif key.physical_keycode == KEY_V and not key.ctrl_pressed:
		_levels_btn.button_pressed = not _levels_btn.button_pressed
	elif not _nodes.editing:
		return
	elif key.physical_keycode == KEY_DELETE and not _regions.active:
		_panel.delete_selected()
	elif key.physical_keycode == KEY_Z and key.ctrl_pressed and _regions.active:
		if _regions.data.undo():
			_regions.sync(true)
			_panel.refresh()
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

## The quest area kind the editor places next.
func site_kind() -> String:
	return QuestSiteKinds.KINDS[_sites.kind_name()].title

func editing() -> bool:
	return _nodes.editing

## Turns the Dev-mode node editor on or off. Turning it off saves.
func set_editing(on: bool) -> void:
	_close_info()
	if not on and _nodes.editing and _nodes.data != null and _dirty():
		save_nodes()
	if not on:
		set_mode("nodes")
	_nodes.editing = on
	_rifts.editing = on
	_sites.editing = on
	_panel.visible = on
	_edit_btn.set_pressed_no_signal(on)
	if not on:
		_nodes.select("")
	elif _panel.data != null:
		_panel.refresh()

## The editor's mode: "nodes", "regions" or "countries" (painting), or
## "factions" (territory view, nodes still editable).
func set_mode(mode: String) -> void:
	if _region_data == null:
		return
	_regions.nodes = _nodes.data
	var painted := _country_data if mode == "countries" else _region_data
	if _regions.data != painted:
		_regions.data = painted
		_regions.brush = 0
	_regions.set_active(mode == "regions" or mode == "countries")
	_regions.set_factions(mode == "factions")
	if _regions.active:
		_nodes.select("")
	if _panel.data != null:
		_panel.refresh()

func set_region_mode(on: bool) -> void:
	set_mode("regions" if on else "nodes")

func _dirty() -> bool:
	return _nodes.data.dirty or _region_data.dirty or _country_data.dirty

## Saves nodes, regions and countries. Each node takes the id of the region
## painted under it.
func save_nodes() -> void:
	var mpp := world_node.world.mpp
	for n in _nodes.data.nodes:
		var region := str(_region_data.region_at(WorldNodes.pixel_of(n, mpp)).get("id", ""))
		if n.region != region:
			n.region = region
			_nodes.data.dirty = true
	if _nodes.data.dirty or not FileAccess.file_exists(WorldNodes.PATH):
		var err := _nodes.data.save()
		if err != OK:
			push_warning("WorldMapScreen: couldn't save %s (%s)" % [WorldNodes.PATH, error_string(err)])
		_nodes.roads.update(_nodes.data, world_node.world)
		err = _nodes.roads.save()
		_bake_roads()
		if err != OK:
			push_warning("WorldMapScreen: couldn't save %s (%s)" % [WorldRoads.PATH, error_string(err)])
	for painted: WorldRegions in [_region_data, _country_data]:
		if painted.dirty:
			var err := painted.save()
			if err != OK:
				push_warning("WorldMapScreen: couldn't save %s (%s)" % [painted.json_path, error_string(err)])

## Lays the roads on the ground again on a worker thread (about ten seconds),
## then shows them on the map and in the world.
func _bake_roads() -> void:
	if _bake >= 0:
		_bake_again = true
		return
	var world := world_node.world
	var paths := WorldRoads.load_file()
	_bake = WorkerThreadPool.add_task(func() -> void:
		var net := WorldRoadNet.build(paths, world)
		net.save()
		_bake_done.call_deferred(net, WorldRoads.save_mask(world, net)))

func _bake_done(net: WorldRoadNet, mask: PackedByteArray) -> void:
	WorkerThreadPool.wait_for_task_completion(_bake)
	_bake = -1
	_view.set_road_mask(mask)
	_view.set_bridges(net)
	world_node.apply_road_net(net)
	if _bake_again:
		_bake_again = false
		_bake_roads()

func _exit_tree() -> void:
	if _bake >= 0:
		WorkerThreadPool.wait_for_task_completion(_bake)
		_bake = -1

func regions() -> WorldRegions:
	return _region_data

func countries() -> WorldRegions:
	return _country_data

func region_mode() -> bool:
	return _regions.active

func set_status(text: String) -> void:
	_status.text = text

func warp(pixel: Vector2) -> void:
	if not GameState.world_discovered.has(WorldGuide.TRAVELLED):
		GameState.world_discovered.append(WorldGuide.TRAVELLED)
	close()
	world_node.warp_to_pixel(pixel)

func view() -> WorldMapView:
	return _view

func _close_info() -> void:
	if _info == null or not _info.visible:
		return
	_info.visible = false
	if not _nodes.editing:
		_nodes.select("")

func _on_clicked(pixel: Vector2) -> void:
	if _nodes.editing:
		_nodes.select("")
		return
	# A click on a node opens its panel; the next click elsewhere closes it.
	var hit := _nodes.node_at(_nodes.get_local_mouse_position())
	if hit != "":
		_nodes.select(hit)
		var n := _nodes.data.node_by_id(hit)
		var region: Dictionary = _region_data.region_at(WorldNodes.pixel_of(n, world_node.world.mpp)) if _region_data else {}
		_info.show_node(n, str(region.get("name", "")))
		return
	if _info.visible:
		_close_info()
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
		if screen.region_mode():
			hint = "Drag paint  ·  Shift+drag erase  ·  Ctrl+click fill  ·  Alt+click pick  ·  Ctrl+Z undo  ·  Ctrl+S save  ·  Wheel zoom  ·  WASD pan  ·  right-drag turn"
		elif screen.editing():
			hint = "Ctrl+click place  ·  Alt+click add/remove rift  ·  Ctrl+Alt+click add/remove quest area (Ctrl+Alt+wheel: " + screen.site_kind() + ")  ·  Shift+click link  ·  Del delete  ·  Ctrl+Z undo  ·  Ctrl+S save  ·  " + hint
		if px == Vector2.INF or px.y < 0.0 or px.y >= world.height:
			screen.set_status(hint)
		else:
			var wp := world.from_pixel(px)
			var g := world.ground_at(wp.x, wp.z)
			# Secret land reads as sea here, like the painted map.
			var wet := world.water_at(wp.x, wp.z) - g > CampaignWorld.WADE_DEPTH or v.painted_water(px)
			var style := MapTileset.display_name_of(world.style_at(wp))
			var place := "Deep water" if wet else (style if style != "" else "Land")
			var region: Dictionary = screen.regions().region_at(px) if screen.regions() != null else {}
			if not region.is_empty() and str(region.name) != "":
				place = "%s   ·   %s" % [region.name, place]
			var country: Dictionary = screen.countries().region_at(px) if screen.countries() != null else {}
			if not country.is_empty() and str(country.name) != "":
				place = "%s   ·   %s" % [country.name, place]
			if not wet and screen.regions() != null:
				place += "   ·   Area Level %d" % screen.regions().level_at(px)
			screen.set_status("%s   ·   %d m   ·   %s      %s" % [
				place, 0 if wet and g > 0.0 else roundi(g),
				"" if screen.editing() else ("can't warp here" if wet else "click to warp here"), hint])
		AetherStyle.corner_frame(self, Rect2(Vector2.ZERO, size), TerminalStyle.BRASS_DIM, 0.08, 2.0)

	func _arrow(at: Vector2, fwd: Vector2) -> void:
		var side := Vector2(-fwd.y, fwd.x)
		var pts := PackedVector2Array([at + fwd * 13.0, at - fwd * 8.0 + side * 8.0, at - fwd * 3.0, at - fwd * 8.0 - side * 8.0])
		draw_colored_polygon(pts, Color.WHITE)
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0, 0, 0, 0.85), 2.0)
