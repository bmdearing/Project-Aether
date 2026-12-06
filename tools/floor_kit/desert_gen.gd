extends "res://tools/floor_kit/forest_gen.gd"
## Desert kit textures: wind-rippled sand, cracked hardpan and gravel
## pavement for floors and patches, plus the forest strata rock (sand settles
## on the ledges instead of moss). Plateau-style kits can use dry grass.
## The kit picks surfaces with "floor" and "patch"; each surface's colours sit
## in a sub-dictionary of the same name.

func bake(dir: String) -> void:
	var t := Time.get_ticks_msec()
	_surface(dir, "floor", kit.floor, kit.floor_p)
	print("floor %d ms" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	_surface(dir, "patch", kit.patch, kit.patch_p)
	print("patch %d ms" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	_rock(dir)
	print("rock %d ms" % (Time.get_ticks_msec() - t))
	b._detail(dir)

## Emission mask (0..1) a surface may fill, e.g. molten hardpan cracks; saved as
## <out>_emission.png when non-empty.
var _glow := PackedFloat32Array()

func _surface(dir: String, out: String, kind: String, p: Dictionary) -> void:
	if kind == "grass":
		_grass(dir)
		return
	_rng.seed = int(kit.seed) + (0 if out == "floor" else 5)
	var cols := PackedColorArray()
	var height := PackedFloat32Array()
	var rough := PackedFloat32Array()
	cols.resize(S * S)
	height.resize(S * S)
	rough.resize(S * S)
	var seed := 200 if out == "floor" else 300
	match kind:
		"sand":
			_sand(cols, height, rough, p, seed)
		"hardpan":
			_hardpan(cols, height, rough, p, seed)
		"gravel":
			_gravel(cols, height, rough, p, seed)
	var metres: float = kit.sand_metres
	var ao := _shade(cols, height, -0.4, 0.8, 0.6)
	b._save(b._rgb_image(cols, S), dir + out + "_albedo.png")
	b._save(b._normals(height, S, p.get("depth", 0.02), metres / S, true), dir + out + "_normal.png")
	if out == "floor":
		b._save(b._height_image(height, S), dir + "floor_height.png")
	b._save(_orm(ao, rough), dir + out + "_orm.png")
	if not _glow.is_empty():
		var bytes := PackedByteArray()
		bytes.resize(_glow.size())
		for i in _glow.size():
			bytes[i] = int(clampf(_glow[i], 0.0, 1.0) * 255.0)
		b._save(Image.create_from_data(S, S, false, Image.FORMAT_L8, bytes), dir + out + "_emission.png")
		_glow = PackedFloat32Array()

## Ripple profile: a gentle windward slope up to a crest at 0.75, then a
## short steep lee face.
func _ripple(ph: float) -> float:
	var q := fposmod(ph, 1.0)
	var h := minf(q / 0.75, (1.0 - q) / 0.25)
	return h * h * (3.0 - 2.0 * h)

## Wind ripples from two integer-cycle wave sets (so the sheet tiles), bent by
## slow noise and blended so crests fork and merge. Ripples fade out on calm
## stretches; dark heavy grains collect in the troughs, pale ones on crests.
func _sand(cols: PackedColorArray, height: PackedFloat32Array, rough: PackedFloat32Array, p: Dictionary, seed: int) -> void:
	var warp: PackedFloat32Array = b._seamless(S, seed + 1, 0.0012, 2)
	var warp2: PackedFloat32Array = b._seamless(S, seed + 2, 0.005, 2)
	var sel: PackedFloat32Array = b._seamless(S, seed + 3, 0.0025, 2)
	var amp_n: PackedFloat32Array = b._seamless(S, seed + 4, 0.0018, 3)
	var large: PackedFloat32Array = b._seamless(S, seed + 5, 0.0009, 3)
	var mid: PackedFloat32Array = b._seamless(S, seed + 6, 0.01, 4)
	var fine: PackedFloat32Array = b._seamless(S, seed + 7, 0.12, 2)
	var a: Vector2 = p.get("waves_a", Vector2(31, 7))
	var c: Vector2 = p.get("waves_b", Vector2(27, -11))
	var ripples: float = p.get("ripples", 1.0)
	var sand: Color = p.sand
	var dark: Color = p.dark
	var grain_dark: Color = p.grain_dark
	var grain_light: Color = p.grain_light
	var grains: float = p.get("grains", 0.06)
	for y in S:
		var v := float(y) / S
		for x in S:
			var i := y * S + x
			var u := float(x) / S
			var w := warp[i] - 0.5
			var r1 := _ripple(u * a.x + v * a.y + w * 5.0 + (warp2[i] - 0.5) * 1.2)
			var r2 := _ripple(u * c.x + v * c.y + w * 4.2 - (warp2[i] - 0.5) * 0.9)
			var rip := lerpf(r1, r2, smoothstep(0.35, 0.65, sel[i]))
			var amp := (0.25 + 0.75 * smoothstep(0.3, 0.65, amp_n[i])) * ripples
			var h := rip * amp * 0.5 + (large[i] - 0.5) * 0.8 + (mid[i] - 0.5) * 0.08 + fine[i] * 0.03
			var col := sand.lerp(dark, smoothstep(0.35, 0.75, large[i]) * 0.6) * (0.86 + 0.28 * mid[i])
			# Lee faces a touch darker, crests sun-bleached.
			col *= 0.9 + 0.2 * rip * amp
			var g := _rng.randf()
			var trough := (1.0 - rip) * amp
			if g < grains * (0.3 + 1.6 * trough):
				col = col.lerp(grain_dark, _rng.randf_range(0.4, 0.9))
			elif g > 1.0 - grains * (0.4 + rip * amp):
				col = col.lerp(grain_light, _rng.randf_range(0.3, 0.8))
			else:
				col *= 0.92 + 0.16 * _rng.randf()
			cols[i] = col
			height[i] = h
			rough[i] = 0.95

## Sun-baked mud: polygonal plates with curled-up rims and dark cracks, finer
## cracks inside the big plates, windblown sand filling some cracks and
## pooling in the low corners.
func _hardpan(cols: PackedColorArray, height: PackedFloat32Array, rough: PackedFloat32Array, p: Dictionary, seed: int) -> void:
	var cells: float = p.get("plate_px", 150.0)
	# Periodic Worley (b._worley), rescaled to FastNoiseLite units: edge distance
	# in cell widths, plate value -1..1.
	var gx := maxi(2, roundi(S / cells))
	var g2 := maxi(2, roundi(S * 2.6 / cells))
	var w1: Array = b._worley(S, seed + 1, gx, gx, 0.45)
	var w2: Array = b._worley(S, seed + 2, g2, g2, 0.45)
	var edge: PackedFloat32Array = w1[0]
	var plate: PackedFloat32Array = w1[1]
	var edge2: PackedFloat32Array = w2[0]
	var k1 := gx / float(S)
	var k2 := g2 / float(S)
	for i in S * S:
		edge[i] *= k1
		plate[i] = plate[i] * 2.0 - 1.0
		edge2[i] *= k2
	var jit: PackedFloat32Array = b._seamless(S, seed + 3, 0.04, 3)
	var mid: PackedFloat32Array = b._seamless(S, seed + 4, 0.008, 4)
	var large: PackedFloat32Array = b._seamless(S, seed + 5, 0.0015, 3)
	var fine: PackedFloat32Array = b._seamless(S, seed + 6, 0.1, 3)
	var fill_n: PackedFloat32Array = b._seamless(S, seed + 7, 0.006, 2)
	var clay: Color = p.clay
	var clay_light: Color = p.clay_light
	var sand: Color = p.sand
	var crack_col: Color = p.crack
	var gap: float = p.get("gap", 0.035)
	# "glow": molten cracks; the open (sand-free) part of each crack emits, hottest
	# at its core with a soft halo onto the plate edges.
	var glow: bool = p.get("glow", false)
	if glow:
		_glow.resize(S * S)
	for i in S * S:
		var e := edge[i] + (jit[i] - 0.5) * 0.012
		var e2 := edge2[i] + (jit[(i + 4093) % (S * S)] - 0.5) * 0.04
		var crack := 1.0 - smoothstep(gap * 0.4, gap, e)
		var crack2 := (1.0 - smoothstep(0.01, 0.03, e2)) * smoothstep(0.4, 0.6, mid[i]) * 0.7
		var curl := smoothstep(gap, gap * 1.8, e) * (1.0 - smoothstep(gap * 1.8, gap * 4.5, e))
		var pv := plate[i] * 0.5 + 0.5
		var h := 0.3 + curl * 0.22 + smoothstep(gap, 0.4, e) * 0.08 + (pv - 0.5) * 0.1 + (mid[i] - 0.5) * 0.12 + fine[i] * 0.04
		h -= crack2 * 0.15
		var col := clay.lerp(clay_light, clampf(pv * 0.6 + curl * 0.5 + (mid[i] - 0.5) * 0.6, 0.0, 1.0))
		col *= 0.88 + 0.24 * fine[i]
		col *= 1.0 - crack2 * 0.35
		# Sand drifts: fill the cracks and the plate corners where the field is low.
		var drift := smoothstep(0.55, 0.75, fill_n[i] + (large[i] - 0.5) * 0.4)
		var fill := crack * drift
		h = lerpf(h, -0.4, crack * (1.0 - drift * 0.7))
		col = col.lerp(crack_col, crack * (1.0 - drift))
		if glow:
			var core := 1.0 - smoothstep(gap * 0.2, gap * 0.8, e)
			var halo := 1.0 - smoothstep(gap * 0.6, gap * 1.8, e)
			_glow[i] = (core * 0.85 + halo * 0.3) * (1.0 - drift) * (0.75 + 0.5 * mid[i])
		col = col.lerp(sand * (0.8 + 0.25 * _rng.randf()), maxf(fill * 0.8, drift * (1.0 - smoothstep(gap, gap * 2.5, e)) * 0.4))
		cols[i] = col
		height[i] = h
		rough[i] = 0.93

## Desert pavement: a dusty sand bed packed with sun-varnished stones of mixed
## sizes, each half sunk, darker and glossier than the sand.
func _gravel(cols: PackedColorArray, height: PackedFloat32Array, rough: PackedFloat32Array, p: Dictionary, seed: int) -> void:
	var count := S * S
	var mid: PackedFloat32Array = b._seamless(S, seed + 1, 0.01, 4)
	var fine: PackedFloat32Array = b._seamless(S, seed + 2, 0.1, 3)
	var large: PackedFloat32Array = b._seamless(S, seed + 3, 0.002, 3)
	var sand: Color = p.sand
	var stone: Color = p.stone
	var varnish: Color = p.varnish
	for i in count:
		cols[i] = sand * (0.8 + 0.3 * mid[i]) * (0.9 + 0.2 * _rng.randf())
		height[i] = (mid[i] - 0.5) * 0.15 + fine[i] * 0.04
		rough[i] = 0.95
	# Two stone sizes, scattered as noise-bitten ellipses, big ones first so
	# small ones settle around them.
	var px_per_m := S / float(kit.sand_metres)
	for size: Vector2 in [Vector2(0.025, 0.06), Vector2(0.008, 0.022)]:
		var n := int(p.get("stones", 1.0) * count / (size.y * px_per_m) / (size.y * px_per_m) * 0.35)
		for _k in n:
			var cx := _rng.randf() * S
			var cy := _rng.randf() * S
			if _rng.randf() > smoothstep(0.2, 0.6, large[int(cy) * S + int(cx)]) + 0.3:
				continue
			var rad := _rng.randf_range(size.x, size.y) * px_per_m
			var ang := _rng.randf() * TAU
			var ax := Vector2(cos(ang), sin(ang))
			var squash := _rng.randf_range(0.55, 1.0)
			var tone := _rng.randf()
			var sc := stone.lerp(varnish, tone) * _rng.randf_range(0.75, 1.15)
			var top := 0.15 + _rng.randf() * 0.15
			var ri := int(rad) + 2
			for oy in range(-ri, ri + 1):
				for ox in range(-ri, ri + 1):
					var q := Vector2(ox, oy)
					var qa := q.dot(ax) / rad
					var qb := q.dot(Vector2(-ax.y, ax.x)) / (rad * squash)
					var i := posmod(int(cy) + oy, S) * S + posmod(int(cx) + ox, S)
					var d := sqrt(qa * qa + qb * qb) + (fine[i] - 0.5) * 0.25
					if d > 1.0:
						continue
					var dome := sqrt(1.0 - d * d)
					var hh := top + dome * 0.35
					if hh > height[i]:
						height[i] = hh
						cols[i] = sc * (0.65 + 0.4 * dome) * (0.9 + 0.2 * fine[i])
						rough[i] = lerpf(0.75, 0.5, tone)
