extends Node3D
## Shoreline tableau. Coordinates are relative to the wet ground.

const SOLDIER := preload("res://assets/models/characters/facet_directorate_soldier.glb")
const WRETCHED := preload("res://assets/models/creatures/studies/Wretched.glb")
const UNSTITCHED := preload("res://assets/models/creatures/studies/Unstitched.glb")
const BELLOWER := preload("res://assets/models/creatures/studies/Bellower.glb")
const PINE_A := preload("res://entities/environment/doodads/grove/PineTreeA.tscn")
const PINE_B := preload("res://entities/environment/doodads/grove/PineTreeB.tscn")
const SAPLING := preload("res://entities/environment/doodads/grove/PineTreeSmall.tscn")
const CAMP := Vector3(6.8, 0, 13)

var _night_materials: Dictionary[Material, Material] = {}
var _lamp := OmniLight3D.new()
var _clock := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 47
	_ground()
	_camp()
	_forest()
	_watch(WRETCHED, Vector3(-3.1, 0, 10.8), 1.15)
	_watch(UNSTITCHED, Vector3(-1.5, 0, 13.7), 1.08)

	_watch(WRETCHED, Vector3(2.9, 0, 7.4), 1.22)
	_watch(BELLOWER, Vector3(11.45, 0, 11.2), 1.35)
	_watch(WRETCHED, Vector3(8.4, 0, 7.3), 1.12)
	_watch(UNSTITCHED, Vector3(13.8, 0, 9.1), 1.18)

func _forest() -> void:
	# Keep a break in the canopy under the moon and its reflection.
	var rng := RandomNumberGenerator.new()
	rng.seed = 117
	for i in 40:
		var x := rng.randf_range(-19, -5) if i % 2 else rng.randf_range(11, 20)
		var z := rng.randf_range(5, 9)
		_pine(PINE_A if i % 3 else PINE_B, x, z, rng.randf_range(0.52, 1.04))

	# Stagger trunks behind the watchers and low branches in front.
	_pine(PINE_B, -4.8, 12.1, 0.94)
	_pine(PINE_A, -2.5, 9.2, 0.78)
	_pine(PINE_B, -0.7, 7.2, 0.77)
	_pine(PINE_A, 1.6, 6.3, 0.71)
	_pine(PINE_B, 3.8, 6.4, 0.52)
	_pine(PINE_A, -3.7, 15.2, 0.78)
	_pine(PINE_B, 10.2, 6.6, 0.83)
	_pine(PINE_A, 11.4, 9.2, 0.75)
	_pine(PINE_B, 14.6, 11.4, 0.85)
	_pine(SAPLING, -3.35, 12.1, 0.56)
	_pine(SAPLING, -0.68, 14.8, 0.61)
	_pine(SAPLING, -0.55, 10, 0.68)
	_pine(SAPLING, 0.9, 9.7, 0.58)
	_pine(SAPLING, 2.4, 8.7, 0.61)
	_pine(SAPLING, 9.45, 8.3, 0.59)
	_pine(SAPLING, 11.3, 12.5, 0.58)
	_pine(SAPLING, 13.4, 10, 0.68)

func _pine(scene: PackedScene, x: float, z: float, size: float) -> void:
	var pine := scene.instantiate() as Node3D
	pine.position = Vector3(x, -0.18, z)
	pine.rotation.y = fposmod(x * 2.73 + z, TAU)
	pine.scale *= size
	# Keep the grove textures, with a cooler tint local to the menu.
	for part: MeshInstance3D in pine.find_children("*", "MeshInstance3D", true, false):
		var original := part.get_active_material(0) as StandardMaterial3D
		if not original:
			continue
		if not _night_materials.has(original):
			var night := original.duplicate() as StandardMaterial3D
			night.albedo_color *= Color("8091bc")
			night.metallic_specular = 0.12
			_night_materials[original] = night
		part.material_override = _night_materials[original]
	add_child(pine)

