class_name WorldData
extends RefCounted
## The Campaign world's terrain data (data/world/, made by tools/worldmap/export_game.py)
## and the height function the terrain shader also uses (shaders/world_height.gdshaderinc):
## a cubic B-spline over the height map plus value-noise detail. Keep the two in step.
##
## World space: the map's centre is the origin, x east, z south, one map pixel is
## metres_per_pixel. East and west wrap around; north and south end at the ice.

const DIR := "res://data/world/"

## Detail noise octaves: wavelength in metres, height in metres at full strength.
const DETAIL := [Vector2(400.0, 18.0), Vector2(128.0, 6.0), Vector2(48.0, 3.0), Vector2(16.0, 1.0), Vector2(5.0, 0.25)]

## Levelled ground: Holdings and rail stations stand on a flat disc of PAD_FLAT metres that eases
## back into the land over PAD_EASE metres, wider where the land is steeper.
const PAD_FLAT := 30.0
const PAD_EASE := Vector2(18.0, 200.0)
const PAD_CELL := 256.0
## Bridge ends stand on a smaller disc, so a bank that slopes across the road neither buries the deck nor drops away.
const BANK_FLAT := 8.0
const BANK_EASE := Vector2(8.0, 40.0)

static var _cached: WorldData

var width: int
var height: int
var mpp: float
var layer_styles: PackedStringArray
var start_pixel := Vector2i.ZERO
var heights: Image   ## FORMAT_RH
var water: Image     ## FORMAT_RH
var surface: Image   ## FORMAT_RGBA8: layer, snow, detail strength, river
var height_tex: ImageTexture
var water_tex: ImageTexture
var surface_tex: ImageTexture
var _h := PackedFloat32Array()
var pads: Array[Vector4] = []            ## x, z, flat radius, easing width
var pad_heights := PackedFloat32Array()
var pad_slopes := PackedVector2Array()   ## metres up per metre east and south; only bridge ends slope
var yards := 0                           ## how many of the pads are Holdings and stations; the rest are bridge ends
var _pad_cells := {}                     ## Vector2i -> indices of the pads reaching into it
var towns: Array[TownGround] = []

## Loads once per session (about a second); later calls reuse it.
static func get_world() -> WorldData:
	if _cached == null:
		var w := WorldData.new()
		if w._load():
			_cached = w
	return _cached

func _load() -> bool:
	var meta_text := FileAccess.get_file_as_string(DIR + "world.json")
	var meta: Variant = JSON.parse_string(meta_text)
	if not meta is Dictionary:
		push_error("WorldData: data/world/world.json missing or broken")
		return false
	width = int(meta["width"])
	height = int(meta["height"])
	mpp = float(meta["metres_per_pixel"])
	layer_styles = PackedStringArray(meta["layers"])
	var sp: Array = meta["start_pixel"]
	start_pixel = Vector2i(int(sp[0]), int(sp[1]))
	var sizes: Dictionary = meta["bytes"]
	heights = _read("height.bin", int(sizes["height"]), Image.FORMAT_RH)
	water = _read("water.bin", int(sizes["water"]), Image.FORMAT_RH)
	surface = _read("surface.bin", int(sizes["surface"]), Image.FORMAT_RGBA8)
	if heights == null or water == null or surface == null:
		return false
	# CPU copies as floats for fast sampling (collision, water checks, spawns).
	var hf := heights.duplicate() as Image
	hf.convert(Image.FORMAT_RF)
	_h = hf.get_data().to_float32_array()
	height_tex = ImageTexture.create_from_image(heights)
	water_tex = ImageTexture.create_from_image(water)
	surface_tex = ImageTexture.create_from_image(surface)
	set_pads(WorldNodes.load_file(), WorldRailNet.get_net().station_spots())
	towns = TownGround.load_all()
	set_banks(WorldRoadNet.get_net(self).bridges)
	return true

## Levels the ground under every Holding that gets buildings and every rail station.
func set_pads(nodes: WorldNodes, stations: Array[Vector2]) -> void:
	pads.clear()
	pad_heights.clear()
	pad_slopes.clear()
	_pad_cells.clear()
	for n in nodes.nodes:
		if n.type == "holding" and n.kind != "hunting_ground":
			_add_pad(Vector2(n.x, n.z) - size_m() * 0.5)
	for at in stations:
		_add_pad(at)
	yards = pads.size()

## Levels the ground where bridges come down, in place of the banks levelled before. None while roads are laid.
func set_banks(bridges: Array[Dictionary]) -> void:
	pads.resize(yards)
	pad_heights.resize(yards)
	pad_slopes.resize(yards)
	for cell: Vector2i in _pad_cells:
		_pad_cells[cell] = PackedInt32Array(Array(_pad_cells[cell]).filter(func(id: int) -> bool: return id < yards))
	for b in bridges:
		var deck: PackedVector3Array = b.joints
		_level_bank(deck[0], deck[1])
		_level_bank(deck[-1], deck[-2])

