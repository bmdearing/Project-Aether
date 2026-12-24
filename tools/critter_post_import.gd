@tool
extends EditorScenePostImport
## Post-import script for the critters (tools/blender/build_critters.py): each
## wears assets/materials/critters/<file name>.tres, which holds its pivots.

func _post_import(scene: Node) -> Object:
	var mat: Material = load("res://assets/materials/critters/%s.tres" % get_source_file().get_file().get_basename())
	for node in scene.find_children("*", "", true, false):
		if node is ImporterMeshInstance3D:
			for s in (node as ImporterMeshInstance3D).mesh.get_surface_count():
				(node as ImporterMeshInstance3D).mesh.set_surface_material(s, mat)
		elif node is MeshInstance3D:
			for s in (node as MeshInstance3D).mesh.get_surface_count():
				(node as MeshInstance3D).mesh.surface_set_material(s, mat)
	return scene
