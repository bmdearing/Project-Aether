class_name WorldRegions
extends RefCounted
## Painted regions of the campaign world. The mask is one byte per CELL x CELL
## map pixels (0 = no region, else a region's index), stored deflated in
## regions.bin; the region list (index, id, name, colour, Area Level) is
## regions.json.
## The user paints and names regions with the World Map editor (Dev mode).
## Faction territory isn't stored: it comes from who owns the nodes.

const JSON_PATH := "res://data/world/regions.json"
const MASK_PATH := "res://data/world/regions.bin"
## Countries use the same format in their own files.
const COUNTRY_JSON_PATH := "res://data/world/countries.json"
const COUNTRY_MASK_PATH := "res://data/world/countries.bin"
const VERSION := 1
## Map pixels per mask cell (128 m at 32 m per pixel).
const CELL := 4
const MAX_UNDO := 40
const PALETTE: Array[Color] = [
	Color("#e0603a"), Color("#3f8fd8"), Color("#62b84a"), Color("#d8b33a"), Color("#9a5bd0"),
	Color("#3ec0b0"), Color("#d84f8c"), Color("#8a9a3a"), Color("#5a6ae0"), Color("#c08040"),
	Color("#40a070"), Color("#b04040"),
]

const LEVEL_RAMP: Array[Color] = [Color("#3fae54"), Color("#d9c93c"), Color("#e08a2e"), Color("#cf3b30"), Color("#8a3fc4")]

var w := 0
var h := 0
## The mask, w * h bytes, row by row from the north-west corner.
var cells := PackedByteArray()
## [{index, id, name, color: Color, level: Area Level (regions only)}]
var regions: Array[Dictionary] = []
var dirty := false
## Where load_file read from; save() writes back there.
var json_path := JSON_PATH
var mask_path := MASK_PATH
## "region" or "country": new ids and names use it.
var kind := "region"
var _undo: Array[Dictionary] = []

static func load_file(map_w: int, map_h: int, json_file := JSON_PATH, mask_file := MASK_PATH) -> WorldRegions:
	var r := WorldRegions.new()
	r.json_path = json_file
	r.mask_path = mask_file
	r.w = ceili(map_w / float(CELL))
	r.h = ceili(map_h / float(CELL))
	r.cells.resize(r.w * r.h)
	if FileAccess.file_exists(json_file):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_file))
		if parsed is Dictionary:
			r._list_from(parsed.get("regions", []))
		else:
			push_warning("WorldRegions: %s didn't parse" % json_file)
	var packed := FileAccess.get_file_as_bytes(mask_file)
	if not packed.is_empty():
		var raw := packed.decompress(r.w * r.h, FileAccess.COMPRESSION_DEFLATE)
		if raw.size() == r.w * r.h:
			r.cells = raw
		else:
			push_warning("WorldRegions: %s doesn't match the world size; starting blank" % mask_file)
	return r

static func load_countries(map_w: int, map_h: int) -> WorldRegions:
	var c := load_file(map_w, map_h, COUNTRY_JSON_PATH, COUNTRY_MASK_PATH)
	c.kind = "country"
	return c

## Saves to the files it was loaded from, or to the paths given.
func save(to_json := "", to_mask := "") -> Error:
	var f := FileAccess.open(to_json if to_json != "" else json_path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify({"version": VERSION, "cell": CELL, "regions": _list_out()}, "\t", false) + "\n")
	f.close()
	var m := FileAccess.open(to_mask if to_mask != "" else mask_path, FileAccess.WRITE)
	if m == null:
		return FileAccess.get_open_error()
	m.store_buffer(cells.compress(FileAccess.COMPRESSION_DEFLATE))
	m.close()
	dirty = false
	return OK

func _list_out() -> Array:
	var out: Array = []
	for r in regions:
		var e := {"index": r.index, "id": r.id, "name": r.name, "color": "#" + (r.color as Color).to_html(false)}
		if kind == "region":
			e["level"] = level_of(r)
		out.append(e)
	return out

