extends Node
## The dragon fight (Dragon.gd): heart, breath and choking it, tail, bite,
## buffet, pounce, shots at the neck, phases, and every dragon left to fight.
## Run: Godot --headless --path . res://tests/dragon/test_dragon.tscn --quit-after 60000
## Pass "parts" and dragon ids after "--" to run some of it.
## Exits 0 when every check passes. Never writes the save file.

var _checks := 0
var _failures := 0
var _player: Player

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(300, 1, 300)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	add_child(body)
	_player = load("res://entities/player/Player.tscn").instantiate()
	add_child(_player)
	_player.global_position = Vector3(0, 0.1, 60)
	await _frames(10)
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or only.has("parts"):
		await _test_bodies()
		await _test_approach()
		await _test_heart_and_shots()
		await _test_breath()
		await _test_close_attacks()
	await _test_left_to_fight(only)
	print("dragon tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _dragon(id: String, quiet := true) -> Dragon:
	var d := EnemyRoster.create_unit(id) as Dragon
	add_child(d)
	d.global_position = Vector3(0, 0.05, 0)
	d.evasion_value = 0.0
	d._greeted = quiet
	if quiet:
		d.boss_brain.set_process(false)
		d.boss_brain.abilities.clear()
		d.boss_brain.range_answers.clear()
		(d.get_node("MeleeAttack") as Node).set_physics_process(false)
		d.move_speed = 0.0
	return d

func _heal() -> void:
	_player._impulse = Vector3.ZERO
	_player.velocity = Vector3.ZERO
	_player.health.max_health = 1.0e7
	_player.health.current_health = 1.0e7
	_player.ward.current_ward = 0.0
	_player.status_effects.clear_all_effects()

func _lost() -> float:
	return _player.health.max_health - _player.health.current_health

func _place(at: Vector3) -> void:
	_heal()
	_player.global_position = at + Vector3.UP * 0.05
	await _frames(3)

func _away(d: Node) -> void:
	d.queue_free()
	await _frames(2)

func _test_approach() -> void:
	var goal := Vector3(0, 0, 20)
	await _place(goal)
	var d := _dragon("adult_dragon")
	await _frames(5)
	d.move_speed = 6.5
	d._lead = Vector3.RIGHT * 8.0
	var right := d._approach_point(goal, 20.0, false)
	d._lead = Vector3.LEFT * 8.0
	var left := d._approach_point(goal, 20.0, false)
	_check(right.x > 2.0 and left.x < -2.0, "cuts across a strafe in either direction")
	_check(d._approach_point(goal, d.stop_distance, false) == goal, "straightens in bite range")
	_check(d._approach_point(goal, 20.0, true) == goal, "returns home without flanking")
	_check(d._pose._neck.count(-1) == 0 and d._pose._tail.count(-1) == 0, "pose chains resolve")
	await _away(d)

func _test_bodies() -> void:
	for id: String in Dragon.KINDS:
		var d := _dragon(id)
		await _frames(4)
		var heart := d.heart_position() - d.global_position
		_check(d.parts.size() == Dragon.PARTS.size() and d._heart != null, "%s has its parts and a heart" % id)
		_check(heart.dot(d.facing()) > 0.5 and heart.y > 1.0, "%s wears its heart in front (%s)" % [id, heart])
		_check(d.head_direction().dot(d.facing()) > 0.6 and (d.mouth() - d.global_position).dot(d.facing()) > heart.dot(d.facing()), "%s looks where it faces" % id)
		_check(d.rank == Constants.EnemyRank.BOSS and d.boss_brain != null and d.kind == Dragon.KINDS[id], "%s fights as a boss" % id)
		print("  %-14s life %d  heart %.1f m up, %.1f ahead  breath %.0f m  tail %.0f m" % [id, d.health.max_health, heart.y, heart.dot(d.facing()), d.breath_length(), d.tail_reach()])
		await _away(d)

func _shot(from: Vector3, at: Vector3, hitscan: bool) -> void:
	var p := load("res://entities/projectile/Projectile.tscn").instantiate() as Projectile
	p.source = _player
	p.damage_amount = 100.0
	p.crit_multiplier = 1.5
	if hitscan:
		p.hitscan_range = 80.0
		p.hitscan_origin = from
	add_child(p)
	p.global_transform = Transform3D(Basis.looking_at((at - from).normalized(), Vector3.UP), from)
	await _frames(2 if hitscan else 60)

func _test_heart_and_shots() -> void:
	var d := _dragon("adult_dragon")
	d._model_root.rotation.y = 0.0
	d.armor_value = 0.0
	d.resistance = 0.0
	await _place(Vector3(0, 0, 14))
	d.set_physics_process(false)
	var eye := Vector3(0, 1.6, 14)
	var heart := d.heart_position()
	_check(d.heart_aimed(eye, heart - eye) and not d.heart_aimed(eye, Vector3(0, 0.0, -1)), "the heart can be aimed at")
	_check(not d.heart_aimed(Vector3(0, 1.6, -14), heart - Vector3(0, 1.6, -14)), "not through its back")
	var full := d.health.current_health
	await _shot(eye, heart, true)
	var on_heart := full - d.health.current_health
	d.health.current_health = full
	var leg := d.parts[6].ends()
	await _shot(eye, (leg[0] + leg[1]) * 0.5, true)
	var on_leg := full - d.health.current_health
	_check(on_leg > 0.0 and on_heart > on_leg * 1.8, "a shot at the heart hurts far more than one at the leg (%.0f, %.0f)" % [on_heart, on_leg])
	d.health.current_health = full
	var side := Vector3(16, 3, d.parts[1].global_position.z)
	await _shot(side, d.parts[1].global_position, true)
	_check(d.health.current_health < full, "a shot from the side finds the neck")
	d.health.current_health = full
	await _shot(eye, heart, false)
	_check(d.health.current_health < full, "so does a flying shot at the heart")
	var tail := d.parts[5].ends()[0]
	_check(Vector2(tail.x - d.melee_mark(tail + Vector3(0.8, 1, 0)).point.x, tail.z - d.melee_mark(tail + Vector3(0.8, 1, 0)).point.z).length() < 1.5, "a blade can reach the tail")
	await _away(d)

func _cast(d: Dragon, id: String) -> void:
	for fields: Dictionary in d.abilities() + d.range_answers():
		if fields.id == id:
			d.boss_brain.cast(BossAbility.make(fields))

func _test_breath() -> void:
	var d := _dragon("young_dragon")
	await _place(Vector3(0, 0, 11))
	d._model_root.rotation.y = 0.0
	await _frames(2)
	_cast(d, "breath")
	await _frames(40)
	_check(_lost() == 0.0 and d.flare > 0.5, "drawing in, the heart flares and nothing burns yet")
	var low := 1.0
	var swept := Vector2(0, 0)
	while d.boss_brain.casting:
		await _frames(1)
		var head := rad_to_deg(d.facing().signed_angle_to(Enemy._flat(d.head_direction()).normalized(), Vector3.UP))
		swept = Vector2(minf(swept.x, head), maxf(swept.y, head))
	print("  breath took %.0f, head swept %.0f to %.0f deg" % [_lost(), swept.x, swept.y])
	_check(_lost() > 0.0, "the breath burns who stands before it")
	_check(swept.x < -15.0 and swept.y > 15.0 and swept.x > -Dragon.BREATH_SWEEP_DEG and swept.y < Dragon.BREATH_SWEEP_DEG, "its head sweeps inside the marked cone")
	_check(low > 0.0 and not d.status_effects.is_stunned(), "unhurt, it finishes")
	await _frames(20)
	await _place(d.facing() * (d.body_radius + 0.6))
	_cast(d, "breath")
	while d.boss_brain.casting:
		await _frames(1)
	_check(_lost() == 0.0, "under its neck is safe (lost %.0f)" % _lost())
	await _place(d.facing() * 11.0)
	_cast(d, "breath")
	await _frames(20)
	var eye := _player.global_position + Vector3.UP * 1.6
	var toward := d.heart_position() - eye
	_check(d.weak_spot_multiplier(d.heart_position(), eye, toward) == Dragon.HEART_FLARED, "a flaring heart takes more")
	d.take_damage(d.health.max_health * 0.2, Constants.DamageType.KINETIC, false, false, false, true)
	await _frames(6)
	_check(d.status_effects.is_stunned() and not d.boss_brain.casting and _lost() == 0.0, "hurt there, it chokes and goes down")
	await _away(d)

func _test_close_attacks() -> void:
	var d := _dragon("adult_dragon")
	await _place(Vector3(0, 0, -7))
	d.set_physics_process(false)
	d._model_root.rotation.y = 0.0
	var a := BossAbility.make({"id": "tail"})
	_check(d.can_use_ability(a) and not d.can_use_ability(BossAbility.make({"id": "breath"})) and not d.swing_reaches(_player.global_position), "behind it: the tail, not the breath or the bite")
	_cast(d, "tail")
	while d.boss_brain.casting:
		await _frames(1)
	_check(_lost() > 0.0, "the tail hits who stands behind")
	await _place(Vector3(0, 0, -7))
	_cast(d, "tail")
	var hit_at := d._clip_length("TailSwipe") * 1.25 * Dragon.TAIL_HIT
	await get_tree().create_timer(hit_at - 0.25).timeout
	_player.velocity.y = 7.0
	while d.boss_brain.casting:
		await _frames(1)
	_check(_lost() == 0.0, "and misses who jumps")
	await _place(Vector3(4, 0, 0))
	_cast(d, "buffet")
	while d.boss_brain.casting:
		await _frames(1)
	_check(_lost() > 0.0 and Vector2(_player.global_position.x, _player.global_position.z).length() > 7.0, "the wings throw you back (%.1f m)" % Vector2(_player.global_position.x, _player.global_position.z).length())
	await _place(Vector3(0, 0, 20))
	d.set_physics_process(true)
	_cast(d, "pounce")
	var gathered := false
	var tucked := false
	var absorbed := false
	while d.boss_brain.casting:
		await _frames(1)
		gathered = gathered or (not tucked and d._pose._load > 0.8)
		tucked = tucked or (d.global_position.y > 3.0 and d._pose._lift > 0.9)
		absorbed = absorbed or (tucked and d._pose._load > 0.8)
	_check(gathered and tucked and absorbed and d._pose._load == 0.0, "pounce gathers, tucks, absorbs impact and settles")
	_check(_lost() > 0.0 and d.global_position.distance_to(Vector3(0, 0, 20)) < 6.0 and d.global_position.y < 1.0, "it pounces onto you (%s)" % d.global_position)
	await _away(d)

## Every dragon against a player who circles it, at four times speed.
func _test_left_to_fight(only: PackedStringArray) -> void:
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	for id: String in Dragon.KINDS:
		if not only.is_empty() and not only.has(id):
			continue
		var d := _dragon(id, false)
		await _place(Vector3(0, 0, 16))
		d.mark_in_combat()
		var used := {}
		var phases := [1]
		d.boss_brain.phase_changed.connect(func(p: int) -> void: phases.append(p))
		var t := 0.0
		var was := false
		while t < 60.0:
			await get_tree().physics_frame
			var dt := get_physics_process_delta_time()
			t += dt
			if fmod(t, 6.0) < dt:
				var out := 7.0 if fmod(t, 24.0) < 12.0 else 18.0
				_player.global_position = d.global_position + Vector3(sin(t * 0.4), 0.02, cos(t * 0.4)) * out
				d.health.current_health = maxf(d.health.current_health - d.health.max_health * 0.09, 1.0)
			if d.boss_brain.casting != was:
				was = d.boss_brain.casting
			for key: String in d.boss_brain._cooldowns:
				used[key] = true
		print("  %-14s hurt %.0f  phases %s  used %s" % [id, _lost(), phases, used.keys()])
		_check(d._greeted and phases.size() == d.kind.phases.size() + 1, "%s roars and changes phase" % id)
		_check(used.size() >= 4 and _lost() > 0.0 and absf(d.global_position.y) < 1.0, "%s fights with its whole body" % id)
		d._pose.fly(0.5)
		d.health.apply_damage(1.0e12)
		_check(not d._pose.active, "%s releases the pose on death" % id)
		await _frames(4)
		_check(not d.is_in_group("enemy"), "%s dies" % id)
		await _away(d)
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
