extends Control
class_name RarityBar
## The crafted rarity ladder as one bar: each tier's band in its colour
## (Constants.RARITY_BANDS), a marker at the plan's score, and the tier name.

var score := 0.0

func _init() -> void:
	custom_minimum_size = Vector2(320, 46)

func set_score(value: float) -> void:
	score = value
	queue_redraw()

func _draw() -> void:
	var bar := Rect2(0, 22, size.x, 12)
	var bands := Constants.RARITY_BANDS
	for i in bands.size():
		var lo: float = bands[i] / Constants.RARITY_SCORE_MAX
		var hi: float = (bands[i + 1] if i + 1 < bands.size() else Constants.RARITY_SCORE_MAX) / Constants.RARITY_SCORE_MAX
		var seg := Rect2(bar.position.x + bar.size.x * lo, bar.position.y, bar.size.x * (hi - lo), bar.size.y)
		var c: Color = Constants.CRAFTED_RARITY_COLOR.get(i, Color.WHITE)
		var reached := score >= bands[i]
		draw_rect(seg, c if reached else c.darkened(0.7))
		if i > 0:
			draw_line(Vector2(seg.position.x, bar.position.y - 2), Vector2(seg.position.x, bar.end.y + 2), Color(0, 0, 0, 0.8), 1.0)
	draw_rect(bar, AetherStyle.GOLD_DIM, false, 1.0)
	var t := RarityScore.tier_for(score)
	var x := bar.position.x + bar.size.x * clampf(score / Constants.RARITY_SCORE_MAX, 0.0, 1.0)
	AetherStyle.diamond(self, Vector2(x, bar.get_center().y), 7.0, Constants.CRAFTED_RARITY_COLOR.get(t, Color.WHITE), AetherStyle.GOLD_BRIGHT)
	var label := "%s  ·  score %.1f" % [RarityText.crafted_name(t).to_upper(), score]
	AetherStyle.text_outlined(self, AetherStyle.serif(), Vector2(0, 14), label, 15, Constants.CRAFTED_RARITY_COLOR.get(t, Color.WHITE))
	var next := t + 1
	if next < bands.size():
		AetherStyle.text(self, AetherStyle.numbers(), Vector2(0, 14), "%.1f to %s" % [bands[next] - score, RarityText.crafted_name(next)], 12, AetherStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, size.x)