func _watch(scene: PackedScene, pos: Vector3, size: float) -> void:
	var direction := CAMP - pos
	var watcher := _actor(scene, pos, atan2(direction.x, direction.z), "Idle")
	watcher.scale *= size
	for part: MeshInstance3D in watcher.find_children("*", "MeshInstance3D", true, false):
		var skin := part.get_active_material(0).duplicate() as StandardMaterial3D
		skin.emission_enabled = false
		skin.albedo_color = Color("999daf")
		part.material_override = skin

	# Each mask has a different depth in front of the head joint.
	var skeleton := watcher.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var depth := 0.122 if scene == BELLOWER else 0.165
	_eye_pair(skeleton, Vector3(0, 1.68, depth))

func _eye_pair(skeleton: Skeleton3D, center: Vector3) -> void:
	var eyes := BoneAttachment3D.new()
	skeleton.add_child(eyes)
	eyes.bone_name = "Head"
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone(eyes.bone_name))
	for side in [-1, 1]:
		var pos := rest.affine_inverse() * (center + Vector3(side * 0.045, 0, 0))
		var glint := _box(eyes, pos, Vector3(0.046, 0.026, 0.027), Color(1.1, 2.1, 2.6), true)
		glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var blink := eyes.create_tween().set_loops()
	blink.tween_interval(_rng.randf_range(4.0, 11.0))
	blink.tween_callback(eyes.hide)
	blink.tween_interval(0.16)
	blink.tween_callback(eyes.show)

func _process(delta: float) -> void:
	_clock += delta
	_lamp.light_energy = 1.05 + 0.07 * sin(_clock * 8.0) + 0.09 * sin(_clock * 17.0)

func _actor(scene: PackedScene, pos: Vector3, yaw: float, clip: String) -> Node3D:
	var actor := scene.instantiate() as Node3D
	add_child(actor)
	actor.position = pos
	actor.rotation.y = yaw
	var player := actor.get_node("AnimationPlayer") as AnimationPlayer
	var anim := player.get_animation(clip)
	if anim.loop_mode == Animation.LOOP_NONE:
		var library := AnimationLibrary.new()
		anim = anim.duplicate()
		anim.loop_mode = Animation.LOOP_LINEAR
		library.add_animation(clip, anim)
		player.add_animation_library("watch", library)
		clip = "watch/" + clip
	player.play(clip, -1, _rng.randf_range(0.32, 0.48) if scene != SOLDIER else 0.75)
	player.seek(_rng.randf() * anim.length, true)
	return actor

func _ground() -> void:
	var terrain := FastNoiseLite.new()
	terrain.frequency = 0.48
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(44, 20)
	mesh.subdivide_width = 176
	mesh.subdivide_depth = 80
	var arrays := mesh.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in vertices.size():
		var p := vertices[i]
		p.y = terrain.get_noise_2d(p.x, p.z) * 0.19 - 0.04
		p.y -= smoothstep(6.0, 10.0, -p.z) * 2.4
		vertices[i] = p
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var surface := SurfaceTool.new()
	surface.create_from_arrays(arrays)
	surface.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = surface.commit()
	land.position.z = 12
	var mud := StandardMaterial3D.new()
	mud.albedo_color = Color("34404a")
	mud.roughness = 0.71
	land.material_override = mud
	add_child(land)
	var stone := SphereMesh.new()
	stone.radial_segments = 6
	stone.rings = 3
	stone.material = mud
	var rocks := _scatter(stone, 240)
	for i in rocks.instance_count:
		var pos := Vector3(_rng.randf_range(-13, 14), -0.05, _rng.randf_range(5, 20))
		var size := Vector3(1.3, 0.6, 1) * _rng.randf_range(0.09, 0.56)
		rocks.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * PI).scaled(size), pos))

	# Clusters of wind-bent sedge leave gaps for the exposed wet path.
	var grass := SurfaceTool.new()
	grass.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var root := Vector3(_rng.randf_range(-0.18, 0.18), -0.09, _rng.randf_range(-0.18, 0.18))
		grass.add_vertex(root)
		grass.add_vertex(root + Vector3(_rng.randf_range(-0.08, 0.21), _rng.randf_range(0.18, 0.51), 0.04))
		grass.add_vertex(root + Vector3(0.038, 0, 0))
	grass.generate_normals()
	var blades := StandardMaterial3D.new()
	blades.cull_mode = BaseMaterial3D.CULL_DISABLED
	blades.albedo_color = Color("232f2c")
	blades.metallic_specular = 0.12
	grass.set_material(blades)
	var tufts := _scatter(grass.commit(), 3800)
	for i in tufts.instance_count:
		var pos := Vector3(_rng.randf_range(-12, 13), 0, _rng.randf_range(5.7, 20))
		var patch := terrain.get_noise_2d(pos.x, pos.z - 12)
		pos.y = 0.19 * patch - 0.04
		var size := 0.12 + smoothstep(-0.26, 0.36, patch) * _rng.randf_range(0.4, 1.2)
		if pos.distance_to(CAMP) < 3.0:
			size *= 0.17
		tufts.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), pos))

