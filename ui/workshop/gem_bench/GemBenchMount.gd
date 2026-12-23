extends BenchScene
class_name GemBenchMount
## The Gem Bench's blueprint area: a ring held upright in a wooden ring clamp
## on a leather-topped bench. The band takes the main material's colour, the
## stone the secondary's, an inlay the trim's; socketed gems sit along the
## band. The main slot sits on the bench, the other roles above feeding the
## ring, sockets right, extras left. A Set closes the claws with a sparkle;
## a failure fractures the stone. Unpicked parts are dashed outlines. An
## amulet's pendant hangs from its chain instead of the clamp.

const RING_R := 60.0
const BAND := 15.0
const GEM_R := 22.0
const CLOSE := 0.25

## Jewellery styles pick band / setting / chain; the stand-ins main / secondary.
func _band() -> Color:
	return color_or(&"band", color_of(&"main"))

func _stone() -> Color:
	return color_or(&"setting", color_of(&"secondary"))

func _is_amulet() -> bool:
	return colors.has(&"chain")

func _line() -> Color:
	return GemBenchView.AMETHYST.lightened(0.2)

func _ring_center() -> Vector2:
	return Vector2(size.x * 0.5, 178.0)

func _gem_center() -> Vector2:
	if _is_amulet():
		return _ring_center() + Vector2(0, 16)
	return _ring_center() - Vector2(0, RING_R + GEM_R * 0.55)

func focus() -> Vector2:
	return _gem_center()

func _draw_backdrop() -> void:
	_draw_bench(_ring_center())
	if empty_text != "":
		_draw_clamp(_ring_center())

func _draw_scene() -> void:
	var now := Time.get_ticks_msec() * 0.001
	var rc := _ring_center()
	# A lamp's glow behind the ring, in the rarity colour.
	var pulse := 0.85 + 0.15 * sin(now * 2.0)
	draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(rc - Vector2(150, 150), Vector2(300, 300)), false, Color(shine_color, (0.12 + 0.28 * shine) * pulse))
	if _is_amulet():
		_draw_amulet()
	else:
		_draw_band(rc)
		_draw_clamp(rc)
	if _stone().a > 0.0:
		_draw_gem(_gem_center(), now)
	else:
		var c := _gem_center()
		var r := GEM_R
		StyleOutline.draw_part(self, PackedVector2Array([c + Vector2(-r, -r * 0.15), c + Vector2(-r * 0.55, -r * 0.75), c + Vector2(r * 0.55, -r * 0.75), c + Vector2(r, -r * 0.15), c + Vector2(0, r)]), Color(0, 0, 0, 0), _line())

func _dashed_ring(c: Vector2, r: float) -> void:
	for k in 36:
		draw_arc(c, r, TAU * k / 36.0, TAU * (k + 0.55) / 36.0, 4, Color(_line(), 0.8), 1.5)

## A pendant: the band is the round frame and bail, the setting its stone,
## hung from the chain; the Enhancement gem sits at its foot.
func _draw_amulet() -> void:
	var c := _gem_center()
	var chain := color_of(&"chain")
	for side: float in [-1.0, 1.0]:
		var prev := c + Vector2(side * 6.0, -56)
		for k in range(1, 15):
			var u := k / 14.0
			var p := c + Vector2(side * (6.0 + 130.0 * u), -56.0 - 44.0 * u * u)
			if chain.a > 0.0:
				draw_line(prev, p, chain.darkened(0.35), 3.0)
				draw_arc((prev + p) * 0.5, 4.5, 0.0, TAU, 10, chain.lightened(0.25), 1.5)
			elif k % 2 == 1:
				draw_arc((prev + p) * 0.5, 4.5, 0.0, TAU, 10, Color(_line(), 0.8), 1.2)
			prev = p
	var metal := _band()
	if metal.a > 0.0:
		for k in 5:
			var f := k / 4.0
			draw_arc(c, 32.0 + 10.0 * f, 0.0, TAU, 64, metal.lightened(0.2).lerp(metal.darkened(0.4), absf(f - 0.4) * 1.5), 3.0)
		draw_arc(c + Vector2(0, -51), 7.0, 0.0, TAU, 20, metal, 4.0)
		draw_arc(c, 40.0, PI * 1.15, PI * 1.85, 24, Color(1, 1, 1, 0.35), 1.5)
	else:
		_dashed_ring(c, 31.0)
		_dashed_ring(c, 43.0)
		draw_arc(c + Vector2(0, -51), 7.0, 0.0, TAU, 20, Color(_line(), 0.8), 1.5)
	if not socket_colors.is_empty():
		StyleOutline.draw_socket(self, c + Vector2(0, 37), socket_colors[0], _line())

