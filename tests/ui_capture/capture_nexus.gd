extends Node
## Look check for the Memory Nexus. Run windowed with a folder after "--";
## more arguments pick shots by name:
## Godot --path . res://tests/ui_capture/capture_nexus.tscn --resolution 1600x900 -- <folder> [shot ...]

## Camera position, what it looks at.
const SHOTS := {
	"spawn": [Vector3(0, 1.7, 8.0), Vector3(0, 2.6, -17)],
	"engine": [Vector3(4.0, 1.9, -7.0), Vector3(0, 4.2, -17)],
	"dais": [Vector3(-1.2, 2.9, -11.9), Vector3(0.4, 4.6, -20)],
	"lens_near": [Vector3(0, 2.9, -13.2), Vector3(0, 2.4, -17)],
	# "_awake" shots stand the player at the lens first, so the Engine wakes.
	"lens_awake": [Vector3(0.4, 2.9, -12.6), Vector3(0, 3.4, -17.5)],
	"engine_awake": [Vector3(4.0, 1.9, -7.0), Vector3(0, 4.2, -17)],
	"west": [Vector3(-9.0, 1.7, -2.6), Vector3(-19, 1.9, -5.5)],
	"west_in": [Vector3(-16.5, 1.7, -2.0), Vector3(-17.0, 1.4, -9.5)],
	"east": [Vector3(9.0, 1.7, -2.6), Vector3(19, 1.9, -5.5)],
	"east_in": [Vector3(16.5, 1.7, -2.0), Vector3(17.0, 1.4, -9.5)],
	"south": [Vector3(0, 1.7, 4.0), Vector3(0, 2.4, 18)],
	"workshop": [Vector3(-10.8, 1.7, 8.4), Vector3(-19, 1.6, 15)],
	"workshop_in": [Vector3(-16.6, 1.7, 13.0), Vector3(-23, 1.3, 13)],
	"traders": [Vector3(-17.5, 1.7, -4.0), Vector3(-23.0, 1.2, -4.0)],
	"lens": [Vector3(-17.5, 1.7, -2.6), Vector3(-20.5, 1.2, 1.2)],
	"shelves": [Vector3(17.5, 1.7, -4.0), Vector3(23.0, 1.2, -4.0)],
	"slates": [Vector3(17.2, 1.7, -3.0), Vector3(19.5, 1.2, 1.4)],
	"clock": [Vector3(0.8, 1.7, 12.6), Vector3(0, 3.0, 19)],
	"forge": [Vector3(-17.0, 1.7, 11.0), Vector3(-15.0, 1.1, 8.5)],
	"benches": [Vector3(-20.5, 1.7, 12.5), Vector3(-25, 1.1, 12.0)],
	"yard": [Vector3(-19.5, 1.7, 17.0), Vector3(-19.0, 1.1, 22.0)],
	"void_west": [Vector3(-22, 1.7, 2.0), Vector3(-50, -6, 4)],
	"void_east": [Vector3(22.5, 1.7, 0.5), Vector3(50, -4, 10)],
	"void_north": [Vector3(6.6, 1.7, -22), Vector3(20, -2, -60)],
	"above": [Vector3(34, 30, 36), Vector3(-1, -3, -2)],
	"top": [Vector3(0, 62, -1), Vector3(0, 0, -1.1)],
}

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	seed(7)
	GameState.reset_to_defaults()
	GameState.debug_overlay_enabled = false
	var hub: Node = load("res://levels/hub/Hub.tscn").instantiate()
	get_tree().root.add_child(hub)
	await get_tree().create_timer(1.5).timeout
	for layer in hub.find_children("*", "CanvasLayer", true, false):
		layer.queue_free()
	var player := get_tree().get_first_node_in_group("player") as Player
	player.visible = false
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 2000.0
	add_child(cam)
	cam.make_current()
	for shot: String in SHOTS:
		if args.size() > 1 and shot not in args.slice(1):
			continue
		cam.position = SHOTS[shot][0]
		cam.look_at(SHOTS[shot][1], Vector3.FORWARD if shot == "top" else Vector3.UP)
		if shot.ends_with("_awake"):
			player.global_position = Vector3(0, 1.3, -14.0)
			await get_tree().create_timer(1.8).timeout
		await get_tree().create_timer(0.7).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(args[0].path_join("nexus_%s.png" % shot))
		print("%s: %d draws, %d tris, gpu %.2f ms" % [shot, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())])
	get_tree().quit()
