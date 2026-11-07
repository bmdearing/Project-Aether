@tool
extends EditorScenePostImport
## Post-import script for aether_kit models (tools/blender/aether_kit.py).
## Their "_w" materials multiply base colour by a baked wear layer (glTF COLOR_0).
## Godot's glTF importer keeps the colours but not the "use as albedo" flag, so
## the wear would never show; this sets it. Every new aether_kit .glb needs
## import_script/path pointing here in its .import file.

func _post_import(scene: Node) -> Object:
	for node in scene.find_children("*", "", true, false):
		var mesh: Mesh = null
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
		elif node is ImporterMeshInstance3D:
			var im := (node as ImporterMeshInstance3D).mesh
			if im:
				for s in im.get_surface_count():
					_flag(im.get_surface_material(s))
			continue
		if mesh:
			for s in mesh.get_surface_count():
				_flag(mesh.surface_get_material(s))
	return scene

func _flag(mat: Material) -> void:
	var base := mat as BaseMaterial3D
	if base and base.resource_name.ends_with("_w"):
		base.vertex_color_use_as_albedo = true
