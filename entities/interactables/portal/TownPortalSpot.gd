extends Node3D
## The Hub's standing portal to Trevinstir. Coming back through it, you step
## out here instead of at the Hub's centre.

func _ready() -> void:
	var portal := Portal.new()
	portal.destination = Portal.Destination.TOWN
	add_child(portal)
	if not GameState.through_town_portal:
		return
	GameState.through_town_portal = false
	var player := get_tree().get_first_node_in_group("player") as Player
	if player:
		player.global_position = to_global(Vector3(0.0, 0.1, Portal.STEP_OUT))
		player.rotation.y = global_rotation.y + PI
