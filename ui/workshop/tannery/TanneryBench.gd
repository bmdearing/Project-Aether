extends BenchScene
class_name TanneryBench
## The Tannery's blueprint area: the armour piece (StyleOutline) laid on a
## hide on a cutting table, its parts in the picked materials. Stitch runs a
## needle's thread round the piece; a failure tears it across.

const LINE := Color(0.93, 0.76, 0.52)
const SEW := 0.9

func _center() -> Vector2:
	return Vector2(size.x * 0.5, 170.0)

func focus() -> Vector2:
	return _center() + Vector2(0, -30)

func _hide() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		var k := 0.9 + 0.07 * sin(a * 5.0 + 0.6) + 0.04 * sin(a * 11.0)
		pts.append(_center() + Vector2(cos(a) * 205.0, sin(a) * 104.0) * k)
	return pts

func _draw_backdrop() -> void:
	var c := _center()
	var table := Rect2(c.x - 300, 84, 600, HEIGHT - 96)
	draw_rect(table, Color(0.2, 0.135, 0.08))
	for i in range(1, 5):
		var y := table.position.y + table.size.y * i / 5.0
		draw_line(Vector2(table.position.x, y), Vector2(table.end.x, y), Color(0, 0, 0, 0.3), 1.5)
	draw_rect(table, Color(0.38, 0.26, 0.15), false, 2.0)
	var skin := _hide()
	draw_colored_polygon(skin, Color(0.36, 0.25, 0.16))
	draw_polyline(skin + PackedVector2Array([skin[0]]), Color(0.52, 0.38, 0.24), 1.5)

func _draw_scene() -> void:
	var c := _center()
	draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(c - Vector2(170, 130), Vector2(340, 260)), false, Color(shine_color, 0.1 + 0.25 * shine))
	var shape := StyleOutline.shape_for(style, piece)
	StyleOutline.draw(self, shape, c, 0.95, colors, socket_colors, LINE)
	StyleOutline.draw_lit(self, shape, c, 0.95, lit, c + Vector2(182, 96))

func _draw_set() -> void:
	var t := set_age()
	if empty_text != "" or t > 1.6:
		return
	var fade := clampf((1.6 - t) / 0.7, 0.0, 1.0)
	var c := _center()
	if set_ok:
		var n := 60
		var sewn := int(n * clampf(t / SEW, 0.0, 1.0))
		var at := func(i: int) -> Vector2: return c + Vector2(cos(TAU * i / n - PI * 0.5) * 135.0, sin(TAU * i / n - PI * 0.5) * 98.0)
		for i in range(0, sewn, 2):
			_fx.draw_line(at.call(i), at.call(i + 1), Color(shine_color.lightened(0.3), fade), 2.5)
		if t < SEW:
			var tip: Vector2 = at.call(sewn)
			_fx.draw_line(tip, tip + Vector2(16, -12), Color(0.9, 0.9, 0.95), 2.0)
		return
	var tear := PackedVector2Array()
	var reach := clampf(t / 0.25, 0.05, 1.0)
	for i in 13:
		var u := i / 12.0 * reach
		tear.append(c + Vector2(lerpf(-110, 110, u), lerpf(-60, 60, u) + (9.0 if i % 2 == 0 else -9.0)))
	_fx.draw_polyline(tear, Color(0.03, 0.02, 0.015, fade), 7.0)
	_fx.draw_polyline(tear, Color(AetherStyle.DANGER, 0.7 * fade), 1.5)
