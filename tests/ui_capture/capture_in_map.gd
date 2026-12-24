extends Node
## Finds props standing in a built Figment map and photographs each one where it stands.
## Run windowed: Godot --path . res://tests/ui_capture/capture_in_map.tscn --resolution 1280x720 -- <folder> <style id> <seed> <scene name> ...
## Prints how many of every named prop the map has.

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.reset_to_defaults()
	GameState.debug_overlay_enabled = false
	GameState.game_started = false
	seed(int(args[2]))
	var figment := FigmentRoller.roll(1)
	figment.tileset_id = args[1]
	GameState.active_map = figment
	var map: GeneratedMap = load("res://levels/generated_map/GeneratedMap.tscn").instantiate()
	get_tree().root.add_child(map)
	await get_tree().create_timer(1.5).timeout
	if map.atmosphere:
		map.atmosphere.set(&"time_of_day", 0.4)
		map.atmosphere.set(&"weather", 0)
	for e in get_tree().get_nodes_in_group("enemy"):
		e.set_physics_process(false)
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 800.0
	map.add_child(cam)
	cam.make_current()
	var player := get_tree().get_first_node_in_group("player") as Player
	player.set_physics_process(false)
	var space := map.get_world_3d().direct_space_state
	for name: String in args.slice(3):
		var found: Array[Node3D] = []
		for n in map.find_children("*", "Node3D", true, false):
			if n.scene_file_path.get_file() == name + ".tscn":
				found.append(n)
		print("%s: %d on the map" % [name, found.size()])
		if found.is_empty():
			continue
		# The clearest view of any of them.
		var best := -1.0
		for n in found.slice(0, 12):
			var box := AABB()
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				var b := mi.global_transform * mi.get_aabb()
				box = b if box.size == Vector3.ZERO else box.merge(b)
			var off := maxf(box.size.length() * 0.95, 2.2)
			for k in 12:
				var from := box.get_center() + Vector3(cos(k * TAU / 12.0), 0.0, sin(k * TAU / 12.0)) * off
				from.y = map.terrace_top(from) + 1.7
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, box.get_center() + Vector3.UP * 0.3))
				var free := from.distance_to(hit.position) / off if hit else 1.0
				if free > best and map.in_field(from, 1.0):
					best = free
					cam.global_position = from
					cam.look_at(box.get_center())
		player.global_position = cam.global_position - Vector3.UP * 20.0
		await get_tree().create_timer(0.5).timeout
		for node in get_tree().root.find_children("*", "CanvasLayer", true, false):
			(node as CanvasLayer).visible = false
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[0].path_join("%s_%s.png" % [args[1], name]))
	print("DONE")
	get_tree().quit()