func _list_from(raw: Array) -> void:
	regions.clear()
	for e in raw:
		if e is Dictionary and int(e.get("index", 0)) in range(1, 256):
			regions.append({"index": int(e.index), "id": str(e.get("id", "")), "name": str(e.get("name", "")),
				"color": Color.from_string(str(e.get("color", "#ffffff")), Color.WHITE), "level": int(e.get("level", 1))})

# --- Queries ---------------------------------------------------------------

func by_index(index: int) -> Dictionary:
	for r in regions:
		if r.index == index:
			return r
	return {}

func index_at(pixel: Vector2) -> int:
	if w == 0:
		return 0
	var cx := posmod(int(floor(pixel.x / CELL)), w)
	var cy := clampi(int(floor(pixel.y / CELL)), 0, h - 1)
	return cells[cy * w + cx]

func region_at(pixel: Vector2) -> Dictionary:
	var i := index_at(pixel)
	return by_index(i) if i > 0 else {}

static func level_of(r: Dictionary) -> int:
	return clampi(int(r.get("level", 1)), 1, AreaLevel.ENDGAME_BASE)

## Area Level at a map pixel: its region's, or the nearest region's where none
## is painted. 1 in a world without regions.
func level_at(pixel: Vector2) -> int:
	if w == 0 or regions.is_empty():
		return 1
	var cx := posmod(floori(pixel.x / CELL), w)
	var cy := clampi(floori(pixel.y / CELL), 0, h - 1)
	for r in maxi(w, h):
		var best := INF
		var found := 0
		for dy in range(-r, r + 1):
			if cy + dy < 0 or cy + dy >= h:
				continue
			# Only the rim of the square; the inside was searched already.
			for dx in range(-r, r + 1, 1 if absi(dy) == r else maxi(2 * r, 1)):
				var i := cells[(cy + dy) * w + posmod(cx + dx, w)]
				if i > 0 and dx * dx + dy * dy < best:
					best = dx * dx + dy * dy
					found = i
		if found > 0:
			return level_of(by_index(found))
	return 1

## Colour of an Area Level on the map: green, yellow, orange, red, violet.
static func level_color(level: int) -> Color:
	var t := clampf((level - 1) / float(AreaLevel.ENDGAME_BASE - 1), 0.0, 1.0) * (LEVEL_RAMP.size() - 1)
	var i := mini(floori(t), LEVEL_RAMP.size() - 2)
	return LEVEL_RAMP[i].lerp(LEVEL_RAMP[i + 1], t - i)

## palette_image() by Area Level instead of the regions' own colours.
func level_palette_image() -> Image:
	var img := Image.create(256, 1, false, Image.FORMAT_RGBA8)
	for r in regions:
		img.set_pixel(r.index, 0, level_color(level_of(r)))
	return img

## The mask as an R8 image, for the map shader.
func image() -> Image:
	return Image.create_from_data(w, h, false, Image.FORMAT_R8, cells)

## 256 x 1 colours by index (alpha 0 where there is no region).
func palette_image() -> Image:
	var img := Image.create(256, 1, false, Image.FORMAT_RGBA8)
	for r in regions:
		img.set_pixel(r.index, 0, r.color)
	return img

## Map pixel at the middle of each region with any cells, by index. X uses a
## circular mean so a region over the east-west seam centres on the seam.
func centres() -> Dictionary:
	var count := PackedInt32Array()
	var sx := PackedFloat64Array()
	var sy := PackedFloat64Array()
	var sz := PackedFloat64Array()
	count.resize(256)
	sx.resize(256)
	sy.resize(256)
	sz.resize(256)
	var ang := PackedFloat64Array()
	ang.resize(w)
	for x in w:
		ang[x] = TAU * (x + 0.5) / w
	var cosx := PackedFloat64Array()
	var sinx := PackedFloat64Array()
	cosx.resize(w)
	sinx.resize(w)
	for x in w:
		cosx[x] = cos(ang[x])
		sinx[x] = sin(ang[x])
	for y in h:
		var row := y * w
		for x in w:
			var i := cells[row + x]
			if i == 0:
				continue
			count[i] += 1
			sx[i] += cosx[x]
			sy[i] += sinx[x]
			sz[i] += y
	var out := {}
	for i in range(1, 256):
		if count[i] > 0:
			var a := fposmod(atan2(sy[i], sx[i]), TAU)
			out[i] = Vector2(a / TAU * w, sz[i] / count[i] + 0.5) * CELL
	return out

