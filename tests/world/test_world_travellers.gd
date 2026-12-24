extends Node3D
const Traveller := preload("res://levels/world/TravellerBody.gd")

class Plain extends WorldData:
	func _init() -> void:
		width = 400
		height = 400
		mpp = 10
	func ground_at(_x: float, _z: float) -> float:
		return 2.0

func check_streaming() -> void:
	var sim := WorldSim.new(Plain.new())
	add_child(sim)
	var agent := WorldSim.Agent.new()
	agent.id = 47
	agent.goal = Vector3(0, 0, -100)
	sim.agents.append(agent)
	sim.update(Vector3.ZERO, 0.3)
	var body := agent.body as Traveller
	var identity := body.look
	assert(body.model.animator.current_animation == "body/Walk")
	assert(body.model.global_basis.z.normalized().dot(Vector3.FORWARD) > 0.99)
	agent.wait = 10
	sim.update(Vector3.ZERO, 0.3)
	assert(body.model.animator.current_animation == "body/Idle")
	var saved := sim.save_state()
	sim.update(Vector3(500, 0, 0), 0.3)
	assert(agent.body == null)
	var loaded := sim.load_state(saved)
	assert(loaded)
	sim.update(Vector3.ZERO, 0.3)
	assert((sim.agents[0].body as Traveller).look == identity)
	sim.queue_free()
	print("PASS movement, heading, rest, release and saved identity")

func _ready() -> void:
	check_streaming()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(2.55, 5.95 / get_viewport().get_visible_rect().size.aspect())
	camera.position = Vector3(0, 1.0, 6)
	add_child(camera)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("293240")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cad6eb")
	env.ambient_light_energy = 0.65
	camera.environment = env
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -32, 0)
	sun.light_energy = 1.3
	add_child(sun)
	for i in 6:
		var role: String = Traveller.LOOKS.keys()[i]
		var body := Traveller.new(10 + i, role)
		add_child(body)
		body.position.x = (i - 2.5) * 0.92
		body.rotation.y = PI + (0.32 if i % 2 else -0.2)
		assert(body.look == Traveller.appearance(10 + i, role))
		body.gait(true, 1.35)
		assert(body.model.animator.current_animation == "body/Walk")
		body.gait(false, 1.35)
		body.model.animator.advance(0.5)
		assert(body.model.animator.current_animation == "body/Idle")
		print(role, " ", body.model.chest_set, " ", body.look.profile.Style)
	print("PASS traveller lineup")
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().is_empty():
		for i in 6:
			await RenderingServer.frame_post_draw
		var frame := get_viewport().get_texture().get_image()
		frame.resize(1280, roundi(1280.0 * frame.get_height() / frame.get_width()), Image.INTERPOLATE_LANCZOS)
		frame.save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