## A leather-topped bench along the bottom, under the clamp and main slot.
func _draw_bench(rc: Vector2) -> void:
	var top_y := rc.y + RING_R + 20.0
	var r := Rect2(rc.x - 300, top_y, 600, HEIGHT - top_y)
	draw_rect(r, Color(0.2, 0.13, 0.08))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), Color(0.32, 0.22, 0.13))
	draw_rect(Rect2(r.position.x + 30, r.position.y + 8, r.size.x - 60, r.size.y - 8), Color(0.12, 0.16, 0.1))
	for k in 6:
		var y := r.position.y + 14 + k * 9
		draw_line(Vector2(r.position.x + 30, y), Vector2(r.end.x - 30, y + 2), Color(0, 0, 0, 0.12), 1.0)

## A wooden ring clamp: two jaws gripping the band's foot, with a wedge.
func _draw_clamp(rc: Vector2) -> void:
	var wood := Color(0.42, 0.29, 0.16)
	var foot := rc.y + RING_R
	for side in [-1.0, 1.0]:
		var jaw := PackedVector2Array([Vector2(rc.x + side * 6, foot - 14), Vector2(rc.x + side * 26, foot - 10), Vector2(rc.x + side * 22, foot + 22), Vector2(rc.x + side * 4, foot + 22)])
		draw_colored_polygon(jaw, wood if side < 0.0 else wood.darkened(0.15))
		draw_line(jaw[0], jaw[1], wood.lightened(0.3), 1.0)
	draw_rect(Rect2(rc.x - 30, foot + 18, 60, 6), Color(0.3, 0.2, 0.11))
	draw_rect(Rect2(rc.x - 4, foot + 22, 8, 10), Color(0.25, 0.25, 0.27))

## The band: an annulus shaded top-lit, an inlay of the trim, socket stones.
func _draw_band(rc: Vector2) -> void:
	var metal := _band()
	if metal.a <= 0.0:
		_dashed_ring(rc, RING_R - BAND * 0.5)
		_dashed_ring(rc, RING_R + BAND * 0.5)
		_draw_band_sockets(rc)
		return
	for k in 5:
		var f := k / 4.0
		var c := metal.darkened(0.45).lerp(metal.lightened(0.2), 1.0 - absf(f - 0.35) * 1.4)
		draw_arc(rc, RING_R - BAND * 0.5 + BAND * f, 0.0, TAU, 72, c, BAND / 4.0)
	# Light along the top of the band.
	draw_arc(rc, RING_R + BAND * 0.3, PI * 1.15, PI * 1.85, 24, Color(1, 1, 1, 0.35), 1.5)
	var trim := color_of(&"trim")
	if trim.a > 0.0:
		draw_arc(rc, RING_R, PI * 0.15, PI * 0.85, 30, trim.lightened(0.1), 2.5)
		draw_arc(rc, RING_R, PI * 1.25, PI * 1.75, 20, trim.lightened(0.1), 2.5)
	_draw_band_sockets(rc)

## Socketed stones set into the band's sides.
func _draw_band_sockets(rc: Vector2) -> void:
	var n := socket_colors.size()
	for i in n:
		# Alternate right and left side, stacking outward from the middle.
		var a := (0.0 if i % 2 == 0 else PI) + (1.0 if i % 2 == 0 else -1.0) * (float(i >> 1) - float((n - 1) >> 1) * 0.5) * 0.45
		var p := rc + Vector2(cos(a), sin(a)) * RING_R
		draw_circle(p, 5.5, Color(0.55, 0.42, 0.18))
		var g := socket_colors[i]
		draw_circle(p, 4.0, g if g.a > 0.0 else Color(0.04, 0.03, 0.05))
		if g.a > 0.0:
			draw_circle(p + Vector2(-1.2, -1.2), 1.2, Color(1, 1, 1, 0.8))

