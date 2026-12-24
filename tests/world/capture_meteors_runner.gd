extends Node
## Pictures of a falling star at night, as the player sees it: coming down,
## striking, its Starborn, and a portrait of the demon by the crater.
## Run windowed: Godot --path . res://tests/world/capture_meteors.tscn --resolution 1920x1080 -- <folder> [shot ...]
## Shots: fall, strike, crater, fight, breath, leap, portrait.

var _w: CampaignWorld
var _cam: Camera3D
var _args: Array

func _ready() -> void:
	_run.call_deferred()

func _process(_delta: float) -> void:
	if _w and _w.player:
		_w.player.health.max_health = 1.0e9
		_w.player.health.current_health = 1.0e9
	if Time.get_ticks_msec() > 100000:
		get_tree().quit(1)

func _wants(shot: String) -> bool:
	return _args.is_empty() or _args.has(shot)

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _snap(folder: String, shot: String) -> void:
	for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join("meteor_%s.png" % shot))
	print("saved ", shot)

func _look(from: Vector3, at: Vector3, fov: float) -> void:
	_cam.fov = fov
	_cam.global_position = from
	_cam.look_at(at)
	_cam.make_current()

func _floor(p: Vector3) -> Vector3:
	return Vector3(p.x, _w.world.ground_at(p.x + _w.offset.x, p.z + _w.offset.y), p.z)

func _run() -> void:
	_args = Array(OS.get_cmdline_user_args())
	var folder: String = _args.pop_front()
	GameState.reset_to_defaults()
	GameState.game_started = false
	_w = get_parent() as CampaignWorld
	await _wait(0.3)
	_w.meteors.enabled = false
	_w.wilds.enabled = false
	_w.atmosphere.weather = 0
	_w.atmosphere.time_of_day = 0.02
	await _wait(0.3)
	var start := _w.player_world_position()
	for i in range(2, 25):
		var p := Vector2(start.x, start.z) + Vector2.from_angle(i * 2.4) * 700.0 * i
		if WorldWilds.level_ground(_w.world, p, 16.0, 2.5):
			_w.stand_at(Vector3(p.x, _w.world.ground_at(p.x, p.y) + 0.2, p.y))
			await _wait(0.3)
			if _w.meteors.find_spot() != Vector2.INF:
				break
	_w.player.visible = false
	_w.player.set_physics_process(false)
	_cam = Camera3D.new()
	_cam.far = 20000.0
	add_child(_cam)
	await _wait(2.0)
	var m := _w.meteors.call_down()
	if m == null:
		get_tree().quit(1)
		return
	var eye := _w.player.global_position + Vector3.UP * 1.7
	_look(eye, m.global_position + Vector3.UP * 9.0, 80.0)
	await _wait(1.6)
	if _wants("fall"):
		_look(eye, eye.lerp(m._head.global_position, 0.5) + Vector3.DOWN * 60.0, 80.0)
		await _snap(folder, "fall_early")
	await _wait(1.4)
	if _wants("fall"):
		_look(eye, eye.lerp(m._head.global_position, 0.5) + Vector3.DOWN * 15.0, 80.0)
		await _snap(folder, "fall")
	_look(eye, m.global_position + Vector3.UP * 3.0, 75.0)
	while m.stage == Meteor.Stage.FALLING:
		await get_tree().process_frame
	await _wait(0.15)
	if _wants("strike"):
		await _snap(folder, "strike")
	await _wait(1.2)
	if _wants("crater"):
		_look(_floor(m.global_position + (eye - m.global_position).normalized() * 9.0) + Vector3.UP * 3.0, m.global_position + Vector3.UP * 0.5, 60.0)
		await _snap(folder, "crater")
	_look(eye, m.global_position + Vector3.UP * 1.0, 70.0)
	await _wait(4.0)
	if _wants("fight"):
		await _snap(folder, "fight")
	for e in m.living():
		e.queue_free()
	m._foes.clear()
	m.set_physics_process(false)
	await _wait(0.2)
	# One demon alone, in front of the crater.
	var toward := (_w.player.global_position - m.global_position).normalized()
	var demon := EnemyRoster.create_unit("starborn_demon") as StarbornDemon
	EnemyRarityComponent.attach_normal(demon)
	_w.add_child(demon)
	demon.global_position = _floor(m.global_position + toward * 6.0) + Vector3.UP * 0.1
	demon.get_node("MeleeAttack").set_physics_process(false)
	demon.move_speed = 0.0
	demon._leap_in = 99.0
	demon._breath_in = 99.0
	_w.player.global_position = _floor(demon.global_position + toward * 7.0)
	await _wait(1.0)
	var side := toward.cross(Vector3.UP)
	var body := demon.global_position + Vector3.UP * 1.45
	if _wants("breath"):
		_look(_floor(demon.global_position + side * 9.0 + toward * 4.0) + Vector3.UP * 2.4, body + toward * 3.0, 60.0)
		demon._breathe()
		await _wait(1.9)
		await _snap(folder, "breath")
		await _wait(1.6)
	if _wants("leap"):
		_look(_floor(demon.global_position + side * 10.0 + toward * 4.0) + Vector3.UP * 2.4, body + toward * 3.0, 65.0)
		var home := demon.global_position
		demon._leap()
		await _wait(0.85)
		await _snap(folder, "leap")
		await _wait(0.5)
		await _snap(folder, "land")
		await _wait(1.0)
		demon.global_position = home
		await _wait(0.5)
	if _wants("portrait"):
		demon.set_physics_process(false)
		for node in demon.find_children("*", "", true, false):
			if node is Label3D or node is Sprite3D:
				(node as Node3D).visible = false
		demon._model_root.global_rotation.y = atan2(toward.x, toward.z) + 0.1
		_light(demon.global_position + toward * 3.0 + side * 2.5 + Vector3.UP * 3.0, Color(0.75, 0.84, 1.0), 4.0, 10.0)
		_light(demon.global_position - toward * 1.8 - side * 1.5 + Vector3.UP * 1.2, Meteor.EMBER, 3.0, 6.0)
		_look(_floor(demon.global_position + toward * 6.4 - side * 2.2) + Vector3.UP * 0.8, demon.global_position + Vector3.UP * 1.55, 31.0)
		await _wait(0.6)
		await _snap(folder, "portrait")
	get_tree().quit()

func _light(at: Vector3, color: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	add_child(l)
	l.global_position = at
