extends BenchScene
class_name EngineeringRig
## The Engineering Bench's blueprint area: a clockwork device on a drafting
## table, drawn over a blueprint sheet. The housing takes the main material's
## colour, the big drive gear the secondary's, the small gears and pipes the
## trim's; a fuel lamp warms a little boiler; sockets are lenses on the
## housing. Gears turn idly; Assemble spins them up with a puff of steam,
## a failure jams them and throws teeth and a spring.

const GEAR_R := 46.0
const SPIN_UP := 1.4

func _center() -> Vector2:
	return Vector2(size.x * 0.5, 166.0)

func focus() -> Vector2:
	return _center() + Vector2(-34, -20)

## Gear angle: an idle turn, sped up after a good Assemble, stopped by a jam.
func _turn() -> float:
	var now := Time.get_ticks_msec() * 0.001
	var t := set_age()
	if set_ms != 0 and not set_ok and t < 99.0:
		var stop := (set_ms * 0.001) + 0.15
		return stop * 0.35 + sin(minf(t, 1.2) * 40.0) * 0.04 * maxf(0.0, 1.0 - t)
	var spin := now * 0.35
	if set_ms != 0 and t < SPIN_UP:
		spin += 6.0 * (t - t * t / (2.0 * SPIN_UP))
	elif set_ms != 0:
		spin += 6.0 * SPIN_UP * 0.5
	return spin

func _draw_backdrop() -> void:
	var c := _center()
	# Drafting table and a blueprint sheet with its grid and a faint plan.
	var table := Rect2(c.x - 310, c.y + 52, 620, HEIGHT - c.y - 52)
	draw_rect(table, Color(0.24, 0.16, 0.09))
	draw_rect(Rect2(table.position, Vector2(table.size.x, 4)), Color(0.38, 0.26, 0.15))
	var sheet := Rect2(c.x - 190, 72, 380, c.y + 50 - 72)
	draw_rect(sheet.grow(3), Color(0.08, 0.14, 0.24, 0.7))
	draw_rect(sheet, Color(0.11, 0.22, 0.38, 0.85))
	var line := Color(0.6, 0.78, 0.95, 0.12)
	for x in range(int(sheet.position.x) + 16, int(sheet.end.x), 16):
		draw_line(Vector2(x, sheet.position.y), Vector2(x, sheet.end.y), line, 1.0)
	for y in range(int(sheet.position.y) + 16, int(sheet.end.y), 16):
		draw_line(Vector2(sheet.position.x, y), Vector2(sheet.end.x, y), line, 1.0)
	var plan := Color(0.75, 0.88, 1.0, 0.28)
	draw_arc(Vector2(sheet.position.x + 60, sheet.position.y + 50), 30, 0, TAU, 32, plan, 1.0)
	draw_arc(Vector2(sheet.end.x - 56, sheet.end.y - 44), 22, 0, TAU, 28, plan, 1.0)
	draw_line(Vector2(sheet.position.x + 20, sheet.end.y - 14), Vector2(sheet.position.x + 150, sheet.end.y - 14), plan, 1.0)
	# Pins in the sheet's corners.
	for p in [sheet.position, Vector2(sheet.end.x, sheet.position.y)]:
		draw_circle(p + Vector2(6 if p.x < c.x else -6, 6), 3.0, Color(0.75, 0.2, 0.15))

