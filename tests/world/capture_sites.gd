extends Node3D
## Look check for quest-area set pieces (tools/blender/build_sites.py), one
## picture each, framed to fit: pass a folder after "--", then name prefixes
## to pick some, buildings too ("house_"). The figure beside each is 1.8 m tall.

const DIRS := ["res://assets/models/doodads/sites/", "res://assets/models/doodads/buildings/", "res://assets/models/doodads/town/"]

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.66, 0.75)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.7, 0.0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.33, 0.33, 0.26)
	plane.material = mat
	ground.mesh = plane
	add_child(ground)
	var man := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.25
	capsule.height = 1.8
	man.mesh = capsule
	add_child(man)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.make_current()
	var files: Array[String] = []
	for dir: String in DIRS:
		for f in ResourceLoader.list_directory(dir):
			if f.ends_with(".glb") and (args.size() > 1 or dir == DIRS[0]):
				files.append(dir + f)
	for path in files:
		var f := path.get_file()
		if args.size() > 1 and not Array(args.slice(1)).any(func(a: String) -> bool: return f.begins_with(a)):
			continue
		var model := (load(path) as PackedScene).instantiate() as Node3D
		add_child(model)
		var box := AABB()
		for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			box = box.merge(m.transform * m.get_aabb())
		var r := maxf(box.size.x, maxf(box.size.y, box.size.z)) * 0.62
		man.position = Vector3(box.position.x - 0.6, 0.9, box.end.z * 0.6)
		cam.position = Vector3(-0.55, 0.42, 1.0).normalized() * r * 2.9 + Vector3(0.0, r * 0.3, 0.0)
		cam.look_at(Vector3(0.0, box.end.y * 0.42, 0.0))
		for i in 12:
			await get_tree().process_frame
		if not args.is_empty():
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(args[0].path_join(f.get_basename() + ".png"))
		else:
			await get_tree().create_timer(3.0).timeout
		model.queue_free()
	get_tree().quit()
