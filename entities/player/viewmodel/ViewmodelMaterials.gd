extends RefCounted
class_name ViewmodelMaterials
## Draws everything under the viewmodel at its own fixed FOV and in front of
## the world, so the FOV setting, dash/visceral FOV kicks and zooms don't
## resize the held weapon, and walls never cut through it.
## Each material on the rig is swapped for a viewmodel copy (world copies of
## the same weapon are untouched): BaseMaterial3D gets fov_override +
## z_clip_scale, a ShaderMaterial whose shader includes viewmodel.gdshaderinc
## gets its uniforms. CelShading builds its banded twins from these copies.

## The FOV the rig's poses are framed for (GameState.field_of_view's default).
const FOV := 80.0
## Depth squeeze toward the near plane: the whole rig fits in the first ~5 cm.
const Z_CLIP := 0.1
const MARK := &"_viewmodel"
## Render layer of all viewmodel geometry; top-down map cameras cull it.
const LAYER := 18

var _copies: Dictionary = {}   # original Material -> viewmodel copy
var _warned: Dictionary = {}

## Converts every GeometryInstance3D at or under `root`.
func apply(root: Node) -> void:
	if root is GeometryInstance3D:
		apply_node(root as GeometryInstance3D)
	for child in root.get_children():
		apply(child)

## Converts one GeometryInstance3D (not its children).
func apply_node(g: GeometryInstance3D) -> void:
	_apply_geometry(g)

## The world point that shows on screen where the viewmodel point `p` does,
## given the world camera's current FOV.
static func to_world(camera: Camera3D, p: Vector3) -> Vector3:
	if camera == null or is_equal_approx(camera.fov, FOV):
		return p
	var local := camera.global_transform.affine_inverse() * p
	var k := tan(deg_to_rad(camera.fov) * 0.5) / tan(deg_to_rad(FOV) * 0.5)
	return camera.global_transform * Vector3(local.x * k, local.y * k, local.z)

func _apply_geometry(g: GeometryInstance3D) -> void:
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.layers = 1 << (LAYER - 1)
	var swapped := g is MeshInstance3D and CelShading.is_swapped(g as MeshInstance3D)
	if swapped:
		CelShading.unswap_geometry(g as MeshInstance3D)
	if g.material_override:
		g.material_override = _copy(g.material_override)
	var mesh: Mesh = null
	if g is MeshInstance3D:
		mesh = (g as MeshInstance3D).mesh
	elif g is CPUParticles3D:
		mesh = (g as CPUParticles3D).mesh
	if g is MeshInstance3D and mesh:
		var mi := g as MeshInstance3D
		for i in mesh.get_surface_count():
			var current := mi.get_surface_override_material(i)
			var mat := current if current else mesh.surface_get_material(i)
			var copy := _copy(mat)
			if copy != current and copy != null:
				mi.set_surface_override_material(i, copy)
	elif mesh and g.material_override == null and mesh.get_surface_count() > 0:
		# Particles draw their mesh's material; an override carries the copy.
		g.material_override = _copy(mesh.surface_get_material(0))
	if swapped:
		CelShading.reswap_geometry(g as MeshInstance3D)

func _copy(mat: Material) -> Material:
	if mat == null or mat.has_meta(MARK):
		return mat
	if _copies.has(mat):
		return _copies[mat]
	var copy: Material = null
	if mat is BaseMaterial3D:
		var m := mat.duplicate() as BaseMaterial3D
		m.use_fov_override = true
		m.fov_override = FOV
		m.use_z_clip_scale = true
		m.z_clip_scale = Z_CLIP
		copy = m
	elif mat is ShaderMaterial and _has_viewmodel_uniforms((mat as ShaderMaterial).shader):
		var s := mat.duplicate() as ShaderMaterial
		s.set_shader_parameter(&"viewmodel_fov", FOV)
		s.set_shader_parameter(&"viewmodel_z_clip", Z_CLIP)
		copy = s
	else:
		if Dev.enabled:
			_warn(mat, "has no viewmodel projection; include res://shaders/viewmodel.gdshaderinc")
		return mat
	copy.set_meta(MARK, true)
	if copy.next_pass:
		copy.next_pass = _copy(copy.next_pass)
	_copies[mat] = copy
	return copy

static func _has_viewmodel_uniforms(shader: Shader) -> bool:
	if shader == null:
		return false
	for u in shader.get_shader_uniform_list():
		if StringName(u["name"]) == &"viewmodel_fov":
			return true
	return false

func _warn(key: Object, why: String) -> void:
	var id := key.get_instance_id()
	if _warned.has(id):
		return
	_warned[id] = true
	var label: String = (key as Resource).resource_path if key is Resource and (key as Resource).resource_path != "" else str(key)
	push_warning("Viewmodel: %s %s" % [label, why])
