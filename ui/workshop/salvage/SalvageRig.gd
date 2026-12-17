extends ProcessStage
class_name SalvageRig
## The Salvage Station's scene: the picked piece clamped in an iron vice
## beside a grinding wheel. Breaking it down runs the wheel up, throws
## sparks, and splits the piece in two as it falls apart.

## The piece in the vice (kept after it's broken, for the animation): an
## Item, or a monster loot stack key.
var item
## The rarity colour of the piece, for its glow.
var item_color := Color.WHITE

const BREAK_AT := 0.7

func _wheel() -> Vector2:
	return Vector2(size.x * 0.5 + 120.0, 116.0)

func _vice() -> Vector2:
	return Vector2(size.x * 0.5 - 60.0, 132.0)

func _draw() -> void:
	var now := Time.get_ticks_msec() * 0.001
	var t := age()
	var v := _vice()
	var w := _wheel()
	# Bench top.
	draw_rect(Rect2(size.x * 0.5 - 280, 196, 560, HEIGHT - 196), Color(0.2, 0.19, 0.18))
	draw_rect(Rect2(size.x * 0.5 - 280, 196, 560, 4), Color(0.36, 0.34, 0.32))
	# Grinding wheel: stone disc on a frame, spinning up while it works.
	var spin := now * 2.0 + (clampf(t, 0.0, 2.0) * 24.0 if t < 2.0 else 48.0)
	draw_rect(Rect2(w.x - 8, w.y, 16, 196 - w.y), Color(0.25, 0.25, 0.27))
	draw_rect(Rect2(w.x - 34, 188, 68, 8), Color(0.22, 0.22, 0.24))
	draw_circle(w, 56.0, Color(0.42, 0.4, 0.37))
	draw_circle(w, 50.0, Color(0.52, 0.5, 0.46))
	for k in 18:
		var d := Vector2.from_angle(spin + TAU * k / 18.0)
		draw_line(w + d * 16.0, w + d * 48.0, Color(0, 0, 0, 0.08), 2.0)
	draw_circle(w, 14.0, Color(0.3, 0.3, 0.33))
	draw_circle(w, 5.0, Color(0.6, 0.6, 0.62))
	draw_arc(w, 52.0, PI * 1.1, PI * 1.5, 14, Color(1, 1, 1, 0.15), 2.0)
	# The vice: a cast-iron body and two jaws with a screw handle.
	var iron := Color(0.27, 0.28, 0.3)
	draw_rect(Rect2(v.x - 70, 160, 140, 36), iron.darkened(0.2))
	draw_rect(Rect2(v.x - 70, 160, 140, 4), iron.lightened(0.2))
	draw_rect(Rect2(v.x - 62, 92, 20, 72), iron)
	draw_rect(Rect2(v.x + 42, 92, 20, 72), iron)
	draw_rect(Rect2(v.x - 62, 92, 20, 4), iron.lightened(0.3))
	draw_rect(Rect2(v.x + 42, 92, 20, 4), iron.lightened(0.3))
	draw_line(Vector2(v.x - 100, 150), Vector2(v.x - 62, 150), Color(0.55, 0.55, 0.58), 4.0)
	draw_circle(Vector2(v.x - 102, 150), 6.0, Color(0.4, 0.4, 0.42))
	if item == null:
		var msg := "Pick a piece of gear."
		var font := AetherStyle.serif_text()
		var mw := font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		AetherStyle.text(self, font, Vector2(v.x - mw * 0.5, 70), msg, 15, AetherStyle.TEXT_DIM)
		return
	# The piece in the jaws; after the break its halves fall apart and fade.
	var r := Rect2(v - Vector2(40, 72), Vector2(80, 80))
	if play_ms == 0 or t < BREAK_AT:
		var shake := Vector2(sin(now * 90.0), cos(now * 70.0)) * (2.0 if play_ms != 0 else 0.0)
		draw_texture_rect(ForgeAnvil.glow_texture(), r.grow(26).abs(), false, Color(item_color, 0.25))
		IconArt.draw(self, item, Rect2(r.position + shake, r.size))
	elif t < 2.2:
		var k := t - BREAK_AT
		var fade := clampf(1.0 - k / 1.4, 0.0, 1.0)
		for side in [-1.0, 1.0]:
			var off := Vector2(side * (12.0 + 40.0 * k), 150.0 * k * k)
			var clip := Rect2(r.position + off + Vector2(0 if side < 0.0 else r.size.x * 0.5, 0), Vector2(r.size.x * 0.5, r.size.y))
			draw_set_transform(clip.get_center(), side * k * 0.8, Vector2.ONE)
			draw_rect(Rect2(-clip.size * 0.5, clip.size), Color(item_color.darkened(0.3), 0.5 * fade))
			draw_rect(Rect2(-clip.size * 0.5, clip.size), Color(item_color, 0.8 * fade), false, 1.5)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Sparks from the wheel's edge while it works.
	if play_ms != 0 and t < 1.4:
		var rng := RandomNumberGenerator.new()
		rng.seed = play_ms
		var edge := w + Vector2(-50, 8)
		for i in 26:
			var start := rng.randf_range(0.0, 1.0)
			var life := rng.randf_range(0.25, 0.5)
			var k := (t - start) / life
			if k < 0.0 or k > 1.0:
				continue
			var dir := Vector2.from_angle(rng.randf_range(PI * 0.65, PI * 1.05))
			var p := edge + dir * 130.0 * k + Vector2(0, 90.0 * k * k)
			draw_line(p, p - dir * 8.0, Color(1.0, 0.75, 0.3, 1.0 - k), 1.5)
	rise_text(v + Vector2(0, -90), BREAK_AT, 1.8)
