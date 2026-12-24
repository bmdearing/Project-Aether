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
					if _own_shader(im.get_surface_material(s)):
						im.set_surface_material(s, _own_shader(im.get_surface_material(s)))
			continue
		if mesh:
			for s in mesh.get_surface_count():
				_flag(mesh.surface_get_material(s))
				if _own_shader(mesh.surface_get_material(s)):
					mesh.surface_set_material(s, _own_shader(mesh.surface_get_material(s)))
	return scene

## Peat moss and pool water (build_bog.py), coral and seaweed (build_coast.py), mushrooms (build_fungi.py) wear their own shaders.
func _own_shader(mat: Material) -> Material:
	for k: String in ["bog_moss", "bog_water", "coast_reef", "coast_weed", "fungus"]:
		if mat and mat.resource_name.begins_with(k):
			return load("res://assets/materials/%s.tres" % k)
	return null

func _flag(mat: Material) -> void:
	var base := mat as BaseMaterial3D
	if base and base.resource_name.ends_with("_w"):
		base.vertex_color_use_as_albedo = true
		_leaf_sheet(base)

## Grove crowns are cards cut out by a leaf sheet. In game TreeTint replaces the
## material; this is what a tree wears where no palette is applied.
func _leaf_sheet(base: BaseMaterial3D) -> void:
	for k: String in TreeTint.LEAVES:
		if base.resource_name.begins_with("tree_" + k):
			base.albedo_texture = load(TreeTint.LEAF_DIR + TreeTint.LEAVES[k] + ".png")
			base.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			base.alpha_scissor_threshold = 0.45
			base.cull_mode = BaseMaterial3D.CULL_DISABLED
