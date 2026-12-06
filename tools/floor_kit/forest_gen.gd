extends RefCounted
## Forest kit textures for bake_floor_kit.gd: a grass sheet drawn blade by
## blade (floor_*), forest dirt with pebbles, roots and leaf litter (patch_*),
## fractured, layered rock for ridges and cliffs (wall_*), and a grit detail
## normal. All tile seamlessly; floor and wall get height maps for parallax.

var b  # the baker (bake_floor_kit.gd): noise, normals and save helpers
var kit: Dictionary
var S: int
var _rng := RandomNumberGenerator.new()

func _init(baker) -> void:
	b = baker
	kit = baker.kit
	S = baker.S

func bake(dir: String) -> void:
	var t := Time.get_ticks_msec()
	_grass(dir)
	print("grass %d ms" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	_dirt(dir)
	print("dirt %d ms" % (Time.get_ticks_msec() - t))
	t = Time.get_ticks_msec()
	_rock(dir)
	print("rock %d ms" % (Time.get_ticks_msec() - t))
	b._detail(dir)

# --- shared painters --------------------------------------------------------

## Grass blades over `cols`/`height`: each a tapering stroke rising toward its
## tip, drawn only where it stands above what's there. Density follows
## `density` (0..1 per pixel); blades lean along a slow noise field.
func _blades(cols: PackedColorArray, height: PackedFloat32Array, count: int, density: PackedFloat32Array, lean: PackedFloat32Array, dry: PackedFloat32Array, length_px: Vector2, base_h: float) -> void:
	var grass: Color = kit.grass
	var dark: Color = kit.grass_dark
	var tip: Color = kit.grass_tip
	var dry_col: Color = kit.dry
	var dry_amount: float = kit.dry_amount
	for _n in count:
		var x0 := _rng.randf() * S
		var y0 := _rng.randf() * S
		var di := int(y0) * S + int(x0)
		if _rng.randf() > density[di]:
			continue
		var ang := lean[di] * TAU * 2.0 + _rng.randf_range(-1.0, 1.0)
		var dx := cos(ang)
		var dy := sin(ang)
		var length := _rng.randf_range(length_px.x, length_px.y)
		var width := _rng.randf_range(0.8, 1.6)
		var stand := _rng.randf_range(0.5, 1.0)
		var base := dark.lerp(grass, _rng.randf_range(0.3, 1.0))
		if _rng.randf() < dry[di] * dry_amount * 2.0:
			base = base.lerp(dry_col, _rng.randf_range(0.4, 1.0))
		var top := base.lerp(tip, _rng.randf_range(0.3, 0.9))
		var steps := int(length)
		for k in steps:
			var f := float(k) / length
			var hh := base_h + stand * (0.25 + 0.75 * f)
			var c := base.lerp(top, f) * (0.55 + 0.45 * f)
			var w := width * (1.0 - f * 0.7)
			var px := x0 + dx * k
			var py := y0 + dy * k
			for o: int in [-1, 0, 1]:
				if o != 0 and absf(o) > w:
					continue
				var xi := posmod(int(px - dy * o), S)
				var yi := posmod(int(py + dx * o), S)
				var i := yi * S + xi
				if hh > height[i]:
					height[i] = hh
					cols[i] = c

## Fallen leaves: small ellipses with a darker midrib, lying flat at `h`.
func _leaves(cols: PackedColorArray, height: PackedFloat32Array, count: int, size_px: Vector2, h: float) -> void:
	var palette: Array = kit.leaf
	for _n in count:
		var cx := _rng.randf() * S
		var cy := _rng.randf() * S
		var ang := _rng.randf() * TAU
		var ax := Vector2(cos(ang), sin(ang))
		var ay := Vector2(-ax.y, ax.x)
		var length := _rng.randf_range(size_px.x, size_px.y)
		var wide := length * _rng.randf_range(0.35, 0.55)
		var col: Color = palette[_rng.randi() % palette.size()]
		col = col * _rng.randf_range(0.7, 1.15)
		var curl := _rng.randf_range(0.0, 0.3)
		var r := int(length) + 1
		for oy in range(-r, r + 1):
			for ox in range(-r, r + 1):
				var p := Vector2(ox, oy)
				var u := p.dot(ax) / length
				var v := p.dot(ay) / wide
				var q := u * u + v * v
				if q > 1.0:
					continue
				var i := posmod(int(cy) + oy, S) * S + posmod(int(cx) + ox, S)
				var hh := h + (1.0 - q) * 0.08 + absf(v) * curl
				if hh > height[i]:
					height[i] = hh
					var rib := 1.0 - smoothstep(0.0, 0.12, absf(v)) * 1.0
					cols[i] = col * (0.8 + 0.25 * (1.0 - q)) * (1.0 - rib * 0.3 * (1.0 - absf(u)))

func _orm(ao: PackedFloat32Array, rough: PackedFloat32Array) -> Image:
	var bytes := PackedByteArray()
	bytes.resize(ao.size() * 3)
	for i in ao.size():
		bytes[i * 3] = int(clampf(ao[i], 0.0, 1.0) * 255.0)
		bytes[i * 3 + 1] = int(clampf(rough[i], 0.0, 1.0) * 255.0)
	return Image.create_from_data(S, S, false, Image.FORMAT_RGB8, bytes)

## AO from how far each pixel sits below the top of the field, and the
## colours darkened by it (deep gaps between blades go nearly black).
func _shade(cols: PackedColorArray, height: PackedFloat32Array, lo: float, hi: float, floor_ao: float) -> PackedFloat32Array:
	var ao := PackedFloat32Array()
	ao.resize(height.size())
	for i in height.size():
		var a := lerpf(floor_ao, 1.0, clampf((height[i] - lo) / (hi - lo), 0.0, 1.0))
		ao[i] = a
		cols[i] = cols[i] * lerpf(0.55, 1.0, a)
	return ao

# --- grass -------------------------------------------------------------------

func _grass(dir: String, out: String = "floor") -> void:
	_rng.seed = int(kit.seed)
	var count := S * S
	var metres: float = kit.grass_metres
	var fine: PackedFloat32Array = b._seamless(S, 101, 0.06, 3)
	var mid: PackedFloat32Array = b._seamless(S, 102, 0.008, 3)
	var clumps: PackedFloat32Array = b._seamless(S, 103, 0.004, 3)
	var lean: PackedFloat32Array = b._seamless(S, 104, 0.0015, 2)
	var dry: PackedFloat32Array = b._seamless(S, 105, 0.002, 3)
	var soil: Color = kit.soil
	var cols := PackedColorArray()
	cols.resize(count)
	var height := PackedFloat32Array()
	height.resize(count)
	var density := PackedFloat32Array()
	density.resize(count)
	var dense: float = kit.grass_density
	for i in count:
		cols[i] = soil * (0.6 + 0.6 * fine[i]) * (0.8 + 0.4 * mid[i])
		height[i] = fine[i] * 0.12
		# Clumps: thick tussocks with thinner, patchier ground between.
		density[i] = clampf((0.45 + smoothstep(0.35, 0.7, clumps[i]) * 0.6) * dense, 0.0, 1.0)
	_leaves(cols, height, int(kit.litter) / 3, Vector2(5, 10), 0.08)
	# Blade length in pixels (~2 mm each): 2.5-7 cm lying, seen from above.
	var px_per_m := S / metres
	_blades(cols, height, int(count / 9.0), density, lean, dry, Vector2(0.025, 0.07) * px_per_m, 0.1)
	# A second, shorter fill so no bare grid shows through.
	_blades(cols, height, int(count / 14.0), density, lean, dry, Vector2(0.012, 0.03) * px_per_m, 0.05)
	var ao := _shade(cols, height, 0.1, 1.1, 0.35)
	var rough := PackedFloat32Array()
	rough.resize(count)
	rough.fill(0.82)
	b._save(b._rgb_image(cols, S), dir + out + "_albedo.png")
	b._save(b._normals(height, S, 0.012, metres / S, true), dir + out + "_normal.png")
	if out == "floor":
		b._save(b._height_image(height, S), dir + "floor_height.png")
	b._save(_orm(ao, rough), dir + out + "_orm.png")

# --- dirt --------------------------------------------------------------------

func _dirt(dir: String, out: String = "patch") -> void:
	_rng.seed = int(kit.seed) + 1
	var count := S * S
	var metres: float = kit.dirt_metres
	var fine: PackedFloat32Array = b._seamless(S, 111, 0.08, 4)
	var mid: PackedFloat32Array = b._seamless(S, 112, 0.01, 4)
	var large: PackedFloat32Array = b._seamless(S, 113, 0.002, 3)
	var stone_d: PackedFloat32Array = b._seamless(S, 114, 0.018, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_DISTANCE)
	var stone_v: PackedFloat32Array = b._seamless(S, 114, 0.018, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_CELL_VALUE)
	var grit_d: PackedFloat32Array = b._seamless(S, 115, 0.09, 1, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_DISTANCE)
	var roots: PackedFloat32Array = b._seamless(S, 116, 0.004, 2)
	var soil: Color = kit.soil
	var pebble: Color = kit.pebble
	var cols := PackedColorArray()
	cols.resize(count)
	var height := PackedFloat32Array()
	height.resize(count)
	var rough := PackedFloat32Array()
	rough.resize(count)
	for i in count:
		var f := fine[i]
		var m := mid[i]
		# Clods and ruts, darker and damper in the hollows.
		var h := m * 0.35 + f * 0.15 + large[i] * 0.2
		var c := soil * (0.7 + 0.6 * m) * (0.85 + 0.3 * f)
		var damp := smoothstep(0.6, 0.75, large[i])
		c *= 1.0 - damp * 0.35
		# Pebbles in a third of the cells, sized by the cell's value, with
		# noise-bitten outlines; half sunk in the soil and dusty.
		var v := stone_v[i] * 0.5 + 0.5
		if v > 0.72:
			var r := 0.1 + 0.45 * (v - 0.72)
			var sd := stone_d[i] + (m - 0.5) * 0.08 + (f - 0.5) * 0.05
			var s := 1.0 - smoothstep(r * 0.8, r, sd)
			if s > 0.0:
				var dome := sqrt(clampf(1.0 - sd / r, 0.0, 1.0))
				var ph := 0.45 + dome * 0.3 + f * 0.06
				if ph > h:
					h = lerpf(h, ph, s)
					var tone := fposmod(v * 7.3, 1.0)
					var pc := pebble.lerp(soil * 2.0, tone * 0.6) * (0.5 + 0.45 * tone) * (0.8 + 0.4 * f)
					var rim := smoothstep(r * 0.55, r * 0.9, sd)
					c = c.lerp(pc * lerpf(0.7, 1.0, dome) * (1.0 - rim * 0.45), s)
		# Grit: tiny stones everywhere.
		var g := 1.0 - smoothstep(0.0, 0.12, grit_d[i])
		h += g * 0.08
		c = c.lerp(pebble * 0.9, g * 0.5)
		# Roots: thin raised contour lines of a slow field.
		var root := (1.0 - smoothstep(0.003, 0.009, absf(roots[i] - 0.5))) * smoothstep(0.4, 0.6, mid[(i + S * 97) % count])
		h += root * 0.25
		c = c.lerp(soil * 1.6, root * 0.7)
		cols[i] = c
		height[i] = h
		rough[i] = 0.92 - damp * 0.3
	if int(kit.get("litter", 0)) > 0:
		_leaves(cols, height, int(kit.litter), Vector2(5, 11), 0.5)
	# Sparse tufts at the edges of the patch so it blends into the grass.
	var density := PackedFloat32Array()
	density.resize(count)
	for i in count:
		density[i] = smoothstep(0.55, 0.75, mid[(i + S * 311) % count]) * 0.6
	var lean: PackedFloat32Array = b._seamless(S, 117, 0.0015, 2)
	var px_per_m := S / metres
	if float(kit.get("dirt_tufts", 1.0)) > 0.0:
		_blades(cols, height, int(count / 30.0 * float(kit.get("dirt_tufts", 1.0))), density, lean, large, Vector2(0.02, 0.05) * px_per_m, 0.6)
	var ao := _shade(cols, height, 0.0, 1.2, 0.5)
	b._save(b._rgb_image(cols, S), dir + out + "_albedo.png")
	b._save(b._normals(height, S, 0.01, metres / S, true), dir + out + "_normal.png")
	if out == "floor":
		b._save(b._height_image(height, S), dir + "floor_height.png")
	b._save(_orm(ao, rough), dir + out + "_orm.png")

# --- rock --------------------------------------------------------------------

## Layered rock: warped strata of uneven thickness, each broken into blocks by
## near-vertical joints. Blocks are tilted planes with chunky facets, each
## layer juts out at its top and tucks under at its base, with thin dark
## cracks, lichen speckle and moss on the ledges. Rows run down the sheet
## (the wall shader maps v downward).
func _rock(dir: String) -> void:
	_rng.seed = int(kit.seed) + 2
	var metres: float = kit.rock_metres
	var px := metres / S
	# Layers: thicknesses stretched to fill the sheet exactly.
	var layers: Array[float] = []
	var total := 0.0
	while total < metres - 0.3:
		var th := _rng.randf_range(0.25, 0.95)
		layers.append(th)
		total += th
	var starts: Array[float] = []
	var acc := 0.0
	for k in layers.size():
		layers[k] *= metres / total
		starts.append(acc)
		acc += layers[k]
	# Per layer: joint positions along it, and per block random values.
	var joints: Array[PackedFloat32Array] = []
	var block_base: Array[int] = []
	var rand := PackedFloat32Array()
	var tint := PackedFloat32Array()
	var next := 0
	for k in layers.size():
		var cuts := PackedFloat32Array()
		var at := _rng.randf() * 2.0
		var start := at
		while at < start + metres - 0.5:
			cuts.append(fmod(at, metres))
			at += _rng.randf_range(0.6, 2.6)
		cuts.sort()
		joints.append(cuts)
		block_base.append(next)
		tint.append(_rng.randf())
		for c in cuts.size():
			for _r in 4:
				rand.append(_rng.randf())
		next += cuts.size()

	var count := S * S
	var warp_y: PackedFloat32Array = b._seamless(S, 121, 0.0015, 2)
	var warp_x: PackedFloat32Array = b._seamless(S, 122, 0.006, 2)
	var fine: PackedFloat32Array = b._seamless(S, 123, 0.05, 5)
	var mid: PackedFloat32Array = b._seamless(S, 124, 0.008, 4)
	var facets: PackedFloat32Array = b._seamless(S, 125, 0.012, 2, FastNoiseLite.TYPE_CELLULAR, FastNoiseLite.RETURN_DISTANCE2_SUB)
	var lichen_n: PackedFloat32Array = b._seamless(S, 126, 0.06, 2)
	var streak: PackedFloat32Array = b._seamless(S, 127, 0.01, 3, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, FastNoiseLite.RETURN_DISTANCE, S >> 3)
	var rag: PackedFloat32Array = b._seamless(S, 128, 0.03, 2)
	var rock: Color = kit.rock
	var warm: Color = kit.rock_warm
	var lichen: Color = kit.lichen
	var moss: Color = kit.moss
	var cols := PackedColorArray()
	cols.resize(count)
	var height := PackedFloat32Array()
	height.resize(count)
	var ao := PackedFloat32Array()
	ao.resize(count)
	var rough := PackedFloat32Array()
	rough.resize(count)
	for y in S:
		for x in S:
			var i := y * S + x
			var f := fine[i]
			var m := mid[i]
			# Warped position down the sheet picks the layer.
			var yy := fposmod((y + 0.5) * px + (warp_y[i] - 0.5) * 0.35 + (rag[i] - 0.5) * 0.03, metres)
			var k := layers.size() - 1
			for j in layers.size():
				if yy < starts[j] + layers[j]:
					k = j
					break
			var in_layer := (yy - starts[k]) / layers[k]  # 0 at its top, 1 at its base
			var bed := minf(yy - starts[k], starts[k] + layers[k] - yy)
			var cuts := joints[k]
			var xx := fposmod((x + 0.5) * px + (warp_x[i] - 0.5) * 0.5 + (rag[(i + 7919) % count] - 0.5) * 0.04, metres)
			var c := cuts.bsearch(xx) - 1
			if c < 0:
				c = cuts.size() - 1
			var head := minf(fposmod(xx - cuts[c], metres), fposmod(cuts[(c + 1) % cuts.size()] - xx, metres))
			var id := (block_base[k] + c) * 4
			var e := minf(bed, head)
			var crack := 1.0 - smoothstep(0.006, 0.018 + 0.02 * m, e)
			# Juts out at the top of the layer and tucks under at the base.
			var ledge := (1.0 - in_layer) * 0.35 - smoothstep(0.75, 1.0, in_layer) * 0.25
			var tilt := (fposmod(xx - cuts[c], metres) - 1.0) * (rand[id] - 0.5) * 0.25
			var facet := facets[i]
			var face := ledge + tilt + rand[id + 1] * 0.2 + facet * 0.35 + (m - 0.5) * 0.3 + (f - 0.5) * 0.12
			var h := face * (1.0 - crack) - crack * 0.5
			height[i] = h
			var col := rock.lerp(warm, tint[k] * 0.8) * (0.75 + 0.3 * rand[id + 2]) * (0.78 + 0.44 * m) * (0.88 + 0.24 * f)
			# Lit ledge tops, shadowed undersides.
			col *= 1.0 + (1.0 - in_layer) * 0.12 - smoothstep(0.8, 1.0, in_layer) * 0.25
			var wet := smoothstep(0.55, 0.78, streak[(y >> 3) * S + x])
			col *= 1.0 - wet * 0.3
			col *= 0.82 + 0.36 * facet
			col = col.lerp(lichen * (0.75 + 0.4 * f), smoothstep(0.7, 0.76, lichen_n[i]) * smoothstep(0.6, 0.75, m) * 0.6)
			var top := 1.0 - smoothstep(0.0, 0.22, in_layer)
			col = col.lerp(moss * (0.7 + 0.6 * f), top * smoothstep(0.5, 0.65, m) * 0.85)
			col = col.lerp(rock * 0.18, crack)
			cols[i] = col
			ao[i] = (1.0 - crack * 0.7) * (0.85 + 0.15 * f) * (1.0 - smoothstep(0.8, 1.0, in_layer) * 0.3)
			rough[i] = 0.9 - wet * 0.3
	b._save(b._rgb_image(cols, S), dir + "wall_albedo.png")
	b._save(b._normals(height, S, 0.03, px, true), dir + "wall_normal.png")
	b._save(b._height_image(height, S), dir + "wall_height.png")
	b._save(_orm(ao, rough), dir + "wall_orm.png")
