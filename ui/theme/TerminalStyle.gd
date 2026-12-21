extends RefCounted
class_name TerminalStyle
## "Dispatch Terminal": the game's dieselpunk UI look. Blackened-steel
## plates in stepped art-deco frames with rivets, brass rules, amber readouts
## and condensed capitals (Rajdhani). Tab pages set `theme()` on their root
## and frame their panels with `wrap()`; AetherStyle carries the same look
## (palette, plates, buttons) into the HUD, shops, stations and cards.

const STEEL := Color(0.085, 0.088, 0.092, 0.97)
const STEEL_LIGHT := Color(0.13, 0.134, 0.14, 0.98)
const STEEL_DEEP := Color(0.035, 0.037, 0.04, 0.95)
const STEEL_EDGE := Color(0.3, 0.31, 0.32)
const BRASS := Color(0.8, 0.62, 0.34)
const BRASS_DIM := Color(0.55, 0.42, 0.24, 0.85)
const AMBER := Color(1.0, 0.71, 0.26)
const AMBER_DIM := Color(0.85, 0.55, 0.18, 0.5)
const TEXT := Color(0.88, 0.87, 0.84)
const TEXT_DIM := Color(0.62, 0.62, 0.6)
const LOCKED := Color(0.92, 0.33, 0.24)
## Veil behind a page: the world all but blacked out.
const VEIL := Color(0.015, 0.016, 0.018, 0.95)
const FONT := 19
const FONT_SMALL := 16

static var _theme: Theme

static func font() -> Font:
	return AetherStyle.numbers()

## The page theme: AetherStyle's theme with terminal fonts, steel buttons
## and fields, and the TerminalGroup / TerminalPage tab variations.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := AetherStyle.build_theme()
	t.default_font = font()
	t.default_font_size = FONT
	t.set_color("font_color", "Label", TEXT)
	for type in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", type, box(STEEL_LIGHT, STEEL_EDGE))
		t.set_stylebox("hover", type, box(STEEL_LIGHT, BRASS))
		t.set_stylebox("pressed", type, box(Color(0.2, 0.14, 0.06, 0.98), AMBER, 1, 3))
		t.set_stylebox("hover_pressed", type, box(Color(0.22, 0.15, 0.06, 0.98), AMBER, 1, 3))
		t.set_stylebox("disabled", type, box(STEEL, Color(STEEL_EDGE, 0.5)))
		t.set_font("font", type, font())
		t.set_font_size("font_size", type, 18)
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, AMBER)
		t.set_color("font_pressed_color", type, AMBER)
		t.set_color("font_hover_pressed_color", type, AMBER)
		t.set_color("font_disabled_color", type, Color(TEXT_DIM, 0.55))
	# Tabs: groups are bare capitals underlined when open; pages are slim plates.
	var bare := StyleBoxEmpty.new()
	bare.content_margin_left = 14
	bare.content_margin_right = 14
	t.set_type_variation("TerminalGroup", "Button")
	for state in ["normal", "hover", "disabled"]:
		t.set_stylebox(state, "TerminalGroup", bare)
	t.set_stylebox("pressed", "TerminalGroup", underline(AMBER))
	t.set_stylebox("hover_pressed", "TerminalGroup", underline(AMBER))
	t.set_font_size("font_size", "TerminalGroup", 22)
	t.set_color("font_color", "TerminalGroup", TEXT_DIM)
	t.set_type_variation("TerminalPage", "Button")
	t.set_font_size("font_size", "TerminalPage", 17)
	for type in ["LineEdit", "TextEdit", "SpinBox"]:
		t.set_stylebox("normal", type, box(STEEL_DEEP, STEEL_EDGE, 1, 1, 8.0))
		t.set_stylebox("focus", type, box(STEEL_DEEP, AMBER, 1, 1, 8.0))
		t.set_font("font", type, font())
		t.set_color("font_color", type, TEXT)
		t.set_color("caret_color", type, AMBER)
		t.set_color("font_placeholder_color", type, Color(TEXT_DIM, 0.7))
		t.set_color("selection_color", type, Color(AMBER, 0.3))
	t.set_stylebox("panel", "PanelContainer", box(STEEL, STEEL_EDGE, 1, 1, 14.0))
	t.set_stylebox("panel", "PopupMenu", box(STEEL, BRASS_DIM, 1, 1, 6.0))
	t.set_font("font", "PopupMenu", font())
	t.set_color("font_hover_color", "PopupMenu", AMBER)
	for type in ["VScrollBar", "HScrollBar"]:
		var track := StyleBoxFlat.new()
		track.bg_color = Color(0, 0, 0, 0.4)
		track.content_margin_left = 2
		track.content_margin_right = 2
		t.set_stylebox("scroll", type, track)
		for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
			var grab := StyleBoxFlat.new()
			grab.bg_color = BRASS_DIM if state == "grabber" else AMBER
			t.set_stylebox(state, type, grab)
	_theme = t
	return t

