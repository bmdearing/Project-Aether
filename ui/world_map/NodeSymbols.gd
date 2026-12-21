class_name NodeSymbols
extends RefCounted
## Map symbols for Connections nodes, drawn with vector calls so they stay
## sharp at any zoom. Four silhouettes keep the families apart at a glance:
##   Settlement: round iron plate, ivory buildings that grow with the tier
##               (tent, house, house and tower, walled city, crowned city).
##   Holding:    hexagon in its kind's colour (WorldNodes.KIND_COLORS) with a
##               glyph; pips under it show other kinds of site it holds.
##   Outpost:    iron diamond with a watchtower.
##   Landmark:   verdigris shield with a standing stone, no level badge; a
##               gold pip marks a quest.
## Glyphs are drawn in a unit box (-1..1) scaled to the symbol.

const PLATE := Color(0.13, 0.11, 0.09)
const IVORY := Color(0.94, 0.89, 0.76)
const INK := Color(0.13, 0.1, 0.07)
const CROWN := Color(1.0, 0.8, 0.32)
const PORT := Color(0.45, 0.75, 1.0)
const RADIUS := {"camp": 9.0, "village": 10.5, "town": 12.0, "city": 13.5, "capital": 15.5}
const HOLDING_RADIUS := 10.5
const OUTPOST_RADIUS := 10.5
const LANDMARK_RADIUS := 10.5
const VERDIGRIS := Color("#2f6f68")
## Everything above is multiplied by this.
const SCALE := 1.6

## Radius of a node's symbol in pixels at scale 1.
static func radius(n: Dictionary) -> float:
	match str(n.type):
		"settlement":
			return float(RADIUS.get(n.size, 10.5)) * SCALE
		"outpost":
			return OUTPOST_RADIUS * SCALE
		"landmark":
			return LANDMARK_RADIUS * SCALE
	return HOLDING_RADIUS * SCALE

## Draws node `n` centred on `at`. `show_level` adds the level badge.
static func draw(ci: CanvasItem, n: Dictionary, at: Vector2, scale := 1.0, selected := false, show_level := true) -> void:
	var r := radius(n) * scale
	scale *= SCALE
	var dim: bool = n.get("flags", []).has("hidden")
	if selected:
		ci.draw_arc(at, r + 6.0 * scale, 0.0, TAU, 40, AetherStyle.GOLD_BRIGHT, 2.0, true)
	match str(n.type):
		"settlement":
			_settlement(ci, n, at, r, dim)
		"outpost":
			_outpost(ci, at, r, dim)
		"landmark":
			_landmark(ci, n, at, r, dim)
		_:
			_holding(ci, n, at, r, dim)
	if n.get("flags", []).has("port"):
		var p := at + Vector2(-r * 0.85, r * 0.85)
		ci.draw_circle(p, 4.0 * scale, Color(0, 0, 0, 0.85))
		ci.draw_circle(p, 3.0 * scale, PORT)
	if show_level and str(n.type) != "landmark":
		var font := AetherStyle.numbers()
		var s := str(n.get("level", 1))
		AetherStyle.text_outlined(ci, font, at + Vector2(r * 0.62, r + 4.0 * scale), s, int(round(12 * scale)), IVORY, 3, Color(0, 0, 0, 0.95))

# --- Families ----------------------------------------------------------------

static func _settlement(ci: CanvasItem, n: Dictionary, at: Vector2, r: float, dim: bool) -> void:
	var size := str(n.size)
	var owner_c: Color = WorldNodes.OWNER_COLORS.get(str(n.get("owner", "")), AetherStyle.BRONZE)
	var rim := CROWN if size == "capital" else AetherStyle.BRONZE
	ci.draw_circle(at, r + 2.5, Color(0, 0, 0, 0.75))
	ci.draw_circle(at, r, _dim(PLATE, dim))
	ci.draw_arc(at, r - 1.0, 0.0, TAU, 40, _dim(rim, dim), 2.0, true)
	if str(n.get("owner", "")) != "":
		ci.draw_arc(at, r + 1.5, 0.0, TAU, 40, _dim(owner_c, dim), 2.0, true)
	var g := r * 0.66
	var c := _dim(IVORY, dim)
	match size:
		"camp":
			_tent(ci, at, g, c)
		"village":
			_house(ci, at, g, c)
		"town":
			_town(ci, at, g, c)
		_:
			_city(ci, at, g, c)
	if size == "capital":
		_crown(ci, at + Vector2(0, -r - 4.0), r * 0.55, _dim(CROWN, dim))

