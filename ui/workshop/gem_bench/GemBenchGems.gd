extends RarityBar
class_name GemBenchGems
## The rarity ladder as a row of cut gems, one per tier: reached tiers are lit
## in their colour, the next is a dim outline; a sparkle marks the score's tier.

func _init() -> void:
	custom_minimum_size = Vector2(320, 58)
	set_process(true)

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	var bands := Constants.RARITY_BANDS
	var t := RarityScore.tier_for(score)
	var n := bands.size()
	var step := size.x / n
	var cy := 38.0
	var r := minf(step * 0.38, 11.0)
	var now := Time.get_ticks_msec() * 0.001
	# A fine gold rail the gems sit on.
	draw_line(Vector2(step * 0.5, cy), Vector2(size.x - step * 0.5, cy), Color(0.55, 0.42, 0.2, 0.7), 1.5)
	for i in n:
		var c := Vector2(step * (i + 0.5), cy)
		var col: Color = Constants.CRAFTED_RARITY_COLOR.get(i, Color.WHITE)
		var pts := _cut(c, r)
		if score >= bands[i]:
			draw_colored_polygon(pts, col.darkened(0.15))
			# Table facet and a highlight.
			draw_colored_polygon(_cut(c - Vector2(0, r * 0.1), r * 0.5), col.lightened(0.3))
			draw_line(c + Vector2(-r * 0.5, -r * 0.35), c + Vector2(-r * 0.1, -r * 0.6), Color(1, 1, 1, 0.8), 1.5)
			draw_polyline(pts + PackedVector2Array([pts[0]]), col.lightened(0.4), 1.0)
		else:
			draw_colored_polygon(pts, Color(col.darkened(0.8), 0.6))
			draw_polyline(pts + PackedVector2Array([pts[0]]), Color(col, 0.35), 1.0)
		if i == t:
			var tw := 0.6 + 0.4 * sin(now * 4.0)
			_sparkle(c + Vector2(r * 0.7, -r * 0.7), 6.0 + 3.0 * tw, Color(1, 1, 1, 0.9 * tw))
			draw_arc(c, r + 4.0, 0.0, TAU, 24, Color(col, 0.6), 1.5)
	var tint: Color = Constants.CRAFTED_RARITY_COLOR.get(t, Color.WHITE)
	AetherStyle.text_outlined(self, AetherStyle.serif(), Vector2(0, 15), "%s  ·  score %.1f" % [RarityText.crafted_name(t).to_upper(), score], 15, tint)
	var next := t + 1
	if next < n:
		AetherStyle.text(self, AetherStyle.numbers(), Vector2(0, 15), "%.1f to %s" % [bands[next] - score, RarityText.crafted_name(next)], 12, AetherStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, size.x)

## A brilliant seen from the side: a crown over a pointed pavilion.
static func _cut(c: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(-r, -r * 0.2), c + Vector2(-r * 0.55, -r * 0.7), c + Vector2(r * 0.55, -r * 0.7), c + Vector2(r, -r * 0.2), c + Vector2(0, r)])

func _sparkle(c: Vector2, s: float, col: Color) -> void:
	draw_line(c - Vector2(s, 0), c + Vector2(s, 0), col, 1.5)
	draw_line(c - Vector2(0, s), c + Vector2(0, s), col, 1.5)
