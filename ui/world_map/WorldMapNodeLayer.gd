class_name WorldMapNodeLayer
extends Control
## Drawn over the World Map's 3D view: Connections nodes (WorldNodes) and
## their links, following the terrain. With `editing` on (Dev mode), it also
## takes the mouse through WorldMapView.input_hook:
##   click a node to select it, drag to move it,
##   Ctrl+click land to place a new node,
##   Shift+click another node to link or unlink it with the selected one.
## Delete removes the selected node, Ctrl+Z undoes, Ctrl+S saves.

signal selection_changed(id: String)
signal data_changed

const HIT_RADIUS := 20.0
## Zoom (camera distance) under which each kind of node shows its name.
const LABEL_DIST := {"capital": 4500.0, "city": 3000.0, "town": 1300.0, "village": 800.0, "camp": 600.0, "other": 600.0}
const LINK_STEPS := 24
const SEA_COLOR := Color(0.45, 0.75, 1.0)
const ROADS_SHADER := preload("res://shaders/world_map_roads.gdshader")
const LAND_COLOR := Color(0.86, 0.71, 0.42)

var view: WorldMapView
var data: WorldNodes:
	set(v):
		data = v
		_mesh_stale = true
var roads: WorldRoads:
	set(v):
		roads = v
		_mesh_stale = true
var editing := false:
	set(v):
		editing = v
		_mesh_stale = true
var selected := ""
## What the next Ctrl+click places: "settlement:village", "holding:mine", "outpost", "landmark".
var new_type := "settlement:village"

var _screen_pos := {}
## Sea lanes as one mesh in the 3D view. The editor draws them here instead, as they change.
var _mesh: MeshInstance3D
var _mesh_stale := true
var _drag_id := ""
var _drag_started := false
var _press_at := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()

## A node is being dragged right now.
func dragging() -> bool:
	return _drag_id != "" and _drag_started

func select(id: String) -> void:
	if id == selected:
		return
	selected = id
	selection_changed.emit(id)

# --- Drawing ---------------------------------------------------------------

func _draw() -> void:
	_screen_pos.clear()
	if view == null or view.camera == null or data == null:
		return
	var mpp := view.world.mpp
	var by_id := {}
	for n in data.nodes:
		by_id[n.id] = n
	if _mesh_stale:
		_build_mesh(by_id)
	for l in data.links:
		var lit: bool = selected != "" and (l.a == selected or l.b == selected)
		if not editing and not lit:
			continue
		var a: Dictionary = by_id.get(l.a, {})
		var b: Dictionary = by_id.get(l.b, {})
		if a.is_empty() or b.is_empty():
			continue
		_draw_link(_link_points(l, a, b), l.sea, lit)
	for n in data.nodes:
		var at := view.screen_of(WorldNodes.pixel_of(n, mpp))
		if at == Vector2.INF or not Rect2(Vector2(-40, -40), size + Vector2(80, 80)).has_point(at):
			continue
		_screen_pos[n.id] = at
	for n in data.nodes:
		if _screen_pos.has(n.id) and n.id != selected:
			_draw_node(n, _screen_pos[n.id], false)
	if _screen_pos.has(selected):
		_draw_node(data.node_by_id(selected), _screen_pos[selected], true)

## The link's points in map pixels: its road or sea lane, or a straight line the
## short way across the east-west seam while none is laid.
func _link_points(l: Dictionary, a: Dictionary, b: Dictionary) -> PackedVector2Array:
	var pts := roads.path_of(l, a, b) if roads != null else PackedVector2Array()
	if pts.size() > 1:
		return pts
	pts = PackedVector2Array()
	var w := float(view.world.width)
	var pa := WorldNodes.pixel_of(a, view.world.mpp)
	var pb := WorldNodes.pixel_of(b, view.world.mpp)
	pb.x += roundf((pa.x - pb.x) / w) * w
	for i in LINK_STEPS + 1:
		pts.append(pa.lerp(pb, float(i) / LINK_STEPS))
	return pts

func _draw_link(path: PackedVector2Array, sea: bool, lit: bool) -> void:
	var w := float(view.world.width)
	var shift := roundf((view.camera.position.x - view.to_map(path[0]).x) / w) * w
	var pts := PackedVector2Array()
	for px in path:
		var p := view.to_map(px)
		p.x += shift
		p.y += 0.6
		if view.camera.is_position_behind(p):
			_flush(pts, sea, lit)
			pts = PackedVector2Array()
			continue
		pts.append(view.camera.unproject_position(p))
	_flush(pts, sea, lit)

