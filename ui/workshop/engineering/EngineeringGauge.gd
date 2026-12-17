extends RarityBar
class_name EngineeringGauge
## The rarity ladder as a pressure gauge: a shallow brass arc banded in the
## tier colours, a needle at the score (with a slight tremble).

const ARC_R := 240.0
const SPAN := 1.2

func _init() -> void:
	custom_minimum_size = Vector2(320, 100)
	set_process(true)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var bands := Constants.RARITY_BANDS
	var t := RarityScore.tier_for(score)
	var n := bands.size()
	var c := Vector2(size.x * 0.5, 30.0 + ARC_R)
	var top := Constants.RARITY_SCORE_MAX
	# Brass face behind the arc.
	draw_arc(c, ARC_R - 6.0, -PI * 0.5 - SPAN * 0.5 - 0.03, -PI * 0.5 + SPAN * 0.5 + 0.03, 48, Color(0.35, 0.26, 0.13), 26.0)
	for i in n:
		var lo := float(bands[i]) / top
		var hi := (float(bands[i + 1]) / top) if i + 1 < n else 1.0
		var col: Color = Constants.CRAFTED_RARITY_COLOR.get(i, Color.WHITE)
		var a0 := _angle(lo)
		var a1 := _angle(hi)
		draw_arc(c, ARC_R, a0, a1, 10, col if score >= bands[i] else Color(col.darkened(0.6), 0.7), 7.0)
		var tick := Vector2.from_angle(a0)
		draw_line(c + tick * (ARC_R - 14.0), c + tick * (ARC_R + 4.0), Color(0.1, 0.07, 0.04), 1.5)
	# The needle, pivoted below the face.
	var tremble := sin(Time.get_ticks_msec() * 0.03) * 0.002
	var na := _angle(clampf(score / top, 0.0, 1.0)) + tremble
	var tip := c + Vector2.from_angle(na) * (ARC_R + 6.0)
	var root := c + Vector2.from_angle(na) * (ARC_R - 34.0)
	draw_line(root, tip, Color(0.12, 0.08, 0.05), 3.0)
	draw_line(root, tip, Color(0.95, 0.85, 0.6), 1.5)
	draw_circle(root, 4.0, Color(0.7, 0.55, 0.3))
	var tint: Color = Constants.CRAFTED_RARITY_COLOR.get(t, Color.WHITE)
	AetherStyle.text_outlined(self, AetherStyle.serif(), Vector2(0, 15), "%s  ·  score %.1f" % [RarityText.crafted_name(t).to_upper(), score], 15, tint)
	if t + 1 < n:
		AetherStyle.text(self, AetherStyle.numbers(), Vector2(0, 15), "%.1f to %s" % [bands[t + 1] - score, RarityText.crafted_name(t + 1)], 12, AetherStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, size.x)

func _angle(f: float) -> float:
	return -PI * 0.5 - SPAN * 0.5 + SPAN * f
