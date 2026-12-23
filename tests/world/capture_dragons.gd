extends Node3D
## Look check for the dragons (tools/blender/build_dragons.py). Pass a folder
## after "--", then names, and "poses" for a sheet of clip moments instead of
## the standing views. The figure is 1.8 m tall.

const NAMES := ["drake", "young_dragon", "adult_dragon", "blue_dragon", "purple_dragon", "gold_dragon", "elder_wyrm"]
const VIEWS := {"front": Vector3(-0.75, 0.32, 1.0), "side": Vector3(1.0, 0.18, 0.12), "back": Vector3(0.7, 0.55, -1.0), "head": Vector3(-0.8, 0.12, 0.75), "heart": Vector3(-0.12, -0.05, 1.0)}
## Clip and share of its length.
const POSES := [["Walk", 0.2], ["Run", 0.2], ["Bite", 0.4], ["Claw", 0.32], ["TailSwipe", 0.46], ["Breath", 0.35], ["Roar", 0.4], ["Buffet", 0.23], ["Stagger", 0.3], ["Death01", 1.0]]

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.66, 0.75)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, -0.7, 0.0)
	sun.light_energy = 1.9
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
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
	cam.fov = 38.0
	add_child(cam)
	cam.make_current()
	for n: String in NAMES:
		if args.size() > 1 and not Array(args.slice(1)).any(func(a: String) -> bool: return a in NAMES and a == n) and Array(args.slice(1)).any(func(a: String) -> bool: return a in NAMES):
			continue
		var model := (load("res://assets/models/creatures/dragon_%s.glb" % n) as PackedScene).instantiate() as Node3D
		add_child(model)
		var anim := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		var skel := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var shots := []
		if args.has("poses"):
			for p: Array in POSES:
				if anim.has_animation(p[0]):
					shots.append([p[0], p[1], VIEWS.front, String(p[0]).to_lower()])
		else:
			for v: String in VIEWS:
				shots.append(["Idle", 0.0, VIEWS[v], v])
		for shot: Array in shots:
			anim.play(shot[0])
			anim.seek(anim.get_animation(shot[0]).length * float(shot[1]), true)
			anim.pause()
			await get_tree().process_frame
			var box := AABB()
			for b in skel.get_bone_count():
				var p := skel.global_transform * skel.get_bone_global_pose(b).origin
				box = AABB(p, Vector3.ZERO) if b == 0 else box.expand(p)
			var head := skel.global_transform * skel.get_bone_global_pose(skel.find_bone("Head"))
			var r := maxf(box.size.x, maxf(box.size.y, box.size.z)) * 0.5 + 0.8
			var c := box.get_center()
			if shot[3] == "head":
				c = head.origin + head.basis.y.normalized() * 0.03 * r
				r *= 0.16
			man.position = Vector3(box.position.x - 0.8, 0.9, box.end.z - 1.0)
			cam.position = c + (shot[2] as Vector3).normalized() * r * 2.9
			cam.position.y = maxf(cam.position.y, 0.4)
			cam.look_at(c)
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			if not args.is_empty():
				get_viewport().get_texture().get_image().save_png(args[0].path_join("%s_%s.png" % [n, shot[3]]))
		model.queue_free()
	get_tree().quit()