func _scatter(mesh: Mesh, count: int) -> MultiMesh:
	var batch := MultiMeshInstance3D.new()
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = count
	batch.multimesh = instances
	add_child(batch)
	return instances

func _camp() -> void:
	var camp := Node3D.new()
	add_child(camp)
	camp.position = CAMP
	camp.rotation.y = -0.86
	var wood := Color("584337")
	_box(camp, Vector3(0, 0.95, -2), Vector3(4.6, 1.9, 0.06), Color("383837"))
	for side in [-1, 1]:
		var roof := _box(camp, Vector3(side * 1.18, 2.07, 0), Vector3(3.15, 0.07, 4.2), Color("596159"))
		roof.rotation.z = -side * 0.67
		_box(camp, Vector3(side * 2.35, 0.55, 0), Vector3(0.05, 1.18, 4.1), Color("41483f"))
		for z in [-2, 2]:
			_box(camp, Vector3(side * 2.35, 0.6, z), Vector3(0.1, 1.3, 0.1), wood)
			var rope := _box(camp, Vector3(side * 2.88, 0.56, z), Vector3(0.024, 1.6, 0.024), wood)
			rope.rotation.z = side * 0.78
	_box(camp, Vector3(0, 1.52, 1.92), Vector3(0.09, 3.12, 0.09), wood)
	_box(camp, Vector3(0, 3, 0), Vector3(0.1, 0.12, 4.6), wood)
	for row in 3:
		for j in 5:
			var bag := _box(camp, Vector3(-1.8 + j * 0.9 + 0.28 * (row % 2), 0.16 + row * 0.31, 2.42), Vector3(0.88, 0.32, 0.55), Color("665945"))
			bag.rotation.y = _rng.randf_range(-0.12, 0.12)
	_actor(SOLDIER, camp.to_global(Vector3(-1.12, 0, 1.34)) - global_position, -1.23, "Ready_Idle")
	_actor(SOLDIER, camp.to_global(Vector3(1.05, 0, 1.52)) - global_position, -0.55, "Sword_Idle")
	_box(camp, Vector3(0, 1.68, 1.78), Vector3(0.18, 0.29, 0.18), Color(4, 1.6, 0.42), true)
	for y in [1.51, 1.85]:
		_box(camp, Vector3(0, y, 1.78), Vector3(0.25, 0.06, 0.25), wood)
	camp.add_child(_lamp)
	_lamp.position = Vector3(0, 1.67, 1.78)
	_lamp.light_color = Color("ffab54")
	_lamp.omni_range = 4.5

func _box(parent: Node3D, pos: Vector3, dimensions: Vector3, tint: Color, lit := false) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	item.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	if lit:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	item.material_override = mat
	item.position = pos
	parent.add_child(item)
	return item