## Levels the ground at a deck's `end`; `next` is the joint after it.
func _level_bank(end: Vector3, next: Vector3) -> void:
	var c := Vector2(end.x, end.z)
	var y := end.y - WorldBridges.STEP_UP
	var along := Vector2(next.x, next.z) - c
	var span := along.length()
	along /= span
	# Where the deck runs down from a high bank, the ground goes down with it.
	var slope := along * minf(next.y - end.y, 0.0) / span
	# A steep bank is cut back as far as it stands over the deck.
	var flat := BANK_FLAT
	for d in range(int(BANK_FLAT), int(span) + 1):
		for s: float in [-WorldBridges.EDGE, 0.0, WorldBridges.EDGE]:
			var p := c + along * d + along.orthogonal() * s
			if ground_at(p.x, p.y) > lerpf(end.y, next.y, d / span) - 0.1:
				flat = d + 2.0
	var off := 0.0
	for i in 8:
		var out := Vector2.from_angle(TAU * i / 8.0) * flat
		off = maxf(off, absf(ground_at(c.x + out.x, c.y + out.y) - y - slope.dot(out)))
	var ease_out := clampf(off * 5.0, BANK_EASE.x, BANK_EASE.y)
	_level(Vector2(wrap_x(c.x), c.y), y, flat, ease_out, slope)

## The height a pad at `c` would be levelled to, and how wide it would ease out.
func pad_height_for(c: Vector2) -> Vector2:
	var seen: Array[float] = []
	var wet := -INF
	for i in 25:
		var p := c + (Vector2.from_angle(TAU * i / 8.0) * PAD_FLAT * ceilf(i / 8.0) / 3.0 if i < 24 else Vector2.ZERO)
		seen.append(raw_ground_at(p.x, p.y))
		var w := water_at(p.x, p.y)
		if w > seen[-1]:
			wet = maxf(wet, w)
	seen.sort()
	return Vector2(maxf(seen[12], wet + 0.8), clampf((seen[-1] - seen[0]) * 7.0, PAD_EASE.x, PAD_EASE.y))

func _add_pad(c: Vector2) -> void:
	c.x = wrap_x(c.x)
	var level := pad_height_for(c)
	_level(c, level.x, PAD_FLAT, level.y)

func _level(c: Vector2, y: float, flat: float, ease_out: float, slope := Vector2.ZERO) -> void:
	var reach := flat + ease_out
	var id := pads.size()
	pads.append(Vector4(c.x, c.y, flat, ease_out))
	pad_heights.append(y)
	pad_slopes.append(slope)
	for i in range(floori((c.x - reach) / PAD_CELL), floori((c.x + reach) / PAD_CELL) + 1):
		for j in range(floori((c.y - reach) / PAD_CELL), floori((c.y + reach) / PAD_CELL) + 1):
			var at := Vector2i(floori(wrap_x((i + 0.5) * PAD_CELL) / PAD_CELL), j)
			_pad_cells[at] = _pad_cells.get(at, PackedInt32Array()) + PackedInt32Array([id])

func _read(file: String, raw_size: int, format: Image.Format) -> Image:
	var packed := FileAccess.get_file_as_bytes(DIR + file)
	if packed.is_empty():
		push_error("WorldData: missing %s" % file)
		return null
	var raw := packed.decompress(raw_size, FileAccess.COMPRESSION_DEFLATE)
	if raw.size() != raw_size:
		push_error("WorldData: %s did not unpack (%d of %d bytes)" % [file, raw.size(), raw_size])
		return null
	return Image.create_from_data(width, height, false, format, raw)

## World size in metres.
func size_m() -> Vector2:
	return Vector2(width, height) * mpp

## Map pixel (fractional) of a world point, and back.
func to_pixel(p: Vector3) -> Vector2:
	return Vector2(p.x / mpp + width * 0.5, p.z / mpp + height * 0.5)

func from_pixel(px: Vector2) -> Vector3:
	return Vector3((px.x - width * 0.5) * mpp, 0.0, (px.y - height * 0.5) * mpp)

func _hf(x: int, y: int) -> float:
	x = posmod(x, width)
	y = clampi(y, 0, height - 1)
	return _h[y * width + x]

## Ground height in metres at world x, z (the walkable surface).
func ground_at(x: float, z: float) -> float:
	var g := raw_ground_at(x, z)
	var w := width * mpp
	for id: int in _pad_cells.get(Vector2i(floori(wrap_x(x) / PAD_CELL), floori(z / PAD_CELL)), []):
		var pad := pads[id]
		var d := Vector2(wrapf(x - pad.x, -w * 0.5, w * 0.5), z - pad.y)
		var r := d.length()
		if r < pad.z + pad.w:
			g = lerpf(pad_heights[id] + pad_slopes[id].dot(d), g, smoothstep(pad.z, pad.z + pad.w, r))
	for town in towns:
		g = town.level(wrapf(x - town.origin.x, -w * 0.5, w * 0.5), z - town.origin.y, g)
	return g

## The town at a settlement (its node id), or null where none is built.
func town_of(id: String) -> TownGround:
	for town in towns:
		if town.id == id:
			return town
	return null

