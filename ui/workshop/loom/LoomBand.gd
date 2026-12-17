extends RarityBar
class_name LoomBand
## The rarity ladder as a woven band: reached tiers are woven in their colour,
## the rest is bare warp; a needle marks the score.

func _init() -> void:
	custom_minimum_size = Vector2(320, 54)

func _draw() -> void:
	var bar := Rect2(0, 24, size.x, 16)
	draw_rect(bar.grow(3.0), Color(0.05, 0.045, 0.04))
	# Bare warp under the whole band.
	for x in range(int(bar.position.x) + 2, int(bar.end.x), 4):
		draw_line(Vector2(x, bar.position.y), Vector2(x, bar.end.y), Color(0.55, 0.5, 0.42, 0.35), 1.0)
	var bands := Constants.RARITY_BANDS
	for i in bands.size():
		var lo: float = bands[i] / Constants.RARITY_SCORE_MAX
		var hi: float = (bands[i + 1] if i + 1 < bands.size() else Constants.RARITY_SCORE_MAX) / Constants.RARITY_SCORE_MAX
		var seg := Rect2(bar.position.x + bar.size.x * lo, bar.position.y, bar.size.x * (hi - lo), bar.size.y)
		var c: Color = Constants.CRAFTED_RARITY_COLOR.get(i, Color.WHITE)
		if score >= bands[i]:
			# Plain weave: rows of offset cells, light over dark.
			var row := 0
			for y in range(int(seg.position.y), int(seg.end.y), 4):
				var off := 2 if row % 2 == 1 else 0
				for x in range(int(seg.position.x) - off, int(seg.end.x), 4):
					var cell := Rect2(maxf(x, seg.position.x), y, minf(x + 4, seg.end.x) - maxf(x, seg.position.x), 4).intersection(seg)
					if cell.size.x > 0.0:
						draw_rect(cell, c.lightened(0.12) if (((x + 8) >> 2) + row) % 2 == 0 else c.darkened(0.25))
				row += 1
		else:
			draw_rect(seg, Color(c.darkened(0.7), 0.5))
		if i > 0:
			draw_line(Vector2(seg.position.x, bar.position.y - 2), Vector2(seg.position.x, bar.end.y + 2), Color(0, 0, 0, 0.8), 1.0)
	# Selvedges.
	draw_line(bar.position - Vector2(0, 1), Vector2(bar.end.x, bar.position.y - 1), Color(0.62, 0.55, 0.42), 1.0)
	draw_line(Vector2(bar.position.x, bar.end.y + 1), bar.end + Vector2(0, 1), Color(0.62, 0.55, 0.42), 1.0)
	var t := RarityScore.tier_for(score)
	var tint: Color = Constants.CRAFTED_RARITY_COLOR.get(t, Color.WHITE)
	var x := bar.position.x + bar.size.x * clampf(score / Constants.RARITY_SCORE_MAX, 0.0, 1.0)
	# The needle: shaft through the band, eye above.
	draw_line(Vector2(x, bar.position.y - 7), Vector2(x, bar.end.y + 8), Color(0.85, 0.85, 0.9), 2.0)
	draw_arc(Vector2(x, bar.position.y - 9), 2.5, 0.0, TAU, 10, Color(0.85, 0.85, 0.9), 1.5)
	AetherStyle.text_outlined(self, AetherStyle.serif(), Vector2(0, 15), "%s  ·  score %.1f" % [RarityText.crafted_name(t).to_upper(), score], 15, tint)
	var next := t + 1
	if next < bands.size():
		AetherStyle.text(self, AetherStyle.numbers(), Vector2(0, 15), "%.1f to %s" % [bands[next] - score, RarityText.crafted_name(next)], 12, AetherStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, size.x)
