extends RefCounted
## Puts the worn armour's own arm pieces (ArmourSets) on the first-person arms:
## bracers, elbow plates, sleeves and the back of the hand. They hang under the
## arms' mesh as "Gear", so they follow its skeleton and visibility. Mittens and
## finger plates are left out, since the first-person hands have real fingers.

const Sets := preload("res://entities/player/viewmodel/ArmourSets.gd")
const Arms := preload("res://entities/player/viewmodel/CharacterArms.gd")
const Profile := preload("res://ui/character_screen/CharacterPortrait.gd")
const DYE := preload("res://ui/character_screen/AvatarDye.gdshader")
const NODE := ^"Gear"
## Pieces nearer the body than this (T-pose metres) stay off the arms.
const SHOULDER := 0.24
## Hand plates are cut for the avatar's mitten. The first-person hand is
## smaller, so they shrink about its wrist to lie on the back of it.
const PALM := Vector3(0.70, 1.4555, -0.0585)
const HAND_LIFT := Vector3(0, 0.005, 0)
const HAND_FIT := Vector3(0.84, 0.5, 0.76)
const FINGERS := ["thumb", "index", "middle", "ring", "pinky"]

static var _meshes := {}   # [set, slot, build] -> ArrayMesh, or null for a set without arm pieces

## `skin` is the first-person arms' own skin, whose bind order the mesh uses.
## `projected` is false for a rig that shares the world camera's projection.
static func dress(host: MeshInstance3D, skin: Skin, profile: Dictionary, body: Armor, gloves: Armor, projected := true) -> void:
	var gear := host.get_node_or_null(NODE) as Node3D
	if not gear:
		gear = Node3D.new()
		gear.name = String(NODE)
		host.add_child(gear)
	_show(gear, host, skin, "Chest", Sets.of(body), profile, projected)
	_show(gear, host, skin, "Gloves", Sets.of(gloves), profile, projected)

static func _show(gear: Node3D, host: MeshInstance3D, skin: Skin, slot: String, set_name: String, profile: Dictionary, projected: bool) -> void:
	var piece := gear.get_node_or_null(slot) as MeshInstance3D
	var mesh := _mesh(set_name, slot, profile.Build, skin) if set_name != "" else null
	if not mesh:
		if piece:
			piece.visible = false
		return
	if not piece:
		piece = MeshInstance3D.new()
		piece.name = slot
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.layers = 1 << (ViewmodelMaterials.LAYER - 1)
		piece.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
		var mat := ShaderMaterial.new()
		mat.shader = DYE
		if projected:
			mat.set_shader_parameter("viewmodel_fov", ViewmodelMaterials.FOV)
			mat.set_shader_parameter("viewmodel_z_clip", ViewmodelMaterials.Z_CLIP)
		mat.set_meta(ViewmodelMaterials.MARK, true)
		piece.material_override = mat
		gear.add_child(piece)
		piece.skeleton = NodePath("../../..")   # Gear, the arms' mesh, the skeleton
	piece.visible = true
	piece.mesh = mesh
	piece.skin = host.skin
	var dye := piece.material_override as ShaderMaterial
	dye.set_shader_parameter("atlas", mesh.get_meta(&"atlas"))
	dye.set_shader_parameter("cloth", Color(Profile.COLORS[profile.Mantle]))

static func _mesh(set_name: String, slot: String, build: String, skin: Skin) -> ArrayMesh:
	var key := [set_name, slot, build]
	if _meshes.has(key):
		return _meshes[key]
	var binds := {}
	for i in skin.get_bind_count():
		binds[String(skin.get_bind_name(i))] = i
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array()
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
	arrays[Mesh.ARRAY_BONES] = PackedInt32Array()
	arrays[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array()
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array()
	var atlas: Texture2D = null
	var scene := (load(Sets.FOLDER + set_name + ".glb") as PackedScene).instantiate()
	for part: MeshInstance3D in scene.find_children(slot + "_*", "MeshInstance3D", true, false):
		if _append(arrays, part, binds, Profile.WIDTH[build]):
			atlas = (part.get_active_material(0) as BaseMaterial3D).albedo_texture
	scene.free()
	var mesh: ArrayMesh = null
	if atlas:
		mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.set_meta(&"atlas", atlas)
	_meshes[key] = mesh
	return mesh

## Adds one piece, moved from the avatar's T-pose to the first-person one. False
## if it isn't an arm piece: it reaches the shoulder, or bends with the fingers.
static func _append(arrays: Array, part: MeshInstance3D, binds: Dictionary, width: float) -> bool:
	var a := part.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / points.size()
	var moved := PackedVector3Array()
	var new_bones := PackedInt32Array()
	var new_weights := PackedFloat32Array()
	for v in points.size():
		if absf(points[v].x) < SHOULDER:
			return false
		var on_hand := 0.0
		for i in 4:
			var weight := weights[v * per + i]
			var bone := String(part.skin.get_bind_name(bones[v * per + i]))
			if weight > 0.01 and (bone.begins_with("clavicle") or bone.get_slice("_", 0) in FINGERS):
				return false
			if bone.begins_with("hand"):
				on_hand += weight
			new_bones.append(binds.get(bone, 0) if weight > 0.0 else 0)
			new_weights.append(weight)
		var at := Arms.fit(points[v], width, 1.0 - on_hand)
		if on_hand > 0.0:
			var fitted := PALM + (Vector3(absf(at.x), at.y, at.z) - PALM) * HAND_FIT + HAND_LIFT
			at = at.lerp(Vector3(fitted.x * signf(at.x), fitted.y, fitted.z), on_hand)
		moved.append(at)
	var start := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	arrays[Mesh.ARRAY_VERTEX].append_array(moved)
	arrays[Mesh.ARRAY_NORMAL].append_array(a[Mesh.ARRAY_NORMAL])
	arrays[Mesh.ARRAY_TEX_UV].append_array(a[Mesh.ARRAY_TEX_UV])
	arrays[Mesh.ARRAY_BONES].append_array(new_bones)
	arrays[Mesh.ARRAY_WEIGHTS].append_array(new_weights)
	for i: int in a[Mesh.ARRAY_INDEX]:
		arrays[Mesh.ARRAY_INDEX].append(start + i)
	return true
