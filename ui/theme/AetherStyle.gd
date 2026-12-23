extends RefCounted
class_name AetherStyle
## The shared UI style, in the "Dispatch Terminal" dieselpunk look (see
## TerminalStyle): blackened steel plates in stepped frames with brass
## brackets and rivets, brass linework, amber readouts, condensed capitals,
## and violet for anything holding Aether. Palette, fonts and the drawing
## helpers every HUD widget and screen shares. The GOLD/GLASS/IRON/BRONZE
## names are kept from the older styles; they hold brass and steel now.

const GOLD := Color(0.8, 0.62, 0.34)
const GOLD_BRIGHT := Color(1.0, 0.71, 0.26)
const GOLD_DIM := Color(0.55, 0.42, 0.24, 0.85)
const GOLD_FAINT := Color(0.55, 0.42, 0.24, 0.42)
const GLASS := Color(0.085, 0.088, 0.092, 0.88)
const GLASS_LIGHT := Color(0.13, 0.134, 0.14, 0.94)
const GLASS_SOLID := Color(0.085, 0.088, 0.092, 0.97)
const IRON := Color(0.1, 0.104, 0.11)
## Recesses set into a plate: item slots, grid cells, bar tracks.
const IRON_DEEP := Color(0.035, 0.037, 0.04, 0.95)
const BRONZE := Color(0.62, 0.48, 0.27)
const BRONZE_DARK := Color(0.15, 0.155, 0.16)
## Plate edges and rivet heads.
const STEEL_EDGE := Color(0.3, 0.31, 0.32)
## Full-screen veil behind menus.
const VEIL := Color(0.015, 0.016, 0.018, 0.9)
const HOVER_BG := Color(0.15, 0.152, 0.158, 0.97)
const PRESSED_BG := Color(0.2, 0.14, 0.06, 0.98)
const AETHER := Color(0.76, 0.6, 1.0)
## Ward bars and numbers (enemy, boss and player).
const WARD := Color(0.55, 0.85, 1.0)
const LIFE := Color(0.78, 0.12, 0.14)
const MANA := Color(0.16, 0.36, 0.86)
const TEXT := Color(0.88, 0.87, 0.84)
const TEXT_DIM := Color(0.68, 0.68, 0.65)
const MOD_BLUE := Color(0.55, 0.72, 1.0)
const DANGER := Color(0.95, 0.3, 0.28)
const SHADOW := Color(0, 0, 0, 0.75)
## Menu text sizes: body text, secondary labels and hints, buttons and tabs.
const MENU_FONT := 18
const MENU_FONT_SMALL := 16
const BUTTON_FONT := 17
## Tabbed menu screens start below the tab band (MenuTabStrip) and keep
## these margins, so they all share one frame.
const MENU_TOP := 62
const MENU_SIDE := 28
const MENU_BOTTOM := 24
## Full-screen menus draw above the HUD (CanvasLayer default 1).
const SCREEN_LAYER := 10

## One bundled face for everything (assets/fonts, SIL OFL): Rajdhani, a
## condensed engineering sans; falls back to a system condensed sans. The
## title/serif names are kept from the older serif styles.
const NUMBER_FILE := "res://assets/fonts/Rajdhani-SemiBold.ttf"
const NUMBER_NAMES := ["Rajdhani", "Bahnschrift", "Arial Narrow", "DejaVu Sans Condensed"]

static var _numbers: Font
static var _oblique: Font

## Titles, headings and spaced labels.
static func title() -> Font:
	return numbers()

## Body text.
static func serif() -> Font:
	return numbers()

## Small body text (item cards).
static func serif_text() -> Font:
	return numbers()

## Flavour and quoted text: the face slanted (it has no italic).
static func serif_italic() -> Font:
	if _oblique == null:
		var v := FontVariation.new()
		v.base_font = numbers()
		v.variation_transform = Transform2D(Vector2(1, 0.2), Vector2(0, 1), Vector2.ZERO)
		_oblique = v
	return _oblique