static func _holding(ci: CanvasItem, n: Dictionary, at: Vector2, r: float, dim: bool) -> void:
	var kind := str(n.get("kind", "lumber_camp"))
	var fill := _dim(WorldNodes.KIND_COLORS.get(kind, Color.WHITE) as Color, dim)
	var hex := PackedVector2Array()
	for i in 6:
		hex.append(at + Vector2.from_angle(TAU * i / 6.0 + PI / 6.0) * r)
	ci.draw_colored_polygon(_grow(hex, at, 2.5), Color(0, 0, 0, 0.75))
	ci.draw_colored_polygon(hex, fill)
	ci.draw_polyline(_closed(_grow(hex, at, -1.0)), fill.lightened(0.35) if fill.get_luminance() < 0.45 else fill.darkened(0.35), 1.5, true)
	var ink := INK if fill.get_luminance() > 0.45 else IVORY
	var g := r * 0.62
	match kind:
		"hunting_ground":
			_claws(ci, at, g, ink)
		"quarry":
			_stones(ci, at, g, ink)
		"mine":
			_pick(ci, at, g, ink)
		"lumber_camp":
			_pine(ci, at, g, ink)
		"farm":
			_wheat(ci, at, g, ink)
		"greenhouse":
			_leaf(ci, at, g, ink, fill)
		"hunting_lodge":
			_arrow(ci, at, g, ink)
	_site_pips(ci, n, at, r, dim)

## One pip per other kind of site, under the hexagon.
static func _site_pips(ci: CanvasItem, n: Dictionary, at: Vector2, r: float, dim: bool) -> void:
	var own := str(WorldNodes.KIND_SITE.get(n.get("kind", ""), ""))
	var others: Array[String] = []
	for s in n.get("sites", []):
		var f := str(s.flag)
		if f != own and not others.has(f):
			others.append(f)
	var step := 9.0
	var x0 := -step * (others.size() - 1) * 0.5
	for i in others.size():
		var p := at + Vector2(x0 + step * i, r + 6.0)
		ci.draw_circle(p, 4.5, Color(0, 0, 0, 0.85))
		ci.draw_circle(p, 3.3, _dim(WorldNodes.site_color(others[i]), dim))

static func _outpost(ci: CanvasItem, at: Vector2, r: float, dim: bool) -> void:
	var d := PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])
	ci.draw_colored_polygon(_grow(d, at, 2.5), Color(0, 0, 0, 0.75))
	ci.draw_colored_polygon(d, _dim(PLATE, dim))
	ci.draw_polyline(_closed(_grow(d, at, -1.2)), _dim(AetherStyle.BRONZE, dim), 1.8, true)
	_tower(ci, at, r * 0.55, _dim(IVORY, dim))

static func _landmark(ci: CanvasItem, n: Dictionary, at: Vector2, r: float, dim: bool) -> void:
	var d := PackedVector2Array()
	for p: Vector2 in [Vector2(-0.85, -0.85), Vector2(0.85, -0.85), Vector2(0.85, 0.2), Vector2(0, 1.05), Vector2(-0.85, 0.2)]:
		d.append(at + p * r)
	ci.draw_colored_polygon(_grow(d, at, 2.5), Color(0, 0, 0, 0.75))
	ci.draw_colored_polygon(d, _dim(VERDIGRIS, dim))
	ci.draw_polyline(_closed(_grow(d, at, -1.2)), _dim(AetherStyle.BRONZE, dim), 1.8, true)
	_obelisk(ci, at + Vector2(0, -r * 0.12), r * 0.6, _dim(IVORY, dim))
	if n.get("flags", []).has("quest"):
		var q := at + Vector2(r * 0.85, -r * 0.85)
		ci.draw_circle(q, 6.4, Color(0, 0, 0, 0.85))
		ci.draw_circle(q, 4.8, _dim(CROWN, dim))

# --- Settlement glyphs --------------------------------------------------------

static func _tent(ci: CanvasItem, at: Vector2, g: float, c: Color) -> void:
	_poly(ci, at, g, [Vector2(-0.95, 0.7), Vector2(0, -0.8), Vector2(0.95, 0.7)], c)
	_poly(ci, at, g, [Vector2(-0.25, 0.7), Vector2(0, 0.1), Vector2(0.25, 0.7)], PLATE)

static func _house(ci: CanvasItem, at: Vector2, g: float, c: Color) -> void:
	_poly(ci, at, g, [Vector2(-0.75, 0.75), Vector2(-0.75, -0.05), Vector2(0, -0.8), Vector2(0.75, -0.05), Vector2(0.75, 0.75)], c)
	_poly(ci, at, g, [Vector2(-0.2, 0.75), Vector2(-0.2, 0.25), Vector2(0.2, 0.25), Vector2(0.2, 0.75)], PLATE)

