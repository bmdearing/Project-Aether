extends Node
## Headless checks for the Campaign world: data loads, the player lands on the
## ground, warping and the floating origin keep you on the ground.

var _fails := 0

func _ready() -> void:
	call_deferred("_run")

func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1

func _run() -> void:
	GameState.game_started = false
	var w := get_parent() as CampaignWorld
	for i in 30:
		await get_tree().physics_frame
	_check(w.world != null, "world data loaded")
	var p := w.player
	var a := w.player_world_position()
	var g := w.world.ground_at(a.x, a.z)
	print("start ", a, " ground ", g, " player y ", p.global_position.y, " on floor ", p.is_on_floor())
	_check(absf(p.global_position.y - g) < 1.5, "player stands on the ground at the start")
	var t0 := Time.get_ticks_msec()
	w.collision.build_now(p.global_position)
	print("collision patch ms ", Time.get_ticks_msec() - t0)
	# Warp to the far east side, then push past the recentre distance.
	w.warp_to_pixel(Vector2(3200, 900))
	for i in 90:
		await get_tree().physics_frame
	a = w.player_world_position()
	g = w.world.ground_at(a.x, a.z)
	print("after warp ", a, " offset ", w.offset, " ground ", g, " y ", p.global_position.y)
	_check(absf(p.global_position.y - g) < 1.5, "player on the ground after warp")
	var target := w._walkable_near(w.player_world_position() + Vector3(1600.0, 0.0, 0.0))
	var before := w.player_world_position()
	p.global_position += Vector3(target.x - before.x, 0.0, target.z - before.z)
	p.global_position.y = w.world.ground_at(target.x, target.z) + 0.5
	for i in 20:
		await get_tree().physics_frame
	a = w.player_world_position()
	print("after shift ", a, " local ", p.global_position, " offset ", w.offset)
	_check(absf(p.global_position.x) < 1100.0 and absf(p.global_position.z) < 1100.0, "floating origin moved")
	_check(Vector2(a.x - target.x, a.z - target.z).length() < 30.0, "world position kept across the shift")
	_check(absf(p.global_position.y - w.world.ground_at(a.x, a.z)) < 1.5, "on the ground after the shift")
	print("DONE fails=", _fails)
	get_tree().quit()
