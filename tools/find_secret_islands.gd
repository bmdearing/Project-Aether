extends SceneTree
## Finds the Campaign world's secret land: ground the height data says is dry
## that data/world/map.png paints as water, so the map never shows it. Writes
## data/world/secret_mask.bin (deflated L8, one byte per map pixel, 255 on all
## hidden land and the ponds on it; the World Map screen draws it as sea) and
## data/world/secret_islands.json, one entry per patch (8-connected, wrapping
## east-west, 6+ map pixels):
##   kind "island": out at sea, no painted land touching it
##   kind "shore":  hidden shallows joined to a painted coast
## The coast is judged on the picture averaged to half size (land too small to
## see at that size counts as sea), so the result doesn't depend on the
## picture's resolution. Then paint the secret pixels over with sea (Godot
## can't write a PNG this size):
##   python tools/worldmap/export_game.py --paint-secrets
## Islands already in secret_islands.json stay secret: their dry ground is
## hidden, and painted land around them with no ground under it reads as sea.
## Real painted land in or near their bbox is left alone.
## Run after any world export:
##   Godot --headless --path . --script res://tools/find_secret_islands.gd

const OUT := "res://data/world/secret_islands.json"
const MASK_OUT := "res://data/world/secret_mask.bin"
const MIN_AREA := 6
## Map pixels past a listed island's bbox whose painted land also reads as sea.
const KEEP_MARGIN := 4
const PIC := "res://data/world/map.png"

func _init() -> void:
	var w := WorldData.get_world()
	var W := w.width
	var H := w.height
	var hf := w.heights.duplicate() as Image
	hf.convert(Image.FORMAT_RF)
	var hts := hf.get_data().to_float32_array()
	var wf := w.water.duplicate() as Image
	wf.convert(Image.FORMAT_RF)
	var wat := wf.get_data().to_float32_array()
	# Read from disk, not the import cache, which can lag behind a fresh export.
	var pic := Image.load_from_file(ProjectSettings.globalize_path(PIC))
	pic.convert(Image.FORMAT_RGB8)
	var full := pic.get_width() == W and pic.get_height() == H
	var rgb := _half_average(pic.get_data(), W, H) if full else _nearest(pic, W, H)
	# 1 = hidden land, 2 = painted land, 3 = painted water that is a lake (a pond
	# on hidden land joins its patch), 0 = painted water (and really water).
	var mask := PackedByteArray()
	mask.resize(W * H)
	for i in W * H:
		var painted_water := WorldMapView.painted_water_rgb(rgb[i * 3], rgb[i * 3 + 1], rgb[i * 3 + 2])
		if not painted_water:
			mask[i] = 2
		elif hts[i] > 1.0 and hts[i] > maxf(wat[i], 0.0) + 0.5:
			mask[i] = 1
		elif wat[i] > 0.5 and wat[i] > hts[i]:
			mask[i] = 3
	_keep_listed_islands(mask, hts, wat, W, H)
	var secret := PackedByteArray()
	secret.resize(W * H)
	var seen := PackedByteArray()
	seen.resize(W * H)
	var found := []
	for start in W * H:
		if mask[start] != 1 or seen[start] == 1:
			continue
		var stack := PackedInt32Array([start])
		seen[start] = 1
		var sx := start % W
		var area := 0
		var sum := Vector2.ZERO
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		var peak := 0.0
		var touches_land := false
		var ponds := PackedInt32Array()
		while not stack.is_empty():
			var i := stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			var x := i % W
			var y := i / W
			# x unwrapped relative to the first pixel, so patches across the seam stay whole.
			var ux := float(x)
			if ux - sx > W * 0.5:
				ux -= W
			elif sx - ux > W * 0.5:
				ux += W
			if mask[i] == 3:
				ponds.append(i)
			else:
				secret[i] = 255
				area += 1
				sum += Vector2(ux, y)
				lo = Vector2(minf(lo.x, ux), minf(lo.y, y))
				hi = Vector2(maxf(hi.x, ux), maxf(hi.y, y))
				peak = maxf(peak, hts[i])
			for dy in [-1, 0, 1]:
				var ny: int = y + dy
				if ny < 0 or ny >= H:
					continue
				for dx in [-1, 0, 1]:
					if dx == 0 and dy == 0:
						continue
					var j: int = ny * W + posmod(x + dx, W)
					if mask[j] == 2:
						touches_land = true
					elif (mask[j] == 1 or mask[j] == 3) and seen[j] == 0:
						seen[j] = 1
						stack.append(j)
		# Ponds on an island hide with it; water joined to a painted coast is a
		# real lake and keeps its level.
		if not touches_land:
			for k in ponds:
				secret[k] = 255
		if area < MIN_AREA:
			continue
		var c := sum / area
		found.append({
			"kind": "shore" if touches_land else "island",
			"pixel": [snappedf(fposmod(c.x, W), 0.1), snappedf(c.y, 0.1)],
			"bbox": [fposmod(lo.x, W), lo.y, hi.x - lo.x + 1, hi.y - lo.y + 1],
			"area_px": area,
			"area_km2": snappedf(area * w.mpp * w.mpp / 1.0e6, 0.01),
			"peak_m": roundi(peak),
		})
	found.sort_custom(func(a, b): return a["area_px"] > b["area_px"])
	var islands := found.filter(func(e): return e["kind"] == "island")
	var shores := found.filter(func(e): return e["kind"] == "shore")
	for k in islands.size():
		islands[k]["id"] = "secret_island_%d" % (k + 1)
	for k in shores.size():
		shores[k]["id"] = "secret_shore_%d" % (k + 1)
	var mf := FileAccess.open(MASK_OUT, FileAccess.WRITE)
	mf.store_buffer(secret.compress(FileAccess.COMPRESSION_DEFLATE))
	mf.close()
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify({"islands": islands, "shores": shores}, "\t"))
	f.close()
	print("secret islands: %d, hidden shores: %d -> %s" % [islands.size(), shores.size(), OUT])
	for e in islands.slice(0, 8):
		print("  ", e["id"], " at ", e["pixel"], "  ", e["area_km2"], " km2, peak ", e["peak_m"], " m")
	quit()

