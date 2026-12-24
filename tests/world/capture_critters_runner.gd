extends Node
## Pictures of the critters in the open world, standing and on the move.
## Run windowed: Godot --path . res://tests/world/capture_critters.tscn --resolution 1280x720 -- <folder> [kind ...]

var _w: CampaignWorld
var _cam: Camera3D

func _ready() -> void:
	_run.call_deferred()

func _process(_delta: float) -> void:
	if Time.get_ticks_msec() > 90000:
		get_tree().quit(1)

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _snap(path: String) -> void:
	for layer in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path.get_file())

## Looks at the middle of a group from its side.
func _frame(list: Array, dist: float) -> void:
	var mid := Vector3.ZERO
	for c: Critter in list:
		mid += c.middle() / list.size()
	var eye := mid + Vector3(0.75, 0.0, 0.65).normalized() * dist
	eye.y = maxf(_w.critters._ground(eye) + 0.12, mid.y + dist * 0.22)
	_cam.global_position = eye
	_cam.look_at(mid)

func _run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var folder: String = args.pop_front()
	GameState.reset_to_defaults()
	GameState.game_started = false
	_w = get_parent() as CampaignWorld
	await _wait(0.3)
	for part in [_w.wilds, _w.roamers, _w.meteors, _w.critters]:
		part.enabled = false
	_w.atmosphere.weather = 0
	_w.atmosphere.time_of_day = 0.4
	var start := _w.player_world_position()
	for i in range(1, 60):
		var p := Vector2(start.x, start.z) + Vector2.from_angle(i * 2.4) * 250.0 * i
		if WorldWilds.level_ground(_w.world, p, 14.0, 2.0) and _w.critters.pick(p) != "" and _w.world.style_at(Vector3(p.x, 0, p.y)).begins_with("forest_"):
			_w.stand_at(Vector3(p.x, _w.world.ground_at(p.x, p.y) + 0.2, p.y))
			break
	_w.player.visible = false
	_w.critters.set_physics_process(false)
	_cam = Camera3D.new()
	_cam.fov = 45.0
	_cam.near = 0.02
	_cam.far = 20000.0
	add_child(_cam)
	_cam.make_current()
	await _wait(1.5)
	var me := _w.player.global_position
	_w.player.set_physics_process(false)
	_w.player.remove_from_group("player")
	for kind: String in args if not args.is_empty() else WorldCritters.GROUPS.keys():
		var size := float(Critter.SPECIES[kind].h)
		var list: Array[Critter] = []
		for i in 3:
			var c := Critter.new()
			c.species = "stag" if kind == "deer" and i == 0 else kind
			c.ground = _w.critters._ground
			c.dry = func(_at: Vector3) -> bool: return true
			c.position = me + Vector3(6.0 + i * size * 1.6, 0.0, (i % 2) * size * 1.3)
			_w.add_child(c)
			c._yaw = 0.4 + i * 0.9
			c._stand()
			list.append(c)
		await _wait(1.6)
		_frame(list, 1.0 + size * 5.0)
		await _snap(folder.path_join("%s_calm.png" % kind))
		for c in list:
			c.alarm(c.global_position + Vector3(-1.0, 0.0, -0.4), false)
		await _wait(0.8)
		_frame(list, 1.5 + size * (9.0 if kind != "crow" else 14.0))
		await _snap(folder.path_join("%s_run.png" % kind))
		list[0].strike(Vector3.RIGHT)
		await _wait(1.3)
		_frame([list[0]], 1.0 + size * 4.0)
		await _snap(folder.path_join("%s_dead.png" % kind))
		for c in list:
			c.queue_free()
	get_tree().quit()
