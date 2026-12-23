extends StationSlot
class_name TannerySlot
## A Tannery armour slot: a cut leather tag with a blunt right end, a saddle
## stitch round its edge and the material on a stamped disc.

const EDGE := Color(0.45, 0.3, 0.18)

func _init() -> void:
	super()
	custom_minimum_size = Vector2(200, 72)

func _tag(r: Rect2) -> PackedVector2Array:
	var cut := minf(16.0, r.size.y * 0.3)
	return PackedVector2Array([
		r.position, Vector2(r.end.x - cut, r.position.y), Vector2(r.end.x, r.position.y + cut),
		Vector2(r.end.x, r.end.y - cut), Vector2(r.end.x - cut, r.end.y), Vector2(r.position.x, r.end.y)])

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var hover := is_hovered()
	var shape := _tag(rect.grow(-1.0))
	draw_colored_polygon(shape, Color(0.23, 0.15, 0.09) if hover else Color(0.17, 0.11, 0.07))
	var edge := TanneryView.TAN if selected else (AetherStyle.GOLD if hover else EDGE)
	draw_polyline(shape + PackedVector2Array([shape[0]]), edge, 2.0 if selected else 1.0)
	var stitch := Color(glow_color, 0.4 + 0.5 * pulse()) if featured else Color(0.75, 0.62, 0.45, 0.5)
	var inner := _tag(rect.grow(-6.0))
	for i in inner.size():
		draw_dashed_line(inner[i], inner[(i + 1) % inner.size()], stitch, 1.5, 5.0)
	var c := Vector2(40, size.y * 0.5)
	draw_circle(c, 22.0, EDGE.darkened(0.35))
	draw_arc(c, 22.0, 0.0, TAU, 28, EDGE.lightened(0.15), 1.5)
	if key != &"":
		IconArt.draw(self, key, Rect2(c - Vector2(16, 16), Vector2(32, 32)))
	else:
		AetherStyle.diamond(self, c, 6.0, Color(0, 0, 0, 0), AetherStyle.GOLD_DIM)
	draw_texts(72.0)
	if dimmed:
		draw_colored_polygon(shape, Color(0, 0, 0, 0.5))
