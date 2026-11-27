extends RefCounted
class_name FloorKitBuilder
## A style's floor kit on a rooms map: dressed-stone skirting along the foot
## of walls and pillars, a lip on raised floor edges, corner piers and a
## cornice (one MultiMesh of chamfered blocks, visual only), and floor decals - grime, cracks, and an
## engraved rune ring in some rooms. Textures come from tools/floor_kit.

const BLOCK_SIZE := Vector3(0.85, 0.34, 0.32)  # length, height, depth
const CHAMFER := 0.04
## How far a skirting block stands proud of the wall face.
const PROUD := 0.14
const LIP_HEIGHT := 0.22
const LIP_OVERHANG := 0.07
const CORNICE_HEIGHT := 0.32
const CORNICE_PROUD := 0.22
## Corner piers: courses alternate PIER_LONG along one wall and PIER_DEPTH
## along the other.
const PIER_LONG := 1.05
const PIER_DEPTH := 0.55
const DECAL_FADE_BEGIN := 40.0
const DECAL_FADE_LENGTH := 10.0

var _style: MapTileset
var _parent: Node3D
var _rng := RandomNumberGenerator.new()
var _blocks: Array[Transform3D] = []
var _tints: PackedColorArray = []
var _tex: Dictionary[String, Texture2D] = {}

func _init(style: MapTileset, parent: Node3D, map_seed: int) -> void:
	_style = style
	_parent = parent
	_rng.seed = map_seed

static func wanted(style: MapTileset) -> bool:
	return style != null and (style.skirting_height > 0.0 or style.wall_dressing or not style.decal_dir.is_empty())

# --- blocks ----------------------------------------------------------------

## Skirting along a wall face from `a` to `b` (on the floor), standing out
## toward `inward`.
func add_run(a: Vector3, b: Vector3, inward: Vector3) -> void:
	if _style.skirting_height <= 0.0:
		return
	var h := _style.skirting_height
	_lay(a, b, inward, h, a.y + h / 2.0 - 0.02, PROUD - BLOCK_SIZE.z / 2.0)

## A course of blocks round a square pillar of half-width `half` at `pos`.
func add_pillar_base(pos: Vector3, half: float) -> void:
	if _style.skirting_height <= 0.0:
		return
	for dir: Vector3 in [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]:
		var face := pos + dir * half
		var along := dir.cross(Vector3.UP)
		# Each side runs past the corner so the courses lap.
		add_run(face - along * (half + PROUD), face + along * (half + PROUD), dir)

## Coping on a raised floor's edge from `a` to `b`, its top flush with the
## floor and overhanging the drop toward `outward`.
func add_lip(a: Vector3, b: Vector3, outward: Vector3) -> void:
	if _style.skirting_height <= 0.0:
		return
	_lay(a, b, -outward, LIP_HEIGHT, a.y - LIP_HEIGHT / 2.0 + 0.015, -(BLOCK_SIZE.z / 2.0 + LIP_OVERHANG))

## A cornice course along a wall face from `a` to `b` whose top is at `top_y`.
func add_cornice(a: Vector3, b: Vector3, inward: Vector3, top_y: float) -> void:
	if not _style.wall_dressing:
		return
	_lay(a, b, inward, CORNICE_HEIGHT, top_y - CORNICE_HEIGHT / 2.0 - 0.01, CORNICE_PROUD - BLOCK_SIZE.z / 2.0)

## A quoined pier in a room corner at `corner` (on the floor), the room's
## interior lying toward `into` (signs per axis), running up to `top_y`.
func add_pier(corner: Vector3, into: Vector2, top_y: float) -> void:
	if not _style.wall_dressing:
		return
	var y := corner.y
	var course := 0
	while y < top_y - 0.1:
		var h := minf(_rng.randf_range(0.42, 0.56), top_y - y)
		# Alternate courses run long one way, then the other, like quoins.
		var long_x := course % 2 == 0
		var size := Vector3(PIER_LONG if long_x else PIER_DEPTH, h, PIER_DEPTH if long_x else PIER_LONG)
		var centre := corner + Vector3(into.x * size.x / 2.0, 0, into.y * size.z / 2.0)
		centre.y = y + h / 2.0
		var scale := Vector3((size.x - 0.014) / BLOCK_SIZE.x, (h - 0.012) / BLOCK_SIZE.y, size.z / BLOCK_SIZE.z)
		_blocks.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.008, 0.008)).scaled_local(scale), centre))
		var v := _rng.randf_range(0.55, 0.78)
		_tints.append(Color(v, v * _rng.randf_range(0.97, 1.0), v * _rng.randf_range(0.95, 1.02)))
		y += h
		course += 1

