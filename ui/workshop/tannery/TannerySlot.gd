extends MaterialTile
class_name TannerySlot
## A Tannery input or output: a cut leather tag with a punched hole, a cord
## and a saddle stitch round the edge.

## The output tag: lighter, finished leather with a gold stitch.
var cured := false

func _init() -> void:
	super()
	custom_minimum_size = Vector2(124, 70)

func _draw() -> void:
	var hover := get_global_rect().has_point(get_global_mouse_position())
	var leather := Color(0.27, 0.17, 0.1) if cured else Color(0.17, 0.11, 0.07)
	if hover:
		leather = leather.lightened(0.08)
	var r := Rect2(Vector2.ZERO, size)
	var pts := _tag(r)
	draw_colored_polygon(pts, leather)
	# Grain: a few faint creases.
	for i in 5:
		var y := 10.0 + i * (size.y - 20.0) / 4.0
		draw_line(Vector2(26, y), Vector2(size.x - 22, y + 3.0 * sin(i * 1.7)), Color(0, 0, 0, 0.12), 1.0)
	var edge := TanneryView.TAN if cured else (AetherStyle.GOLD if hover else Color(0.45, 0.3, 0.18))
	draw_polyline(pts + PackedVector2Array([pts[0]]), edge, 1.5)
	# Saddle stitch just inside the edge.
	var inner := _tag(r.grow(-5.0))
	var stitch := Color(AetherStyle.GOLD, 0.75) if cured else Color(0.75, 0.62, 0.45, 0.55)
	for i in inner.size():
		var a := inner[i]
		var b := inner[(i + 1) % inner.size()]
		var n := int(a.distance_to(b) / 6.0)
		for k in range(0, n, 2):
			draw_line(a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), stitch, 1.0)
	# Punched hole and cord on the cut end.
	var hole := Vector2(size.x - 14, size.y * 0.5)
	draw_circle(hole, 4.5, Color(0.03, 0.025, 0.02))
	draw_arc(hole, 4.5, 0, TAU, 14, edge.darkened(0.2), 1.0)
	draw_line(hole, hole + Vector2(12, -10), Color(0.55, 0.42, 0.28), 2.0)
	if key != &"":
		IconArt.draw(self, key, Rect2(Vector2(10, size.y * 0.5 - 14), Vector2(28, 28)))
	var x := 40.0
	var tw := size.x - x - 18.0
	if heading != "":
		AetherStyle.text(self, AetherStyle.serif(), Vector2(x, 18), heading.to_upper(), 11, AetherStyle.GOLD, HORIZONTAL_ALIGNMENT_LEFT, tw)
	var font := AetherStyle.serif_text()
	var name := MaterialCatalog.name_of(key) if key != &"" else "None"
	# Shrink a long name a little before trimming it.
	var px := 14
	while px > 11 and font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > tw:
		px -= 1
	AetherStyle.text(self, font, Vector2(x, 36), _fit(font, name, px, tw), px, MaterialCatalog.color_of(key).lightened(0.2) if key != &"" else AetherStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, tw)
	if detail != "":
		AetherStyle.text(self, AetherStyle.numbers(), Vector2(x, 54), detail, 13, detail_color, HORIZONTAL_ALIGNMENT_LEFT, tw)
	if dimmed:
		draw_colored_polygon(pts, Color(0, 0, 0, 0.45))

## Square on the left, the right end cut to a blunt point.
func _tag(r: Rect2) -> PackedVector2Array:
	var cut := minf(18.0, r.size.y * 0.3)
	return PackedVector2Array([
		r.position, Vector2(r.end.x - cut, r.position.y), Vector2(r.end.x, r.position.y + cut),
		Vector2(r.end.x, r.end.y - cut), Vector2(r.end.x - cut, r.end.y), Vector2(r.position.x, r.end.y)])
