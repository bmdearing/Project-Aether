class_name TownGround
extends RefCounted
## One town as tools/build_town.gd baked it (data/world/towns/<node id>.bin): the
## levelled and paved ground, one sample a metre, and where every building and
## street piece stands (WorldTowns). WorldData.ground_at() and the terrain shader
## (world_height.gdshaderinc, town_sample) read the same samples.

const DIR := "res://data/world/towns/"

## Paving by kind, as `style` numbers it. world_terrain.gdshader has the same order and
## says which sheets of tools/blender/paving_textures.py each kind is laid with.
const KINDS := ["street", "centre", "brick", "cobble", "mill", "dock", "rustyard", "field", "track"]

var id: String
var origin: Vector2                  ## world metres of the first sample
var size: Vector2i                   ## samples across, x and z
var centre: Vector2                  ## middle of the courtyard, world metres
## Four per sample: height, how much it replaces the land (0-1), metres inside the
## carriageway's edge, metres inside the paved edge.
var ground := PackedFloat32Array()
## Which of KINDS each sample is paved with.
var style := PackedByteArray()
## {model, x, y, z (world metres), turn (radians)}, scale for trees, and counter for a
## building that trades: {trade (GearShop.Trade), front (metres from its middle to its front)}
var pieces: Array = []
## The residents' errands (MarketWalkers): four points each, metres from the centre.
var walks: Array = []
## Where a warp to the middle of the town puts you, from the centre.
var arrive := Vector2(0.0, 19.0)
var _tex: ImageTexture
var _style_tex: ImageTexture

static func load_all() -> Array[TownGround]:
	var out: Array[TownGround] = []
	for file in DirAccess.get_files_at(DIR):
		if file.ends_with(".bin"):
			out.append(load_file(DIR + file))
	return out

static func load_file(path: String) -> TownGround:
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var d: Dictionary = f.get_var()
	var t := TownGround.new()
	t.id = d.id
	t.origin = d.origin
	t.size = d.size
	t.centre = d.centre
	t.ground = d.ground
	t.style = d.style
	t.pieces = d.pieces
	t.walks = d.get("walks", [])
	t.arrive = d.get("arrive", t.arrive)
	return t

func save() -> Error:
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open_compressed(DIR + id + ".bin", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return FileAccess.get_open_error()
	f.store_var({"id": id, "origin": origin, "size": size, "centre": centre, "ground": ground, "style": style, "pieces": pieces, "walks": walks, "arrive": arrive})
	f.close()
	return OK

## The land's height `g` at (x, z) metres from the origin, worked by the town.
func level(x: float, z: float, g: float) -> float:
	if x < 0.0 or z < 0.0 or x >= size.x - 1 or z >= size.y - 1:
		return g
	var w := _at(x, z, 1)
	return lerpf(g, _at(x, z, 0), w) if w > 0.0 else g

func weight(x: float, z: float) -> float:
	return _at(x, z, 1) if x >= 0.0 and z >= 0.0 and x < size.x - 1 and z < size.y - 1 else 0.0

## Metres inside the paved edge; negative off the paving.
func paved(x: float, z: float) -> float:
	return _at(x, z, 3) if x >= 0.0 and z >= 0.0 and x < size.x - 1 and z < size.y - 1 else -9.0

## The paving's kind at a paved spot, and whether that is the carriageway.
func kind(x: float, z: float) -> String:
	return KINDS[style[roundi(z) * size.x + roundi(x)]]

func on_carriageway(x: float, z: float) -> bool:
	return _at(x, z, 2) > 0.0

func _at(x: float, z: float, channel: int) -> float:
	var ix := int(x)
	var iz := int(z)
	var i := (iz * size.x + ix) * 4 + channel
	return lerpf(lerpf(ground[i], ground[i + 4], x - ix), lerpf(ground[i + size.x * 4], ground[i + size.x * 4 + 4], x - ix), z - iz)

func style_texture() -> ImageTexture:
	if _style_tex == null:
		_style_tex = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_R8, style))
	return _style_tex

func texture() -> ImageTexture:
	if _tex == null:
		_tex = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBAF, ground.to_byte_array()))
	return _tex
