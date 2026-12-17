extends ProcessStage
class_name RefineryStill
## The Refinery's scene: a copper pot still over a burner, a swan-neck pipe
## into a coiled condenser barrel, and a glass flask catching the drip. A
## batch flares the burner, sends vapour along the pipe and fills the flask
## with the output's colour.

const RUN := 2.4
const COPPER := Color(0.72, 0.42, 0.24)
const CRUDE := Color(0.12, 0.09, 0.07)

func _draw() -> void:
	var t := age()
	var now := Time.get_ticks_msec() * 0.001
	var cx := size.x * 0.5
	var floor_y := size.y - 6.0
	var running := t < RUN
	var pot := Vector2(cx - 170, floor_y - 92)
	var cap := Vector2(pot.x, pot.y - 82)
	var barrel := Rect2(cx - 10, floor_y - 160, 90, 150)
	var flask := Vector2(cx + 175, floor_y - 34)
	_draw_burner(Vector2(pot.x, floor_y - 18), now, 1.0 if running else 0.0)
	# Pot body, neck and dome cap.
	draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(pot - Vector2(90, 70), Vector2(180, 140)), false, Color(1.0, 0.55, 0.2, 0.12 + (0.15 if running else 0.0)))
	draw_circle(pot, 56.0, COPPER.darkened(0.35))
	draw_circle(pot, 52.0, COPPER)
	draw_circle(pot + Vector2(-16, -18), 18.0, COPPER.lightened(0.25))
	draw_rect(Rect2(pot.x - 14, cap.y + 14, 28, pot.y - cap.y - 60), COPPER.darkened(0.15))
	draw_circle(cap + Vector2(0, 14), 24.0, COPPER.darkened(0.1))
	draw_rect(Rect2(cap.x - 26, cap.y + 14, 52, 6), COPPER.darkened(0.4))
	# A sight glass in the pot: crude rolling, faster while running.
	draw_circle(pot + Vector2(10, 8), 16.0, Color(0.05, 0.04, 0.03))
	draw_circle(pot + Vector2(10, 12), 13.0, CRUDE.lerp(output_color, 0.15))
	for i in 5:
		var ph := fmod(now * (1.4 if running else 0.4) + i * 0.2, 1.0)
		draw_circle(pot + Vector2(4 + i * 3, 22 - ph * 22), 1.8, Color(1, 0.9, 0.7, 0.5 * (1.0 - ph)))
	draw_arc(pot + Vector2(10, 8), 16.0, 0, TAU, 24, Color(0.85, 0.65, 0.35), 2.0)
	# Swan-neck pipe from the cap down into the barrel's top.
	var pipe := PackedVector2Array()
	var a := cap + Vector2(10, 4)
	var b := Vector2(barrel.position.x + 18, barrel.position.y + 10)
	var ctrl := Vector2(lerpf(a.x, b.x, 0.5), cap.y - 40)
	for i in 21:
		var u := i / 20.0
		pipe.append(a.lerp(ctrl, u).lerp(ctrl.lerp(b, u), u))
	draw_polyline(pipe, COPPER.darkened(0.35), 8.0)
	draw_polyline(pipe, COPPER, 5.0)
	if running:
		for k in 4:
			var u := fmod(t * 0.9 + k * 0.25, 1.0)
			var p := pipe[int(u * (pipe.size() - 1))]
			draw_circle(p, 3.0, Color(1, 0.95, 0.85, 0.7))
	# The condenser barrel: staves, iron bands, the coil showing through.
	draw_rect(barrel, Color(0.3, 0.2, 0.12))
	for x in range(int(barrel.position.x) + 12, int(barrel.end.x), 13):
		draw_line(Vector2(x, barrel.position.y), Vector2(x, barrel.end.y), Color(0.18, 0.12, 0.07), 1.0)
	for k in 7:
		var y := barrel.position.y + 18 + k * 18
		draw_line(Vector2(barrel.position.x + 12, y), Vector2(barrel.end.x - 12, y + 10), Color(COPPER, 0.55), 3.0)
	for y in [barrel.position.y + 10, barrel.end.y - 14]:
		draw_rect(Rect2(barrel.position.x - 3, y, barrel.size.x + 6, 6), Color(0.2, 0.19, 0.18))
	# Outlet pipe to above the flask, then the drip.
	var outlet := Vector2(flask.x, flask.y - 70)
	draw_polyline(PackedVector2Array([Vector2(barrel.end.x, barrel.end.y - 30), Vector2(outlet.x, barrel.end.y - 30), outlet]), COPPER.darkened(0.2), 4.0)
	var drip_rate := 4.0 if running else 0.7
	for k in (3 if running else 1):
		var ph := fmod(now * drip_rate + k * 0.33, 1.0)
		draw_circle(outlet + Vector2(0, 4 + ph * 34), 2.5, Color(output_color.lightened(0.2), 0.9))
	_draw_flask(flask, 0.3 + 0.55 * clampf(t / RUN, 0.0, 1.0) if t < RUN + 2.0 else 0.3)
	rise_text(flask + Vector2(0, -90), 0.6, RUN + 0.8)

## Round-bottomed glass: the fill in the output colour, a highlight.
func _draw_flask(c: Vector2, level: float) -> void:
	var r := 30.0
	draw_circle(c, r, Color(0.75, 0.85, 0.9, 0.12))
	# Liquid: the circle below the fill line, row by row.
	var top := c.y + r - level * 2.0 * r
	for y in range(int(top), int(c.y + r), 2):
		var dy := y + 1.0 - c.y
		var half := sqrt(maxf(r * r - dy * dy, 0.0)) - 1.5
		if half > 0.0:
			draw_rect(Rect2(c.x - half, y, half * 2.0, 2), Color(output_color, 0.85))
	draw_rect(Rect2(c.x - 7, c.y - r - 26, 14, 28), Color(0.75, 0.85, 0.9, 0.12))
	draw_arc(c, r, 0, TAU, 40, Color(0.8, 0.9, 0.95, 0.6), 1.5)
	draw_line(Vector2(c.x - 7, c.y - r - 26), Vector2(c.x - 7, c.y - r + 2), Color(0.8, 0.9, 0.95, 0.6), 1.5)
	draw_line(Vector2(c.x + 7, c.y - r - 26), Vector2(c.x + 7, c.y - r + 2), Color(0.8, 0.9, 0.95, 0.6), 1.5)
	draw_arc(c + Vector2(-8, -8), r * 0.6, PI * 1.05, PI * 1.45, 8, Color(1, 1, 1, 0.5), 2.0)

## A brass burner with blue-cored flames; they flare while running.
func _draw_burner(base: Vector2, now: float, flare: float) -> void:
	draw_rect(Rect2(base.x - 40, base.y, 80, 12), Color(0.55, 0.42, 0.22))
	draw_line(Vector2(base.x - 40, base.y), Vector2(base.x + 40, base.y), Color(0.85, 0.7, 0.4), 1.0)
	for i in 6:
		var x := base.x - 30 + i * 12
		var h := (12.0 + 5.0 * sin(now * 8.0 + i * 1.3)) * (1.0 + 0.8 * flare)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 5, base.y), Vector2(x + 5, base.y), Vector2(x, base.y - h)]), Color(1.0, 0.6, 0.2, 0.7))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 3, base.y), Vector2(x + 3, base.y), Vector2(x, base.y - h * 0.5)]), Color(0.4, 0.6, 1.0, 0.85))
