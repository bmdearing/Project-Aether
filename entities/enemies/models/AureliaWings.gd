extends Node3D
## Each plume follows two delayed world transforms. Keep the rig's root attached
## but let successive sections trail turns, acceleration and casting gestures.
var plumes: Array[MeshInstance3D] = []
var recent: Array[Transform3D] = []
var trailing: Array[Transform3D] = []

func _ready() -> void:
	for side in [-1,1]:
		var wing := find_child("Plume%d"%side).get_node("Shell") as MeshInstance3D
		var mat := wing.mesh.surface_get_material(0).duplicate() as ShaderMaterial
		mat.shader = preload("res://shaders/aurelia_streamers.gdshader")
		wing.material_override = mat
		wing.extra_cull_margin = 3.0
		plumes.append(wing)

func _process(delta: float) -> void:
	for i in plumes.size():
		var wing := plumes[i]
		var current := wing.global_transform
		if recent.size() <= i:
			recent.append(current)
			trailing.append(current)
		if recent[i].origin.distance_to(current.origin) > 4.0:
			recent[i] = current
			trailing[i] = current
		recent[i] = recent[i].interpolate_with(current,1.0-exp(-10.0*delta))
		trailing[i] = trailing[i].interpolate_with(recent[i],1.0-exp(-6.0*delta))
		var local := current.affine_inverse()
		var mat := wing.material_override as ShaderMaterial
		mat.set_shader_parameter("bend",local*recent[i])
		mat.set_shader_parameter("tail",local*trailing[i])
