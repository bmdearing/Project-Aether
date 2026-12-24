extends Node3D
## Lines up static doodads in a row and screenshots them at eye level and from above.
## Run windowed: Godot --path . res://tests/ui_capture/capture_grove.tscn -- <out_prefix> <a.glb> <b.glb@palette.tres> ...
## A model given as path@palette.tres is recoloured with TreeTint first.
## Writes <out_prefix>_eye.png, _wide.png and _close.png (the middle model's trunk up close).

## Metres between models; LINEUP_GAP overrides it for wide ones.
var GAP := 11.0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	if OS.get_environment("LINEUP_GAP") != "":
		GAP = float(OS.get_environment("LINEUP_GAP"))
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var paths := args.slice(1)
	for i in paths.size():
		var node: Node3D
		var parts := (paths[i] as String).split("@")
		var res := load(parts[0])
		if res is PackedScene:
			node = (res as PackedScene).instantiate()
		else:
			continue
		if parts.size() > 1:
			TreeTint.apply(node, load(parts[1]) as TreePalette)
		node.position = Vector3((i - (paths.size() - 1) / 2.0) * GAP, 0, 0)
		add_child(node)
		if parts.size() > 1:
			LeafFall.attach(node, load(parts[1]) as TreePalette)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200, 200)
	ground.mesh = plane
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.22, 0.2, 0.24)
	ground.material_override = gm
	add_child(ground)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.32, 0.36, 0.46)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.62, 0.8)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 70
	add_child(cam)
	cam.make_current()
	var half := paths.size() * GAP / 2.0
	for shot in [["eye", Vector3(0, 1.7, half * 0.55 + 6), Vector3(0, 4.5, 0)], ["wide", Vector3(0, half * 0.5 + 6, half * 0.9 + 8), Vector3(0, 3, 0)], ["close", Vector3(1.2, 1.6, 3.2), Vector3(0, 1.4, 0)]]:
		cam.position = shot[1]
		cam.look_at(shot[2], Vector3.UP)
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, shot[0]])
	get_tree().quit()
