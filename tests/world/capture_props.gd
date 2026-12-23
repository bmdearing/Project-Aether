extends Node3D
## Look check for loose props (tools/blender/build_props.py). Run with F6 to
## orbit past them all, or with a folder after "--" to save sheets of six
## there and quit; more arguments pick props by the start of their names.

const DIR := "res://assets/models/doodads/props/"
const PER_SHEET := 6
const FOUNDRY := "res://assets/models/doodads/buildings/foundry.glb"

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_stage()
	var cam := Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	cam.make_current()
	var names: Array[String] = []
	for f in ResourceLoader.list_directory(DIR):
		if f.ends_with(".glb") and (args.size() < 2 or Array(args.slice(1)).any(func(a: String) -> bool: return f.begins_with(a))):
			names.append(f.get_basename())
	var sheet := 0
	while sheet * PER_SHEET < names.size():
		var row := Node3D.new()
		add_child(row)
		var lot := names.slice(sheet * PER_SHEET, (sheet + 1) * PER_SHEET)
		for i in lot.size():
			var prop := (load(DIR + lot[i] + ".glb") as PackedScene).instantiate() as Node3D
			prop.position = Vector3((i % 3 - 1) * 5.0, 0.0, -6.0 if i < 3 else 0.0)
			prop.rotation.y = 0.35
			row.add_child(prop)
			var label := Label3D.new()
			label.text = lot[i]
			label.font_size = 48
			label.position = prop.position + Vector3(0.0, 0.06, 2.35)
			label.rotation.x = -0.6
			row.add_child(label)
		cam.position = Vector3(0.0, 8.5, 9.5)
		cam.look_at(Vector3(0.0, 0.0, -2.2))
		await get_tree().create_timer(0.5 if not args.is_empty() else 4.0).timeout
		if not args.is_empty():
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(args[0].path_join("props_%d.png" % sheet))
			print("sheet %d: %s" % [sheet, lot])
		row.free()
		sheet += 1
	if args.size() < 2 or "foundry" in args:
		add_child((load(FOUNDRY) as PackedScene).instantiate())
		for shot: Array in [["front", Vector3(-14, 6, 21), Vector3(1, 4.2, 0)], ["side", Vector3(22, 9, 13), Vector3(3, 5, 0)], ["inside", Vector3(-7, 2.2, 6.5), Vector3(1.5, 1.6, -0.5)]]:
			cam.fov = 60.0
			cam.position = shot[1]
			cam.look_at(shot[2])
			await get_tree().create_timer(0.5 if not args.is_empty() else 4.0).timeout
			if not args.is_empty():
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(args[0].path_join("foundry_%s.png" % shot[0]))
	get_tree().quit()

func _stage() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.28, 0.25)
	mat.roughness = 1.0
	ground.material_override = mat
	add_child(ground)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	env.environment.sky = sky
	env.environment.background_mode = Environment.BG_SKY
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.ambient_light_energy = 0.8
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.ssao_enabled = true
	env.environment.glow_enabled = true
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -38, 0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.shadow_enabled = true
	add_child(sun)