static func numbers() -> Font:
	if _numbers == null:
		_numbers = _font(NUMBER_FILE, NUMBER_NAMES, false)
	return _numbers

static func _font(path: String, fallback_names: Array, italic: bool) -> Font:
	if ResourceLoader.exists(path):
		var file := load(path) as FontFile
		if file:
			return file
	var f := SystemFont.new()
	f.font_names = PackedStringArray(fallback_names)
	f.font_italic = italic
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return f

## "L I F E" - letter-spaced small caps labels.
static func spaced(text: String) -> String:
	return " ".join(text.to_upper().split(""))

# --- drawing helpers (call from a CanvasItem's _draw) ------------------------

static func text(ci: CanvasItem, font: Font, pos: Vector2, s: String, size_px: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	ci.draw_string(font, pos + Vector2(1, 1), s, align, width, size_px, Color(0, 0, 0, 0.75 * color.a))
	ci.draw_string(font, pos, s, align, width, size_px, color)

## Outlined text (crisper than an offset shadow at small sizes), snapped to
## whole pixels.
static func text_outlined(ci: CanvasItem, font: Font, pos: Vector2, s: String, size_px: int, color: Color, outline := 3, outline_color := Color(0, 0, 0, 0.85)) -> void:
	var at := pos.round()
	ci.draw_string_outline(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, outline, outline_color)
	ci.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color)

## A frame drawn only at the corners: each edge's stroke runs `reach` of the
## way in from both ends (0.2 = a fifth of the width), leaving the middle open.
static func corner_frame(ci: CanvasItem, rect: Rect2, color: Color, reach := 0.2, width := 1.0) -> void:
	var r := Rect2(rect.position + Vector2(width, width) * 0.5, rect.size - Vector2(width, width))
	var w := r.size.x * reach
	# Sides use the same length, so a thin bar keeps whole sides: [ ].
	var h := minf(w, r.size.y)
	var tl := r.position
	var br := r.end
	var tr := Vector2(br.x, tl.y)
	var bl := Vector2(tl.x, br.y)
	for corner: Array in [[tl, 1, 1], [tr, -1, 1], [bl, 1, -1], [br, -1, -1]]:
		var p: Vector2 = corner[0]
		ci.draw_line(p, p + Vector2(w * corner[1], 0), color, width)
		ci.draw_line(p, p + Vector2(0, h * corner[2]), color, width)

## A material's colour lifted until it reads as text on the dark panels.
static func readable(c: Color, least := 0.55) -> Color:
	var lum := c.get_luminance()
	return c if lum >= least else c.lerp(Color(1, 1, 1, c.a), (least - lum) / (1.0 - lum))

static func text_width(font: Font, s: String, size_px: int) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x

static func diamond(ci: CanvasItem, c: Vector2, r: float, fill: Color, outline: Color = GOLD) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	ci.draw_colored_polygon(pts, fill)
	if outline.a > 0.0:
		pts.append(pts[0])
		ci.draw_polyline(pts, outline, 1.2, true)

static func ticks(ci: CanvasItem, c: Vector2, r: float, count: int, major_every: int, color: Color) -> void:
	for i in count:
		var a := TAU * i / count - PI / 2.0
		var d := Vector2(cos(a), sin(a))
		var major := i % major_every == 0
		ci.draw_line(c + d * r, c + d * (r + (7.0 if major else 3.5)), color, 1.2 if major else 1.0, true)

## Horizontal rule with a small diamond in the middle.
static func divider(ci: CanvasItem, x: float, y: float, width: float, inset := 14.0) -> void:
	var c := Vector2(x + width / 2.0, y)
	ci.draw_line(Vector2(x + inset, y), c - Vector2(9, 0), GOLD_FAINT, 1.0, true)
	ci.draw_line(c + Vector2(9, 0), Vector2(x + width - inset, y), GOLD_FAINT, 1.0, true)
	diamond(ci, c, 4.0, GLASS, GOLD_DIM)

