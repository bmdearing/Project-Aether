extends Node3D
## Look check for the aqueduct railway's models (tools/blender/build_rail.py):
## a stretch of arcade with a train at a station. Run with F6 for a slow tour,
## or with a folder after "--" to save the views there and quit; a second
## argument keeps only views whose name contains it.

const DIR := "res://assets/models/doodads/rail/"
## name, camera, target, field of view
const VIEWS := [
	["engine", Vector3(20, 11.5, -13), Vector3(11, 10, -2), 50.0],
	["engine_side", Vector3(12, 11, -13), Vector3(12, 10, 0), 55.0],
	["coach", Vector3(-1, 11, -12.5), Vector3(-4, 10, 0), 60.0],
	["inside", Vector3(-9.5, 10.9, -2.4), Vector3(0, 10.4, -2.7), 80.0],
	["window", Vector3(-3.1, 10.95, -2.2), Vector3(-1, 10.2, -9), 80.0],
	["track", Vector3(40, 11, -1.5), Vector3(28, 8, -1), 60.0],
	["arcade", Vector3(62, 2, -30), Vector3(40, 5, 0), 60.0],
	["station_front", Vector3(-14, 4, -46), Vector3(-2, 7, 0), 60.0],
	["station_stairs", Vector3(26, 1.7, -24), Vector3(2, 7, -10), 65.0],
	["station_platform", Vector3(8, 10.8, -8.2), Vector3(-20, 10.5, -5), 70.0],
	["station_end", Vector3(50, 16, -16), Vector3(10, 9, 0), 55.0],
]

func _ready() -> void:
	_run.call_deferred()

func _put(file: String, at: Vector3, turn := 0.0) -> Node3D:
	var n := (load(DIR + file + ".glb") as PackedScene).instantiate() as Node3D
	n.position = at
	n.rotation.y = turn
	add_child(n)
	return n

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_stage()
	var bed := 8.0
	# Godot's -Z is Blender's back, so the station's front is turned to face the cameras.
	_put("rail_station", Vector3(0, bed, 0), PI)
	for side in [-1, 1]:
		for i in 5:
			var x: float = side * (32 + i * 16)
			_put("rail_span", Vector3(x, bed, 0))
			_put("rail_post_lamp" if i % 3 == 0 else "rail_post", Vector3(x - side * 8, bed, 0))
	for y: float in [-2.4, 2.4]:
		for i in range(-26, 26):
			_put("rail_track", Vector3(i * 4 + 2, bed, y))
	_put("rail_engine", Vector3(11.5, bed, -2.4))
	for i in 3:
		_put("rail_coach", Vector3(-3.4 - i * 14.6, bed, -2.4))
	var cam := Camera3D.new()
	cam.far = 2000
	add_child(cam)
	cam.make_current()
	for v: Array in VIEWS:
		if args.size() > 1 and not str(v[0]).contains(args[1]):
			continue
		cam.fov = v[3]
		cam.position = v[1]
		cam.look_at(v[2])
		await get_tree().create_timer(0.5 if not args.is_empty() else 4.0).timeout
		if not args.is_empty():
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(args[0].path_join("rail_%s.png" % v[0]))
			print("saved ", v[0])
	get_tree().quit()

func _stage() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(600, 600)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.26, 0.3, 0.2)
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
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment.ssao_enabled = true
	env.environment.glow_enabled = true
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 150, 0)
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 150.0
	add_child(sun)