## Blocks of varied length end to end from a to b. `centre_y` is each block's
## centre height, `offset` how far its centre sits from the a-b line toward `inward`.
func _lay(a: Vector3, b: Vector3, inward: Vector3, height: float, centre_y: float, offset: float) -> void:
	var run := Vector3(b.x - a.x, 0, b.z - a.z)
	var length := run.length()
	if length < 0.3:
		return
	var along := run / length
	var basis_y := atan2(-along.z, along.x)
	var pos := 0.0
	while pos < length - 0.05:
		var l := BLOCK_SIZE.x * _rng.randf_range(0.7, 1.3)
		if length - (pos + l) < 0.35:
			l = length - pos
		var centre := a + along * (pos + l / 2.0) + inward.normalized() * (offset + _rng.randf_range(-0.012, 0.012))
		centre.y = centre_y + _rng.randf_range(-0.015, 0.01)
		var scale := Vector3((l - 0.014) / BLOCK_SIZE.x, height * _rng.randf_range(0.93, 1.05) / BLOCK_SIZE.y, _rng.randf_range(0.95, 1.05))
		var basis := Basis(Vector3.UP, basis_y + _rng.randf_range(-0.012, 0.012)).rotated(along, _rng.randf_range(-0.01, 0.01))
		_blocks.append(Transform3D(basis.scaled_local(scale), centre))
		var v := _rng.randf_range(0.55, 0.8)
		_tints.append(Color(v, v * _rng.randf_range(0.97, 1.0), v * _rng.randf_range(0.95, 1.02)))
		pos += l

## Builds the block MultiMesh; call once every run is added.
func finish() -> void:
	if _blocks.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _chamfer_box(BLOCK_SIZE, CHAMFER)
	mm.instance_count = _blocks.size()
	for i in _blocks.size():
		mm.set_instance_transform(i, _blocks[i])
		mm.set_instance_color(i, _tints[i])
	var inst := MultiMeshInstance3D.new()
	inst.name = "Skirting"
	inst.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _style.trim_albedo
	mat.vertex_color_use_as_albedo = true
	if _style.trim_normal:
		mat.normal_enabled = true
		mat.normal_texture = _style.trim_normal
	if _style.trim_orm:
		mat.ao_enabled = true
		mat.ao_texture = _style.trim_orm
		mat.roughness_texture = _style.trim_orm
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * 0.5  # the trim sheet covers 2 m
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	inst.material_override = mat
	_parent.add_child(inst)

