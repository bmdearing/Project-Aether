extends ProcessStage
class_name SmelterFurnace
## The Smelter's scene: a brick furnace with a crucible of molten metal on a
## cradle above it and an ingot mould on the floor. A batch roars the fire,
## tips the crucible to pour into the mould, and the ingot cools from
## white-hot to the output metal's colour.

const HEAT := 0.5
const TIP := 0.4
const POUR := 0.8
const COOL := 1.8
const TILT := 1.15

const HOT := Color(1.0, 0.62, 0.22)
const WHITE_HOT := Color(1.0, 0.92, 0.7)

func _draw() -> void:
	var t := age()
	var now := Time.get_ticks_msec() * 0.001
	var cx := size.x * 0.5
	var floor_y := size.y - 6.0
	var roar := clampf(1.0 - absf(t - HEAT * 0.6) / (HEAT + 0.6), 0.0, 1.0) if t < 3.0 else 0.0
	_draw_furnace(Rect2(cx - 230, 120, 210, floor_y - 120), now, roar)
	# Crucible tilt over the pour, then back.
	var tip := 0.0
	if t < HEAT + TIP + POUR + 0.4:
		tip = smoothstep(HEAT, HEAT + TIP, t) * (1.0 - smoothstep(HEAT + TIP + POUR, HEAT + TIP + POUR + 0.4, t))
	var pivot := Vector2(cx - 70, 76)
	_draw_cradle(pivot, cx)
	_draw_crucible(pivot, tip * TILT, now)
	var mould := Rect2(cx + 40, floor_y - 26, 160, 22)
	var fill := clampf((t - HEAT - TIP) / POUR, 0.0, 1.0) if t < 99.0 else 0.0
	# Stream from the lip into the mould while pouring.
	if t > HEAT + TIP * 0.7 and t < HEAT + TIP + POUR:
		var to := Vector2(mould.get_center().x - 20, mould.position.y + 6)
		var ctrl := Vector2(pivot.x + 70, pivot.y - 10)
		var pts := PackedVector2Array()
		for i in 13:
			var u := i / 12.0
			pts.append(pivot.lerp(ctrl, u).lerp(ctrl.lerp(to, u), u))
		draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(to - Vector2(60, 40), Vector2(120, 80)), false, Color(HOT, 0.5))
		draw_polyline(pts, Color(HOT, 0.6), 7.0)
		draw_polyline(pts, WHITE_HOT, 3.0)
	_draw_mould(mould, fill, t)
	rise_text(mould.get_center() + Vector2(0, -30), HEAT + TIP + POUR * 0.6, COOL + 0.6)

## Brick body, an arched firebox with coals and a chimney.
func _draw_furnace(r: Rect2, now: float, roar: float) -> void:
	var brick := Color(0.3, 0.17, 0.12)
	var mortar := Color(0.12, 0.09, 0.08)
	# Chimney behind.
	draw_rect(Rect2(r.position.x + 30, 0, 46, r.position.y), brick.darkened(0.3))
	draw_rect(Rect2(r.position.x + 24, 0, 58, 8), brick.darkened(0.1))
	draw_rect(r, mortar)
	var row := 0
	for y in range(int(r.position.y), int(r.end.y), 14):
		var off := 14 if row % 2 == 1 else 0
		for x in range(int(r.position.x) - off, int(r.end.x), 28):
			var b := Rect2(maxf(x, r.position.x) + 1, y + 1, minf(x + 28, r.end.x) - maxf(x, r.position.x) - 2, 12)
			if b.size.x > 2.0:
				var v := 0.85 + 0.15 * sin(x * 0.37 + y * 0.91)
				draw_rect(b, Color(brick.r * v, brick.g * v, brick.b * v))
		row += 1
	draw_rect(Rect2(r.position.x - 6, r.position.y - 8, r.size.x + 12, 10), Color(0.22, 0.2, 0.19))
	# Firebox: an arch with coals; it roars during a batch.
	var mouth := Rect2(r.position.x + 50, r.end.y - 62, 110, 62)
	var flick := 0.8 + 0.2 * sin(now * 7.0) * sin(now * 3.3)
	draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(mouth.get_center() - Vector2(150, 90), Vector2(300, 180)), false, Color(HOT, (0.35 + 0.45 * roar) * flick))
	var arch := PackedVector2Array([Vector2(mouth.position.x, mouth.end.y)])
	for i in 13:
		var a := PI + PI * i / 12.0
		arch.append(Vector2(mouth.get_center().x + cos(a) * mouth.size.x * 0.5, mouth.position.y + 28 + sin(a) * 28))
	arch.append(mouth.end)
	draw_colored_polygon(arch, Color(0.05, 0.03, 0.02))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 22:
		var p := Vector2(mouth.position.x + 10 + rng.randf() * (mouth.size.x - 20), mouth.end.y - 6 - rng.randf() * 14)
		var glow := 0.4 + 0.6 * absf(sin(now * rng.randf_range(1.0, 2.5) + i))
		draw_circle(p, rng.randf_range(4, 7), Color(0.08, 0.05, 0.04))
		draw_circle(p, 3.5, Color(1.0, 0.45 + 0.3 * glow * (0.5 + roar), 0.1, 0.5 + 0.5 * glow))
	# Flames licking up, taller when it roars.
	for i in 5:
		var fx := mouth.position.x + 20 + i * 18
		var h := (14.0 + 10.0 * sin(now * 6.0 + i * 1.7)) * (1.0 + roar)
		draw_colored_polygon(PackedVector2Array([Vector2(fx - 7, mouth.end.y - 10), Vector2(fx + 7, mouth.end.y - 10), Vector2(fx + 2 * sin(now * 9.0 + i), mouth.end.y - 10 - h)]), Color(1.0, 0.55, 0.15, 0.75))
	draw_polyline(arch, Color(0.4, 0.3, 0.25), 2.0)
	# Sparks up the chimney while it roars.
	if roar > 0.05:
		var sr := RandomNumberGenerator.new()
		sr.seed = play_ms
		for i in 18:
			var ph := fmod(now * sr.randf_range(0.6, 1.2) + sr.randf(), 1.0)
			var p := Vector2(r.position.x + 40 + sr.randf() * 26 + sin(now * 3.0 + i) * 6.0, r.position.y - ph * r.position.y)
			draw_circle(p, 1.5, Color(1.0, 0.7, 0.3, roar * (1.0 - ph)))

