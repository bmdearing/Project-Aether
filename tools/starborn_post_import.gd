@tool
extends EditorScenePostImport
## Post-import script for the Starborn (tools/blender/build_starborn.py): swaps
## their stand-in materials for assets/materials/starborn/<name>.tres.

const DIR := "res://assets/materials/starborn/"

func _post_import(scene: Node) -> Object:
	for node in scene.find_children("*", "ImporterMeshInstance3D", true, false):
		var im := (node as ImporterMeshInstance3D).mesh
		for s in im.get_surface_count():
			im.set_surface_material(s, _shared(im.get_surface_material(s)))
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			mesh.surface_set_material(s, _shared(mesh.surface_get_material(s)))
	return scene

func _shared(mat: Material) -> Material:
	var path := DIR + (mat.resource_name if mat else "") + ".tres"
	return load(path) if ResourceLoader.exists(path) else mat
