extends Node3D
## Lines up doodads on a map style's own ground and light, and prints their sizes.
## Run windowed: Godot --path . res://tests/ui_capture/capture_rocks.tscn -- <out.png|-> <style_id> <scene or .glb> ...
## A model given as path@30 is turned 30 degrees. LOOK_DOWN=1 raises the camera (flat things).
## Models wear the style's stone and bark (RockTint, TreeTint) as they would on the map. "-" only prints the sizes.

const GAP := 1.2

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var style := MapTileset.load_style(args[1])
	var x := 0.0
	var tallest := 1.0
	for arg: String in args.slice(2):
		var path := arg.get_slice("@", 0)
		var node := (load(path) as PackedScene).instantiate() as Node3D
		add_child(node)
		await get_tree().process_frame
		if ResourceLoader.exists("res://data/tilesets/RockTint.gd"):
			load("res://data/tilesets/RockTint.gd").call("apply", node, style)
		if style.flora_palette:
			TreeTint.apply(node, style.flora_palette)
		if arg.contains("@"):
			node.rotation_degrees.y = float(arg.get_slice("@", 1))
			node.force_update_transform()
		if path.get_file().to_lower().contains("arch"):
			node.rotation.y = PI / 2.0  # they span Z; show the way through
			node.force_update_transform()
		var box := AABB()
		var first := true
		var tris := 0
		for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			if not m.is_visible_in_tree() or m.mesh == null:
				continue
			var b := m.global_transform * m.get_aabb()
			box = b if first else box.merge(b)
			first = false
			tris += m.mesh.get_faces().size() / 3
		print("SIZE %s | %.2f x %.2f x %.2f | low %.2f | tris %d" % [path.get_file().get_basename(), box.size.x, box.size.y, box.size.z, box.position.y, tris])
		node.position.x = x - box.position.x
		x += box.size.x + GAP
		tallest = maxf(tallest, box.size.y)
	if out != "-":
		await _shoot(out, style, x - GAP, tallest)
	get_tree().quit()

func _shoot(out: String, style: MapTileset, width: float, tallest: float) -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	ground.mesh = plane
	ground.material_override = style.make_floor_material()
	add_child(ground)
	var world := WorldEnvironment.new()
	world.environment = style.make_environment()
	world.environment.fog_enabled = false
	world.environment.volumetric_fog_enabled = false
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_color = style.sun_color
	sun.light_energy = style.sun_energy if style.sun_energy > 0.0 else 1.6
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.make_current()
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var dist := maxf(width / aspect, tallest) * 0.5 / tan(deg_to_rad(20.0)) * 1.12 + 2.0
	cam.position = Vector3(width / 2.0, tallest * 0.5 + dist * (0.6 if OS.get_environment("LOOK_DOWN") != "" else 0.16), dist)
	cam.look_at(Vector3(width / 2.0, tallest * 0.38, 0))
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
