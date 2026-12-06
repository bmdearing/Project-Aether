extends RefCounted
## Bark sheets for the grove trees (shaders/tree_recolor.gdshaderinc projects
## them triplanar in object space, 1 sheet per bark_metres). Each kind writes
## a greyscale detail map (mean 0.5: the shader multiplies the palette colour
## by detail * 2) and a normal map. Grain runs down the sheet (along the trunk).
## Kinds: furrowed (broadleaf, ashen, acacia), plated (pine), palm (leaf-scar
## rings), weathered (dead wood: grey, split along the grain).

var b
var kit: Dictionary
var S: int
var _rng := RandomNumberGenerator.new()

func _init(baker) -> void:
	b = baker
	kit = baker.kit
	S = baker.S

func bake(dir: String) -> void:
	for kind: String in ["furrowed", "plated", "palm", "weathered"]:
		var t := Time.get_ticks_msec()
		_rng.seed = int(kit.seed) + kind.hash()
		var height := PackedFloat32Array()
		var tone := PackedFloat32Array()
		height.resize(S * S)
		tone.resize(S * S)
		call("_" + kind, height, tone)
		_save(dir, kind, height, tone)
		print("%s %d ms" % [kind, Time.get_ticks_msec() - t])

## Deep furrows around long corky ridges that split and rejoin (tall Worley
## cells); each ridge carries fine vertical flakes and a few cross-cracks.
func _furrowed(height: PackedFloat32Array, tone: PackedFloat32Array) -> void:
	var warp: PackedFloat32Array = b._seamless(S, 11, 0.004, 2)
	var w: Array = b._worley(S, 17, 14, 4, 0.42, warp, 60.0)
	var edge: PackedFloat32Array = w[0]
	var cell_v: PackedFloat32Array = w[1]
	var fine: PackedFloat32Array = b._seamless(S, 12, 0.06, 3)
	var blotch: PackedFloat32Array = b._seamless(S, 13, 0.005, 3)
	var fl: PackedFloat32Array = b._seamless(S, 14, 0.02, 3)
	var cross: PackedFloat32Array = b._worley(S, 18, 10, 22, 0.4)[0]
	for y in S:
		for x in S:
			var i := y * S + x
			var e := edge[i] / (S / 14.0)
			var ridge := smoothstep(0.04, 0.35, e + (fine[i] - 0.5) * 0.08)
			# Flakes: fine streaks down the ridge from a phase in x.
			var streak := sin((float(x) / S * 160.0 + fl[i] * 6.0) * TAU) * 0.5 + 0.5
			var crack := (1.0 - smoothstep(0.0, 3.0, cross[i])) * smoothstep(0.3, 0.6, fl[(i + S * 331) % (S * S)]) * ridge
			var h := sqrt(ridge) * 0.8 + streak * 0.06 * ridge + fine[i] * 0.06 + (cell_v[i] - 0.5) * 0.1 - crack * 0.3
			height[i] = h
			tone[i] = lerpf(0.25, 1.0, ridge) * (0.88 + 0.2 * streak) * (0.85 + 0.3 * blotch[i]) * (0.9 + 0.2 * cell_v[i]) * (1.0 - crack * 0.5)

## Pine: broad flat plates split by deep dark fissures, each plate built of
## thin flaky layers.
func _plated(height: PackedFloat32Array, tone: PackedFloat32Array) -> void:
	var warp: PackedFloat32Array = b._seamless(S, 21, 0.006, 2)
	var w: Array = b._worley(S, 25, 6, 3, 0.4, warp, 40.0)
	var edge: PackedFloat32Array = w[0]
	var cell_v: PackedFloat32Array = w[1]
	var layers: PackedFloat32Array = b._seamless(S, 22, 0.025, 2)
	var fine: PackedFloat32Array = b._seamless(S, 23, 0.08, 3)
	var jit: PackedFloat32Array = b._seamless(S, 24, 0.04, 2)
	for i in S * S:
		var e := edge[i] + (jit[i] - 0.5) * 6.0
		var plate := smoothstep(3.0, 9.0, e)
		var v := cell_v[i]
		# Flaky terraces: the plate's surface stepped by a quantised noise.
		var steps := floorf(layers[i] * 5.0) / 5.0
		var h := plate * (0.55 + v * 0.15 + steps * 0.25 + smoothstep(9.0, 40.0, e) * 0.1) + fine[i] * 0.05
		height[i] = h
		tone[i] = lerpf(0.12, 1.0, plate) * (0.8 + 0.25 * v + 0.2 * steps) * (0.9 + 0.2 * fine[i])

