extends BenchScene
class_name LabApparatus
## The Laboratory's blueprint area: a round-bottomed flask on a ring stand
## over a burner, a condenser arm to a receiving vial. The liquid takes the
## main material's colour, a swirl through it the secondary's, the cork and
## stand the trim's; the burner burns when there's fuel; sockets are small
## vials in a rack. Bubbles rise idly; Brew flashes the liquid to the rarity
## colour with rising vapour, a failure boils over and cracks the flask.

const FLASK_R := 52.0
const STAND := 40.0

func _flask() -> Vector2:
	return Vector2(size.x * 0.5 - 30.0, 146.0)

func focus() -> Vector2:
	return _flask() + Vector2(0, -FLASK_R - 30)

func _draw_backdrop() -> void:
	var c := _flask()
	# A tiled lab bench top.
	var top_y := c.y + FLASK_R + STAND
	var bench := Rect2(c.x - 280, top_y, 620, HEIGHT - top_y)
	draw_rect(bench, Color(0.16, 0.17, 0.16))
	draw_rect(Rect2(bench.position, Vector2(bench.size.x, 4)), Color(0.32, 0.34, 0.31))
	for x in range(int(bench.position.x) + 40, int(bench.end.x), 40):
		draw_line(Vector2(x, top_y + 4), Vector2(x, HEIGHT), Color(0, 0, 0, 0.25), 1.0)

func _draw_scene() -> void:
	var c := _flask()
	var now := Time.get_ticks_msec() * 0.001
	var liquid := color_or(&"main", Color(0.4, 0.75, 0.5))
	var swirl := color_or(&"secondary", liquid.lightened(0.3))
	var trim := color_or(&"trim", Color(0.55, 0.4, 0.25))
	var t := set_age()
	var brewed := set_ms != 0 and set_ok and t < 99.0
	var spoiled := set_ms != 0 and not set_ok and t < 99.0
	if brewed:
		liquid = liquid.lerp(shine_color, clampf(1.0 - absf(t - 0.4) / 0.6, 0.0, 1.0) * 0.8)
	if spoiled:
		liquid = liquid.lerp(Color(0.3, 0.26, 0.16), clampf(t / 0.4, 0.0, 1.0))
	draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(c - Vector2(150, 150), Vector2(300, 300)), false, Color(liquid.lerp(shine_color, 0.5), 0.12 + 0.3 * shine))
	# Ring stand in the trim, burner below.
	var base_y := c.y + FLASK_R + STAND
	draw_line(Vector2(c.x - 90, base_y), Vector2(c.x - 90, c.y - 120), trim.darkened(0.3), 4.0)
	draw_rect(Rect2(c.x - 112, base_y - 5, 60, 6), trim.darkened(0.4))
	draw_line(Vector2(c.x - 90, c.y + 6), Vector2(c.x - FLASK_R + 4, c.y + 6), trim.darkened(0.2), 3.0)
	draw_arc(c + Vector2(0, 6), FLASK_R - 4.0, PI * 0.05, PI * 0.95, 20, trim.darkened(0.15), 3.0)
	var burner := Vector2(c.x, base_y)
	draw_rect(Rect2(burner.x - 10, burner.y - 26, 20, 26), Color(0.4, 0.4, 0.42))
	draw_rect(Rect2(burner.x - 18, burner.y - 4, 36, 4), Color(0.3, 0.3, 0.32))
	var fuel := color_of(&"fuel")
	if fuel.a > 0.0 or brewed:
		var flick := 0.85 + 0.15 * sin(now * 23.0)
		var flame := PackedVector2Array([burner + Vector2(-8, -26), burner + Vector2(0, -26 - 26 * flick), burner + Vector2(8, -26)])
		draw_colored_polygon(flame, Color(0.35, 0.55, 1.0, 0.85))
		draw_colored_polygon(PackedVector2Array([flame[0] + Vector2(3, 0), flame[1] * 0.4 + flame[0] * 0.6 + Vector2(3, 0), flame[2] - Vector2(3, 0)]), Color(0.8, 0.9, 1.0, 0.9))
	# The flask: glass body, liquid in its lower part, a swirl, the neck.
	var neck := Rect2(c.x - 12, c.y - FLASK_R - 46, 24, 52)
	draw_rect(neck, Color(0.75, 0.88, 0.9, 0.16))
	var level := c.y - FLASK_R * 0.05
	draw_circle(c, FLASK_R, Color(0.75, 0.88, 0.9, 0.14))
	var pts := PackedVector2Array()
	var half := acos(clampf((level - c.y) / FLASK_R, -1.0, 1.0))
	for k in 33:
		var ang := PI * 0.5 - half + 2.0 * half * k / 32.0
		pts.append(c + Vector2.from_angle(ang) * (FLASK_R - 3.0))
	draw_colored_polygon(pts, Color(liquid, 0.85))
	draw_line(Vector2(c.x - sin(half) * (FLASK_R - 3), level), Vector2(c.x + sin(half) * (FLASK_R - 3), level), liquid.lightened(0.35), 2.0)
	var sw := PackedVector2Array()
	for k in 20:
		var f := k / 19.0
		sw.append(c + Vector2(-30 + 60 * f, 22 + sin(f * TAU * 1.2 + now * 1.5) * 9.0))
	draw_polyline(sw, Color(swirl, 0.75), 3.0)
	# Bubbles rising through the liquid.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bubbling := 4 + (10 if brewed and t < 1.5 else 0) + (14 if spoiled and t < 1.5 else 0)
	for i in bubbling:
		var speed := rng.randf_range(0.4, 0.9)
		var k := fmod(now * speed + rng.randf(), 1.0)
		var bx := c.x + rng.randf_range(-FLASK_R * 0.6, FLASK_R * 0.6)
		var by := c.y + FLASK_R * 0.8 - k * (c.y + FLASK_R * 0.8 - level)
		draw_arc(Vector2(bx, by), rng.randf_range(1.5, 3.5), 0.0, TAU, 8, Color(1, 1, 1, 0.5), 1.0)
	# Glass rim and highlight, the cork in the trim.
	draw_arc(c, FLASK_R, -PI * 0.5 + 0.22, PI * 1.5 - 0.22, 48, Color(0.85, 0.95, 1.0, 0.5), 2.0)
	draw_line(neck.position, neck.position + Vector2(0, neck.size.y - 4), Color(0.85, 0.95, 1.0, 0.5), 2.0)
	draw_line(neck.position + Vector2(neck.size.x, 0), neck.end - Vector2(0, 4), Color(0.85, 0.95, 1.0, 0.5), 2.0)
	draw_arc(c, FLASK_R - 10, PI * 1.08, PI * 1.38, 12, Color(1, 1, 1, 0.45), 3.0)
	draw_rect(Rect2(neck.position.x - 2, neck.position.y - 12, neck.size.x + 4, 14), trim)
	draw_rect(Rect2(neck.position.x - 2, neck.position.y - 12, neck.size.x + 4, 3), trim.lightened(0.25))
	# Condenser arm to a receiving vial on the right.
	var arm0 := Vector2(neck.end.x, neck.position.y + 14)
	var vial := Vector2(c.x + 150, c.y + 40)
	draw_line(arm0, vial + Vector2(-8, -60), Color(0.75, 0.88, 0.9, 0.35), 6.0)
	draw_line(arm0, vial + Vector2(-8, -60), Color(0.85, 0.95, 1.0, 0.25), 2.0)
	draw_rect(Rect2(vial + Vector2(-14, -58), Vector2(28, 70)), Color(0.75, 0.88, 0.9, 0.14))
	var fill := 0.25 + 0.5 * shine
	draw_rect(Rect2(vial + Vector2(-12, 10 - 66 * fill), Vector2(24, 66 * fill)), Color(liquid, 0.8))
	draw_rect(Rect2(vial + Vector2(-14, -58), Vector2(28, 70)), Color(0.85, 0.95, 1.0, 0.45), false, 1.5)
	# Socket vials in a small rack, left of the stand.
	var n := socket_colors.size()
	for i in n:
		var p := Vector2(c.x - 150 + i * 20, base_y - 10)
		var g := socket_colors[i]
		draw_rect(Rect2(p + Vector2(-6, -36), Vector2(12, 36)), Color(0.75, 0.88, 0.9, 0.16))
		if g.a > 0.0:
			draw_rect(Rect2(p + Vector2(-5, -20), Vector2(10, 19)), g)
		draw_rect(Rect2(p + Vector2(-6, -36), Vector2(12, 36)), Color(0.85, 0.95, 1.0, 0.4), false, 1.0)
	if n > 0:
		draw_rect(Rect2(c.x - 162, base_y - 16, 20 * n + 4, 4), trim.darkened(0.3))