## An iron plate in a bevelled bronze frame with ornaments on the corners.
## `bg` other than GLASS tints the plate (for rarity-coloured cards).
static func plate(ci: CanvasItem, rect: Rect2, corner := 4.0, bg: Color = GLASS) -> void:
	ci.draw_style_box(panel_box(), rect)
	if bg != GLASS:
		ci.draw_rect(rect.grow(-6), Color(bg, bg.a * 0.35))
	corners(ci, rect, corner + 1.0)

## Ornaments on all four corners of `rect`.
static func corners(ci: CanvasItem, rect: Rect2, r := 5.0) -> void:
	corner_ornament(ci, rect.position, Vector2(1, 1), r)
	corner_ornament(ci, Vector2(rect.end.x, rect.position.y), Vector2(-1, 1), r)
	corner_ornament(ci, rect.end, Vector2(-1, -1), r)
	corner_ornament(ci, Vector2(rect.position.x, rect.end.y), Vector2(1, -1), r)

## A brass L-bracket on a corner with a rivet inside it (`inward` points
## into the rect).
static func corner_ornament(ci: CanvasItem, p: Vector2, inward: Vector2, r := 5.0) -> void:
	TerminalStyle.corner_rid(ci.get_canvas_item(), p, inward, r * 4.4)

## Clock sweep for the unrecovered fraction (from 12 o'clock), with a gold
## hand; clipped to rect so it works on square tiles and round dials alike.
static func dial(ci: CanvasItem, rect: Rect2, fraction: float, round_shape := false) -> void:
	if fraction <= 0.0:
		return
	var c := rect.get_center()
	var reach := rect.size.x / 2.0 if round_shape else rect.size.length()
	var start := -PI / 2.0 + TAU * (1.0 - fraction)
	var pts := PackedVector2Array([c])
	for i in 33:
		var a := start + TAU * fraction * i / 32.0
		pts.append(_clip(c + Vector2(cos(a), sin(a)) * reach, rect))
	ci.draw_colored_polygon(pts, Color(0, 0, 0, 0.6))
	ci.draw_line(c, _clip(c + Vector2(cos(start), sin(start)) * reach, rect), GOLD, 2.0, true)

static func _clip(p: Vector2, rect: Rect2) -> Vector2:
	return Vector2(clampf(p.x, rect.position.x, rect.end.x), clampf(p.y, rect.position.y, rect.end.y))

## Square with clipped corners, like a cut gem.
static func facet(rect: Rect2, cut: float) -> PackedVector2Array:
	var p := rect.position
	var e := rect.end
	return PackedVector2Array([
		p + Vector2(cut, 0), Vector2(e.x - cut, p.y), Vector2(e.x, p.y + cut), Vector2(e.x, e.y - cut),
		Vector2(e.x - cut, e.y), Vector2(p.x + cut, e.y), Vector2(p.x, e.y - cut), p + Vector2(0, cut)])

static func outline(ci: CanvasItem, pts: PackedVector2Array, color: Color, width := 1.6) -> void:
	var loop := pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, color, width, true)

## A thin bar in a glass track with a gold frame and diamond end caps.
static func bar(ci: CanvasItem, rect: Rect2, fraction: float, fill: Color, trail := 0.0) -> void:
	ci.draw_rect(rect, IRON_DEEP)
	if trail > fraction:
		ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x * trail, rect.size.y)), fill.lightened(0.45))
	if fraction > 0.0:
		ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x * fraction, rect.size.y)), fill)
		ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x * fraction, 1.5)), fill.lightened(0.3))
	ci.draw_rect(rect, STEEL_EDGE, false, 1.0)
	TerminalStyle.rivet(ci, rect.position + Vector2(0, rect.size.y / 2.0))
	TerminalStyle.rivet(ci, rect.position + Vector2(rect.size.x, rect.size.y / 2.0))

