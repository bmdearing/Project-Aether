class_name Starborn
extends Enemy
## A Starborn: night sky held in a crust of meteoric iron. Comes down in
## meteors (WorldMeteors), glowing hot until the crust has cooled.

const STARLIGHT := Color(0.5, 0.66, 1.0)
const NEBULA := Color(0.5, 0.26, 1.0)

func bleeds() -> bool:
	return false

## Fresh out of the crater: glows orange and cools over `seconds`.
func cool_from_impact(seconds: float) -> void:
	_set_molten(1.0)
	var tween := create_tween()
	tween.tween_method(_set_molten, 1.0, 0.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _set_molten(value: float) -> void:
	if _model_root == null:
		return
	for node in _model_root.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).set_instance_shader_parameter(&"molten", value)