func _draw_scene() -> void:
	if colors.has(&"body"):
		_draw_gun()
		return
	var c := _center()
	var housing := color_or(&"main", Color(0.62, 0.55, 0.42))
	var drive := color_or(&"secondary", Color(0.78, 0.6, 0.3))
	var trim := color_or(&"trim", Color(0.7, 0.5, 0.3))
	var a := _turn()
	draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(c - Vector2(170, 150), Vector2(340, 300)), false, Color(shine_color, 0.1 + 0.25 * shine))
	# The housing: a rounded case on feet, a riveted face plate.
	var case_r := Rect2(c.x - 120, c.y - 40, 240, 88)
	draw_rect(Rect2(case_r.position.x + 14, case_r.end.y, 22, 8), housing.darkened(0.45))
	draw_rect(Rect2(case_r.end.x - 36, case_r.end.y, 22, 8), housing.darkened(0.45))
	draw_rect(case_r, housing.darkened(0.3))
	draw_rect(case_r.grow(-6), housing.darkened(0.05))
	draw_rect(Rect2(case_r.position + Vector2(6, 6), Vector2(case_r.size.x - 12, 4)), housing.lightened(0.25))
	for x in [case_r.position.x + 12, case_r.end.x - 12]:
		for y in [case_r.position.y + 12, case_r.end.y - 12]:
			draw_circle(Vector2(x, y), 2.5, housing.lightened(0.35))
	# Pipe from the boiler on the right, in the trim.
	var boiler := c + Vector2(150, 8)
	draw_line(case_r.end - Vector2(0, 60), boiler + Vector2(-20, -20), trim.darkened(0.2), 6.0)
	draw_line(case_r.end - Vector2(0, 60), boiler + Vector2(-20, -20), trim.lightened(0.2), 2.0)
	draw_rect(Rect2(boiler - Vector2(22, 34), Vector2(44, 64)), trim.darkened(0.25))
	draw_rect(Rect2(boiler - Vector2(18, 30), Vector2(10, 56)), trim.lightened(0.15))
	var fuel := color_of(&"fuel")
	if fuel.a > 0.0:
		var flick := 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.02)
		draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(boiler + Vector2(-26, 22), Vector2(52, 30)), false, Color(1.0, 0.55, 0.2, 0.7 * flick))
	# Gears: the drive gear in the secondary, two small ones in the trim.
	var g1 := c + Vector2(-34, -20)
	draw_gear(self, g1, GEAR_R, 14, a, drive)
	draw_gear(self, g1 + Vector2(GEAR_R + 22, 22), 26.0, 9, -a * GEAR_R / 26.0 + 0.2, trim)
	draw_gear(self, g1 + Vector2(-GEAR_R - 10, 30), 20.0, 7, -a * GEAR_R / 20.0, trim.darkened(0.1))
	# Socket lenses along the face plate.
	var n := socket_colors.size()
	for i in n:
		var p := Vector2(case_r.end.x - 26 - i * 22, case_r.end.y - 22)
		draw_circle(p, 8.0, housing.lightened(0.2))
		var g := socket_colors[i]
		draw_circle(p, 6.0, g if g.a > 0.0 else Color(0.05, 0.05, 0.06))
		draw_circle(p + Vector2(-2, -2), 1.8, Color(1, 1, 1, 0.7 if g.a > 0.0 else 0.25))

## A spur gear: teeth, a rim, spokes and a hub.
static func draw_gear(ci: CanvasItem, c: Vector2, r: float, teeth: int, angle: float, col: Color) -> void:
	var pts := PackedVector2Array()
	var inner := r * 0.8
	for k in teeth:
		var base := angle + TAU * k / teeth
		var w := TAU / teeth
		pts.append(c + Vector2.from_angle(base) * inner)
		pts.append(c + Vector2.from_angle(base + w * 0.12) * r)
		pts.append(c + Vector2.from_angle(base + w * 0.42) * r)
		pts.append(c + Vector2.from_angle(base + w * 0.54) * inner)
	ci.draw_colored_polygon(pts, col.darkened(0.2))
	ci.draw_circle(c, inner * 0.94, col)
	ci.draw_circle(c, inner * 0.72, col.darkened(0.45))
	for s in 4:
		var d := Vector2.from_angle(angle + TAU * s / 4.0)
		ci.draw_line(c + d * inner * 0.2, c + d * inner * 0.74, col.darkened(0.05), maxf(r * 0.1, 2.0))
	ci.draw_circle(c, r * 0.18, col.lightened(0.2))
	ci.draw_circle(c, r * 0.07, col.darkened(0.6))
	ci.draw_arc(c, inner * 0.9, PI * 1.1, PI * 1.6, 12, Color(1, 1, 1, 0.3), 1.5)

## After Assemble: steam puffs and a bright click; a jam throws teeth.
func _draw_set() -> void:
	if empty_text != "":
		return
	var t := set_age()
	if t > 1.8:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = set_ms
	var g1 := focus()
	var boiler := _center() + Vector2(150, -26)
	if set_ok:
		for i in 7:
			var life := rng.randf_range(0.9, 1.6)
			var k := t / life
			if k >= 1.0:
				continue
			var p := boiler + Vector2(rng.randf_range(-10, 10) + 30.0 * k, -70.0 * k)
			var r := 8.0 + 22.0 * k
			_fx.draw_circle(p, r, Color(0.92, 0.94, 0.96, 0.32 * (1.0 - k)))
		var flash := clampf(1.0 - t / 0.4, 0.0, 1.0)
		_fx.draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(g1 - Vector2(80, 80), Vector2(160, 160)), false, Color(shine_color.lightened(0.4), 0.55 * flash))
		return
	# Jam: teeth fly off the drive gear, a spring bounces out, dark smoke.
	var a := clampf(1.8 - t, 0.0, 1.0)
	for i in 6:
		var ang := rng.randf_range(-PI * 0.95, -PI * 0.05)
		var v := Vector2.from_angle(ang) * rng.randf_range(80.0, 170.0)
		var p := g1 + Vector2.from_angle(ang) * GEAR_R + v * t + Vector2(0, 320.0) * t * t * 0.5
		var s := 4.0
		_fx.draw_colored_polygon(PackedVector2Array([p + Vector2(-s, s), p + Vector2(-s * 0.6, -s), p + Vector2(s * 0.6, -s), p + Vector2(s, s)]), Color(color_or(&"secondary", Color(0.78, 0.6, 0.3)), a))
	var sp := g1 + Vector2(40, -30) + Vector2(90, -120) * t + Vector2(0, 360) * t * t * 0.5
	var coil := PackedVector2Array()
	for k in 24:
		coil.append(sp + Vector2(k * 1.6, sin(k * 1.4) * 6.0))
	_fx.draw_polyline(coil, Color(0.85, 0.85, 0.88, a), 1.5)
	for i in 4:
		var k := clampf(t / 1.6, 0.0, 1.0)
		_fx.draw_circle(g1 + Vector2(rng.randf_range(-30, 30), -20.0 - 60.0 * k - i * 10), 10.0 + 18.0 * k, Color(0.15, 0.12, 0.1, 0.4 * (1.0 - k)))
	_fx.draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(g1 - Vector2(60, 60), Vector2(120, 120)), false, Color(AetherStyle.DANGER, 0.5 * clampf(1.0 - t / 0.5, 0.0, 1.0)))