# --- Plates --------------------------------------------------------------------

static var _boxes: Dictionary = {}

const IronPlateBox := preload("res://ui/theme/IronPlateBox.gd")

static var _pitting: ImageTexture

## The large-panel look: a steel plate in a stepped frame with brass corner
## brackets and rivets (see IronPlateBox).
static func panel_box(margin := 14.0) -> StyleBox:
	var key := "panel_%d" % int(margin)
	if not _boxes.has(key):
		var box: StyleBox = IronPlateBox.new()
		box.set_content_margin_all(margin)
		_boxes[key] = box
	return _boxes[key]

## Fine seamless speckle, laid over parchment at low alpha.
static func pitting() -> Texture2D:
	if _pitting == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_VALUE
		noise.frequency = 0.45
		noise.fractal_octaves = 2
		noise.seed = 3
		var img := noise.get_seamless_image(128, 128)
		img.convert(Image.FORMAT_RGBA8)
		_pitting = ImageTexture.create_from_image(img)
	return _pitting

# --- Parchment (record screens) -------------------------------------------------

## Vellum colour the grey parchment grain is multiplied into.
const PARCHMENT := Color(0.96, 0.9, 0.76)
## Body text on parchment; coloured text keeps its hue as darker ink (ink()).
const INK := Color(0.14, 0.09, 0.045)

static var _parchment_grain: ImageTexture
static var _parchment_burn: GradientTexture2D

## Aged vellum in the iron frame. Put it on a record screen's frame and call
## ink_tree() on its content so the text turns to ink.
static func parchment_box(margin := 14.0) -> StyleBox:
	var key := "parchment_%d" % int(margin)
	if not _boxes.has(key):
		var box: StyleBox = IronPlateBox.new()
		box.set("parchment", true)
		box.set_content_margin_all(margin)
		_boxes[key] = box
	return _boxes[key]

## Seamless grey blotching for vellum: mostly light, soft stains.
static func parchment_grain() -> Texture2D:
	if _parchment_grain == null:
		var noise := FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.018
		noise.fractal_octaves = 6
		noise.fractal_gain = 0.55
		noise.seed = 29
		var img := noise.get_seamless_image(256, 256)
		img.convert(Image.FORMAT_RGBA8)
		# adjust_bcs applies brightness before contrast, so flatten first, then lift.
		img.adjust_bcs(1.0, 0.13, 1.0)
		img.adjust_bcs(1.72, 1.0, 1.0)
		_parchment_grain = ImageTexture.create_from_image(img)
	return _parchment_grain

## Darkened, browned edges like old vellum, stretched over the plate.
static func parchment_burn() -> Texture2D:
	if _parchment_burn == null:
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.97, 0.9, 0.06))
		g.set_color(1, Color(0.3, 0.16, 0.05, 0.5))
		g.add_point(0.72, Color(0.5, 0.32, 0.14, 0.0))
		_parchment_burn = GradientTexture2D.new()
		_parchment_burn.gradient = g
		_parchment_burn.fill = GradientTexture2D.FILL_RADIAL
		_parchment_burn.fill_from = Vector2(0.5, 0.45)
		_parchment_burn.fill_to = Vector2(1.12, 1.12)
		_parchment_burn.width = 128
		_parchment_burn.height = 128
	return _parchment_burn

## A colour as ink on parchment: near-white text becomes INK, coloured text
## keeps its hue as a dark, saturated ink.
static func ink(c: Color) -> Color:
	if c.s < 0.22:
		return Color(INK, maxf(c.a, 0.92))
	return Color(Color.from_hsv(c.h, clampf(c.s * 1.25, 0.0, 1.0), 0.24), maxf(c.a, 0.92))

