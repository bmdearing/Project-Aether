extends Node3D
## Contact sheet of building models, each filling its own frame, front three-quarter view.
## Run windowed: Godot --path . res://tests/ui_capture/capture_set.tscn --resolution 640x480 -- <out.png> <name prefix> ...

const DIRS := ["buildings", "town", "props"]
const COLUMNS := 4

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.55, 0.62, 0.7)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.7, 0.75, 0.85)
	sky.environment.ambient_light_energy = 0.55
	sky.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(sky)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	(floor_mesh.mesh as PlaneMesh).size = Vector2(300, 300)
	var ground := StandardMaterial3D.new()
	ground.albedo_color = Color(0.36, 0.36, 0.3)
	floor_mesh.material_override = ground
	add_child(floor_mesh)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.make_current()
	var shots: Array[Image] = []
	for dir: String in DIRS:
		var folder := "res://assets/models/doodads/%s/" % dir
		for f in ResourceLoader.list_directory(folder):
			if not f.ends_with(".glb") or not Array(args.slice(1)).any(func(a: String) -> bool: return f.begins_with(a)):
				continue
			var node := (load(folder + f) as PackedScene).instantiate() as Node3D
			add_child(node)
			var box := AABB()
			for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
				var b := mi.global_transform * mi.get_aabb()
				box = b if box.size == Vector3.ZERO else box.merge(b)
			box = box.intersection(AABB(Vector3(-200, 0, -200), Vector3(400, 200, 400)))
			var reach := maxf(box.size.length() * 0.95, 1.5)
			cam.position = box.get_center() + Vector3(-0.42, 0.2, 1.0).normalized() * reach * 1.15
			cam.position.y = maxf(cam.position.y, 0.5)
			cam.look_at(box.get_center(), Vector3.UP)
			print("%s %.1f x %.1f x %.1f, z %.1f to %.1f" % [f, box.size.x, box.size.y, box.size.z, box.position.z, box.end.z])
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			shots.append(get_viewport().get_texture().get_image())
			node.free()
	if not shots.is_empty():
		var size := shots[0].get_size()
		var sheet := Image.create(size.x * COLUMNS, size.y * ceili(float(shots.size()) / COLUMNS), false, shots[0].get_format())
		for i in shots.size():
			sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, size), Vector2i(i % COLUMNS * size.x, i / COLUMNS * size.y))
		sheet.save_png(args[0])
	get_tree().quit()
