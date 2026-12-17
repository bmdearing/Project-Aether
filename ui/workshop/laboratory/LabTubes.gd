extends RarityBar
class_name LabTubes
## The rarity ladder as a rack of test tubes, one per tier: reached tiers are
## filled in their colour, the score's tier bubbles.

func _init() -> void:
	custom_minimum_size = Vector2(320, 84)
	set_process(true)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var bands := Constants.RARITY_BANDS
	var t := RarityScore.tier_for(score)
	var n := bands.size()
	var step := size.x / n
	var now := Time.get_ticks_msec() * 0.001
	var top := 28.0
	var h := 48.0
	draw_rect(Rect2(0, top + h * 0.45, size.x, 4), Color(0.35, 0.25, 0.14))
	for i in n:
		var cx := step * (i + 0.5)
		var w := minf(step * 0.45, 14.0)
		var col: Color = Constants.CRAFTED_RARITY_COLOR.get(i, Color.WHITE)
		var tube := Rect2(cx - w * 0.5, top, w, h)
		draw_rect(tube, Color(0.75, 0.9, 0.85, 0.1))
		if score >= bands[i]:
			var fill := 1.0 if i < t else clampf((score - bands[i]) / maxf(((bands[i + 1] if i + 1 < n else Constants.RARITY_SCORE_MAX) - bands[i]), 0.01), 0.25, 1.0)
			var fh := (h - 6.0) * fill
			draw_rect(Rect2(tube.position.x + 1, tube.end.y - fh - 1, w - 2, fh), Color(col, 0.9))
			draw_circle(Vector2(cx, tube.end.y - 1), w * 0.5 - 1, Color(col, 0.9))
		draw_rect(tube, Color(0.85, 0.95, 0.9, 0.45), false, 1.0)
		draw_arc(Vector2(cx, tube.end.y), w * 0.5, 0.0, PI, 8, Color(0.85, 0.95, 0.9, 0.45), 1.0)
		draw_line(tube.position + Vector2(2, 3), tube.position + Vector2(2, h - 6), Color(1, 1, 1, 0.3), 1.0)
		if i == t:
			for b in 3:
				var k := fmod(now * 0.8 + b * 0.33, 1.0)
				draw_arc(Vector2(cx + sin(k * 9.0 + b) * 2.0, tube.end.y - 4 - k * (h - 10)), 1.6, 0.0, TAU, 6, Color(1, 1, 1, 0.8 * (1.0 - k)), 1.0)
			draw_rect(tube.grow(3), Color(col, 0.5), false, 1.0)
	var tint: Color = Constants.CRAFTED_RARITY_COLOR.get(t, Color.WHITE)
	AetherStyle.text_outlined(self, AetherStyle.serif(), Vector2(0, 15), "%s  ·  score %.1f" % [RarityText.crafted_name(t).to_upper(), score], 15, tint)
	if t + 1 < n:
		AetherStyle.text(self, AetherStyle.numbers(), Vector2(0, 15), "%.1f to %s" % [bands[t + 1] - score, RarityText.crafted_name(t + 1)], 12, AetherStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, size.x)