## The stone in its claws: a brilliant seen from the front.
func _draw_gem(c: Vector2, now: float) -> void:
	var stone := _stone()
	var cracked := not set_ok and set_age() > CLOSE and set_age() < 99.0
	if cracked:
		stone = stone.darkened(0.45)
	var r := GEM_R
	draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(c - Vector2(r, r) * 2.6, Vector2(r, r) * 5.2), false, Color(shine_color.lerp(stone, 0.4), 0.25 + 0.45 * shine))
	var girdle := c.y - r * 0.15
	var crown := PackedVector2Array([Vector2(c.x - r, girdle), Vector2(c.x - r * 0.55, c.y - r * 0.75), Vector2(c.x + r * 0.55, c.y - r * 0.75), Vector2(c.x + r, girdle)])
	var pavilion := PackedVector2Array([Vector2(c.x - r, girdle), Vector2(c.x + r, girdle), Vector2(c.x, c.y + r)])
	draw_colored_polygon(pavilion, stone.darkened(0.2))
	draw_colored_polygon(crown, stone.lightened(0.15))
	# Facets: crown to culet, the table edge.
	var culet := Vector2(c.x, c.y + r)
	for x in [-0.55, -0.1, 0.35]:
		draw_line(Vector2(c.x + r * x, girdle), culet, Color(1, 1, 1, 0.22), 1.0)
	draw_line(crown[1], Vector2(c.x - r * 0.25, girdle), Color(1, 1, 1, 0.3), 1.0)
	draw_line(crown[2], Vector2(c.x + r * 0.25, girdle), Color(1, 1, 1, 0.3), 1.0)
	draw_line(Vector2(c.x - r, girdle), Vector2(c.x + r, girdle), Color(1, 1, 1, 0.45), 1.0)
	var tw := 0.5 + 0.5 * sin(now * 3.0)
	draw_line(c + Vector2(-r * 0.4, -r * 0.55), c + Vector2(-r * 0.05, -r * 0.65), Color(1, 1, 1, 0.6 + 0.3 * tw), 2.0)
	if _is_amulet():
		return
	# Claws: open until a Set closes them over the girdle.
	var close := clampf(set_age() / CLOSE, 0.0, 1.0) if set_ms != 0 else 1.0
	var band_top := _ring_center().y - RING_R - BAND * 0.3
	var claw := _band() if _band().a > 0.0 else Color(0.6, 0.58, 0.55)
	for side in [-1.0, 1.0]:
		for k in 2:
			var base := Vector2(c.x + side * (6.0 + k * 9.0), band_top)
			var tip := Vector2(c.x + side * (r * (0.75 + 0.1 * k) + 8.0 * (1.0 - close)), girdle - 4.0 - 6.0 * (1.0 - close))
			draw_line(base, tip, claw.darkened(0.2), 3.0)
			draw_circle(tip, 2.0, claw.lightened(0.2))

## After a Set: a burst of sparkles, or a fracture with flying shards.
func _draw_set() -> void:
	if empty_text != "":
		return
	var age := set_age() - CLOSE
	if age < 0.0 or age > 1.6:
		return
	var c := _gem_center()
	var rng := RandomNumberGenerator.new()
	rng.seed = set_ms
	if set_ok:
		var flash := clampf(1.0 - age / 0.5, 0.0, 1.0)
		_fx.draw_texture_rect(ForgeAnvil.glow_texture(), Rect2(c - Vector2(90, 90), Vector2(180, 180)), false, Color(1, 1, 1, 0.6 * flash))
		for i in 12:
			var ang := rng.randf() * TAU
			var dist := rng.randf_range(20.0, 90.0) * clampf(age / 0.6, 0.0, 1.0) + 10.0
			var p := c + Vector2(cos(ang), sin(ang)) * dist
			var fade := clampf(1.0 - age / rng.randf_range(0.8, 1.5), 0.0, 1.0)
			var s := rng.randf_range(4.0, 9.0) * fade
			var col := Color(shine_color.lightened(0.5), fade)
			_fx.draw_line(p - Vector2(s, 0), p + Vector2(s, 0), col, 1.5)
			_fx.draw_line(p - Vector2(0, s), p + Vector2(0, s), col, 1.5)
		return
	# Fracture: crack lines across the stone, shards falling away.
	var a := clampf(1.6 - age, 0.0, 1.0)
	var r := GEM_R
	for k in 3:
		var from := c + Vector2(rng.randf_range(-r, r) * 0.6, -r * 0.6)
		var mid := c + Vector2(rng.randf_range(-r, r) * 0.5, rng.randf_range(-0.1, 0.3) * r)
		var to := c + Vector2(rng.randf_range(-r, r) * 0.7, r * 0.8)
		_fx.draw_polyline(PackedVector2Array([from, mid, to]), Color(AetherStyle.DANGER, a), 2.0)
		_fx.draw_polyline(PackedVector2Array([from, mid, to]), Color(1, 0.9, 0.9, a), 1.0)
	for i in 7:
		var ang := rng.randf_range(-PI * 0.9, -PI * 0.1)
		var v := Vector2(cos(ang), sin(ang)) * rng.randf_range(60.0, 160.0)
		var p := c + v * age + Vector2(0, 300.0) * age * age * 0.5
		var s := rng.randf_range(2.5, 5.0)
		var shard := PackedVector2Array([p + Vector2(-s, 0), p + Vector2(0, -s * 1.4), p + Vector2(s, 0), p + Vector2(0, s * 0.8)])
		var stone := _stone()
		_fx.draw_colored_polygon(shard, Color(stone if stone.a > 0.0 else Color(0.85, 0.9, 1.0), a))