## After Brew: vapour and sparkles; a failure foams over and cracks.
func _draw_set() -> void:
	if empty_text != "":
		return
	var t := set_age()
	if t > 2.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = set_ms
	var c := _flask()
	var mouth := c + Vector2(0, -FLASK_R - 58)
	var liquid := color_or(&"main", Color(0.4, 0.75, 0.5))
	if set_ok:
		for i in 8:
			var life := rng.randf_range(1.0, 1.9)
			var k := t / life
			if k >= 1.0:
				continue
			var p := mouth + Vector2(rng.randf_range(-8, 8) + sin(k * 6.0 + i) * 10.0, -90.0 * k)
			_fx.draw_circle(p, 6.0 + 18.0 * k, Color(shine_color.lerp(Color.WHITE, 0.5), 0.3 * (1.0 - k)))
		for i in 8:
			var k := clampf(t / 1.2, 0.0, 1.0)
			var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(30, 90) * k
			var s := 6.0 * (1.0 - k)
			_fx.draw_line(p - Vector2(s, 0), p + Vector2(s, 0), Color(1, 1, 1, 1.0 - k), 1.5)
			_fx.draw_line(p - Vector2(0, s), p + Vector2(0, s), Color(1, 1, 1, 1.0 - k), 1.5)
		return
	# Boil-over: foam out of the mouth and down the side, a crack, smoke.
	var a := clampf(2.0 - t, 0.0, 1.0)
	var k := clampf(t / 0.8, 0.0, 1.0)
	var foam := Color(liquid.lerp(Color(0.6, 0.55, 0.35), 0.5), 0.85 * a)
	for i in 10:
		var f := float(i) / 9.0
		var p := mouth + Vector2(16 + 10 * f, 70.0 * f * k)
		_fx.draw_circle(p, 7.0 - 3.0 * f, foam)
	_fx.draw_circle(mouth, 12.0 * k, foam)
	var crack := PackedVector2Array([c + Vector2(-40, -20), c + Vector2(-22, -6), c + Vector2(-30, 12), c + Vector2(-12, 28)])
	_fx.draw_polyline(crack, Color(AetherStyle.DANGER, a), 2.0)
	_fx.draw_polyline(crack, Color(1, 0.95, 0.9, a), 1.0)
	for i in 5:
		var life := rng.randf_range(1.2, 2.0)
		var q := t / life
		if q >= 1.0:
			continue
		_fx.draw_circle(mouth + Vector2(rng.randf_range(-10, 10), -80.0 * q), 8.0 + 22.0 * q, Color(0.22, 0.2, 0.14, 0.45 * (1.0 - q)))
