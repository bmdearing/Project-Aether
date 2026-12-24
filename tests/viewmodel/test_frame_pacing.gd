extends Node
## Run with --fixed-fps 144 (or 30/60/120) at the default physics rate.
signal pose_ready

func _ready() -> void:
	# process_frame fires before the rig has evaluated the new physics state.
	process_priority = 100
	run.call_deferred()

func _process(_delta: float) -> void:
	pose_ready.emit()

func response(rig: PlayerArmRig, camera_sway: CameraSway, fps: int) -> Array[Vector3]:
	rig._sway_offset = Vector3.ZERO
	rig._sway_tilt = Vector3.ZERO
	rig._kick_pos = Vector3.ZERO
	rig._kick_rot = Vector3.ZERO
	rig._kick_pos_v = Vector3.ZERO
	rig._kick_rot_v = Vector3.ZERO
	camera_sway._current_rotation = Vector3.ZERO
	camera_sway._kick = Vector3.ZERO
	rig._kick(Vector3.UP * 0.03, Vector3.RIGHT * 0.05)
	camera_sway.kick(Vector3.LEFT * 0.05)
	var dt := 1.0 / fps
	for i in int(fps / 6.0):
		rig._mouse_delta = Vector2(480, -240) * dt
		camera_sway._mouse_delta = rig._mouse_delta
		rig._update_sway(dt, true)
		camera_sway._process(dt)
	return [rig._sway_offset, rig._sway_tilt, rig._kick_pos, rig._kick_rot, camera_sway._current_rotation, camera_sway._kick]

func run() -> void:
	GameState.reset_to_defaults()
	var arena := preload("res://tests/combat/GuardedPractice.tscn").instantiate()
	add_child(arena)
	var player: Player = arena.get_node("Player")
	var rig := player.arm_rig
	var view := rig._guarded
	for i in 32:
		await get_tree().physics_frame
	player.weapon_stance._enter_stance()
	for i in 24:
		await get_tree().physics_frame
	player.melee_attack.try_stance_attack()
	var last := &""
	var time := -1.0
	var stalls := 0
	var samples := 0
	var clips := 0
	var backwards := 0
	for i in 4000:
		await pose_ready
		if view.strike == &"":
			if clips > 0:
				break
			continue
		if last != view.strike:
			last = view.strike
			clips += 1
			time = -1.0
			if last != &"sweep":
				player.melee_attack.try_stance_attack()
		var now := view.animation.current_animation_position
		if time >= 0.0:
			samples += 1
			if now == time:
				stalls += 1
				print("Stall ", last, " at ", now, " phase ", player.melee_attack._state, " remaining ", player.melee_attack._timer, " fraction ", Engine.get_physics_interpolation_fraction())
			if now < time:
				backwards += 1
		time = now
	print("Combo clips=", clips, " repeated samples=", stalls, "/", samples, " backwards=", backwards)
	var failed := clips != 3 or stalls > 0 or backwards > 0
	var home := player.camera.position
	player.melee_attack._camera_impact(player.camera, Vector3.UP * 0.03)
	await get_tree().create_timer(0.05).timeout
	player.melee_attack._camera_impact(player.camera, Vector3.LEFT * 0.03)
	await get_tree().create_timer(0.25).timeout
	if not player.camera.position.is_equal_approx(home):
		print("FAIL overlapping impacts changed camera origin")
		failed = true
	var sway := player.camera.get_node("CameraSway") as CameraSway
	GameState.camera_motion = true
	var baseline := response(rig, sway, 60)
	for fps in [30, 120, 144]:
		var actual := response(rig, sway, fps)
		for i in baseline.size():
			if actual[i].distance_to(baseline[i]) > 0.00001:
				print("FAIL response ", i, " at ", fps, " fps")
				failed = true
	print("Frame pacing passed: ", not failed)
	arena.queue_free()
	await get_tree().process_frame
	get_tree().quit(int(failed))
