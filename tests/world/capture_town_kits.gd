extends Node3D
## Look check for the regional town kits (data/world/town_kits.json): each style's
## buildings stand round a small square with its well in the middle.
##   Godot --path . res://tests/world/capture_town_kits.tscn -- <folder> [style ...]
## saves <style>_above, _street and _behind, and _row where houses stand wall to wall.

const DIR := "res://assets/models/doodads/"
const RADIUS := 24.0
## Bearing (degrees clockwise from north, where the hall stands) of each front.
const SPOTS := {"hall": 0, "inn": 48, "store": 92, "home_1": 128, "home_2": 158, "house": 202, "shop": 234, "forge": 272, "house_b": 312}

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var kits: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/town_kits.json"))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.6, 0.68, 0.76)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.66, 0.75)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.85, -0.6, 0.0)
	sun.light_energy = 2.0
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(500, 500)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.39, 0.31)
	plane.material = mat
	ground.mesh = plane
	add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	cam.make_current()
	for style: String in kits.styles:
		if args.size() > 1 and style not in args.slice(1):
			continue
		var kit: Dictionary = kits.styles[style]
		var town := Node3D.new()
		add_child(town)
		_put(town, "buildings/" + kit.well, Vector3.ZERO, 0.0)
		for spot: String in SPOTS:
			var model: String = kit[spot] if spot in kit else {"home_1": kit.homes[3], "home_2": kit.homes[4], "house": kit.homes[0], "house_b": kit.homes[1]}[spot]
			var out := Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(SPOTS[spot]))
			var at: Vector3 = out * (RADIUS + float(kits.foot[model][2]))
			_put(town, "buildings/" + model, at, atan2(-out.x, -out.z))
			_put(town, "town/" + kit.lamp, out.rotated(Vector3.UP, 0.3) * (RADIUS - 5.0), atan2(-out.x, -out.z))
		for shot: Array in [["above", Vector3(0, 38, 62), Vector3(0, 0, -4)], ["street", Vector3(5, 1.7, 21), Vector3(-1, 5, -10)], ["behind", Vector3(-46, 30, -52), Vector3(0, 0, 0)]]:
			cam.position = shot[1]
			cam.look_at(shot[2])
			for i in 10:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(args[0].path_join("%s_%s.png" % [style, shot[0]]))
		town.queue_free()
		if "row_width" in kit:
			var row := Node3D.new()
			add_child(row)
			var x := -14.0
			for i in 4:
				var model: String = kit.row_width.keys()[i % 2]
				var wide: float = kit.row_width[model]
				_put(row, "buildings/" + model, Vector3(x + wide * 0.5, 0, 0), 0.0)
				x += wide
			cam.position = Vector3(-9, 4, 24)
			cam.look_at(Vector3(0, 4.5, 0))
			for i in 10:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(args[0].path_join(style + "_row.png"))
			row.queue_free()
	get_tree().quit()

func _put(town: Node3D, model: String, at: Vector3, turn: float) -> void:
	var node := (load(DIR + model + ".glb") as PackedScene).instantiate() as Node3D
	node.position = at
	node.rotation.y = turn
	town.add_child(node)
