extends SceneTree
## Bakes the GroundFx decal textures (albedo / normal / ORM / emission) into
## assets/textures/ground_fx/. Run from the project root:
##   Godot --headless --path . --script res://tools/ground_fx/bake_ground_fx.gd
## then `Godot --headless --path . --import`.

const S := 512
const OUT := "res://assets/textures/ground_fx/"

var _u := PackedFloat32Array()
var _v := PackedFloat32Array()
var _r := PackedFloat32Array()
var _a := PackedFloat32Array()

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_u.resize(S * S)
	_v.resize(S * S)
	_r.resize(S * S)
	_a.resize(S * S)
	for y in S:
		for x in S:
			var i := y * S + x
			var u := (x + 0.5) / S * 2.0 - 1.0
			var v := (y + 0.5) / S * 2.0 - 1.0
			_u[i] = u
			_v[i] = v
			_r[i] = sqrt(u * u + v * v)
			_a[i] = atan2(v, u)
	var only: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else ""
	var jobs: Dictionary[String, Callable] = {
		"burning": _burning, "shocked": _shocked, "chilled": _chilled,
		"decayed": _decayed, "pallid": _pallid, "fissure": _fissure, "permafrost": _permafrost,
	}
	for kind: String in jobs:
		if only == "" or only == kind:
			var t := Time.get_ticks_msec()
			jobs[kind].call()
			print("baked %s in %d ms" % [kind, Time.get_ticks_msec() - t])
	if only == "" or only == "blood":
		for n in 4:
			_blood(n)
		print("baked blood")
	print("BAKE_DONE")
	quit()

# --- noise helpers --------------------------------------------------------