# --- Edits -----------------------------------------------------------------

func checkpoint() -> void:
	_undo.append({"cells": cells.duplicate(), "list": _list_out()})
	if _undo.size() > MAX_UNDO:
		_undo.pop_front()
	dirty = true

func undo() -> bool:
	if _undo.is_empty():
		return false
	var s: Dictionary = _undo.pop_back()
	cells = s.cells
	_list_from(s.list)
	dirty = true
	return true

func add_region() -> Dictionary:
	checkpoint()
	var index := 1
	while not by_index(index).is_empty():
		index += 1
	if index > 255:
		return {}
	var k := index
	var id := "%s_%03d" % [kind, k]
	while _has_id(id):
		k += 1
		id = "%s_%03d" % [kind, k]
	var r := {"index": index, "id": id, "name": "New " + kind, "color": PALETTE[(index - 1 + (4 if kind == "country" else 0)) % PALETTE.size()]}
	regions.append(r)
	return r

func _has_id(id: String) -> bool:
	for r in regions:
		if r.id == id:
			return true
	return false

## Removes a region and clears its cells.
func remove_region(index: int) -> void:
	checkpoint()
	for i in regions.size():
		if regions[i].index == index:
			regions.remove_at(i)
			break
	for c in cells.size():
		if cells[c] == index:
			cells[c] = 0

## Paints a disc of radius `radius` map pixels around `pixel` with `index`
## (0 erases). With `wet` (one byte per cell, 1 = water) and `surface` 0 or 1,
## only cells of that surface change. True if any cell changed.
func paint(pixel: Vector2, radius: float, index: int, wet := PackedByteArray(), surface := -1) -> bool:
	var masked := surface >= 0 and wet.size() == cells.size()
	var cx := pixel.x / CELL
	var cy := pixel.y / CELL
	var r := maxf(radius / CELL, 0.5)
	var r2 := r * r
	var changed := false
	for y in range(maxi(0, floori(cy - r)), mini(h - 1, ceili(cy + r)) + 1):
		var dy := y + 0.5 - cy
		var dy2 := dy * dy
		if dy2 > r2:
			continue
		var half := sqrt(r2 - dy2)
		var row := y * w
		for x in range(floori(cx - half), ceili(cx + half) + 1):
			var dx := x + 0.5 - cx
			if dx * dx + dy2 > r2:
				continue
			var c := row + posmod(x, w)
			if masked and wet[c] != surface:
				continue
			if cells[c] != index:
				cells[c] = index
				changed = true
	if changed:
		dirty = true
	return changed

## Flood-fills the cells joined to `pixel` that share its index and its
## land/water (`wet`, one byte per cell, 1 = water) with `index`.
## Returns how many cells changed.
func fill(pixel: Vector2, index: int, wet: PackedByteArray) -> int:
	var sx := posmod(int(floor(pixel.x / CELL)), w)
	var sy := clampi(int(floor(pixel.y / CELL)), 0, h - 1)
	var start := sy * w + sx
	var from := cells[start]
	if from == index:
		return 0
	var water := wet[start] if wet.size() == cells.size() else 0
	var match_wet := wet.size() == cells.size()
	var stack := PackedInt32Array([start])
	cells[start] = index
	var n := 1
	while not stack.is_empty():
		var c := stack[stack.size() - 1]
		stack.resize(stack.size() - 1)
		var x := c % w
		var y := floori(c / float(w))
		for k in 4:
			var nx := x
			var ny := y
			match k:
				0: nx = (x + 1) % w
				1: nx = (x + w - 1) % w
				2: ny = y + 1
				3: ny = y - 1
			if ny < 0 or ny >= h:
				continue
			var nc := ny * w + nx
			if cells[nc] != from or (match_wet and wet[nc] != water):
				continue
			cells[nc] = index
			stack.append(nc)
			n += 1
	dirty = true
	return n