## Sea lanes, and links with no road yet, as ribbons in one mesh, drawn by the GPU (world_map_roads.gdshader).
func _build_mesh(by_id: Dictionary) -> void:
	_mesh_stale = false
	if _mesh == null:
		_mesh = MeshInstance3D.new()
		_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = ROADS_SHADER
		mat.set_shader_parameter("map_width", float(view.world.width))
		_mesh.material_override = mat
		var far := view.world.width * 4.0
		_mesh.custom_aabb = AABB(Vector3(-far, -500, -far), Vector3(far * 2.0, 1500, far * 2.0))
		view.add_overlay(_mesh)
	_mesh.visible = not editing
	if editing:
		return
	var verts := PackedVector3Array()
	var dirs := PackedVector3Array()
	var uvs := PackedVector2Array()
	var mids := PackedVector2Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for l in data.links:
		var a: Dictionary = by_id.get(l.a, {})
		var b: Dictionary = by_id.get(l.b, {})
		if a.is_empty() or b.is_empty():
			continue
		# Laid roads are painted into the ground (WorldMapView.set_road_mask).
		if not l.sea and roads != null and roads.path_of(l, a, b).size() > 1:
			continue
		var at := PackedVector3Array()
		for px in _link_points(l, a, b):
			at.append(view.to_map(px) + Vector3(0, 0.6, 0))
		var color := (SEA_COLOR if l.sea else LAND_COLOR).srgb_to_linear()
		color.a = 0.0 if l.sea else 1.0
		var mid := Vector2((at[0].x + at[at.size() - 1].x) * 0.5, 0)
		var along := 0.0
		for i in at.size():
			if i > 0:
				along += at[i].distance_to(at[i - 1])
				var v := verts.size()
				index.append_array([v - 2, v - 1, v, v - 1, v + 1, v])
			var dir := (at[mini(i + 1, at.size() - 1)] - at[maxi(i - 1, 0)]).normalized()
			for side in [-1.0, 1.0]:
				verts.append(at[i])
				dirs.append(dir)
				uvs.append(Vector2(side, along))
				mids.append(mid)
				colors.append(color)
	if verts.is_empty():
		_mesh.mesh = null
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = dirs
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = mids
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mesh.mesh = mesh

func _flush(pts: PackedVector2Array, sea: bool, lit: bool) -> void:
	if pts.size() < 2:
		return
	var c := SEA_COLOR if sea else LAND_COLOR
	c.a = 0.95 if lit else 0.6
	var width := 3.0 if lit else 2.0
	draw_polyline(pts, Color(0, 0, 0, 0.5), width + 2.0, true)
	if sea:
		for i in pts.size() - 1:
			if i % 2 == 0:
				draw_line(pts[i], pts[i + 1], c, width, true)
	else:
		draw_polyline(pts, c, width, true)

func _draw_node(n: Dictionary, at: Vector2, is_selected: bool) -> void:
	NodeSymbols.draw(self, n, at, 1.0, is_selected)
	var r := NodeSymbols.radius(n)
	var label_key: String = n.size if n.type == "settlement" else "other"
	if is_selected or view.dist < float(LABEL_DIST.get(label_key, 600.0)):
		var label: String = n.name if n.name != "" else n.id
		var serif := AetherStyle.serif()
		var wpx := AetherStyle.text_width(serif, label, 15)
		AetherStyle.text_outlined(self, serif, at + Vector2(-wpx * 0.5, r + 22.0), label, 15, AetherStyle.GOLD_BRIGHT if is_selected else AetherStyle.TEXT)

# --- Editing ---------------------------------------------------------------

func node_at(local: Vector2) -> String:
	var best := ""
	var best_d := HIT_RADIUS
	for id in _screen_pos:
		var d: float = (_screen_pos[id] as Vector2).distance_to(local)
		if d < best_d:
			best_d = d
			best = id
	return best

## WorldMapView.input_hook: true when the editor used the event.
func handle_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		get_viewport().gui_release_focus()
	if not editing or data == null:
		return false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return false
		if not mb.pressed:
			if _drag_id != "":
				_drag_id = ""
				if _drag_started:
					data_changed.emit()
				return true
			return false
		var hit := node_at(mb.position)
		if mb.shift_pressed:
			if hit != "" and selected != "" and hit != selected:
				var a := data.node_by_id(selected)
				var b := data.node_by_id(hit)
				data.toggle_link(selected, hit, _crosses_sea(WorldNodes.pixel_of(a, view.world.mpp), WorldNodes.pixel_of(b, view.world.mpp)))
				data_changed.emit()
			return true
		if mb.ctrl_pressed and hit == "":
			var px := view.pick(mb.position)
			if px == Vector2.INF or px.y < 0.0 or px.y >= view.world.height:
				return true
			px.x = fposmod(px.x, view.world.width)
			var parts := new_type.split(":")
			var n := data.add_node(parts[0], px, view.world.mpp, parts[1] if parts.size() > 1 else "")
			select(n.id)
			data_changed.emit()
			return true
		if hit != "":
			select(hit)
			_drag_id = hit
			_drag_started = false
			_press_at = mb.position
			return true
		return false
	if event is InputEventMouseMotion and _drag_id != "":
		var mm := event as InputEventMouseMotion
		if not _drag_started:
			if mm.position.distance_to(_press_at) < 5.0:
				return true
			data.checkpoint()
			_drag_started = true
		var px := view.pick(mm.position)
		if px != Vector2.INF and px.y >= 0.0 and px.y < view.world.height:
			px.x = fposmod(px.x, view.world.width)
			data.move_node(_drag_id, px, view.world.mpp)
		return true
	return false

## Most of the straight line between two points is painted sea.
func _crosses_sea(pa: Vector2, pb: Vector2) -> bool:
	var w := float(view.world.width)
	pb.x += roundf((pa.x - pb.x) / w) * w
	var wet := 0
	for i in 21:
		if view.painted_water(pa.lerp(pb, i / 20.0)):
			wet += 1
	return wet > 10
