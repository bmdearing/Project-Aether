class_name CaveProvider
extends RefCounted
## WorldStreamer provider: the cave system a cell holds, if any (CaveSystem).

var material: Material

func _init(mat: Material) -> void:
	material = mat

func plan(world: WorldData, cell: Vector2i) -> Array:
	var cave := CaveSystem.plan_cell(world, cell, WorldStreamer.CELL, material)
	return [cave] if cave else []
