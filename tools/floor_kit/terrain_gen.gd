extends "res://tools/floor_kit/desert_gen.gd"
## Outdoor terrain kits (snow, coast, wilds, wetland): adds snow, glacier ice
## and mud to the desert surfaces (sand, hardpan, gravel) and the forest ones
## (grass, dirt). "floor" and "patch" each pick a surface; its colours sit in
## floor_p / patch_p. Grass and dirt read the forest keys at the kit's top
## level. Every surface writes albedo, normal and ORM; the floor adds height.

func _surface(dir: String, out: String, kind: String, p: Dictionary) -> void:
	match kind:
		"grass":
			_grass(dir, out)
			return
		"dirt":
			_dirt(dir, out)
			return
		"sand", "hardpan", "gravel":
			super._surface(dir, out, kind, p)
			return
	_rng.seed = int(kit.seed) + (0 if out == "floor" else 5)
	var cols := PackedColorArray()
	var height := PackedFloat32Array()
	var rough := PackedFloat32Array()
	cols.resize(S * S)
	height.resize(S * S)
	rough.resize(S * S)
	var seed := 400 if out == "floor" else 500
	var ao_floor := 0.6
	match kind:
		"snow":
			_snow(cols, height, rough, p, seed)
			ao_floor = 0.8
		"ice":
			_ice(cols, height, rough, p, seed)
			ao_floor = 0.75
		"mud":
			_mud(cols, height, rough, p, seed)
	var metres: float = kit.get("sand_metres", 4.0)
	var ao := _shade(cols, height, -0.4, 0.8, ao_floor)
	b._save(b._rgb_image(cols, S), dir + out + "_albedo.png")
	b._save(b._normals(height, S, p.get("depth", 0.02), metres / S, true), dir + out + "_normal.png")
	if out == "floor":
		b._save(b._height_image(height, S), dir + "floor_height.png")
	b._save(_orm(ao, rough), dir + out + "_orm.png")

## Thin dark strokes lying flat on the surface at height `h`: pine needles,
## twigs, grass stalks poking through.
func _strokes(cols: PackedColorArray, height: PackedFloat32Array, count: int, length_px: Vector2, palette: Array, h: float) -> void:
	for _n in count:
		var x0 := _rng.randf() * S
		var y0 := _rng.randf() * S
		var ang := _rng.randf() * TAU
		var length := _rng.randf_range(length_px.x, length_px.y)
		var col: Color = palette[_rng.randi() % palette.size()]
		col *= _rng.randf_range(0.7, 1.2)
		var bend := _rng.randf_range(-0.02, 0.02)
		for k in int(length):
			var a := ang + bend * k
			var i := posmod(int(y0 + sin(a) * k), S) * S + posmod(int(x0 + cos(a) * k), S)
			var hh := h + 0.05 * sin(PI * k / length)
			if hh > height[i]:
				height[i] = hh
				cols[i] = col

# --- snow --------------------------------------------------------------------