## A square-cornered steel box; `bottom` thickens the lower edge (a lit tab).
static func box(bg: Color, edge: Color, width := 1, bottom := 1, margin := 10.0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = bg
	b.border_color = edge
	b.set_border_width_all(width)
	b.border_width_bottom = bottom
	b.content_margin_left = margin + 2.0
	b.content_margin_right = margin + 2.0
	b.content_margin_top = margin * 0.5
	b.content_margin_bottom = margin * 0.5
	return b

static func underline(color: Color) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(0, 0, 0, 0)
	b.border_color = color
	b.border_width_bottom = 3
	b.content_margin_left = 14
	b.content_margin_right = 14
	return b

## Moves `node` into a steel plate (stepped deco corners, rivets) in its place.
static func wrap(node: Control, margin := 20) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "Plate"
	panel.add_theme_stylebox_override("panel", box(STEEL, Color(0, 0, 0, 0), 0, 0, float(margin)))
	var parent := node.get_parent()
	var index := node.get_index()
	panel.size_flags_horizontal = node.size_flags_horizontal
	panel.size_flags_vertical = node.size_flags_vertical
	parent.remove_child(node)
	parent.add_child(panel)
	parent.move_child(panel, index)
	panel.add_child(node)
	panel.draw.connect(frame.bind(panel))
	return panel

## A plate's frame, drawn on the panel itself (under its contents, at its
## outer edge): a stepped steel border, brass corner brackets and rivets.
static func frame(ci: Control) -> void:
	frame_rid(ci.get_canvas_item(), Rect2(Vector2.ZERO, ci.size))

## frame() onto a canvas item RID, so StyleBoxes can draw it too (see
## IronPlateBox). Steps and brackets shrink on small plates.
static func frame_rid(item: RID, r: Rect2) -> void:
	var short := minf(r.size.x, r.size.y)
	var step := clampf(short * 0.12, 4.0, 14.0)
	var rs := RenderingServer
	rs.canvas_item_add_polyline(item, stepped_points(r.grow(-3.0), step), PackedColorArray([Color(STEEL_EDGE, 0.9)]), 1.0)
	if short > 60.0:
		rs.canvas_item_add_polyline(item, stepped_points(r.grow(-8.0), step * 0.72), PackedColorArray([Color(STEEL_EDGE, 0.35)]), 1.0)
	var arm := clampf(short * 0.2, 8.0, 26.0)
	for corner: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var inward := Vector2(signf(r.get_center().x - corner.x), signf(r.get_center().y - corner.y))
		corner_rid(item, corner + inward * 3.0, inward, arm)

## A rectangle outline whose corners step in twice (art-deco).
static func stepped(ci: CanvasItem, r: Rect2, step: float, color: Color, width := 1.0) -> void:
	ci.draw_polyline(stepped_points(r, step), color, width)

static func stepped_points(r: Rect2, step: float) -> PackedVector2Array:
	var s := step * 0.5
	var p := r.position
	var e := r.end
	return PackedVector2Array([
		Vector2(p.x + step, p.y), Vector2(e.x - step, p.y), Vector2(e.x - step, p.y + s), Vector2(e.x - s, p.y + s), Vector2(e.x - s, p.y + step), Vector2(e.x, p.y + step),
		Vector2(e.x, e.y - step), Vector2(e.x - s, e.y - step), Vector2(e.x - s, e.y - s), Vector2(e.x - step, e.y - s), Vector2(e.x - step, e.y),
		Vector2(p.x + step, e.y), Vector2(p.x + step, e.y - s), Vector2(p.x + s, e.y - s), Vector2(p.x + s, e.y - step), Vector2(p.x, e.y - step),
		Vector2(p.x, p.y + step), Vector2(p.x + s, p.y + step), Vector2(p.x + s, p.y + s), Vector2(p.x + step, p.y + s), Vector2(p.x + step, p.y),
	])

## Brass L-bracket at a corner, `inward` pointing into the plate.
static func bracket(ci: CanvasItem, c: Vector2, inward: Vector2) -> void:
	corner_rid(ci.get_canvas_item(), c, inward, 26.0, false)

## A brass L-bracket `arm` long with a thin inner bracket, and (with
## `riveted`) a rivet in the angle.
static func corner_rid(item: RID, c: Vector2, inward: Vector2, arm: float, riveted := true) -> void:
	var rs := RenderingServer
	rs.canvas_item_add_line(item, c, c + Vector2(inward.x * arm, 0), BRASS, 2.0)
	rs.canvas_item_add_line(item, c, c + Vector2(0, inward.y * arm), BRASS, 2.0)
	var inner := arm * 0.46
	var o := c + inward * 5.0
	rs.canvas_item_add_line(item, o, o + Vector2(inward.x * inner, 0), BRASS_DIM, 1.0)
	rs.canvas_item_add_line(item, o, o + Vector2(0, inward.y * inner), BRASS_DIM, 1.0)
	if riveted:
		rivet_rid(item, c + inward * clampf(arm * 0.35, 5.0, 9.0))

static func rivet(ci: CanvasItem, c: Vector2) -> void:
	rivet_rid(ci.get_canvas_item(), c)

static func rivet_rid(item: RID, c: Vector2) -> void:
	var rs := RenderingServer
	rs.canvas_item_add_circle(item, c, 2.6, Color(0.02, 0.02, 0.02))
	rs.canvas_item_add_circle(item, c, 2.0, STEEL_EDGE)
	rs.canvas_item_add_circle(item, c + Vector2(-0.6, -0.6), 0.8, Color(0.75, 0.75, 0.72))

## The tab band across the top: steel, a brass double rule under it, and a
## stepped notch in the middle of the rule.
static func band(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r, Color(0.04, 0.042, 0.045, 0.98))
	var y := r.end.y
	ci.draw_line(Vector2(r.position.x, y - 1.0), Vector2(r.end.x, y - 1.0), BRASS, 2.0)
	ci.draw_line(Vector2(r.position.x, y - 5.0), Vector2(r.end.x, y - 5.0), BRASS_DIM, 1.0)
	var mid := r.get_center().x
	var notch := PackedVector2Array([Vector2(mid - 60, y), Vector2(mid - 48, y + 6), Vector2(mid + 48, y + 6), Vector2(mid + 60, y)])
	ci.draw_colored_polygon(notch, BRASS)
	for i in 5:
		var x := mid - 32.0 + i * 16.0
		ci.draw_line(Vector2(x, y + 1), Vector2(x - 4, y + 5), Color(0.05, 0.05, 0.05), 2.0)

## A heading: brass chevrons, spaced capitals and a ticked rule.
static func header(text_value: String, size_px := 18) -> Control:
	var h := Header.new()
	h.title = text_value
	h.size_px = size_px
	return h

class Header extends Control:
	var title := ""
	var size_px := 18

	func _ready() -> void:
		custom_minimum_size.y = size_px + 14.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var mid := size.y * 0.5 + 2.0
		for i in 2:
			var x := 2.0 + i * 7.0
			draw_polyline(PackedVector2Array([Vector2(x, mid - 5), Vector2(x + 5, mid), Vector2(x, mid + 5)]), TerminalStyle.AMBER, 2.0)
		var f := TerminalStyle.font()
		var label := AetherStyle.spaced(title.to_upper())
		AetherStyle.text(self, f, Vector2(22, mid + size_px * 0.36), label, size_px, TerminalStyle.BRASS)
		var x0 := 22.0 + AetherStyle.text_width(f, label, size_px) + 10.0
		draw_line(Vector2(x0, mid), Vector2(size.x, mid), TerminalStyle.BRASS_DIM, 1.0)
		var tick := x0
		while tick < size.x:
			draw_line(Vector2(tick, mid - 3), Vector2(tick, mid), TerminalStyle.BRASS_DIM, 1.0)
			tick += 12.0

## A key in a small amber-edged plate ("Q").
static func key_badge(key: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(STEEL_DEEP, AMBER_DIM, 1, 2, 6.0))
	var l := Label.new()
	l.text = key
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", AMBER)
	p.add_child(l)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p

static func key_hint(key: String, action: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(key_badge(key))
	var l := Label.new()
	l.text = action
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", FONT_SMALL)
	l.add_theme_color_override("font_color", TEXT_DIM)
	row.add_child(l)
	return row

## A segmented gauge: `fraction` lit cells of `cells`.
static func gauge(ci: CanvasItem, r: Rect2, fraction: float, color: Color = AMBER, cells := 12) -> void:
	var w := r.size.x / cells
	var lit := roundi(clampf(fraction, 0.0, 1.0) * cells)
	for i in cells:
		var cell := Rect2(r.position.x + i * w + 1.0, r.position.y, w - 2.0, r.size.y)
		ci.draw_rect(cell, color if i < lit else Color(STEEL_EDGE, 0.35))

# --- moving a gilded-iron page over ------------------------------------------

## A page's counterpart of AetherStyle.style_screen: the terminal theme on
## every top-level Control, the veil on "DimBackground", titles restyled.
## Runs again once the page has built the rest of itself.
static func style_screen(root: Node) -> void:
	_apply(root)
	_apply.bind(root).call_deferred()

static func _apply(root: Node) -> void:
	if not is_instance_valid(root):
		return
	for child in root.get_children():
		if child is Control:
			(child as Control).theme = theme()
	for node in root.find_children("*", "Label", true, false):
		var n := String(node.name)
		if n == "TitleLabel" or n.ends_with("Title"):
			title_label(node, 26 if n == "TitleLabel" else 20)
	for node in root.find_children("DimBackground", "ColorRect", true, false):
		(node as ColorRect).color = VEIL

## Brass condensed capitals for a page or panel title.
static func title_label(label: Label, size_px := 22) -> void:
	label.add_theme_font_override("font", font())
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", BRASS)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.uppercase = true

## The terminal take on AetherStyle.glass_box: a steel box, edged in amber
## when the original asked for gold, plain steel otherwise.
static func glass_box(border: Color = STEEL_EDGE, _bg: Color = STEEL, width := 1, margin := 8.0) -> StyleBoxFlat:
	var lit := border.is_equal_approx(BRASS) or border.is_equal_approx(AMBER) or border.is_equal_approx(AetherStyle.GOLD)
	return box(STEEL, AMBER_DIM if lit else STEEL_EDGE, width, width, margin)

## A row of key hints in terminal badges ([["Q", "Previous page"], ...]).
static func key_hints(pairs: Array) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 18)
	flow.add_theme_constant_override("v_separation", 6)
	for pair in pairs:
		flow.add_child(key_hint(str(pair[0]), str(pair[1])))
	return flow
