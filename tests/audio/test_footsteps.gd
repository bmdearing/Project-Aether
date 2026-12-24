extends Node
## Footsteps: every surface has sounds, every map style names its ground, and
## walking a real map steps in stride on the right surface.
## Run: Godot --headless --path . res://tests/audio/test_footsteps.tscn --quit-after 6000

var _checks := 0
var _failures := 0

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _run() -> void:
	for s in GroundSurface.SURFACES + ([&"splash"] as Array[StringName]):
		_check(Footsteps.pool(s).size() >= 4, "%s has sounds (%d)" % [s, Footsteps.pool(s).size()])
	for id in MapTileset.all_ids():
		_check(GroundSurface.STYLES.has(id), "%s names its ground" % id)
		for s: StringName in GroundSurface.STYLES.get(id, []):
			_check(GroundSurface.SURFACES.has(s), "%s's %s is a surface" % [id, s])
	var grate := StaticBody3D.new()
	grate.set_meta(&"surface", &"metal")
	var part := Node3D.new()
	grate.add_child(part)
	_check(GroundSurface.of_node(part) == &"metal", "a part takes its body's surface")
	grate.free()
	await _walk()
	print("footstep tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _walk() -> void:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(shape)
	add_child(floor_body)
	var player := (load("res://entities/player/Player.tscn") as PackedScene).instantiate() as Player
	add_child(player)
	player.global_position = Vector3(0, 0.1, 0)
	for motion: bool in [true, false]:
		GameState.camera_motion = motion
		for speed: Array in [["walk", ""], ["sprint", "sprint"], ["crouch", "crouch"]]:
			for s: StringName in [&"wood", &"snow"]:
				floor_body.set_meta(&"surface", s)
				if speed[1] != "":
					Input.action_press(speed[1])
				Input.action_press("move_forward")
				for i in 45:
					await get_tree().physics_frame  # past the dash or slide
				var steps := 0
				var last := player.footsteps._since
				for i in 120:
					await get_tree().physics_frame
					if player.footsteps._since < last:
						steps += 1
					last = player.footsteps._since
				Input.action_release("move_forward")
				if speed[1] != "":
					Input.action_release(speed[1])
				for i in 30:
					await get_tree().physics_frame
				_check(player.footsteps.surface == s, "%s on %s sounds like %s" % [speed[0], s, player.footsteps.surface])
				var want: Vector2i = {"walk": Vector2i(3, 5), "sprint": Vector2i(5, 7), "crouch": Vector2i(2, 3)}[speed[0]]
				_check(steps >= want.x and steps <= want.y, "%s takes %d steps in two seconds (camera motion %s)" % [speed[0], steps, motion])
	player.footsteps.surface = &""
	for i in 60:
		await get_tree().physics_frame
	_check(player.footsteps.surface == &"", "standing still is silent")
	player.global_position.y = 4.0
	for i in 90:
		await get_tree().physics_frame
	_check(player.footsteps.surface == &"snow", "landing sounds")
	var feet := player.footsteps
	for first: StringName in [&"water", &"splash"]:
		var second := &"water" if first == &"splash" else &"splash"
		feet._since = 1.0
		feet.play(first, -7.0)
		var next_voice := feet._next
		_check(feet._last in Footsteps.pool(first), "entry plays %s" % first)
		feet.play(second, -7.0)
		_check(feet._next == next_voice, "entry suppresses duplicate %s" % second)
		feet._since = Footsteps.MIN_GAP
		feet.play(second, -7.0)
		_check(feet._next != next_voice, "next %s is audible" % second)