## Wind-packed snow: soft drifts, sastrugi (scoured ridges stretched along the
## wind, here down the sheet), a crust that breaks into faint plates, blue in
## the hollows and sparkles where the roughness drops on single crystals.
## Optional: grass stalks or needles poking through, bare ground in scours.
func _snow(cols: PackedColorArray, height: PackedFloat32Array, rough: PackedFloat32Array, p: Dictionary, seed: int) -> void:
	var count := S * S
	var drift: PackedFloat32Array = b._seamless(S, seed + 1, 0.0012, 3)
	var mid: PackedFloat32Array = b._seamless(S, seed + 2, 0.006, 4)
	var fine: PackedFloat32Array = b._seamless(S, seed + 3, 0.08, 3)
	# Stretched 8x down the sheet: S / 8 rows, each spanning 8 pixel rows.
	var rows := S >> 3
	var sastrugi: PackedFloat32Array = b._seamless(S, seed + 4, 0.012, 3, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, FastNoiseLite.RETURN_DISTANCE, rows)
	var scour_n: PackedFloat32Array = b._seamless(S, seed + 5, 0.0025, 3)
	var crust: PackedFloat32Array = b._seamless(S, seed + 6, 0.02, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_DISTANCE2_SUB)
	var grain: PackedFloat32Array = b._seamless(S, seed + 7, 0.3, 2)
	var rip_warp: PackedFloat32Array = b._seamless(S, seed + 8, 0.004, 2)
	var rip_amp: PackedFloat32Array = b._seamless(S, seed + 9, 0.003, 2)
	var snow: Color = p.snow
	var shade: Color = p.shade
	var bare: Color = p.get("bare", Color(0.05, 0.045, 0.04))
	var wind: float = p.get("wind", 0.6)
	var scours: float = p.get("scours", 0.0)
	var sparkle: float = p.get("sparkle", 0.004)
	for y in S:
		var ys := (y >> 3) * S
		for x in S:
			var i := y * S + x
			var ridge := sastrugi[ys + x]
			# Sharp-crested ridges: fold the noise so crests are narrow.
			var sas := pow(1.0 - absf(ridge - 0.5) * 2.0, 3.0) * smoothstep(0.35, 0.7, mid[i]) * wind
			var cr := 1.0 - smoothstep(0.0, 0.04, crust[i])
			# Small wind ripples across the wind, strongest on open stretches.
			var rip := _ripple(float(y) / S * 70.0 + (rip_warp[i] - 0.5) * 6.0) * smoothstep(0.4, 0.75, rip_amp[i]) * wind
			var h := (drift[i] - 0.5) * 1.2 + (mid[i] - 0.5) * 0.25 + sas * 0.35 + rip * 0.07 + fine[i] * 0.05 + grain[i] * 0.025 - cr * 0.03
			# Hollows read blue, lee sides of ridges a touch shaded.
			var hollow := smoothstep(0.55, 0.25, drift[i] + (mid[i] - 0.5) * 0.4)
			var col := snow.lerp(shade, hollow * 0.28) * (0.9 + 0.12 * fine[i]) * (0.96 + 0.06 * grain[i])
			col = col.lerp(shade, sas * 0.3 + cr * 0.15 + (1.0 - rip) * rip_amp[i] * wind * 0.12)
			var r := 0.75 - sas * 0.1
			# Wind-scoured bare patches on the high, exposed ground.
			if scours > 0.0:
				var sv := scour_n[i] + drift[i] * 0.3 - (1.0 - scours) * 0.4 + (fine[i] - 0.5) * 0.12
				var s := smoothstep(0.6, 0.72, sv)
				# Thin cover at the edges: snow broken into specks over the ground.
				if s > 0.0 and s < 0.9 and _rng.randf() > s * 1.2:
					s *= 0.25
				if s > 0.0:
					var dirt := bare * (0.7 + 0.6 * mid[(i + 977) % count]) * (0.8 + 0.4 * fine[i])
					col = col.lerp(dirt, s * 0.9)
					h -= s * 0.08
					r = lerpf(r, 0.92, s)
			if _rng.randf() < sparkle:
				col = col * 1.15
				r = 0.08
			cols[i] = col
			height[i] = h
			rough[i] = r
	var debris: Array = p.get("debris", [])
	if not debris.is_empty():
		var px_per_m := S / float(kit.get("sand_metres", 4.0))
		_strokes(cols, height, int(p.get("debris_count", 6000)), Vector2(0.01, 0.035) * px_per_m, debris, 0.9)

# --- ice ---------------------------------------------------------------------

