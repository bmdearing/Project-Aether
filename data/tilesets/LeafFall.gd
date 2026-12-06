class_name LeafFall
extends RefCounted
## Leaves drifting down from grove canopy trees, coloured from the TreePalette
## (foliage ramp plus accent). Only trees with a broadleaf canopy shed
## (tree_leaf_ashen / _broad / _acacia); pines, palms and bushes don't.
## One small GPU emitter per tree, culled past VISIBLE_RANGE.

const SHEDDING := ["tree_leaf_ashen", "tree_leaf_broad", "tree_leaf_acacia"]
## Leaves alive at once per square metre of canopy at falling_leaves = 1.
const DENSITY := 0.7
const VISIBLE_RANGE := 40.0
const GRAVITY := 0.55
const START_SPEED := 0.25

static var _mats := {}
static var _mesh: ArrayMesh

## Adds an emitter under tree if it has a shedding canopy. Returns it, or null.
static func attach(tree: Node3D, palette: TreePalette) -> GPUParticles3D:
	if palette == null or palette.falling_leaves <= 0.0:
		return null
	var canopy := _canopy_bounds(tree)
	if canopy.size == Vector3.ZERO:
		return null
	var area := canopy.size.x * canopy.size.z
	var amount := int(round(area * DENSITY * palette.falling_leaves))
	if amount < 1:
		return null
	# Leaves start in the lower part of the canopy and fall to the ground.
	var top := canopy.position.y + canopy.size.y * 0.4
	var bottom := canopy.position.y
	var mid_y := (top + bottom) * 0.5
	# Time to fall from the middle of the band to the ground: y = v t + g t^2 / 2.
	var t := (-START_SPEED + sqrt(START_SPEED * START_SPEED + 2.0 * GRAVITY * maxf(mid_y, 0.5))) / GRAVITY
	var p := GPUParticles3D.new()
	p.name = "LeafFall"
	p.amount = amount
	p.lifetime = t * 1.3
	p.preprocess = p.lifetime
	p.randomness = 0.5
	p.local_coords = true
	p.position = Vector3(canopy.get_center().x, mid_y, canopy.get_center().z)
	p.process_material = _process_material(palette, Vector3(canopy.size.x * 0.4, (top - bottom) * 0.5, canopy.size.z * 0.4))
	p.draw_pass_1 = _leaf_mesh()
	p.material_override = _draw_material()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = VISIBLE_RANGE
	p.visibility_range_end_margin = 6.0
	p.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	var half := Vector3(canopy.size.x * 0.5 + 3.0, 0.0, canopy.size.z * 0.5 + 3.0)
	p.visibility_aabb = AABB(Vector3(-half.x, -mid_y - 0.5, -half.z), Vector3(half.x * 2.0, mid_y + canopy.size.y + 1.0, half.z * 2.0))
	tree.add_child(p)
	return p

## Bounds of the shedding leaf surfaces in the tree's local space (zero if none).
static func _canopy_bounds(tree: Node3D) -> AABB:
	var result := AABB()
	var found := false
	var inv := tree.global_transform.affine_inverse() if tree.is_inside_tree() else Transform3D.IDENTITY
	for node in tree.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s)
			var mname := mat.resource_name.to_lower() if mat else ""
			if not SHEDDING.any(func(n): return mname.begins_with(n)):
				continue
			var xf := (inv * mi.global_transform) if tree.is_inside_tree() else _relative(tree, mi)
			var box := xf * _surface_aabb(mi.mesh, s)
			result = box if not found else result.merge(box)
			found = true
	# The tree's own scale is applied by the emitter being its child.
	return result if found else AABB()

static func _relative(tree: Node3D, node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n and n != tree:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf

static func _surface_aabb(mesh: Mesh, s: int) -> AABB:
	var verts: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
	if verts.is_empty():
		return AABB()
	var box := AABB(verts[0], Vector3.ZERO)
	for v in verts:
		box = box.expand(v)
	return box

static func _process_material(palette: TreePalette, extents: Vector3) -> ParticleProcessMaterial:
	var key := "%d:%s" % [palette.get_instance_id(), str(extents.snapped(Vector3.ONE * 0.25))]
	if _mats.has(key):
		return _mats[key]
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = extents
	m.direction = Vector3.DOWN
	m.spread = 40.0
	m.initial_velocity_min = START_SPEED * 0.5
	m.initial_velocity_max = START_SPEED * 1.5
	m.gravity = Vector3(0.12 * palette.wind, -GRAVITY, 0.05 * palette.wind)
	# Flutter: turbulence pushes them side to side as they fall.
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 1.0
	m.turbulence_noise_scale = 3.0
	m.turbulence_noise_speed = Vector3(0.2, 0.0, 0.2)
	m.turbulence_influence_min = 0.01
	m.turbulence_influence_max = 0.03
	m.particle_flag_rotate_y = true
	m.angle_min = 0.0
	m.angle_max = 360.0
	m.angular_velocity_min = -160.0
	m.angular_velocity_max = 160.0
	m.scale_min = 0.7
	m.scale_max = 1.3
	# Grow in, shrink out, so leaves neither pop in the canopy nor sit on the ground.
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.08, 1.0))
	curve.add_point(Vector2(0.88, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	var ct := CurveTexture.new()
	ct.curve = curve
	m.scale_curve = ct
	var g := Gradient.new()
	g.set_color(0, palette.foliage_mid)
	g.set_color(1, palette.foliage_light)
	if palette.accent_amount > 0.0:
		g.add_point(0.5, palette.foliage_accent)
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_initial_ramp = gt
	_mats[key] = m
	return m

## A small creased diamond, tilted so spinning about Y makes it flicker.
static func _leaf_mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(40.0))
	var pts := [Vector3(0, 0, -0.13), Vector3(0.075, 0.018, 0), Vector3(0, 0, 0.13), Vector3(-0.075, 0.018, 0), Vector3(0, -0.009, 0)]
	var v := PackedVector3Array()
	for i in [0, 1, 4, 4, 1, 2, 0, 4, 3, 4, 2, 3]:
		v.append(tilt * pts[i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	var n := PackedVector3Array()
	for i in v.size():
		n.append(tilt * Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = n
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _mesh

static var _draw: StandardMaterial3D

static func _draw_material() -> StandardMaterial3D:
	if _draw:
		return _draw
	_draw = StandardMaterial3D.new()
	_draw.vertex_color_use_as_albedo = true
	_draw.vertex_color_is_srgb = true
	_draw.cull_mode = BaseMaterial3D.CULL_DISABLED
	_draw.roughness = 0.9
	_draw.disable_receive_shadows = true
	return _draw