static func _town(ci: CanvasItem, at: Vector2, g: float, c: Color) -> void:
	_poly(ci, at, g, [Vector2(-0.95, 0.75), Vector2(-0.95, 0.1), Vector2(-0.45, -0.4), Vector2(0.05, 0.1), Vector2(0.05, 0.75)], c)
	_poly(ci, at, g, [Vector2(0.2, 0.75), Vector2(0.2, -0.45), Vector2(0.55, -0.95), Vector2(0.9, -0.45), Vector2(0.9, 0.75)], c)
	_poly(ci, at, g, [Vector2(0.45, -0.15), Vector2(0.65, -0.15), Vector2(0.65, 0.15), Vector2(0.45, 0.15)], PLATE)

## A wall between two crenellated towers, a taller keep in the middle.
static func _city(ci: CanvasItem, at: Vector2, g: float, c: Color) -> void:
	_poly(ci, at, g, [Vector2(-0.95, 0.75), Vector2(-0.95, 0.15), Vector2(0.95, 0.15), Vector2(0.95, 0.75)], c)
	for tower: Vector3 in [Vector3(-0.95, -0.55, -0.35), Vector3(-0.28, -0.95, 0.28), Vector3(0.35, -0.55, 0.95)]:
		var x0 := tower.x
		var top := tower.y
		var x1 := tower.z
		var w := (x1 - x0) / 5.0
		var pts := [Vector2(x0, 0.75), Vector2(x0, top - 0.18)]
		for k in 5:
			var y := top - 0.18 if k % 2 == 0 else top
			pts.append(Vector2(x0 + w * k, y))
			pts.append(Vector2(x0 + w * (k + 1), y))
		pts.append(Vector2(x1, top - 0.18))
		pts.append(Vector2(x1, 0.75))
		_poly(ci, at, g, pts, c)
	_poly(ci, at, g, [Vector2(-0.14, 0.75), Vector2(-0.14, 0.38), Vector2(0, 0.26), Vector2(0.14, 0.38), Vector2(0.14, 0.75)], PLATE)

static func _crown(ci: CanvasItem, at: Vector2, g: float, c: Color) -> void:
	var pts := [Vector2(-1, 0.5), Vector2(-1, -0.45), Vector2(-0.5, 0.05), Vector2(0, -0.75), Vector2(0.5, 0.05), Vector2(1, -0.45), Vector2(1, 0.5)]
	_poly(ci, at, g * 1.25, pts, Color(0, 0, 0, 0.85))
	_poly(ci, at, g, pts, c)

static func _tower(ci: CanvasItem, at: Vector2, g: float, c: Color) -> void:
	_poly(ci, at, g, [Vector2(-0.45, 1.0), Vector2(-0.35, -0.45), Vector2(-0.6, -0.45), Vector2(-0.6, -0.85),
		Vector2(0.6, -0.85), Vector2(0.6, -0.45), Vector2(0.35, -0.45), Vector2(0.45, 1.0)], c)
	_line(ci, at, g, Vector2(0, -0.85), Vector2(0, -1.6), c, 1.5)
	_poly(ci, at, g, [Vector2(0, -1.6), Vector2(0.75, -1.4), Vector2(0, -1.2)], c)

## A pointed standing stone on a plinth.
static func _obelisk(ci: CanvasItem, at: Vector2, g: float, c: Color) -> void:
	_poly(ci, at, g, [Vector2(-0.34, 0.62), Vector2(-0.24, -0.62), Vector2(0, -1.0), Vector2(0.24, -0.62), Vector2(0.34, 0.62)], c)
	_poly(ci, at, g, [Vector2(-0.68, 0.98), Vector2(-0.68, 0.72), Vector2(0.68, 0.72), Vector2(0.68, 0.98)], c)

# --- Holding glyphs -----------------------------------------------------------

static func _claws(ci: CanvasItem, at: Vector2, g: float, c: Color) -> void:
	for k in 3:
		var x := -0.6 + 0.6 * k
		_poly(ci, at, g, [Vector2(x + 0.35, -0.9), Vector2(x + 0.12, -0.85), Vector2(x - 0.32, 0.85), Vector2(x - 0.1, 0.4)], c)

static func _stones(ci: CanvasItem, at: Vector2, g: float, c: Color) -> void:
	for b in [Rect2(-0.92, 0.12, 0.86, 0.62), Rect2(0.06, 0.12, 0.86, 0.62), Rect2(-0.43, -0.62, 0.86, 0.62)]:
		var rect: Rect2 = b
		_poly(ci, at, g, [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)], c)

