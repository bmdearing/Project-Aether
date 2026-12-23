class_name WorldGround
extends RefCounted
## Texture arrays for the Campaign world's ground: each ground layer in
## world.json names a MapTileset style, whose floor-kit sheet, tint and sheet
## size the terrain shader uses, and its wall sheet is that layer's cliff rock.
## Sheets shared by several styles get one slot, the same in all three arrays.
## The arrays start at the sheets' second mip (1024 a side) to keep video memory down.

const ROCK_STYLE := "forest_plains"   ## its kit's wall sheet is the caves' rock and the road's earth
const SNOW_LAYER_KEY := "glacier"
const SIZE := 1024
const MAX_LAYERS := 24
const FLAT_BLOCK := {
	Image.FORMAT_RGTC_R: [128, 128, 0, 0, 0, 0, 0, 0],
	Image.FORMAT_DXT1: [16, 132, 16, 132, 0, 0, 0, 0],
}

static var _cache: Dictionary = {}

## {"albedo", "normal", "height": Texture2DArray, "params": {shader uniforms}}
static func build(world: WorldData) -> Dictionary:
	if not _cache.is_empty():
		return _cache
	var albedo_imgs: Array[Image] = []
	var normal_imgs: Array[Image] = []
	var height_imgs: Array[Image] = []
	var slot_of := {}
	var add := func(albedo_tex: Texture2D, normal_tex: Texture2D, height_tex: Texture2D) -> int:
		if albedo_tex == null:
			return 0
		var key := albedo_tex.resource_path
		if not slot_of.has(key):
			slot_of[key] = albedo_imgs.size()
			albedo_imgs.append(albedo_tex.get_image())
			normal_imgs.append(normal_tex.get_image() if normal_tex else _flat_normal())
			height_imgs.append(height_tex.get_image() if height_tex else null)
		return slot_of[key]
	var slots := PackedInt32Array()
	var rocks := PackedInt32Array()
	var tints := PackedColorArray()
	var metres := PackedFloat32Array()
	for style_id in world.layer_styles:
		var style := MapTileset.load_style(style_id)
		slots.append(add.call(style.floor_albedo, style.floor_normal, style.floor_height) if style else 0)
		rocks.append(add.call(style.wall_albedo, style.wall_normal, style.wall_height_map) if style else 0)
		tints.append(style.floor_tint if style else Color.WHITE)
		metres.append(style.floor_sheet_metres if style and style.floor_seamless else 8.0)
	var rock := MapTileset.load_style(ROCK_STYLE)
	var rock_slot: int = add.call(rock.wall_albedo, rock.wall_normal, rock.wall_height_map)
	while slots.size() < MAX_LAYERS:
		slots.append(0)
		rocks.append(0)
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
	var height := Texture2DArray.new()
	height.create_from_images(_heights(height_imgs))
	var tint_vecs: Array[Vector4] = []
	for c in tints:
		tint_vecs.append(Vector4(c.r, c.g, c.b, c.a))
	_cache = {
		"albedo": albedo,
		"normal": normal,
		"height": height,
		"rock_layer": rock_slot,
		"params": {
			"layer_slot": slots,
			"layer_tint": tint_vecs,
			"layer_metres": metres,
			"layer_rock": rocks,
			"ground_height": height,
			"detail_normal": rock.detail_normal,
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

## Height sheets; a missing or odd-sized one (the glacier wall) counts as level.
static func _heights(images: Array[Image]) -> Array[Image]:
	var good: Image = null
	for img in images:
		if img and img.get_width() == SIZE * 2 and img.has_mipmaps():
			good = img
			break
	for i in images.size():
		if images[i] and (good == null or images[i].get_width() == good.get_width()):
			continue
		var flat := Image.create(SIZE * 2, SIZE * 2, false, Image.FORMAT_L8)
		flat.fill(Color(0.5, 0.5, 0.5))
		flat.generate_mipmaps()
		if good and good.get_format() in FLAT_BLOCK:
			# One block of an even 0.5, repeated: exported games can't compress images.
			var block := PackedByteArray(FLAT_BLOCK[good.get_format()])
			var data := PackedByteArray()
			while data.size() < good.get_data_size():
				data.append_array(block if data.is_empty() else data.slice(0, mini(data.size(), good.get_data_size() - data.size())))
			flat = Image.create_from_data(SIZE * 2, SIZE * 2, true, good.get_format(), data)
		images[i] = flat
	return _uniform(images, false)

static func _flat_normal() -> Image:
	var img := Image.create(SIZE, SIZE, true, Image.FORMAT_RGBA8)
	img.fill(Color(0.5, 0.5, 1.0))
	img.generate_mipmaps()
	return img