## Glacier ice: deep blue-green, layered by faint bands, split by white
## fracture lines, with trapped bubbles and wind-blown snow packed into the
## low spots and the wider cracks. Glossy where bare.
func _ice(cols: PackedColorArray, height: PackedFloat32Array, rough: PackedFloat32Array, p: Dictionary, seed: int) -> void:
	var large: PackedFloat32Array = b._seamless(S, seed + 1, 0.0015, 3)
	var mid: PackedFloat32Array = b._seamless(S, seed + 2, 0.008, 4)
	var fine: PackedFloat32Array = b._seamless(S, seed + 3, 0.07, 2)
	var frac: PackedFloat32Array = b._seamless(S, seed + 4, 0.004, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_DISTANCE2_SUB)
	var frac2: PackedFloat32Array = b._seamless(S, seed + 5, 0.012, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_DISTANCE2_SUB)
	var bands: PackedFloat32Array = b._seamless(S, seed + 6, 0.003, 2)
	var bub: PackedFloat32Array = b._seamless(S, seed + 7, 0.15, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_DISTANCE)
	var ice: Color = p.ice
	var deep: Color = p.deep
	var snow: Color = p.snow
	var crack_col: Color = p.get("crack", snow)
	for i in S * S:
		var f1 := 1.0 - smoothstep(0.0, 0.03 + 0.02 * fine[i], frac[i])
		var f2 := (1.0 - smoothstep(0.0, 0.03, frac2[i])) * smoothstep(0.45, 0.6, mid[i]) * 0.6
		var band := sin((bands[i] + mid[i] * 0.2) * 40.0) * 0.5 + 0.5
		var col := deep.lerp(ice, clampf(large[i] * 0.8 + band * 0.25, 0.0, 1.0)) * (0.92 + 0.12 * mid[i])
		var h := (large[i] - 0.5) * 0.5 + (mid[i] - 0.5) * 0.08 + fine[i] * 0.01
		var bubble := 1.0 - smoothstep(0.0, 0.05, bub[i])
		col = col.lerp(ice * 1.6, bubble * smoothstep(0.55, 0.75, mid[(i + 3331) % (S * S)]) * 0.6)
		col = col.lerp(crack_col, maxf(f1, f2) * 0.75)
		h -= f1 * 0.06
		var r := lerpf(0.12, 0.35, fine[i])
		# Packed snow in the hollows and along the main fractures.
		var drift := smoothstep(0.42, 0.3, large[i] + (mid[i] - 0.5) * 0.5)
		drift = maxf(drift, f1 * smoothstep(0.4, 0.6, mid[i]))
		if drift > 0.0:
			col = col.lerp(snow * (0.92 + 0.1 * fine[i]), drift)
			h = lerpf(h, h + 0.05, drift)
			r = lerpf(r, 0.8, drift)
		cols[i] = col
		height[i] = h
		rough[i] = r

# --- mud ---------------------------------------------------------------------