## Two iron posts with a cross-bar holding the crucible's pivot.
func _draw_cradle(pivot: Vector2, _cx: float) -> void:
	var iron := Color(0.16, 0.15, 0.14)
	draw_line(Vector2(pivot.x - 70, 112), Vector2(pivot.x - 54, pivot.y - 30), iron, 5.0)
	draw_line(Vector2(pivot.x + 16, 112), Vector2(pivot.x, pivot.y - 30), iron, 5.0)
	draw_line(Vector2(pivot.x - 54, pivot.y - 30), Vector2(pivot.x, pivot.y - 30), iron, 4.0)
	draw_line(Vector2(pivot.x, pivot.y - 30), pivot, iron, 3.0)
	draw_circle(pivot, 4.0, Color(0.3, 0.28, 0.26))

## The crucible hangs from its lip; tilting turns it about that lip.
func _draw_crucible(pivot: Vector2, angle: float, now: float) -> void:
	var local := PackedVector2Array([Vector2(-90, 0), Vector2(0, 0), Vector2(-12, 58), Vector2(-78, 58)])
	var body := PackedVector2Array()
	for p in local:
		body.append(pivot + p.rotated(angle))
	var hot := output_color.lerp(HOT, 0.55)
	draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(pivot + Vector2(-45, 10).rotated(angle) - Vector2(80, 60), Vector2(160, 120)), false, Color(HOT, 0.25))
	draw_colored_polygon(body, Color(0.2, 0.17, 0.15))
	draw_polyline(body + PackedVector2Array([body[0]]), Color(0.45, 0.38, 0.32), 1.5)
	# Molten metal near the rim, shimmering.
	var surface := PackedVector2Array()
	for p in [Vector2(-86, 4), Vector2(-4, 4), Vector2(-6, 14), Vector2(-84, 14)]:
		surface.append(pivot + p.rotated(angle))
	var shimmer := 0.85 + 0.15 * sin(now * 4.0)
	draw_colored_polygon(surface, Color(hot.r * shimmer, hot.g * shimmer, hot.b * shimmer))
	draw_line(surface[0], surface[1], WHITE_HOT, 2.0)
	# A glowing band low on the body where the fire reaches it.
	draw_line(pivot + Vector2(-80, 46).rotated(angle), pivot + Vector2(-10, 46).rotated(angle), Color(HOT, 0.5), 3.0)

## The mould: an iron trough; the ingot fills it and cools.
func _draw_mould(r: Rect2, fill: float, t: float) -> void:
	draw_rect(Rect2(r.position - Vector2(6, 4), r.size + Vector2(12, 8)), Color(0.12, 0.11, 0.1))
	draw_rect(r, Color(0.03, 0.028, 0.025))
	draw_line(r.position - Vector2(6, 4), Vector2(r.end.x + 6, r.position.y - 4), Color(0.4, 0.37, 0.34), 1.0)
	if fill <= 0.0:
		return
	var cool := clampf((t - HEAT - TIP - POUR) / COOL, 0.0, 1.0)
	var c := WHITE_HOT.lerp(HOT, clampf(cool * 2.0, 0.0, 1.0)).lerp(output_color, clampf(cool * 1.4 - 0.4, 0.0, 1.0))
	var ingot := Rect2(r.position + Vector2(3, r.size.y * (1.0 - fill) + 2), Vector2(r.size.x - 6, (r.size.y - 4) * fill))
	if cool < 1.0:
		draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(r.get_center() - Vector2(120, 50), Vector2(240, 100)), false, Color(HOT, 0.45 * (1.0 - cool)))
	draw_rect(ingot, c)
	draw_line(ingot.position, Vector2(ingot.end.x, ingot.position.y), c.lightened(0.35), 2.0)