## A box with bevelled edges and corners, flat-shaded.
static func _chamfer_box(size: Vector3, c: float) -> ArrayMesh:
	var h := size / 2.0
	var polys: Array[PackedVector3Array] = []
	var ring: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for a in 3:
		var o1 := (a + 1) % 3
		var o2 := (a + 2) % 3
		for sa in [-1.0, 1.0]:
			var face := PackedVector3Array()
			for r in ring:
				var s := Vector3.ZERO
				s[a] = sa
				s[o1] = r.x
				s[o2] = r.y
				face.append(_corner_point(h, c, a, s))
			polys.append(face)
		# Edge bevels between face a and face o1, along o2.
		for sa in [-1.0, 1.0]:
			for sb in [-1.0, 1.0]:
				var quad := PackedVector3Array()
				for k: Array in [[a, -1.0], [a, 1.0], [o1, 1.0], [o1, -1.0]]:
					var s := Vector3.ZERO
					s[a] = sa
					s[o1] = sb
					s[o2] = k[1]
					quad.append(_corner_point(h, c, k[0], s))
				polys.append(quad)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var s := Vector3(sx, sy, sz)
				polys.append(PackedVector3Array([_corner_point(h, c, 0, s), _corner_point(h, c, 1, s), _corner_point(h, c, 2, s)]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for poly in polys:
		var centroid := Vector3.ZERO
		for p in poly:
			centroid += p
		centroid /= poly.size()
		var n := (poly[1] - poly[0]).cross(poly[2] - poly[0]).normalized()
		# Godot's front faces wind clockwise, so the right-hand normal must point in.
		if n.dot(centroid) > 0.0:
			poly.reverse()
		else:
			n = -n
		for i in range(1, poly.size() - 1):
			for p: Vector3 in [poly[0], poly[i], poly[i + 1]]:
				st.set_normal(n)
				st.set_uv(Vector2(p.x + p.z, p.y))
				st.add_vertex(p)
	st.generate_tangents()
	return st.commit()

## The corner `s` (signs per axis) of the face on axis `a`.
static func _corner_point(h: Vector3, c: float, a: int, s: Vector3) -> Vector3:
	var p := Vector3.ZERO
	for i in 3:
		p[i] = s[i] * (h[i] if i == a else h[i] - c)
	return p

# --- decals ----------------------------------------------------------------

func _texture(name: String) -> Texture2D:
	if not _tex.has(name):
		var path := _style.decal_dir.path_join(name + ".png")
		_tex[name] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _tex[name]

## Grime and cracks over a room's floor (more of it hugging the walls), and
## sometimes a rune ring in the middle. `floor_y` is the room's floor height.
func dress_room(origin: Vector3, half: Vector2, is_vault: bool) -> void:
	if _style.decal_dir.is_empty() or not GroundFx.supported:
		return
	var count := _rng.randi_range(_style.decals_per_room.x, _style.decals_per_room.y)
	for i in count:
		var crack := _rng.randf() < 0.4
		var size := _rng.randf_range(1.6, 3.2) if crack else _rng.randf_range(2.5, 5.5)
		var at := Vector2(_rng.randf_range(-half.x, half.x), _rng.randf_range(-half.y, half.y)) * 0.85
		if not crack and _rng.randf() < 0.55:
			# Pushed against a wall, so it reads as damp creeping out of the corner.
			if _rng.randf() < 0.5:
				at.x = signf(at.x if at.x != 0.0 else 1.0) * (half.x - size * 0.3)
			else:
				at.y = signf(at.y if at.y != 0.0 else 1.0) * (half.y - size * 0.3)
		_decal(origin + Vector3(at.x, 0, at.y), size, "crack" if crack else "grime")
	if not is_vault and _rng.randf() < _style.rune_chance:
		var r := clampf(minf(half.x, half.y) * 0.8, 4.0, 9.0)
		_rune(origin, r)

## A grime stain or two down a corridor.
func dress_corridor(a: Vector3, b: Vector3) -> void:
	if _style.decal_dir.is_empty() or not GroundFx.supported:
		return
	for i in _rng.randi_range(0, 2):
		_decal(a.lerp(b, _rng.randf_range(0.2, 0.8)), _rng.randf_range(2.0, 4.0), "grime")

func _decal(at: Vector3, size: float, kind: String) -> void:
	var variant := _rng.randi_range(0, 1)
	var albedo := _texture("%s_%d_albedo" % [kind, variant])
	if albedo == null:
		return
	var d := Decal.new()
	d.size = Vector3(size, 0.8, size)
	d.texture_albedo = albedo
	if kind == "crack":
		d.texture_normal = _texture("%s_%d_normal" % [kind, variant])
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	d.distance_fade_enabled = true
	d.distance_fade_begin = DECAL_FADE_BEGIN
	d.distance_fade_length = DECAL_FADE_LENGTH
	d.rotation.y = _rng.randf() * TAU
	d.position = at
	_parent.add_child(d)

func _rune(at: Vector3, size: float) -> void:
	var albedo := _texture("rune_albedo")
	if albedo == null:
		return
	var d := Decal.new()
	d.size = Vector3(size, 0.8, size)
	d.texture_albedo = albedo
	d.texture_normal = _texture("rune_normal")
	d.texture_emission = _texture("rune_emission")
	d.emission_energy = 1.6
	d.upper_fade = 0.2
	d.lower_fade = 0.2
	d.distance_fade_enabled = true
	d.distance_fade_begin = DECAL_FADE_BEGIN + 15.0
	d.distance_fade_length = DECAL_FADE_LENGTH
	d.rotation.y = _rng.randi_range(0, 5) * TAU / 6.0
	d.position = at
	_parent.add_child(d)
