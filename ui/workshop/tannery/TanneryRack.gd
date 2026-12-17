extends Control
class_name TanneryRack
## A hide laced into a wooden stretching frame. At rest it is raw hide; a
## Tan sends a fleshing blade down it, leaving cured leather in the output's
## colour behind and shaking salt off, then the yield rises off the hide.

const HEIGHT := 250.0
const SWEEP := 0.9
const HOLD := 1.6

var hide_color := Color(0.54, 0.42, 0.29)
var leather_color := Color(0.45, 0.3, 0.18)
var output_text := ""
## msec of the last Tan (0 = none).
var tan_ms := 0

func _init() -> void:
	custom_minimum_size = Vector2(0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	queue_redraw()

func _frame_rect() -> Rect2:
	var w := minf(size.x - 40.0, 420.0)
	return Rect2(size.x * 0.5 - w * 0.5, 10, w, HEIGHT - 24)

## The hide's outline: an oval with four legs, a neck and a tail, nibbled.
func _hide_points(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 72:
		var a := TAU * i / 72.0
		# Legs on the diagonals, a pinched waist, neck and tail top and bottom.
		var legs := pow(maxf(0.0, -cos(4.0 * a)), 4.0) * 0.5
		var ends := pow(absf(sin(a)), 24.0) * 0.16
		var nibble := 0.03 * sin(a * 11.0) + 0.02 * sin(a * 23.0 + 1.3)
		var k := 0.64 + legs + ends + nibble
		pts.append(c + Vector2(cos(a) * rx * k, sin(a) * ry * k))
	return pts

func _draw() -> void:
	var f := _frame_rect()
	var wood := Color(0.34, 0.23, 0.13)
	var c := f.get_center()
	var rx := f.size.x * 0.42
	var ry := f.size.y * 0.44
	var pts := _hide_points(c, rx, ry)
	var age := (Time.get_ticks_msec() - tan_ms) * 0.001 if tan_ms != 0 else 99.0
	# How far down the blade has cured the hide (0..1), then fading back.
	var cured := 0.0
	var fade := 1.0
	if age < SWEEP:
		cured = age / SWEEP
	elif age < SWEEP + HOLD + 0.8:
		cured = 1.0
		fade = clampf(1.0 - (age - SWEEP - HOLD) / 0.8, 0.0, 1.0)
	# Lacing from the hide's edge to the frame, behind everything.
	for i in range(0, pts.size(), 6):
		var p := pts[i]
		var d := p - c
		# Lace to the nearer side of the frame, straight across.
		var to := Vector2(f.position.x if d.x < 0.0 else f.end.x, p.y) if absf(d.x) / f.size.x > absf(d.y) / f.size.y else Vector2(p.x, f.position.y if d.y < 0.0 else f.end.y)
		draw_line(p, to, Color(0.7, 0.6, 0.45, 0.7), 1.0)
	# The frame: four lashed poles.
	for r in [Rect2(f.position.x - 4, f.position.y - 4, f.size.x + 8, 9), Rect2(f.position.x - 4, f.end.y - 5, f.size.x + 8, 9)]:
		draw_rect(r, wood)
		draw_line(r.position, Vector2(r.end.x, r.position.y), wood.lightened(0.25), 1.0)
	for r in [Rect2(f.position.x - 5, f.position.y - 10, 9, f.size.y + 20), Rect2(f.end.x - 4, f.position.y - 10, 9, f.size.y + 20)]:
		draw_rect(r, wood.darkened(0.1))
		draw_line(r.position, Vector2(r.position.x, r.end.y), wood.lightened(0.2), 1.0)
	for corner in [f.position, Vector2(f.end.x, f.position.y), Vector2(f.position.x, f.end.y), f.end]:
		draw_rect(Rect2(corner - Vector2(7, 7), Vector2(14, 14)), Color(0.55, 0.45, 0.3), false, 2.0)
	# Raw hide: pale, pinkish and blotchy, so the cured leather stands out.
	var raw := hide_color.lerp(Color(0.86, 0.74, 0.66), 0.45)
	var colors := PackedColorArray()
	for p in pts:
		var shade := 0.88 + 0.12 * sin(p.x * 0.05) * cos(p.y * 0.07)
		colors.append(Color(raw.r * shade, raw.g * shade, raw.b * shade))
	draw_polygon(pts, colors)
	for i in 9:
		var blot := c + Vector2(sin(i * 2.4) * rx * 0.5, cos(i * 1.7) * ry * 0.45)
		draw_circle(blot, 10.0 + 6.0 * sin(i * 3.1), Color(raw.darkened(0.12), 0.35))
	draw_polyline(pts + PackedVector2Array([pts[0]]), raw.darkened(0.45), 1.5)
	# Cured part: the hide above the blade, clipped by row.
	if cured > 0.0:
		var top := c.y - ry * 1.1
		var bottom := top + (ry * 2.2) * cured
		var leather := Color(leather_color, fade)
		var clip := PackedVector2Array([Vector2(c.x - rx * 2.0, top), Vector2(c.x + rx * 2.0, top), Vector2(c.x + rx * 2.0, bottom), Vector2(c.x - rx * 2.0, bottom)])
		for part in Geometry2D.intersect_polygons(pts, clip):
			var shades := PackedColorArray()
			for p in part:
				var g := 0.78 + 0.2 * clampf(1.0 - (p - c).length() / rx, 0.0, 1.0)
				shades.append(Color(leather_color.r * g, leather_color.g * g, leather_color.b * g, fade))
			draw_polygon(part, shades)
			draw_polyline(part + PackedVector2Array([part[0]]), Color(leather_color.darkened(0.5), fade), 1.5)
		var span := _span(pts, bottom)
		if span.x >= span.y:
			span = Vector2(c.x - 20.0, c.x + 20.0)
		if age < SWEEP:
			var blade := Rect2(span.x - 14, bottom - 3, maxf(span.y - span.x, 40.0) + 28, 6)
			draw_rect(blade, Color(0.75, 0.75, 0.78))
			draw_line(blade.position, Vector2(blade.end.x, blade.position.y), Color(1, 1, 1, 0.8), 1.0)
			for handle in [blade.position.x - 18, blade.end.x]:
				draw_rect(Rect2(handle, bottom - 5, 18, 10), wood.lightened(0.1))
			var rng := RandomNumberGenerator.new()
			rng.seed = tan_ms
			for i in 26:
				var x := rng.randf_range(span.x, span.y)
				var fall := fmod(age * 3.0 + rng.randf(), 1.0)
				draw_circle(Vector2(x, bottom + 4 + fall * 40.0), 1.3, Color(0.95, 0.95, 0.92, 0.8 * (1.0 - fall)))
	# Yield rising off the hide.
	if age > SWEEP and age < SWEEP + HOLD + 0.8 and output_text != "":
		var rise := (age - SWEEP) * 18.0
		var w := AetherStyle.title().get_string_size(output_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		AetherStyle.text_outlined(self, AetherStyle.title(), Vector2(c.x - w * 0.5, c.y + 8 - rise), output_text, 22, Color(AetherStyle.GOLD_BRIGHT, fade))

## Left and right edges of the hide polygon on a row.
func _span(pts: PackedVector2Array, y: float) -> Vector2:
	var lo := INF
	var hi := -INF
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		if (a.y <= y and b.y > y) or (b.y <= y and a.y > y):
			var x := a.x + (y - a.y) / (b.y - a.y) * (b.x - a.x)
			lo = minf(lo, x)
			hi = maxf(hi, x)
	return Vector2(lo, hi)