## The town whose worked ground holds a spot, or null.
func town_at(x: float, z: float) -> TownGround:
	var w := width * mpp
	for town in towns:
		if town.weight(wrapf(x - town.origin.x, -w * 0.5, w * 0.5), z - town.origin.y) > 0.01:
			return town
	return null

## The land before levelling.
func raw_ground_at(x: float, z: float) -> float:
	return base_at(x, z) + detail_at(x, z)

## The smooth large-scale ground (B-spline of the height map).
func base_at(x: float, z: float) -> float:
	var u := x / mpp + width * 0.5 - 0.5
	var v := z / mpp + height * 0.5 - 0.5
	var ix := floori(u)
	var iy := floori(v)
	var tx := u - ix
	var ty := v - iy
	var wx := _bspline(tx)
	var wy := _bspline(ty)
	var total := 0.0
	for j in 4:
		var row := 0.0
		for i in 4:
			row += wx[i] * _hf(ix - 1 + i, iy - 1 + j)
		total += wy[j] * row
	return total

static func _bspline(t: float) -> Array[float]:
	var t2 := t * t
	var t3 := t2 * t
	var it := 1.0 - t
	return [it * it * it / 6.0, (3.0 * t3 - 6.0 * t2 + 4.0) / 6.0, (-3.0 * t3 + 3.0 * t2 + 3.0 * t + 1.0) / 6.0, t3 / 6.0]

## Detail strength 0-1 (bilinear), then the noise octaves.
func detail_at(x: float, z: float) -> float:
	var u := x / mpp + width * 0.5 - 0.5
	var v := z / mpp + height * 0.5 - 0.5
	var ix := floori(u)
	var iy := floori(v)
	var tx := u - ix
	var ty := v - iy
	var a := lerpf(_df(ix, iy), _df(ix + 1, iy), tx)
	var b := lerpf(_df(ix, iy + 1), _df(ix + 1, iy + 1), tx)
	var amp := lerpf(a, b, ty)
	if amp <= 0.0:
		return 0.0
	var n := 0.0
	for o: Vector2 in DETAIL:
		n += (value_noise(x / o.x, z / o.x) * 2.0 - 1.0) * o.y
	return n * amp

func _df(x: int, y: int) -> float:
	return surface.get_pixel(posmod(x, width), clampi(y, 0, height - 1)).b

## Same hash and fade as world_height.gdshaderinc.
static func hash2(ix: int, iy: int) -> float:
	var h := (ix * 374761393 + iy * 668265263) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
	h = h ^ (h >> 16)
	return float(h) / 4294967295.0

static func value_noise(x: float, y: float) -> float:
	var ix := floori(x)
	var iy := floori(y)
	var fx := x - ix
	var fy := y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := lerpf(hash2(ix, iy), hash2(ix + 1, iy), fx)
	var b := lerpf(hash2(ix, iy + 1), hash2(ix + 1, iy + 1), fx)
	return lerpf(a, b, fy)

## Water surface at x, z: the sea at 0, lakes and rivers from the water map
## (bilinear); far below the ground where there is none.
func water_at(x: float, z: float) -> float:
	var u := x / mpp + width * 0.5 - 0.5
	var v := z / mpp + height * 0.5 - 0.5
	var ix := floori(u)
	var iy := floori(v)
	var tx := u - ix
	var ty := v - iy
	var a := lerpf(_wf(ix, iy), _wf(ix + 1, iy), tx)
	var b := lerpf(_wf(ix, iy + 1), _wf(ix + 1, iy + 1), tx)
	return maxf(lerpf(a, b, ty), 0.0)

func _wf(x: int, y: int) -> float:
	return water.get_pixel(posmod(x, width), clampi(y, 0, height - 1)).r

## Ground layer (style id) under a world point.
func style_at(p: Vector3) -> String:
	var px := to_pixel(p)
	var c := surface.get_pixel(posmod(int(px.x), width), clampi(int(px.y), 0, height - 1))
	var layer := int(round(c.r * 255.0))
	return layer_styles[layer] if layer < layer_styles.size() else ""

## Wraps x into the world's east-west range.
func wrap_x(x: float) -> float:
	var w := width * mpp
	return fposmod(x + w * 0.5, w) - w * 0.5

## Coarse ground and water surface (bilinear over the maps, no detail noise) at a
## fractional map pixel: what the World Map screen draws.
func coarse_ground_px(px: Vector2) -> float:
	return _bilinear_px(px, false)

func coarse_water_px(px: Vector2) -> float:
	return maxf(_bilinear_px(px, true), 0.0)

func _bilinear_px(px: Vector2, wet: bool) -> float:
	var u := px.x - 0.5
	var v := px.y - 0.5
	var ix := floori(u)
	var iy := floori(v)
	var tx := u - ix
	var ty := v - iy
	if wet:
		return lerpf(lerpf(_wf(ix, iy), _wf(ix + 1, iy), tx), lerpf(_wf(ix, iy + 1), _wf(ix + 1, iy + 1), tx), ty)
	return lerpf(lerpf(_hf(ix, iy), _hf(ix + 1, iy), tx), lerpf(_hf(ix, iy + 1), _hf(ix + 1, iy + 1), tx), ty)