static func _pick(ci: CanvasItem, at: Vector2, g: float, c: Color) -> void:
	_line(ci, at, g, Vector2(-0.65, 0.85), Vector2(0.35, -0.3), c, 2.2)
	var head := PackedVector2Array()
	for i in 9:
		var t := lerpf(-0.95, 0.95, i / 8.0)
		head.append(at + (Vector2(0.35, -0.3) + Vector2(1, 1).normalized() * t + Vector2(1, -1).normalized() * (0.32 - 0.45 * t * t)) * g)
	ci.draw_polyline(head, c, 2.6 * g / 6.5, true)

static func _pine(ci: CanvasItem, at: Vector2, g: float, c: Color) -> void:
	_poly(ci, at, g, [Vector2(-0.12, 0.95), Vector2(-0.12, 0.6), Vector2(0.12, 0.6), Vector2(0.12, 0.95)], c)
	_poly(ci, at, g, [Vector2(-0.8, 0.62), Vector2(0, -0.05), Vector2(0.8, 0.62)], c)
	_poly(ci, at, g, [Vector2(-0.62, 0.2), Vector2(0, -0.5), Vector2(0.62, 0.2)], c)
	_poly(ci, at, g, [Vector2(-0.42, -0.25), Vector2(0, -0.95), Vector2(0.42, -0.25)], c)

static func _wheat(ci: CanvasItem, at: Vector2, g: float, c: Color) -> void:
	_line(ci, at, g, Vector2(0, 0.95), Vector2(0, -0.75), c, 1.6)
	for k in 3:
		var y := 0.25 - 0.38 * k
		for side: float in [-1.0, 1.0]:
			var base := Vector2(0, y)
			var tip := Vector2(0.42 * side, y - 0.32)
			var mid := (base + tip) * 0.5
			var nrm := Vector2(-(tip - base).y, (tip - base).x).normalized() * 0.17
			_poly(ci, at, g, [base, mid + nrm, tip, mid - nrm], c)
	_poly(ci, at, g, [Vector2(0, -0.6), Vector2(0.12, -0.78), Vector2(0, -1.0), Vector2(-0.12, -0.78)], c)

static func _leaf(ci: CanvasItem, at: Vector2, g: float, c: Color, fill: Color) -> void:
	var pts: Array = []
	for i in 9:
		var t := i / 8.0
		pts.append(Vector2(-0.75, 0.75).lerp(Vector2(0.75, -0.75), t) + Vector2(-0.55, -0.55) * sin(PI * t))
	for i in range(7, 0, -1):
		var t := i / 8.0
		pts.append(Vector2(-0.75, 0.75).lerp(Vector2(0.75, -0.75), t) + Vector2(0.55, 0.55) * sin(PI * t))
	_poly(ci, at, g, pts, c)
	_line(ci, at, g, Vector2(-0.95, 0.95), Vector2(0.45, -0.45), fill, 1.4)

static func _arrow(ci: CanvasItem, at: Vector2, g: float, c: Color) -> void:
	_line(ci, at, g, Vector2(-0.8, 0.8), Vector2(0.4, -0.4), c, 2.0)
	_poly(ci, at, g, [Vector2(0.98, -0.98), Vector2(0.72, 0.0), Vector2(0.0, -0.72)], c)
	for k in 2:
		var o := Vector2(-0.82, 0.82) + Vector2(0.3, -0.3) * k
		_poly(ci, at, g, [o, o + Vector2(-0.12, -0.42), o + Vector2(0.12, -0.3), o + Vector2(0.15, -0.15)], c)
		_poly(ci, at, g, [o, o + Vector2(0.42, 0.12), o + Vector2(0.3, -0.12), o + Vector2(0.15, -0.15)], c)

# --- Helpers -----------------------------------------------------------------

static func _poly(ci: CanvasItem, at: Vector2, g: float, unit: Array, c: Color) -> void:
	var pts := PackedVector2Array()
	for p in unit:
		pts.append(at + (p as Vector2) * g)
	ci.draw_colored_polygon(pts, c)

static func _line(ci: CanvasItem, at: Vector2, g: float, a: Vector2, b: Vector2, c: Color, width: float) -> void:
	ci.draw_line(at + a * g, at + b * g, c, width * maxf(g / 6.5, 0.8), true)

static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	return pts + PackedVector2Array([pts[0]])

static func _grow(pts: PackedVector2Array, at: Vector2, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(at + (p - at) * ((p - at).length() + by) / maxf((p - at).length(), 0.001))
	return out

static func _dim(c: Color, dim: bool) -> Color:
	return c.darkened(0.45) if dim else c
