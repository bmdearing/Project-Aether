extends RarityBar
class_name ForgeHeat
## The rarity ladder as a bar of hot metal: reached tiers glow in their
## colour, a pointer marks the score.

func _init() -> void:
	custom_minimum_size = Vector2(320, 54)
	set_process(true)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var bar := Rect2(4, 24, size.x - 8, 16)
	draw_rect(bar.grow(3.0), Color(0.03, 0.028, 0.025))
	var bands := Constants.RARITY_BANDS
	var pulse := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.003)
	for i in bands.size():
		var lo: float = bands[i] / Constants.RARITY_SCORE_MAX
		var hi: float = (bands[i + 1] if i + 1 < bands.size() else Constants.RARITY_SCORE_MAX) / Constants.RARITY_SCORE_MAX
		var seg := Rect2(bar.position.x + bar.size.x * lo, bar.position.y, bar.size.x * (hi - lo), bar.size.y)
		var c: Color = Constants.CRAFTED_RARITY_COLOR.get(i, Color.WHITE)
		if score >= bands[i]:
			for k in 3:
				var g := seg.grow_individual(0, 2.0 + k * 3.0, 0, 2.0 + k * 3.0)
				draw_rect(g, Color(c, 0.07 * pulse))
			draw_rect(seg, c)
			draw_rect(Rect2(seg.position, Vector2(seg.size.x, 4)), c.lightened(0.45))
		else:
			draw_rect(seg, c.darkened(0.8))
		if i > 0:
			draw_line(Vector2(seg.position.x, bar.position.y), Vector2(seg.position.x, bar.end.y), Color(0, 0, 0, 0.8), 1.0)
	draw_rect(bar.grow(3.0), AetherStyle.BRONZE_DARK.lightened(0.3), false, 1.0)
	var t := RarityScore.tier_for(score)
	var tint: Color = Constants.CRAFTED_RARITY_COLOR.get(t, Color.WHITE)
	var x := bar.position.x + bar.size.x * clampf(score / Constants.RARITY_SCORE_MAX, 0.0, 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 6, bar.end.y + 9), Vector2(x + 6, bar.end.y + 9), Vector2(x, bar.end.y + 1)]), AetherStyle.GOLD_BRIGHT)
	draw_line(Vector2(x, bar.position.y - 2), Vector2(x, bar.end.y + 2), Color(1, 1, 1, 0.85), 2.0)
	AetherStyle.text_outlined(self, AetherStyle.serif(), Vector2(0, 15), "%s  ·  score %.1f" % [RarityText.crafted_name(t).to_upper(), score], 15, tint)
	var next := t + 1
	if next < bands.size():
		AetherStyle.text(self, AetherStyle.numbers(), Vector2(0, 15), "%.1f to %s" % [bands[next] - score, RarityText.crafted_name(next)], 12, AetherStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 4)