const GUN_EMPTY := Color(0.42, 0.58, 0.82, 0.22)
const GUN_LINE := Color(0.62, 0.78, 1.0, 0.75)

## Gun styles: a side-on gun whose parts take their materials' colours; an
## unfilled part is a blueprint outline. A good Assemble flashes the muzzle,
## a jam rattles the gun.
func _draw_gun() -> void:
	var c := _center() + Vector2(10, -6)
	var t := set_age()
	if set_ms != 0 and not set_ok and t < 0.8:
		c.x += sin(t * 60.0) * 4.0 * (1.0 - t / 0.8)
	draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(c - Vector2(190, 130), Vector2(380, 260)), false, Color(shine_color, 0.1 + 0.25 * shine))
	if colors.has(&"stock"):
		_gun_part(&"stock", PackedVector2Array([c + Vector2(-78, -22), c + Vector2(-78, 12), c + Vector2(-178, 34), c + Vector2(-184, 20), c + Vector2(-184, -6), c + Vector2(-178, -14)]))
	_gun_part(&"grip", PackedVector2Array([c + Vector2(-52, 18), c + Vector2(-18, 18), c + Vector2(-26, 78), c + Vector2(-64, 78)]))
	_gun_part(&"barrel", PackedVector2Array([c + Vector2(78, -24), c + Vector2(196, -24), c + Vector2(196, -8), c + Vector2(78, -8)]))
	var body := PackedVector2Array([c + Vector2(-80, -30), c + Vector2(80, -30), c + Vector2(80, 4), c + Vector2(46, 18), c + Vector2(-80, 18)])
	_gun_part(&"body", body)
	var bc := color_of(&"body")
	var mag := bc.darkened(0.35) if bc.a > 0.0 else GUN_EMPTY
	draw_rect(Rect2(c + Vector2(10, 18), Vector2(26, 44)), mag)
	draw_arc(c + Vector2(-6, 26), 14.0, 0.0, PI, 12, bc.darkened(0.2) if bc.a > 0.0 else GUN_LINE, 2.5)
	if bc.a > 0.0:
		for x in [-66.0, 30.0, 64.0]:
			draw_circle(c + Vector2(x, -20), 2.5, bc.lightened(0.35))
	_gun_part(&"sight", PackedVector2Array([c + Vector2(-14, -44), c + Vector2(26, -44), c + Vector2(26, -30), c + Vector2(-14, -30)]))
	var sc := color_of(&"sight")
	if sc.a > 0.0:
		draw_circle(c + Vector2(22, -37), 4.0, sc.lightened(0.4))
	var fuel := color_of(&"fuel")
	if fuel.a > 0.0:
		var flick := 0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.02)
		draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(c + Vector2(-40, -20), Vector2(70, 34)), false, Color(1.0, 0.55, 0.2, 0.35 * flick))
	for i in socket_colors.size():
		var p := c + Vector2(-60 + i * 18, 6)
		var g := socket_colors[i]
		draw_circle(p, 5.0, g if g.a > 0.0 else Color(0.05, 0.05, 0.06))
	if set_ms != 0 and set_ok and t < 0.5:
		var k := 1.0 - t / 0.5
		draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(c + Vector2(186, -52), Vector2(70, 70)), false, Color(1.0, 0.8, 0.4, k))

func _gun_part(role: StringName, pts: PackedVector2Array) -> void:
	var col := color_of(role)
	if col.a > 0.0:
		draw_colored_polygon(pts, col.darkened(0.1))
		var rim := pts.duplicate()
		rim.append(pts[0])
		draw_polyline(rim, col.darkened(0.45), 2.0)
		draw_line(pts[0] + Vector2(3, 3), pts[1] + Vector2(-3, 3), col.lightened(0.3), 2.0)
	else:
		draw_colored_polygon(pts, GUN_EMPTY)
		for i in pts.size():
			dashed(pts[i], pts[(i + 1) % pts.size()], GUN_LINE)
