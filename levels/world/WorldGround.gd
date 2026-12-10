class_name WorldGround
extends RefCounted
## Texture arrays for the Campaign world's ground: each ground layer in
## world.json names a MapTileset style, whose floor-kit sheet, tint and sheet
## size the terrain shader uses. Sheets shared by several styles get one slot.
## The arrays start at the sheets' second mip (1024 a side) to keep video memory down.

const ROCK_STYLE := "forest_plains"   ## its kit's wall sheet is the cliff rock
const SNOW_LAYER_KEY := "glacier"
const SIZE := 1024
const MAX_LAYERS := 24

static var _cache: Dictionary = {}

## {"albedo": Texture2DArray, "normal": Texture2DArray, "params": {shader uniforms}}
static func build(world: WorldData) -> Dictionary:
	if not _cache.is_empty():
		return _cache
	var albedo_imgs: Array[Image] = []
	var normal_imgs: Array[Image] = []
	var slot_of := {}
	var slots := PackedInt32Array()
	var tints := PackedColorArray()
	var metres := PackedFloat32Array()
	for style_id in world.layer_styles:
		var style := MapTileset.load_style(style_id)
		var key := style.floor_albedo.resource_path if style and style.floor_albedo else ""
		if key != "" and not slot_of.has(key):
			slot_of[key] = albedo_imgs.size()
			albedo_imgs.append(style.floor_albedo.get_image())
			normal_imgs.append(style.floor_normal.get_image() if style.floor_normal else _flat_normal())
		slots.append(slot_of.get(key, 0))
		tints.append(style.floor_tint if style else Color.WHITE)
		metres.append(style.floor_sheet_metres if style and style.floor_seamless else 8.0)
	var rock := MapTileset.load_style(ROCK_STYLE)
	var rock_slot := albedo_imgs.size()
	albedo_imgs.append(rock.wall_albedo.get_image())
	normal_imgs.append(rock.wall_normal.get_image() if rock.wall_normal else _flat_normal())
	while slots.size() < MAX_LAYERS:
		slots.append(0)
		tints.append(Color.WHITE)
		metres.append(8.0)
	var snow_index := 0
	var keys: Array = JSON.parse_string(FileAccess.get_file_as_string(WorldData.DIR + "world.json"))["layer_keys"]
	if keys.has(SNOW_LAYER_KEY):
		snow_index = keys.find(SNOW_LAYER_KEY)
	var albedo := Texture2DArray.new()
	albedo.create_from_images(_uniform(albedo_imgs, false))
	var normal := Texture2DArray.new()
	normal.create_from_images(_uniform(normal_imgs, true))
	var tint_vecs: Array[Vector4] = []
	for c in tints:
		tint_vecs.append(Vector4(c.r, c.g, c.b, c.a))
	_cache = {
		"albedo": albedo,
		"normal": normal,
		"params": {
			"layer_slot": slots,
			"layer_tint": tint_vecs,
			"layer_metres": metres,
			"rock_layer": rock_slot,
			"snow_layer": slots[snow_index],
			"snow_metres": metres[snow_index],
		},
	}
	return _cache

## Same size, format and mip chain for every image of one array.
static func _uniform(images: Array[Image], is_normal: bool) -> Array[Image]:
	var out: Array[Image] = []
	var same := true
	for img in images:
		if img.get_format() != images[0].get_format() or img.get_width() != images[0].get_width() or not img.has_mipmaps():
			same = false
	for img in images:
		if same and img.get_width() == SIZE * 2:
			var off := img.get_mipmap_offset(1)
			out.append(Image.create_from_data(SIZE, SIZE, true, img.get_format(), img.get_data().slice(off)))
		else:
			out.append(_plain(img, is_normal))
	if not same:
		return out
	return out

## Fallback when the sheets differ: plain RGBA8 at SIZE with fresh mips.
static func _plain(img: Image, _is_normal: bool) -> Image:
	var copy := img.duplicate() as Image
	if copy.is_compressed():
		copy.decompress()
	copy.clear_mipmaps()
	copy.convert(Image.FORMAT_RGBA8)
	copy.resize(SIZE, SIZE, Image.INTERPOLATE_BILINEAR)
	copy.generate_mipmaps()
	return copy

static func _flat_normal() -> Image:
	var img := Image.create(SIZE, SIZE, true, Image.FORMAT_RGBA8)
	img.fill(Color(0.5, 0.5, 1.0))
	img.generate_mipmaps()
	return img