## Wet mud: churned lumps and squelched hollows; the lowest ground holds still
## puddles (flat, dark, mirror-smooth), with a glossy wet rim around them.
## Twigs and leaf scraps lie in it; grass clings to the drier rises. With
## "frost", the puddles freeze pale and rime whitens the tops.
func _mud(cols: PackedColorArray, height: PackedFloat32Array, rough: PackedFloat32Array, p: Dictionary, seed: int) -> void:
	var count := S * S
	var large: PackedFloat32Array = b._seamless(S, seed + 1, 0.0018, 3)
	var mid: PackedFloat32Array = b._seamless(S, seed + 2, 0.012, 4)
	var fine: PackedFloat32Array = b._seamless(S, seed + 3, 0.09, 3)
	var lumps: PackedFloat32Array = b._seamless(S, seed + 4, 0.03, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_DISTANCE)
	var prints: PackedFloat32Array = b._seamless(S, seed + 5, 0.009, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_DISTANCE)
	var print_v: PackedFloat32Array = b._seamless(S, seed + 5, 0.009, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_CELL_VALUE)
	var churn: PackedFloat32Array = b._seamless(S, seed + 6, 0.035, 3)
	var grit_d: PackedFloat32Array = b._seamless(S, seed + 7, 0.1, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_DISTANCE)
	var mud: Color = p.mud
	var wet: Color = p.wet
	var dry: Color = p.dry
	var water: Color = p.water
	var pool: float = p.get("puddles", 0.32)
	var frost: float = p.get("frost", 0.0)
	var rime: Color = p.get("rime", Color(0.6, 0.64, 0.68))
	for i in count:
		var base := (large[i] - 0.5) * 0.9 + (mid[i] - 0.5) * 0.35
		# Lumps: domes of churned mud, and squelched dimples where something stepped.
		var lump := sqrt(clampf(1.0 - lumps[i] / 0.5, 0.0, 1.0))
		var dimple := (1.0 - smoothstep(0.15, 0.35, prints[i])) * (1.0 if print_v[i] > 0.4 else 0.0)
		# Churn: smeared ridges and folds; grit: tiny stones pressed into it.
		var fold := 1.0 - absf(churn[i] - 0.5) * 2.0
		var grit := 1.0 - smoothstep(0.0, 0.1, grit_d[i])
		var h := base + lump * 0.14 + fold * fold * 0.1 + fine[i] * 0.06 + grit * 0.04 - dimple * 0.15
		var level := (large[i] - 0.5) * 0.9 - dimple * 0.15
		var dampness := smoothstep(0.55, 0.3, large[i])
		var col := dry.lerp(mud, smoothstep(0.75, 0.4, large[i])).lerp(wet, dampness * 0.8)
		col *= (0.78 + 0.35 * mid[i]) * (0.78 + 0.4 * fine[i]) * (0.85 + 0.3 * lump) * (0.9 + 0.25 * fold * fold) * (1.0 - dimple * 0.3)
		col = col.lerp(dry * 1.6, grit * 0.5)
		var r := lerpf(0.85, 0.35, dampness) - fold * fold * dampness * 0.2
		# Puddles: everything under the waterline is flat water.
		var water_line := -0.5 + pool * 0.9
		var under := smoothstep(water_line + 0.01, water_line - 0.02, level)
		var rim := smoothstep(water_line + 0.08, water_line, level) * (1.0 - under)
		col *= 1.0 - rim * 0.25
		r = lerpf(r, 0.2, rim)
		if under > 0.0:
			var depth := clampf((water_line - level) * 6.0, 0.0, 1.0)
			var wcol := col.lerp(water, 0.5 + depth * 0.4)
			col = col.lerp(wcol, under)
			h = lerpf(h, water_line + 0.02, under)
			r = lerpf(r, 0.04, under)
			if frost > 0.0:
				var ice := rime.lerp(water, 0.5) * (0.9 + 0.15 * fine[i])
				col = col.lerp(ice, under * frost)
				r = lerpf(r, 0.25, under * frost)
		if frost > 0.0:
			var top := smoothstep(0.68, 0.9, large[i] + lump * 0.15 + (fine[i] - 0.5) * 0.3)
			col = col.lerp(rime * (0.85 + 0.2 * fine[i]), top * frost * 0.65)
			r = lerpf(r, 0.7, top * frost)
		cols[i] = col
		height[i] = h
		rough[i] = r
	var px_per_m := S / float(kit.get("sand_metres", 4.0))
	var bits: Array = p.get("debris", [])
	if not bits.is_empty():
		_strokes(cols, height, int(p.get("debris_count", 2500)), Vector2(0.015, 0.06) * px_per_m, bits, 0.25)
	if kit.has("grass") and p.get("tufts", 0.0) > 0.0:
		var density := PackedFloat32Array()
		density.resize(count)
		for i in count:
			density[i] = smoothstep(0.6, 0.8, large[i] + (mid[i] - 0.5) * 0.4) * float(p.tufts)
		var lean: PackedFloat32Array = b._seamless(S, seed + 9, 0.0015, 2)
		_blades(cols, height, int(count / 25.0), density, lean, large, Vector2(0.02, 0.06) * px_per_m, 0.4)
