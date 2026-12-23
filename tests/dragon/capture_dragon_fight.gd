extends Node3D
## Look check for the dragon fight, from a player's eye. Windowed:
##   Godot --path . --audio-driver Dummy --resolution 960x600 res://tests/dragon/capture_dragon_fight.tscn -- <folder> <dragon> <attack>:<seconds,seconds>:<x,z> ...
## Attacks are ability ids, "roar" or "choke"; x,z is where the player stands (the dragon faces +Z).

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.reset_to_defaults()
	GameState.game_started = false
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.5, 0.58, 0.68)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.66, 0.75)
	env.ambient_light_energy = 0.6
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, -0.7, 0.0)
	sun.light_energy = 1.4
	sun.shadow_enabled = true
	add_child(sun)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(300, 1, 300)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	add_child(body)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(300, 300)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.33, 0.26)
	plane.material = mat
	ground.mesh = plane
	add_child(ground)
	var player := load("res://entities/player/Player.tscn").instantiate() as Player
	add_child(player)
	var cam := Camera3D.new()
	cam.fov = 80.0
	add_child(cam)
	for shot: String in args.slice(2):
		var part := shot.split(":")
		var where := part[2].split_floats(",")
		player.set_physics_process(false)
		player.visible = false
		player.global_position = Vector3(where[0], 0.05, where[1])
		player.health.max_health = 1.0e7
		player.health.current_health = 1.0e7
		var d := EnemyRoster.create_unit(args[1]) as Dragon
		add_child(d)
		d._greeted = true
		d.set_physics_process(false)
		d.boss_brain.abilities.clear()
		d.boss_brain.range_answers.clear()
		(d.get_node("MeleeAttack") as Node).set_physics_process(false)
		cam.global_position = player.global_position + Vector3.UP * 1.65
		cam.look_at(Vector3(0, d.body_height * 0.62, 0))
		cam.make_current()
		await get_tree().create_timer(0.4).timeout
		match part[0]:
			"roar":
				d._greet()
			"choke":
				d._go_down()
			_:
				for fields: Dictionary in d.abilities() + d.range_answers():
					if fields.id == part[0]:
						d.boss_brain.cast(BossAbility.make(fields))
		var t := 0.0
		for at: float in part[1].split_floats(","):
			await get_tree().create_timer(at - t).timeout
			t = at
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s_%.1f.png" % [args[0], args[1], part[0], at])
		d.queue_free()
		await get_tree().create_timer(0.8).timeout
	get_tree().quit()
