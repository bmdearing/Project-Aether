extends Node3D
## Gives every mesh named "*Strand*" under this model the elemental_strands ripple shader,
## keeping the textures of its imported material.

const SHADER := preload("res://shaders/elemental_strands.gdshader")

func _ready() -> void:
	for node in find_children("*Strand*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s) as BaseMaterial3D
			var mat := ShaderMaterial.new()
			mat.shader = SHADER
			if src:
				mat.set_shader_parameter("albedo_tex", src.albedo_texture)
				mat.set_shader_parameter("emission_tex", src.emission_texture)
				mat.set_shader_parameter("emission_energy", maxf(src.emission_energy_multiplier, 1.0) * 2.0)
			mi.set_surface_override_material(s, mat)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