## Turns everything under `root` into ink-on-parchment, now and as pages add
## nodes later: labels get ink colours and no shadow, dark flat panels become
## faint stained washes. Buttons, inputs and their text stay iron.
static func ink_tree(root: Control) -> void:
	root.set_meta("parchment", true)
	for node in root.find_children("*", "Control", true, false):
		_ink_node(node as Control, root)
	var tree := root.get_tree()
	if tree and not root.has_meta("ink_hooked"):
		root.set_meta("ink_hooked", true)
		var hook := _on_node_added.bind(root)
		tree.node_added.connect(hook)
		root.tree_exiting.connect(func() -> void:
			root.remove_meta("ink_hooked")
			if tree.node_added.is_connected(hook):
				tree.node_added.disconnect(hook))

static func _on_node_added(node: Node, root: Control) -> void:
	if is_instance_valid(root) and node is Control and root.is_ancestor_of(node):
		# Deferred: builders often set colours right after add_child.
		_ink_node.call_deferred(node, root)

static func _ink_node(node: Control, root: Control) -> void:
	if not is_instance_valid(node) or node.has_meta("inked") or _in_iron(node, root):
		return
	node.set_meta("inked", true)
	if node is Label:
		var label := node as Label
		label.add_theme_color_override("font_color", ink(label.get_theme_color("font_color")))
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		label.add_theme_constant_override("outline_size", 0)
		if not label.has_theme_font_override("font"):
			label.add_theme_font_override("font", serif_text())
		if label.label_settings:
			var settings := label.label_settings.duplicate() as LabelSettings
			settings.font_color = ink(settings.font_color)
			settings.shadow_color = Color(0, 0, 0, 0)
			settings.outline_size = 0
			label.label_settings = settings
	elif node is PanelContainer or node is Panel:
		var box := node.get_theme_stylebox("panel") as StyleBoxFlat
		if box and node.has_theme_stylebox_override("panel"):
			var washed := box.duplicate() as StyleBoxFlat
			if washed.bg_color.v < 0.25:
				washed.bg_color = Color(0.42, 0.28, 0.14, 0.12)
			else:
				washed.bg_color = Color(ink(washed.bg_color), washed.bg_color.a)
			washed.border_color = Color(ink(washed.border_color), maxf(washed.border_color.a, 0.45))
			node.add_theme_stylebox_override("panel", washed)
	elif node is HSeparator or node is VSeparator:
		node.modulate = Color(0.45, 0.3, 0.15)

## True for nodes that keep the iron look on parchment: buttons, inputs,
## popups and anything inside them.
static func _in_iron(node: Node, root: Node) -> bool:
	var n := node
	while n and n != root:
		if n is BaseButton or n is LineEdit or n is TextEdit or n is Popup:
			return true
		n = n.get_parent()
	return false

## Button faces, square steel: `state` is normal, hover, pressed or
## disabled. Hover edges in brass; pressed (or toggled on) is lit amber with
## a heavier bottom edge.
static func button_face(state: String) -> StyleBoxFlat:
	var key := "button_" + state
	if not _boxes.has(key):
		var box: StyleBoxFlat
		match state:
			"hover":
				box = TerminalStyle.box(TerminalStyle.STEEL_LIGHT, TerminalStyle.BRASS)
			"pressed":
				box = TerminalStyle.box(PRESSED_BG, TerminalStyle.AMBER, 1, 3)
			"disabled":
				box = TerminalStyle.box(TerminalStyle.STEEL, Color(STEEL_EDGE, 0.5))
			_:
				box = TerminalStyle.box(TerminalStyle.STEEL_LIGHT, STEEL_EDGE)
		box.content_margin_left = 16
		box.content_margin_right = 16
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		_boxes[key] = box
	return _boxes[key]

# --- StyleBoxes for ordinary Controls -----------------------------------------

static func glass_box(border: Color = GOLD_DIM, bg: Color = GLASS, border_width := 1, margin := 8.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width)
	box.content_margin_left = margin
	box.content_margin_right = margin
	box.content_margin_top = margin * 0.6
	box.content_margin_bottom = margin * 0.6
	return box