func _noise(seed: int, freq: float, octaves: int = 5, type: FastNoiseLite.NoiseType = FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.noise_type = type
	n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_FBM if octaves > 1 else FastNoiseLite.FRACTAL_NONE
	n.fractal_octaves = octaves
	return n

## The noise sampled over the texture, rescaled to 0..1.
func _field(n: FastNoiseLite) -> PackedFloat32Array:
	var f := PackedFloat32Array()
	f.resize(S * S)
	var lo := INF
	var hi := -INF
	for y in S:
		for x in S:
			var val := n.get_noise_2d(x, y)
			f[y * S + x] = val
			lo = minf(lo, val)
			hi = maxf(hi, val)
	var span := maxf(hi - lo, 0.0001)
	for i in f.size():
		f[i] = (f[i] - lo) / span
	return f

func _cells(seed: int, freq: float, ret: FastNoiseLite.CellularReturnType, jitter: float = 1.0) -> PackedFloat32Array:
	var n := _noise(seed, freq, 1, FastNoiseLite.TYPE_CELLULAR)
	n.cellular_return_type = ret
	n.cellular_jitter = jitter
	n.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	return _field(n)

func _ss(e0: float, e1: float, x: float) -> float:
	return smoothstep(e0, e1, x)

func _blur(f: PackedFloat32Array, radius: int) -> PackedFloat32Array:
	var tmp := PackedFloat32Array()
	tmp.resize(S * S)
	var out := PackedFloat32Array()
	out.resize(S * S)
	var w := 1.0 / (radius * 2 + 1)
	for y in S:
		var acc := 0.0
		for k in range(-radius, radius + 1):
			acc += f[y * S + clampi(k, 0, S - 1)]
		for x in S:
			tmp[y * S + x] = acc * w
			acc += f[y * S + clampi(x + radius + 1, 0, S - 1)] - f[y * S + clampi(x - radius, 0, S - 1)]
	for x in S:
		var acc := 0.0
		for k in range(-radius, radius + 1):
			acc += tmp[clampi(k, 0, S - 1) * S + x]
		for y in S:
			out[y * S + x] = acc * w
			acc += tmp[clampi(y + radius + 1, 0, S - 1) * S + x] - tmp[clampi(y - radius, 0, S - 1) * S + x]
	return out

# --- output ---------------------------------------------------------------

func _save(name: String, albedo: PackedColorArray, height: PackedFloat32Array, rough: PackedFloat32Array, emit: PackedFloat32Array, strength: float) -> void:
	var img_a := Image.create_empty(S, S, false, Image.FORMAT_RGBA8)
	var img_n := Image.create_empty(S, S, false, Image.FORMAT_RGB8)
	var img_o := Image.create_empty(S, S, false, Image.FORMAT_RGB8)
	var img_e := Image.create_empty(S, S, false, Image.FORMAT_RGB8)
	for y in S:
		for x in S:
			var i := y * S + x
			img_a.set_pixel(x, y, albedo[i])
			var hl := height[y * S + maxi(x - 1, 0)]
			var hr := height[y * S + mini(x + 1, S - 1)]
			var hu := height[maxi(y - 1, 0) * S + x]
			var hd := height[mini(y + 1, S - 1) * S + x]
			var nrm := Vector3((hl - hr) * strength, (hu - hd) * strength, 1.0).normalized()
			img_n.set_pixel(x, y, Color(nrm.x * 0.5 + 0.5, nrm.y * 0.5 + 0.5, nrm.z * 0.5 + 0.5))
			img_o.set_pixel(x, y, Color(1.0, clampf(rough[i], 0.0, 1.0), 0.0))
			var e := clampf(emit[i], 0.0, 1.0) if emit.size() > 0 else 0.0
			img_e.set_pixel(x, y, Color(e, e, e))
	img_a.save_png(OUT + name + "_albedo.png")
	img_n.save_png(OUT + name + "_normal.png")
	img_o.save_png(OUT + name + "_orm.png")
	if emit.size() > 0:
		img_e.save_png(OUT + name + "_emission.png")

func _buffers() -> Array:
	var albedo := PackedColorArray()
	albedo.resize(S * S)
	var height := PackedFloat32Array()
	height.resize(S * S)
	var rough := PackedFloat32Array()
	rough.resize(S * S)
	var emit := PackedFloat32Array()
	emit.resize(S * S)
	return [albedo, height, rough, emit]

## A ragged patch: 1 inside, 0 outside, edge pushed around by `warp`.
func _cover(i: int, warp: PackedFloat32Array, inner: float, outer: float, wobble: float) -> float:
	return 1.0 - _ss(inner, outer, _r[i] + (warp[i] - 0.5) * wobble)

# --- kinds ----------------------------------------------------------------

## Charred ground: black char, ash flecks, a burnt brown rim, and glowing
## cracks / ember spots in the emission.
func _burning() -> void:
	var b := _buffers()
	var al: PackedColorArray = b[0]
	var ht: PackedFloat32Array = b[1]
	var rg: PackedFloat32Array = b[2]
	var em: PackedFloat32Array = b[3]
	var warp := _field(_noise(11, 1.0 / 90.0))
	var spat := _field(_noise(12, 1.0 / 18.0, 3))
	var charn := _field(_noise(13, 1.0 / 40.0))
	var ash := _field(_noise(14, 1.0 / 7.0, 2))
	var edges := _cells(15, 1.0 / 48.0, FastNoiseLite.RETURN_DISTANCE2_SUB, 0.9)
	var crack_mask := _field(_noise(16, 1.0 / 30.0, 3))
	var embers := _field(_noise(17, 1.0 / 12.0, 3))
	for i in S * S:
		var r := _r[i]
		var cover := _cover(i, warp, 0.45, 0.9, 0.6)
		var outer := _ss(0.7, 0.8, spat[i]) * (1.0 - _ss(0.65, 0.95, r))
		cover = maxf(cover, outer * 0.85)
		var crack := (1.0 - _ss(0.0, 0.09, edges[i])) * (1.0 - _ss(0.35, 0.85, r)) * _ss(0.28, 0.45, crack_mask[i])
		var rim := _ss(0.4, 0.85, r + (warp[i] - 0.5) * 0.5)
		var c := lerpf(0.02, 0.075, charn[i])
		var col := Color(c * 1.1, c, c * 0.9)
		col = col.lerp(Color(0.2, 0.1, 0.045), rim * 0.75)
		if ash[i] > 0.68:
			col = col.lerp(Color(0.32, 0.3, 0.28), _ss(0.68, 0.85, ash[i]) * (1.0 - rim))
		col = col.lerp(Color(0.008, 0.006, 0.005), crack)
		col.a = clampf(cover * (0.82 + 0.18 * charn[i]), 0.0, 1.0)
		al[i] = col
		ht[i] = charn[i] * 0.35 + ash[i] * 0.08 - crack * 0.7
		rg[i] = lerpf(0.82, 0.97, ash[i]) - crack * 0.25
		var ember := _ss(0.6, 0.78, embers[i]) * (1.0 - _ss(0.4, 0.9, r)) * cover
		em[i] = clampf(crack * (0.55 + 0.45 * charn[i]) + ember * 0.8, 0.0, 1.0)
	_save("burning", al, ht, rg, em, 6.0)

## Carbonised ground: a solid black graphite crust crazed with crackle lines
## (fine and coarse) and a broken,
## jagged ring of shock round the edge. Cracks and ring carry the glow.
func _shocked() -> void:
	var b := _buffers()
	var al: PackedColorArray = b[0]
	var ht: PackedFloat32Array = b[1]
	var rg: PackedFloat32Array = b[2]
	var em: PackedFloat32Array = b[3]
	var warp := _field(_noise(21, 1.0 / 70.0))
	var soot := _field(_noise(22, 1.0 / 25.0, 4))
	var flake := _field(_noise(23, 1.0 / 5.0, 2))
	var fine := _cells(24, 1.0 / 13.0, FastNoiseLite.RETURN_DISTANCE2_SUB, 0.9)
	var coarse := _cells(25, 1.0 / 42.0, FastNoiseLite.RETURN_DISTANCE2_SUB, 0.95)
	var gate := _field(_noise(26, 1.0 / 28.0, 3))
	var ring_n := _noise(27, 1.0, 4)
	var ring := PackedFloat32Array()
	ring.resize(S * S)
	for i in S * S:
		var a := _a[i]
		# Sampled round a circle so the ring's jitter wraps without a seam.
		var jag := ring_n.get_noise_2d(cos(a) * 9.0, sin(a) * 9.0) * 0.07 + ring_n.get_noise_2d(cos(a) * 40.0 + 50.0, sin(a) * 40.0) * 0.025
		var d := absf(_r[i] - (0.76 + jag))
		ring[i] = (1.0 - _ss(0.0, 0.012, d)) * _ss(0.3, 0.45, gate[i])
	var ring_halo := _blur(_blur(ring, 7), 7)
	for i in S * S:
		var r := _r[i]
		var cover := _cover(i, warp, 0.5, 0.88, 0.45)
		var crack_f := (1.0 - _ss(0.0, 0.05, fine[i])) * _ss(0.35, 0.6, gate[i])
		var crack_c := 1.0 - _ss(0.0, 0.035, coarse[i])
		var rg_v := clampf(ring[i] + ring_halo[i] * 2.5, 0.0, 1.0)
		var c := lerpf(0.012, 0.045, soot[i])
		var col := Color(c, c * 1.02, c * 1.12)
		col = col.lerp(Color(0.1, 0.1, 0.11), _ss(0.75, 0.9, flake[i]) * 0.6)
		col = col.lerp(Color(0.003, 0.003, 0.004), maxf(crack_c, crack_f * 0.7))
		col = col.lerp(Color(0.08, 0.09, 0.12), _ss(0.55, 0.85, r) * 0.5)
		col.a = clampf(maxf(cover * (0.88 + 0.12 * soot[i]), rg_v * 0.9), 0.0, 1.0)
		al[i] = col
		ht[i] = soot[i] * 0.2 + flake[i] * 0.06 - crack_c * 0.55 - crack_f * 0.25
		rg[i] = lerpf(0.4, 0.9, maxf(crack_c, crack_f))
		em[i] = clampf(crack_c * 0.45 + crack_f * 0.2 + rg_v, 0.0, 1.0) * maxf(cover, rg_v)
	_save("shocked", al, ht, rg, em, 6.0)

func _branch(buf: PackedFloat32Array, rng: RandomNumberGenerator, from: Vector2, ang: float, width: float, depth: int) -> void:
	var p := from
	var a := ang
	var w := width
	var centre := Vector2(S * 0.5, S * 0.5)
	while w > 0.55 and p.distance_to(centre) < S * 0.47:
		a += rng.randf_range(-0.42, 0.42)
		# Branches keep heading outward overall.
		var out_ang := (p - centre).angle() if p.distance_to(centre) > 2.0 else ang
		a = lerp_angle(a, out_ang, 0.12)
		var step := Vector2.from_angle(a) * 3.0
		for s in 3:
			_dot(buf, p + step * (s / 3.0), w)
		p += step
		w -= 0.028 + 0.012 * depth
		if depth < 4 and rng.randf() < 0.075:
			_branch(buf, rng, p, a + rng.randf_range(0.45, 0.9) * (1.0 if rng.randf() < 0.5 else -1.0), w * 0.72, depth + 1)

func _dot(buf: PackedFloat32Array, at: Vector2, radius: float) -> void:
	var rr := int(ceil(radius + 1.0))
	for y in range(int(at.y) - rr, int(at.y) + rr + 1):
		if y < 0 or y >= S:
			continue
		for x in range(int(at.x) - rr, int(at.x) + rr + 1):
			if x < 0 or x >= S:
				continue
			var d := Vector2(x + 0.5, y + 0.5).distance_to(at)
			var val := clampf(radius + 0.5 - d, 0.0, 1.0)
			if val > buf[y * S + x]:
				buf[y * S + x] = val

## A frost crust: matte white frost over glossy blue ice facets, feathered
## crystal fingers at the edge and glints in the emission.
func _chilled() -> void:
	var b := _buffers()
	var al: PackedColorArray = b[0]
	var ht: PackedFloat32Array = b[1]
	var rg: PackedFloat32Array = b[2]
	var em: PackedFloat32Array = b[3]
	var warp := _field(_noise(31, 1.0 / 80.0))
	var dens := _field(_noise(32, 1.0 / 22.0, 4))
	var fine := _field(_noise(33, 1.0 / 6.0, 2))
	var facets := _cells(34, 1.0 / 24.0, FastNoiseLite.RETURN_CELL_VALUE, 0.9)
	var facet_edges := _cells(34, 1.0 / 24.0, FastNoiseLite.RETURN_DISTANCE2_SUB, 0.9)
	for i in S * S:
		var r := _r[i]
		var ang := _a[i]
		var fingers := pow(absf(sin(ang * 9.0 + warp[i] * 5.0)), 5.0) * 0.16 + pow(absf(sin(ang * 23.0 + dens[i] * 4.0)), 12.0) * 0.08
		var cover := 1.0 - _ss(0.5, 0.9, r + (warp[i] - 0.5) * 0.35 - fingers)
		var feather := pow(absf(sin(ang * 31.0 + warp[i] * 9.0 + r * 6.0)), 26.0) * _ss(0.3, 0.8, r)
		var fd := clampf(dens[i] * 0.85 + fine[i] * 0.25 + feather * 0.5 - _ss(0.55, 0.9, r) * 0.25, 0.0, 1.0)
		var edge := 1.0 - _ss(0.0, 0.05, facet_edges[i])
		var ice := Color(0.5, 0.68, 0.82).lerp(Color(0.62, 0.8, 0.92), facets[i])
		var col := ice.lerp(Color(0.9, 0.95, 1.0), _ss(0.35, 0.75, fd))
		col = col.lerp(Color(0.97, 0.99, 1.0), edge * 0.6)
		col.a = clampf(cover * (0.62 + 0.38 * fd), 0.0, 1.0)
		al[i] = col
		ht[i] = facets[i] * 0.45 + fd * 0.25 + edge * 0.3 + fine[i] * 0.08
		rg[i] = lerpf(0.06, 0.6, _ss(0.3, 0.8, fd))
		var glint := _ss(0.9, 0.98, fine[i]) * fd
		em[i] = clampf((edge * 0.45 + feather * 0.6 + glint) * cover, 0.0, 1.0)
	_save("chilled", al, ht, rg, em, 5.0)

## Permafrost: a thick, glossy ice sheet, dark blue where it is deep and
## clear, split by white fracture lines into plates, with trapped bubbles and
## a raised rim of frozen chunks. Fractures and rim carry a cold glow.
func _permafrost() -> void:
	var b := _buffers()
	var al: PackedColorArray = b[0]
	var ht: PackedFloat32Array = b[1]
	var rg: PackedFloat32Array = b[2]
	var em: PackedFloat32Array = b[3]
	var warp := _field(_noise(71, 1.0 / 65.0))
	var depth := _field(_noise(72, 1.0 / 45.0, 4))
	var plates := _cells(73, 1.0 / 60.0, FastNoiseLite.RETURN_CELL_VALUE, 0.9)
	var fracture := _cells(73, 1.0 / 60.0, FastNoiseLite.RETURN_DISTANCE2_SUB, 0.9)
	var hairline := _cells(74, 1.0 / 18.0, FastNoiseLite.RETURN_DISTANCE2_SUB, 0.9)
	var bubble_d := _cells(75, 1.0 / 9.0, FastNoiseLite.RETURN_DISTANCE, 0.9)
	var bubble_v := _cells(75, 1.0 / 9.0, FastNoiseLite.RETURN_CELL_VALUE, 0.9)
	var chunks := _cells(76, 1.0 / 16.0, FastNoiseLite.RETURN_CELL_VALUE, 1.0)
	var rime := _field(_noise(77, 1.0 / 6.0, 2))
	for i in S * S:
		var r := _r[i]
		var edge := r + (warp[i] - 0.5) * 0.3
		var cover := 1.0 - _ss(0.8, 0.9, edge)
		# The rim: a band of frozen chunks just inside the edge.
		var rim := _ss(0.6, 0.72, edge) * (1.0 - _ss(0.82, 0.9, edge))
		var crack := (1.0 - _ss(0.0, 0.03, fracture[i])) * (1.0 - _ss(0.7, 0.8, edge))
		var hair := (1.0 - _ss(0.0, 0.04, hairline[i])) * _ss(0.45, 0.7, depth[i]) * (1.0 - rim)
		var bubble := (1.0 - _ss(0.08, 0.16, bubble_d[i])) * _ss(0.82, 0.9, bubble_v[i]) * (1.0 - rim)
		var deep := clampf(depth[i] * 0.7 + plates[i] * 0.4, 0.0, 1.0)
		var col := Color(0.32, 0.5, 0.64).lerp(Color(0.07, 0.16, 0.27), deep)
		col = col.lerp(Color(0.88, 0.95, 1.0), maxf(crack * 0.9, hair * 0.45))
		col = col.lerp(Color(0.8, 0.9, 0.97), bubble * 0.8)
		var chunk_col := Color(0.55, 0.72, 0.85).lerp(Color(0.92, 0.97, 1.0), _ss(0.5, 0.9, rime[i]) * 0.7 + chunks[i] * 0.3)
		col = col.lerp(chunk_col, rim)
		col.a = clampf(cover * 0.97, 0.0, 1.0)
		al[i] = col
		ht[i] = plates[i] * 0.25 - crack * 0.6 - hair * 0.15 + bubble * 0.05 + rim * (0.5 + chunks[i] * 0.6)
		rg[i] = lerpf(0.04, 0.55, maxf(maxf(crack, hair * 0.6), rim * _ss(0.4, 0.8, rime[i])))
		em[i] = clampf(crack * 0.6 + hair * 0.15 + rim * _ss(0.75, 0.95, rime[i]) * 0.5 + bubble * 0.2, 0.0, 1.0) * cover
	_save("permafrost", al, ht, rg, em, 6.0)

## Rot: a glossy black-violet sludge with raised pustules, dark veins and
## a sickly glow from some of the pustules.
func _decayed() -> void:
	var b := _buffers()
	var al: PackedColorArray = b[0]
	var ht: PackedFloat32Array = b[1]
	var rg: PackedFloat32Array = b[2]
	var em: PackedFloat32Array = b[3]
	var warp := _field(_noise(41, 1.0 / 60.0, 5, FastNoiseLite.TYPE_SIMPLEX_SMOOTH))
	var mott := _field(_noise(42, 1.0 / 32.0, 4))
	var vein_n := _noise(43, 1.0 / 45.0, 3)
	var pust_d := _cells(44, 1.0 / 20.0, FastNoiseLite.RETURN_DISTANCE, 0.85)
	var pust_v := _cells(44, 1.0 / 20.0, FastNoiseLite.RETURN_CELL_VALUE, 0.85)
	var fine := _field(_noise(45, 1.0 / 8.0, 2))
	for i in S * S:
		var r := _r[i]
		var cover := _cover(i, warp, 0.42, 0.86, 0.8)
		var vx := vein_n.get_noise_2d(float(i % S), floorf(i / float(S)))
		var vein := (1.0 - _ss(0.0, 0.06, absf(vx))) * _ss(0.3, 0.6, mott[i])
		var size := lerpf(0.12, 0.34, pust_v[i])
		var pust := (1.0 - _ss(size * 0.6, size, pust_d[i])) * _ss(0.35, 0.5, pust_v[i]) * (1.0 - _ss(0.55, 0.85, r))
		var col := Color(0.05, 0.025, 0.06).lerp(Color(0.09, 0.1, 0.04), _ss(0.4, 0.85, mott[i]))
		col = col.lerp(Color(0.02, 0.005, 0.035), vein)
		col = col.lerp(Color(0.24, 0.27, 0.11), pust * 0.85)
		col.a = clampf(cover * (0.88 + 0.12 * mott[i]), 0.0, 1.0)
		al[i] = col
		ht[i] = mott[i] * 0.25 + pust * 0.9 - vein * 0.2 + fine[i] * 0.04
		rg[i] = lerpf(0.08, 0.35, _ss(0.55, 0.9, mott[i]) * (1.0 - pust))
		var glow := pust * _ss(0.86, 0.93, pust_v[i]) * 0.8 + vein * 0.35 * _ss(0.5, 0.8, fine[i])
		em[i] = clampf(glow * cover, 0.0, 1.0)
	_save("decayed", al, ht, rg, em, 7.0)

## Drained, bleached ground: a bone-white salt crust cut by hairline cracks
## and dark veins that run out from the centre, with a faint pale glow.
func _pallid() -> void:
	var b := _buffers()
	var al: PackedColorArray = b[0]
	var ht: PackedFloat32Array = b[1]
	var rg: PackedFloat32Array = b[2]
	var em: PackedFloat32Array = b[3]
	var warp := _field(_noise(51, 1.0 / 75.0))
	var dust := _field(_noise(52, 1.0 / 14.0, 3))
	var tone := _field(_noise(53, 1.0 / 40.0, 4))
	var crust_e := _cells(54, 1.0 / 32.0, FastNoiseLite.RETURN_DISTANCE2_SUB, 0.95)
	var crust_d := _cells(54, 1.0 / 32.0, FastNoiseLite.RETURN_DISTANCE, 0.95)
	var vein_w := _field(_noise(55, 1.0 / 50.0, 3))
	for i in S * S:
		var r := _r[i]
		var cover := _cover(i, warp, 0.45, 0.92, 0.45)
		cover *= _ss(0.15, 0.45, dust[i] * 0.6 + (1.0 - r) * 0.7)
		var crack := 1.0 - _ss(0.0, 0.035, crust_e[i])
		var vein := (1.0 - _ss(0.0, 0.07, absf(sin(_a[i] * 5.0 + vein_w[i] * 6.0 + r * 2.5)))) * _ss(0.1, 0.35, r) * _ss(0.35, 0.6, vein_w[i])
		var col := Color(0.66, 0.65, 0.61).lerp(Color(0.86, 0.85, 0.8), tone[i])
		col = col.lerp(Color(0.92, 0.92, 0.9), _ss(0.7, 0.9, dust[i]) * 0.6)
		col = col.lerp(Color(0.42, 0.41, 0.4), crack * 0.8)
		col = col.lerp(Color(0.24, 0.24, 0.28), vein)
		col.a = clampf(cover * (0.8 + 0.2 * tone[i]), 0.0, 1.0)
		al[i] = col
		ht[i] = (1.0 - crust_d[i]) * 0.35 - crack * 0.4 - vein * 0.2 + dust[i] * 0.06
		rg[i] = 0.95
		var haze := pow(clampf(1.0 - r * 1.3, 0.0, 1.0), 2.0) * 0.3
		em[i] = clampf((vein * 0.75 + haze + crack * 0.15) * cover, 0.0, 1.0)
	_save("pallid", al, ht, rg, em, 5.0)

## Split earth: fissures running out from the centre and a shattered middle,
## with a dust patch; the fissure depths carry the emission.
func _fissure() -> void:
	var b := _buffers()
	var al: PackedColorArray = b[0]
	var ht: PackedFloat32Array = b[1]
	var rg: PackedFloat32Array = b[2]
	var em: PackedFloat32Array = b[3]
	var warp := _field(_noise(61, 1.0 / 60.0))
	var dust := _field(_noise(62, 1.0 / 20.0, 4))
	var wob := _field(_noise(63, 1.0 / 35.0, 3))
	var shatter := _cells(64, 1.0 / 30.0, FastNoiseLite.RETURN_DISTANCE2_SUB, 1.0)
	for i in S * S:
		var r := _r[i]
		var ang := _a[i]
		var main := 1.0 - _ss(0.0, 0.09, absf(sin(ang * 2.5 + wob[i] * 3.0)) * (0.4 + r));
		var side := (1.0 - _ss(0.0, 0.06, absf(sin(ang * 4.5 + 1.3 + wob[i] * 5.0)) * (0.4 + r))) * _ss(0.15, 0.3, r) * _ss(0.4, 0.6, dust[i]);
		var radial := maxf(main, side) * (1.0 - _ss(0.55, 0.9, r + (wob[i] - 0.5) * 0.3))
		var centre := (1.0 - _ss(0.0, 0.05, shatter[i])) * (1.0 - _ss(0.15, 0.4, r))
		var crack := clampf(maxf(radial, centre), 0.0, 1.0)
		var cover := maxf(_cover(i, warp, 0.3, 0.8, 0.5) * 0.9 * _ss(0.25, 0.5, dust[i] + 0.2), crack)
		var d := lerpf(0.18, 0.32, dust[i])
		var col := Color(d * 1.1, d, d * 0.85)
		col = col.lerp(Color(0.015, 0.012, 0.01), crack)
		col.a = clampf(cover * (1.0 - _ss(0.9, 0.98, r)), 0.0, 1.0)
		al[i] = col
		ht[i] = dust[i] * 0.2 - crack * 0.9
		rg[i] = 0.9
		em[i] = clampf(crack * (1.0 - r * 0.6), 0.0, 1.0)
	_save("fissure", al, ht, rg, em, 7.0)

# --- blood ----------------------------------------------------------------

## Blood splats. 0-1: pools with a few satellite drops; 2-3: directional
## spatter streaking toward +X (texture right), oriented along the blow.
func _blood(variant: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9100 + variant * 31
	var field := PackedFloat32Array()
	field.resize(S * S)
	var directional := variant >= 2
	# Each drop: centre, radius (px), stretch along +X, rotation.
	var drops: Array[Array] = []
	if directional:
		drops.append([Vector2(S * 0.36, S * 0.5), S * 0.1, 2.0, rng.randf_range(-0.15, 0.15)])
		drops.append([Vector2(S * 0.3, S * 0.5) + Vector2(rng.randf_range(-8, 8), rng.randf_range(-20, 20)), S * 0.08, 1.2, rng.randf() * TAU])
		for k in 45:
			var dist := rng.randf_range(0.08, 0.44) * S
			var a := rng.randf_range(-0.55, 0.55)
			var c := Vector2(S * 0.38, S * 0.5) + Vector2.from_angle(a) * dist
			var rad := lerpf(S * 0.045, S * 0.008, dist / (S * 0.44)) * rng.randf_range(0.6, 1.2)
			drops.append([c, rad, rng.randf_range(1.5, 3.2), a])
	else:
		for k in 10:
			var off := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 0.17) * S
			drops.append([Vector2(S * 0.5, S * 0.5) + off, S * rng.randf_range(0.06, 0.14), rng.randf_range(1.0, 1.35), rng.randf() * TAU])
		for k in 14:
			var a := rng.randf() * TAU
			var dist := rng.randf_range(0.3, 0.45) * S
			drops.append([Vector2(S * 0.5, S * 0.5) + Vector2.from_angle(a) * dist, S * rng.randf_range(0.008, 0.028), rng.randf_range(1.0, 2.2), a])
	for d: Array in drops:
		var c: Vector2 = d[0]
		var rad: float = d[1]
		var stretch: float = d[2]
		var rot: float = d[3]
		var reach := int(rad * stretch * 2.2) + 2
		var cs := cos(-rot)
		var sn := sin(-rot)
		for y in range(maxi(int(c.y) - reach, 0), mini(int(c.y) + reach, S - 1) + 1):
			for x in range(maxi(int(c.x) - reach, 0), mini(int(c.x) + reach, S - 1) + 1):
				var p := Vector2(x + 0.5, y + 0.5) - c
				var lx := (p.x * cs - p.y * sn) / stretch
				var ly := p.x * sn + p.y * cs
				var q := (lx * lx + ly * ly) / (rad * rad)
				if q < 4.0:
					field[y * S + x] += exp(-q * 1.6)
	var wob := _field(_noise(9200 + variant, 1.0 / 25.0, 3))
	var albedo := PackedColorArray()
	albedo.resize(S * S)
	var height := PackedFloat32Array()
	height.resize(S * S)
	var rough := PackedFloat32Array()
	rough.resize(S * S)
	for i in S * S:
		var f := field[i] + (wob[i] - 0.5) * 0.3
		var mask := _ss(0.17, 0.23, f)
		var thick := _ss(0.25, 1.5, f)
		var col := Color(0.55, 0.03, 0.04).lerp(Color(0.26, 0.0, 0.015), thick)
		col.a = mask * lerpf(0.82, 1.0, thick)
		albedo[i] = col
		height[i] = sqrt(clampf(f - 0.17, 0.0, 1.0))
		rough[i] = lerpf(0.22, 0.05, thick)
	_save("blood_%d" % variant, albedo, height, rough, PackedFloat32Array(), 9.0)
