@tool
extends EditorScenePostImport
## Post-import script for buildings (tools/blender/build_buildings.py): swaps
## each bld_<name> slot for the shared assets/materials/building/<name>.tres, so
## every building uses one set of materials and textures, and turns
## light_<kind>_<reach>_<n> empties into lamps. Every building .glb
## needs import_script/path pointing here in its .import file.

const DIR := "res://assets/materials/building/"
## colour, energy
const LIGHTS := {
	"amber": [Color(1.0, 0.68, 0.34), 1.4],
	"aether": [Color(0.6, 0.35, 1.0), 1.1],
	"flood": [Color(1.0, 0.82, 0.55), 3.0],
}

func _post_import(scene: Node) -> Object:
	for node in scene.find_children("*", "", true, false):
		if node is ImporterMeshInstance3D:
			var im := (node as ImporterMeshInstance3D).mesh
			for s in im.get_surface_count():
				im.set_surface_material(s, _shared(im.get_surface_material(s)))
		elif node is MeshInstance3D:
			var mesh := (node as MeshInstance3D).mesh
			for s in mesh.get_surface_count():
				mesh.surface_set_material(s, _shared(mesh.surface_get_material(s)))
	for node in scene.find_children("light_*", "", true, false):
		_lamp(scene, node as Node3D)
	return scene

func _lamp(scene: Node, spot: Node3D) -> void:
	var parts := String(spot.name).split("_")
	var kind: Array = LIGHTS[parts[1]]
	var lamp := OmniLight3D.new()
	lamp.position = spot.position
	lamp.light_color = kind[0]
	lamp.light_energy = kind[1]
	lamp.omni_range = float(parts[2])
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 90.0
	lamp.distance_fade_length = 30.0
	var title := spot.name
	var holder := spot.get_parent()
	holder.remove_child(spot)
	spot.free()
	holder.add_child(lamp)
	lamp.name = title
	lamp.owner = scene

func _shared(mat: Material) -> Material:
	var path := DIR + mat.resource_name.trim_prefix("bld_") + ".tres" if mat else ""
	if not ResourceLoader.exists(path):
		push_warning("building_post_import: no shared material for %s" % (mat.resource_name if mat else "an empty slot"))
		return mat
	return load(path)