## Palm: stacked rings of old leaf bases, alternate rings offset, each base a
## raised diamond scar; fibre lines run up the trunk between them.
func _palm(height: PackedFloat32Array, tone: PackedFloat32Array) -> void:
	var rings := 12  # per sheet
	var per_ring := 6
	var fine: PackedFloat32Array = b._seamless(S, 32, 0.07, 3)
	var wob: PackedFloat32Array = b._seamless(S, 33, 0.01, 2)
	for y in S:
		for x in S:
			var i := y * S + x
			var ry := float(y) / S * rings + (wob[i] - 0.5) * 0.25
			var ring := int(floorf(ry))
			var fy := ry - ring
			var rx := float(x) / S * per_ring + (0.5 if posmod(ring, 2) == 1 else 0.0) + (wob[(i + 7777) % (S * S)] - 0.5) * 0.2
			var fx := fposmod(rx, 1.0)
			var fibre := sin((float(x) / S * 220.0 + wob[i] * 3.0) * TAU) * 0.5 + 0.5
			# Diamond scar: |dx| + |dy| from the scar centre, lower edge lipped.
			var d := absf(fx - 0.5) * 1.6 + absf(fy - 0.45) * 1.4
			var scar := 1.0 - smoothstep(0.5, 0.68, d + (fine[i] - 0.5) * 0.1)
			var lip := smoothstep(0.72, 0.95, fy) * (1.0 - smoothstep(0.95, 1.0, fy))
			var gap := 1.0 - smoothstep(0.0, 0.07, minf(fy, 1.0 - fy))
			var h := scar * (0.6 - fy * 0.35) + lip * 0.3 - gap * 0.35 + fibre * 0.06 * (1.0 - scar) + fine[i] * 0.05
			height[i] = h
			tone[i] = (0.55 + scar * 0.3 + lip * 0.2 - gap * 0.35) * (0.85 + 0.25 * fibre) * (0.9 + 0.2 * fine[i])

## Dead wood: bark gone, silvered grain with long splits and the odd knot.
func _weathered(height: PackedFloat32Array, tone: PackedFloat32Array) -> void:
	var warp: PackedFloat32Array = b._seamless(S, 41, 0.004, 3)
	var seg: PackedFloat32Array = b._seamless(S, 42, 0.006, 2)
	var fine: PackedFloat32Array = b._seamless(S, 43, 0.09, 2)
	var stain: PackedFloat32Array = b._seamless(S, 44, 0.004, 3)
	var knots := PackedVector3Array()
	for _k in 3:
		knots.append(Vector3(_rng.randf() * S, _rng.randf() * S, _rng.randf_range(14.0, 30.0)))
	for y in S:
		for x in S:
			var i := y * S + x
			var u := float(x) / S + (warp[i] - 0.5) * 0.025
			# Grain bends around knots.
			var knot := 0.0
			for kn in knots:
				var dx := wrapf(x - kn.x, -S * 0.5, S * 0.5)
				var dy := wrapf(y - kn.y, -S * 0.5, S * 0.5)
				var r := sqrt(dx * dx + dy * dy * 0.2) / kn.z
				if r < 4.0:
					u += dx / (absf(dx) + 6.0) * 0.012 * (1.0 - r / 4.0)
					knot = maxf(knot, 1.0 - smoothstep(0.7, 1.0, r))
			var lines := sin(u * 70.0 * TAU) * 0.5 + 0.5
			var fine_lines := sin(u * 260.0 * TAU) * 0.5 + 0.5
			# Splits: thin lines at every 7th grain, broken into lengths.
			var sp := (1.0 - smoothstep(0.0, 0.05, absf(fposmod(u * 7.0, 1.0) - 0.5))) * smoothstep(0.5, 0.6, seg[i])
			var h := lines * 0.12 + fine_lines * 0.04 + fine[i] * 0.04 - sp * 0.5 - knot * 0.15
			height[i] = h
			tone[i] = (0.72 + lines * 0.18 + fine_lines * 0.08) * (0.85 + 0.3 * stain[i]) * (1.0 - sp * 0.7) * (1.0 - knot * 0.45)

func _save(dir: String, kind: String, height: PackedFloat32Array, tone: PackedFloat32Array) -> void:
	var mean := 0.0
	for v in tone:
		mean += v
	mean /= tone.size()
	var bytes := PackedByteArray()
	bytes.resize(tone.size())
	var k := 0.5 / maxf(mean, 0.001)
	for i in tone.size():
		bytes[i] = int(clampf(tone[i] * k, 0.0, 1.0) * 255.0)
	b._save(Image.create_from_data(S, S, false, Image.FORMAT_L8, bytes), dir + kind + "_detail.png")
	var metres: float = kit.bark_metres
	b._save(b._normals(height, S, float(kit.get("depth", 0.012)), metres / S, true), dir + kind + "_normal.png")