## Dry ground inside each island already listed in OUT counts as hidden land,
## and painted land with no ground under it, in and just around its bbox, as sea.
static func _keep_listed_islands(mask: PackedByteArray, hts: PackedFloat32Array, wat: PackedFloat32Array, W: int, H: int) -> void:
	if not FileAccess.file_exists(OUT):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(OUT))
	if not data is Dictionary:
		return
	for isle in data.get("islands", []):
		var b: Array = isle["bbox"]
		var x0 := int(b[0])
		var y0 := int(b[1])
		var x1 := x0 + int(b[2])
		var y1 := y0 + int(b[3])
		for y in range(y0 - KEEP_MARGIN, y1 + KEEP_MARGIN):
			if y < 0 or y >= H:
				continue
			for xx in range(x0 - KEEP_MARGIN, x1 + KEEP_MARGIN):
				var i := y * W + posmod(xx, W)
				var inside := xx >= x0 and xx < x1 and y >= y0 and y < y1
				var dry := hts[i] > 1.0 and hts[i] > maxf(wat[i], 0.0) + 0.5
				if mask[i] == 2 and not dry:
					mask[i] = 0  # painted beach with no ground under it reads as sea
				elif inside and dry and mask[i] != 2:
					mask[i] = 1

## Per map pixel RGB of the picture box-averaged over 2x2 blocks.
static func _half_average(src: PackedByteArray, W: int, H: int) -> PackedByteArray:
	var hw := W / 2
	var hh := H / 2
	var half := PackedByteArray()
	half.resize(hw * hh * 3)
	for y in hh:
		for x in hw:
			var a := (y * 2 * W + x * 2) * 3
			var b := a + W * 3
			for c in 3:
				half[(y * hw + x) * 3 + c] = (src[a + c] + src[a + 3 + c] + src[b + c] + src[b + 3 + c] + 2) / 4
	var out := PackedByteArray()
	out.resize(W * H * 3)
	for y in H:
		var row := mini(y / 2, hh - 1) * hw
		for x in W:
			var k := (row + mini(x / 2, hw - 1)) * 3
			var i := (y * W + x) * 3
			out[i] = half[k]
			out[i + 1] = half[k + 1]
			out[i + 2] = half[k + 2]
	return out

static func _nearest(pic: Image, W: int, H: int) -> PackedByteArray:
	var p := pic.duplicate() as Image
	p.resize(W, H, Image.INTERPOLATE_NEAREST)
	return p.get_data()
