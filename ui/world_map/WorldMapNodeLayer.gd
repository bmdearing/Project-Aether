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

const HIT_RADIUS := 13.0
## Zoom (camera distance) under which each kind of node shows its name.
const LABEL_DIST := {"city": 3000.0, "town": 1300.0, "village": 800.0, "other": 600.0}
const LINK_STEPS := 24
const TYPE_COLORS := {
	"settlement": Color(1.0, 0.86, 0.55), "holding": Color(0.55, 0.85, 0.45),
	"outpost": Color(0.75, 0.78, 0.85), "hunting_ground": Color(0.95, 0.38, 0.3),
}
const SEA_COLOR := Color(0.45, 0.75, 1.0)
const LAND_COLOR := Color(0.86, 0.71, 0.42)

var view: WorldMapView
var data: WorldNodes
var editing := false
var selected := ""
## Type the next Ctrl+click places.
var new_type := "settlement"

var _screen_pos := {}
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
	for l in data.links:
		var a := data.node_by_id(l.a)
		var b := data.node_by_id(l.b)
		if a.is_empty() or b.is_empty():
			continue
		var lit: bool = selected != "" and (l.a == selected or l.b == selected)
		_draw_link(WorldNodes.pixel_of(a, mpp), WorldNodes.pixel_of(b, mpp), l.sea, lit)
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

## A link as a polyline along the ground, taking the short way across the
## east-west seam.
func _draw_link(pa: Vector2, pb: Vector2, sea: bool, lit: bool) -> void:
	var w := float(view.world.width)
	pb.x += roundf((pa.x - pb.x) / w) * w
	var first := view.to_map(pa)
	var shift := roundf((view.camera.position.x - first.x) / w) * w
	var pts := PackedVector2Array()
	for i in LINK_STEPS + 1:
		var px := pa.lerp(pb, float(i) / LINK_STEPS)
		var p := view.to_map(px)
		p.x += shift
		p.y += 0.6
		if view.camera.is_position_behind(p):
			_flush(pts, sea, lit)
			pts = PackedVector2Array()
			continue
		pts.append(view.camera.unproject_position(p))
	_flush(pts, sea, lit)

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
	var c: Color = TYPE_COLORS.get(n.type, Color.WHITE)
	if n.flags.has("hidden"):
		c = c.darkened(0.45)
	var r := 9.0
	if n.type == "settlement":
		r = {"city": 12.0, "town": 10.0, "village": 8.0}.get(n.size, 9.0)
	var edge := Color.WHITE if is_selected else Color(0, 0, 0, 0.9)
	if is_selected:
		draw_arc(at, r + 7.0, 0.0, TAU, 32, AetherStyle.GOLD_BRIGHT, 2.0, true)
	match n.type:
		"settlement":
			var pts := PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])
			_shape(pts, c, edge)
		"holding":
			draw_circle(at, r, c)
			draw_arc(at, r, 0.0, TAU, 24, edge, 2.0, true)
		"outpost":
			var s := r * 0.8
			_shape(PackedVector2Array([at + Vector2(-s, -s), at + Vector2(s, -s), at + Vector2(s, s), at + Vector2(-s, s)]), c, edge)
		_:
			_shape(PackedVector2Array([at + Vector2(0, -r * 1.15), at + Vector2(r, r * 0.8), at + Vector2(-r, r * 0.8)]), c, edge)
	if n.flags.has("port"):
		draw_circle(at + Vector2(r * 0.9, r * 0.9), 4.0, SEA_COLOR)
	var font := AetherStyle.numbers()
	AetherStyle.text_outlined(self, font, at + Vector2(-4, 5), str(n.level), 13, Color(0.08, 0.06, 0.04))
	var label_key: String = n.size if n.type == "settlement" else "other"
	if is_selected or view.dist < float(LABEL_DIST.get(label_key, 600.0)):
		var label: String = n.name if n.name != "" else n.id
		var serif := AetherStyle.serif()
		var wpx := AetherStyle.text_width(serif, label, 15)
		AetherStyle.text_outlined(self, serif, at + Vector2(-wpx * 0.5, r + 18.0), label, 15, AetherStyle.GOLD_BRIGHT if is_selected else AetherStyle.TEXT)

func _shape(pts: PackedVector2Array, fill: Color, edge: Color) -> void:
	draw_colored_polygon(pts, fill)
	draw_polyline(pts + PackedVector2Array([pts[0]]), edge, 2.0, true)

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
			var n := data.add_node(new_type, px, view.world.mpp)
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
