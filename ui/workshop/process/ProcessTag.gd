extends MaterialTile
class_name ProcessTag
## An input or output in a processing station's screen, in the station's
## look: a cut leather tag (Tannery), a riveted iron plate (Smelter) or a
## brass-rimmed label (Refinery).

enum Look { LEATHER, IRON, BRASS }

var look := Look.LEATHER
## The output: lighter, trimmed in the station's accent.
var finished := false
var accent := AetherStyle.GOLD
## Shown instead of the material name (an output that isn't a material).
var title_text := ""
var title_color := AetherStyle.TEXT

func _init() -> void:
	super()
	custom_minimum_size = Vector2(124, 70)

func _draw() -> void:
	var hover := get_global_rect().has_point(get_global_mouse_position())
	var r := Rect2(Vector2.ZERO, size)
	var pts := _shape(r)
	var fill := _fill()
	if hover:
		fill = fill.lightened(0.08)
	draw_colored_polygon(pts, fill)
	var edge := accent if finished else (AetherStyle.GOLD if hover else _edge())
	match look:
		Look.LEATHER: _dress_leather(r, edge)
		Look.IRON: _dress_iron(r)
		Look.BRASS: _dress_brass(r)
	draw_polyline(pts + PackedVector2Array([pts[0]]), edge, 1.5)
	if key != &"":
		IconArt.draw(self, key, Rect2(Vector2(10, size.y * 0.5 - 14), Vector2(28, 28)))
	var x := 40.0
	var tw := size.x - x - (18.0 if look == Look.LEATHER else 8.0)
	if heading != "":
		AetherStyle.text(self, AetherStyle.serif(), Vector2(x, 18), heading.to_upper(), 11, AetherStyle.GOLD, HORIZONTAL_ALIGNMENT_LEFT, tw)
	var font := AetherStyle.serif_text()
	var name := title_text if title_text != "" else (MaterialCatalog.name_of(key) if key != &"" else "None")
	# Shrink a long name a little before trimming it.
	var px := 14
	while px > 11 and font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > tw:
		px -= 1
	AetherStyle.text(self, font, Vector2(x, 36), _fit(font, name, px, tw), px, (title_color if title_text != "" else (AetherStyle.readable(MaterialCatalog.color_of(key).lightened(0.2)) if key != &"" else AetherStyle.TEXT_DIM)), HORIZONTAL_ALIGNMENT_LEFT, tw)
	if detail != "":
		AetherStyle.text(self, AetherStyle.numbers(), Vector2(x, 54), detail, 13, detail_color, HORIZONTAL_ALIGNMENT_LEFT, tw)
	if dimmed:
		draw_colored_polygon(pts, Color(0, 0, 0, 0.45))

func _fill() -> Color:
	match look:
		Look.IRON: return Color(0.11, 0.1, 0.095) if finished else Color(0.075, 0.07, 0.065)
		Look.BRASS: return Color(0.16, 0.13, 0.08) if finished else Color(0.1, 0.085, 0.06)
	return Color(0.27, 0.17, 0.1) if finished else Color(0.17, 0.11, 0.07)

func _edge() -> Color:
	match look:
		Look.IRON: return AetherStyle.BRONZE_DARK.lightened(0.25)
		Look.BRASS: return Color(0.62, 0.48, 0.25)
	return Color(0.45, 0.3, 0.18)

func _shape(r: Rect2) -> PackedVector2Array:
	match look:
		Look.LEATHER:
			# Square on the left, the right end cut to a blunt point.
			var cut := minf(18.0, r.size.y * 0.3)
			return PackedVector2Array([
				r.position, Vector2(r.end.x - cut, r.position.y), Vector2(r.end.x, r.position.y + cut),
				Vector2(r.end.x, r.end.y - cut), Vector2(r.end.x - cut, r.end.y), Vector2(r.position.x, r.end.y)])
		Look.BRASS:
			return _rounded(r, 9.0)
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])

func _rounded(r: Rect2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var corners := [Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad), Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad)]
	for i in 4:
		for k in 5:
			var a := -PI * 0.5 + (i + k / 4.0) * PI * 0.5
			pts.append(corners[i] + Vector2(cos(a), sin(a)) * rad)
	return pts

## Creases, a saddle stitch and a punched hole with its cord.
func _dress_leather(r: Rect2, edge: Color) -> void:
	for i in 5:
		var y := 10.0 + i * (size.y - 20.0) / 4.0
		draw_line(Vector2(26, y), Vector2(size.x - 22, y + 3.0 * sin(i * 1.7)), Color(0, 0, 0, 0.12), 1.0)
	var inner := _shape(r.grow(-5.0))
	var stitch := Color(AetherStyle.GOLD, 0.75) if finished else Color(0.75, 0.62, 0.45, 0.55)
	for i in inner.size():
		var a := inner[i]
		var b := inner[(i + 1) % inner.size()]
		var n := int(a.distance_to(b) / 6.0)
		for k in range(0, n, 2):
			draw_line(a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), stitch, 1.0)
	var hole := Vector2(size.x - 14, size.y * 0.5)
	draw_circle(hole, 4.5, Color(0.03, 0.025, 0.02))
	draw_arc(hole, 4.5, 0, TAU, 14, edge.darkened(0.2), 1.0)
	draw_line(hole, hole + Vector2(12, -10), Color(0.55, 0.42, 0.28), 2.0)

## A bevel and four rivets.
func _dress_iron(_r: Rect2) -> void:
	draw_line(Vector2(1, 1), Vector2(size.x - 1, 1), Color(1, 0.9, 0.75, 0.12), 1.0)
	draw_line(Vector2(1, size.y - 1), Vector2(size.x - 1, size.y - 1), Color(0, 0, 0, 0.6), 1.0)
	if finished:
		draw_rect(Rect2(2, size.y - 5, size.x - 4, 3), Color(accent, 0.35))
	for c in [Vector2(5, 5), Vector2(size.x - 5, 5), Vector2(5, size.y - 5), Vector2(size.x - 5, size.y - 5)]:
		draw_circle(c, 2.0, AetherStyle.BRONZE.darkened(0.35))
		draw_circle(c - Vector2(0.6, 0.6), 0.8, AetherStyle.GOLD_BRIGHT.darkened(0.3))

## A second, inner brass rim and a glint along the top.
func _dress_brass(r: Rect2) -> void:
	var inner := _rounded(r.grow(-4.0), 6.0)
	draw_polyline(inner + PackedVector2Array([inner[0]]), Color(0.78, 0.62, 0.32, 0.45), 1.0)
	draw_line(Vector2(12, 2), Vector2(size.x * 0.45, 2), Color(1, 0.92, 0.7, 0.3), 1.0)