## Buttons and tabs: roomier padding than a panel, and an optional outer
## glow for hover. Thicker borders give back the padding so text never shifts.
static func button_box(border: Color, bg: Color, border_width := 1, glow := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var box := glass_box(border, bg, border_width, 16.0)
	var shift := float(border_width - 1)
	box.content_margin_left = 16.0 - shift
	box.content_margin_right = 16.0 - shift
	box.content_margin_top = 6.0 - shift
	box.content_margin_bottom = 6.0 - shift
	box.shadow_color = glow
	box.shadow_size = 5 if glow.a > 0.0 else 0
	return box

## A row of control hints that wraps: a gold key badge, then what it does.
## `pairs` is [[key, action], ...]; a key can be "LMB", "RMB", "Alt", "Esc".
static func key_hints(pairs: Array) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = "KeyHints"
	flow.add_theme_constant_override("h_separation", 22)
	flow.add_theme_constant_override("v_separation", 8)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for pair in pairs:
		flow.add_child(key_hint(String(pair[0]), String(pair[1])))
	return flow

static func key_hint(key: String, action: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part in key.split("+"):
		row.add_child(key_badge(part))
	var label := Label.new()
	label.text = action
	label.add_theme_font_size_override("font_size", MENU_FONT_SMALL)
	label.add_theme_color_override("font_color", TEXT)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return row

## A key cap: bright numerals in a small framed plate.
static func key_badge(key: String) -> PanelContainer:
	var badge := PanelContainer.new()
	var box := glass_box(TerminalStyle.AMBER_DIM, TerminalStyle.STEEL_DEEP, 1, 7.0)
	box.content_margin_top = 1
	box.content_margin_bottom = 1
	box.border_width_bottom = 2
	badge.add_theme_stylebox_override("panel", box)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = key
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size.x = 14
	label.add_theme_font_override("font", numbers())
	label.add_theme_font_size_override("font_size", MENU_FONT_SMALL)
	label.add_theme_color_override("font_color", GOLD_BRIGHT)
	badge.add_child(label)
	return badge

## Item/slot buttons: dark glass with the rarity (or damage type) as border
## and a faint inner tint, instead of a flat colour fill.
static func slot_box(accent: Color, hovered := false) -> StyleBoxFlat:
	var box := glass_box(accent.lightened(0.2) if hovered else accent, IRON_DEEP.lerp(accent, 0.18 if hovered else 0.1), 2, 4.0)
	box.shadow_color = Color(accent, 0.35) if hovered else Color(0, 0, 0, 0)
	box.shadow_size = 6 if hovered else 0
	return box

static func style_slot_button(button: Button, accent: Color) -> void:
	button.add_theme_stylebox_override("normal", slot_box(accent))
	button.add_theme_stylebox_override("hover", slot_box(accent, true))
	button.add_theme_stylebox_override("pressed", slot_box(accent, true))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("disabled", slot_box(accent.darkened(0.4)))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		button.add_theme_color_override(state, TEXT)

## The project-wide Theme: every stock Control (buttons, panels, labels,
## scrollbars, tooltips, inputs, tabs, sliders) in the instrument style.
## Screens only need overrides for things the theme can't know, like
## rarity colours.
static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = serif()
	t.default_font_size = MENU_FONT

	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.6))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)

	# Raised iron faces in bronze bevels. Hover: warmer face, gold bevel.
	# Pressed or toggled on: a bright gold bevel on gilded iron.
	for type in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", type, button_face("normal"))
		t.set_stylebox("hover", type, button_face("hover"))
		t.set_stylebox("pressed", type, button_face("pressed"))
		t.set_stylebox("hover_pressed", type, button_face("pressed"))
		t.set_stylebox("disabled", type, button_face("disabled"))
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		t.set_font_size("font_size", type, BUTTON_FONT)
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, GOLD_BRIGHT)
		t.set_color("font_pressed_color", type, GOLD_BRIGHT)
		t.set_color("font_hover_pressed_color", type, GOLD_BRIGHT)
		t.set_color("font_focus_color", type, TEXT)
		t.set_color("font_disabled_color", type, Color(TEXT_DIM, 0.6))

	for type in ["CheckBox", "CheckButton"]:
		t.set_stylebox("normal", type, StyleBoxEmpty.new())
		t.set_stylebox("hover", type, StyleBoxEmpty.new())
		t.set_stylebox("pressed", type, StyleBoxEmpty.new())
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, GOLD_BRIGHT)
		t.set_color("font_pressed_color", type, GOLD)

	var panel := panel_box(14.0)
	t.set_stylebox("panel", "Panel", panel)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "PopupPanel", panel_box(10.0))
	t.set_stylebox("panel", "TooltipPanel", panel_box(10.0))
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font("font", "TooltipLabel", serif())
	t.set_font_size("font_size", "TooltipLabel", MENU_FONT_SMALL)

	for type in ["LineEdit", "TextEdit", "SpinBox"]:
		t.set_stylebox("normal", type, glass_box(STEEL_EDGE, IRON_DEEP, 1, 8.0))
		t.set_stylebox("focus", type, glass_box(GOLD_BRIGHT, IRON_DEEP, 1, 8.0))
		t.set_color("font_placeholder_color", type, Color(TEXT_DIM, 0.7))
		t.set_color("font_color", type, TEXT)
		t.set_color("caret_color", type, GOLD_BRIGHT)
		t.set_color("selection_color", type, Color(GOLD, 0.35))

	var rule := StyleBoxLine.new()
	rule.color = GOLD_FAINT
	rule.thickness = 1
	t.set_stylebox("separator", "HSeparator", rule)
	var vrule := StyleBoxLine.new()
	vrule.color = GOLD_FAINT
	vrule.thickness = 1
	vrule.vertical = true
	t.set_stylebox("separator", "VSeparator", vrule)

	for type in ["VScrollBar", "HScrollBar"]:
		var track := StyleBoxFlat.new()
		track.bg_color = Color(0, 0, 0, 0.4)
		track.content_margin_left = 3
		track.content_margin_right = 3
		track.content_margin_top = 3
		track.content_margin_bottom = 3
		t.set_stylebox("scroll", type, track)
		t.set_stylebox("scroll_focus", type, track)
		for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
			var grab := StyleBoxFlat.new()
			grab.bg_color = GOLD_DIM if state == "grabber" else GOLD_BRIGHT
			t.set_stylebox(state, type, grab)

	var slider := StyleBoxFlat.new()
	slider.bg_color = IRON_DEEP
	slider.border_color = GOLD_DIM
	slider.set_border_width_all(1)
	slider.content_margin_top = 3
	slider.content_margin_bottom = 3
	var slider_fill := StyleBoxFlat.new()
	slider_fill.bg_color = GOLD.darkened(0.2)
	slider_fill.content_margin_top = 3
	slider_fill.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", slider)
	t.set_stylebox("grabber_area", "HSlider", slider_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", slider_fill)

	for type in ["TabContainer", "TabBar"]:
		t.set_stylebox("tab_selected", type, button_face("pressed"))
		t.set_stylebox("tab_unselected", type, button_face("disabled"))
		t.set_stylebox("tab_hovered", type, button_face("hover"))
		t.set_font_size("font_size", type, BUTTON_FONT)
		t.set_color("font_selected_color", type, GOLD_BRIGHT)
		t.set_font("font", type, numbers())
		t.set_color("font_unselected_color", type, TEXT_DIM)
		t.set_color("font_hovered_color", type, TEXT)
	t.set_stylebox("panel", "TabContainer", panel)

	t.set_stylebox("panel", "ItemList", glass_box(GOLD_DIM, GLASS, 1, 6.0))
	t.set_color("font_color", "ItemList", TEXT)
	t.set_color("font_selected_color", "ItemList", GOLD_BRIGHT)
	t.set_stylebox("selected", "ItemList", glass_box(GOLD_BRIGHT, PRESSED_BG, 1, 4.0))
	t.set_stylebox("selected_focus", "ItemList", glass_box(GOLD_BRIGHT, PRESSED_BG, 1, 4.0))
	t.set_stylebox("panel", "PopupMenu", glass_box(GOLD_DIM, GLASS_SOLID, 1, 6.0))
	t.set_color("font_hover_color", "PopupMenu", GOLD_BRIGHT)

	t.set_color("default_color", "RichTextLabel", TEXT)
	return t

## Per-screen touches the theme can't infer from type alone: labels named
## "...Title"/"TitleLabel" become brass condensed capitals, a
## "DimBackground" ColorRect becomes the veil.
static func style_screen(root: Node) -> void:
	for node in root.find_children("*", "Label", true, false):
		var n := String(node.name)
		if n == "TitleLabel" or n.ends_with("Title"):
			title_label(node, 26 if n == "TitleLabel" else 20)
	for node in root.find_children("DimBackground", "ColorRect", true, false):
		(node as ColorRect).color = VEIL

## Moves `node` into a steel plate (stepped frame, brass brackets, rivets)
## in its place, for screens whose content floats on the veil.
static func wrap_in_plate(node: Control, margin := 20) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "Plate"
	panel.add_theme_stylebox_override("panel", panel_box(margin))
	var parent := node.get_parent()
	var index := node.get_index()
	panel.size_flags_horizontal = node.size_flags_horizontal
	panel.size_flags_vertical = node.size_flags_vertical
	parent.remove_child(node)
	parent.add_child(panel)
	parent.move_child(panel, index)
	panel.add_child(node)
	return panel

## Gives a full-rect MarginContainer the shared tabbed-menu frame.
static func menu_margins(box: MarginContainer) -> void:
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("margin_left", MENU_SIDE)
	box.add_theme_constant_override("margin_right", MENU_SIDE)
	box.add_theme_constant_override("margin_top", MENU_TOP)
	box.add_theme_constant_override("margin_bottom", MENU_BOTTOM)

## True while a full-screen menu (inventory, character, pause, death...)
## is up - the combat HUD hides then rather than showing through the veil.
static func menu_open(tree: SceneTree) -> bool:
	for menu in tree.get_nodes_in_group("blocking_menu"):
		if menu.is_open():
			return true
	for menu in tree.get_nodes_in_group("full_screen_menu"):
		if menu.visible:
			return true
	return false

## Brass condensed capitals for a screen or panel title.
static func title_label(label: Label, size_px := 22) -> void:
	label.add_theme_font_override("font", title())
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", GOLD)
	label.add_theme_color_override("font_shadow_color", SHADOW)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.uppercase = true

## A section heading: brass chevrons, spaced capitals and a ticked rule
## (TerminalStyle.header).
static func section_header(text_value: String, size_px := 17) -> Control:
	return TerminalStyle.header(text_value, size_px)

## A centred brass rule with a small diamond (divider()) as a Control;
## `faint` draws it shorter and quieter, for gaps between button groups.
static func section_divider(faint := false) -> Control:
	var rule := Divider.new()
	rule.faint = faint
	rule.custom_minimum_size.y = 14.0 if faint else 20.0
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule

class Divider extends Control:
	var faint := false

	func _draw() -> void:
		var inset := size.x * (0.22 if faint else 0.04)
		if faint:
			draw_line(Vector2(inset, size.y / 2.0), Vector2(size.x - inset, size.y / 2.0), AetherStyle.GOLD_FAINT, 1.0)
		else:
			AetherStyle.divider(self, 0.0, size.y / 2.0, size.x, inset)

## Background for a stat row; every other row is a lighter steel band.
static func row_box(lit: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(STEEL_EDGE, 0.16) if lit else Color(0, 0, 0, 0)
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	return box
