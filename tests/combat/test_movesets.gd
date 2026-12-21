extends Node
## Moveset framework (Melee_Moveset_Overhaul.md step 2): mouse direction ->
## moveset row, the row's swing and shape, wall glances, guards from the moveset.
## Run: Godot --headless --path . res://tests/combat/test_movesets.tscn --quit-after 20000

var _checks := 0
var _failures := 0
var _arena: Node3D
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
	_arena = Node3D.new()
	add_child(_arena)
	_arena.add_child(_box(Vector3(80, 1, 80), Vector3(0, -0.5, 0)))
	_player = load("res://entities/player/Player.tscn").instantiate()
	_arena.add_child(_player)
	await _frames(3)
	for e in get_tree().get_nodes_in_group("enemy"):
		e.remove_from_group("enemy")
		e.queue_free()
	await _frames(2)
	_test_classify()
	await _test_rows()
	await _test_glance()
	await _test_flow()
	await _test_pirouette()
	_test_guards()
	print("moveset tests: %d checks, %d failures" % [_checks, _failures])
	print("MOVESET_TEST_DONE")
	get_tree().quit(1 if _failures > 0 else 0)

func _box(size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	return body

func _equip(weapon_type: String) -> void:
	var w := Weapon.new()
	w.weapon_type = weapon_type
	w.base_damage_min = 20.0
	w.base_damage_max = 20.0
	w.equip_slot = Constants.EquipmentSlot.PRIMARY_WEAPON
	_player.equipment.primary_weapon = w

func _test_classify() -> void:
	var D := AttackDirection.Dir
	_check(AttackDirection.classify(Vector2(2, -3)) == D.NEUTRAL, "small movement is neutral")
	_check(AttackDirection.classify(Vector2(5, -40)) == D.OVERHEAD, "mouse up = overhead")
	_check(AttackDirection.classify(Vector2(5, 40)) == D.RISING, "mouse down = rising")
	_check(AttackDirection.classify(Vector2(40, 5)) == D.FROM_LEFT, "mouse right = cut from the left")
	_check(AttackDirection.classify(Vector2(-40, 5)) == D.FROM_RIGHT, "mouse left = cut from the right")

## Swings in `motion`'s direction; returns the move the swing picked.
func _swing(motion: Vector2) -> MeleeMove:
	var melee := _player.melee_attack
	melee.direction.add_motion(motion)
	melee.direction.note_press()
	melee.try_light_jab()
	var move := melee.current_move()
	var guard := 0
	while not melee.is_idle() and guard < 240:
		await get_tree().physics_frame
		guard += 1
	await _frames(int(PlayerMeleeAttack.COMBO_WINDOW * 60.0) + 4)
	return move

func _test_rows() -> void:
	var D := AttackDirection.Dir
	for t in ["Shortsword", "Greatsword", "Rapier", "Mace", "Spear", "Halberd", "Gauntlet", "Whip"]:
		_equip(t)
		await _frames(2)
		var set := _player.weapon_stance.moveset_for(_player.equipment.primary_weapon)
		_check(set != null and not set.moves.is_empty(), t + " has a moveset")
		for pair in [[Vector2.ZERO, D.NEUTRAL], [Vector2(0, -60), D.OVERHEAD], [Vector2(0, 60), D.RISING], [Vector2(60, 0), D.FROM_LEFT], [Vector2(-60, 0), D.FROM_RIGHT]]:
			var expected := set.move_for(pair[1])
			var got := await _swing(pair[0])
			_check(got == expected, "%s %s picked %s" % [t, D.keys()[pair[1]], got.move_name if got else "none"])
	_equip("Shortsword")
	var thrust := _player.weapon_stance.moveset_for(_player.equipment.primary_weapon).move_for(D.NEUTRAL)
	var base: Dictionary = PlayerMeleeAttack.SWING_SHAPES[&"slash"] if PlayerMeleeAttack.SWING_SHAPES.has(&"slash") else {}
	if not base.is_empty():
		var shaped := thrust.shaped(base)
		_check(float(shaped["reach"]) > float(base["reach"]), "thrust reaches further")
		_check(float(shaped["half_angle"]) <= 15.0, "thrust is narrow")

func _test_glance() -> void:
	_equip("Shortsword")
	await _frames(2)
	_player.global_position = Vector3.ZERO
	_player.rotation = Vector3.ZERO
	_player.velocity = Vector3.ZERO
	await _frames(2)
	# Wall to the player's left: a cut from the left glances, from the right doesn't.
	var wall := _box(Vector3(0.2, 3, 4), Vector3(-0.9, 1.5, -0.5))
	_arena.add_child(wall)
	await _frames(2)
	var melee := _player.melee_attack
	melee.direction.add_motion(Vector2(60, 0))
	melee.direction.note_press()
	melee.try_light_jab()
	var frames := 0
	while not melee.is_idle() and frames < 240:
		await get_tree().physics_frame
		frames += 1
	var glance_frames := frames
	await _frames(40)
	melee.direction.add_motion(Vector2(-60, 0))
	melee.direction.note_press()
	melee.try_light_jab()
	frames = 0
	while not melee.is_idle() and frames < 240:
		await get_tree().physics_frame
		frames += 1
	_check(glance_frames < frames, "cut into a wall glances (%d frames vs %d clear)" % [glance_frames, frames])
	wall.queue_free()
	await _frames(40)

func _test_guards() -> void:
	_equip("Katana")
	var w := _player.equipment.primary_weapon
	var set := _player.weapon_stance.moveset_for(w)
	_check(set.guards.size() >= 1, "Katana has a guard")
	_player.weapon_stance.set_stance_page(WeaponStance.StancePage.A)
	_check(_player.weapon_stance.get_ready_behavior() == set.guard(0), "page A = first guard")
	if set.guards.size() > 1:
		_player.weapon_stance.set_stance_page(WeaponStance.StancePage.B)
		_check(_player.weapon_stance.get_ready_behavior() == set.guard(1), "page B = second guard")
	_player.weapon_stance.set_stance_page(WeaponStance.StancePage.A)

## Queues the next swing in `motion`'s direction during the current one's recovery.
func _chain(motion: Vector2) -> void:
	var melee := _player.melee_attack
	var frames := 0
	while melee.current_move() != null and frames < 240 and melee._state != PlayerMeleeAttack.State.RECOVERY:
		await get_tree().physics_frame
		frames += 1
	melee.direction.add_motion(motion)
	melee.direction.note_press()
	melee.try_light_jab()

func _wait_idle() -> void:
	var frames := 0
	while not _player.melee_attack.is_idle() and frames < 400:
		await get_tree().physics_frame
		frames += 1

func _test_flow() -> void:
	_equip("Shortsword")
	await _frames(40)
	var melee := _player.melee_attack
	melee.direction.add_motion(Vector2(60, 0))
	melee.direction.note_press()
	melee.try_light_jab()
	_check(melee.flow_stacks() == 0, "first swing has no flow")
	await _chain(Vector2(-120, 0))
	await _frames(30)
	_check(melee.flow_stacks() == 1, "new direction chained adds flow (got %d)" % melee.flow_stacks())
	await _chain(Vector2(0, -120))
	await _frames(30)
	_check(melee.flow_stacks() == 2, "second change adds another (got %d)" % melee.flow_stacks())
	await _chain(Vector2.ZERO)
	await _wait_idle()
	await _frames(int(PlayerMeleeAttack.COMBO_WINDOW * 60.0) + 4)
	melee.direction.add_motion(Vector2(0, -120))
	melee.direction.note_press()
	melee.try_light_jab()
	_check(melee.flow_stacks() == 0, "lapsed combo drops flow")
	await _wait_idle()
	await _frames(40)

func _test_pirouette() -> void:
	_equip("Greatsword")
	var plain := _player.weapon_stance.moveset_for(_player.equipment.primary_weapon)
	_check(plain.moveset_id == &"", "an uncrafted Greatsword keeps its own moveset")
	var w := _player.equipment.primary_weapon
	w.crafted_style = &"whirling_greatsword"
	_player.equipment.primary_weapon = null
	_player.equipment.primary_weapon = w
	await _frames(40)
	var set := _player.weapon_stance.moveset_for(_player.equipment.primary_weapon)
	_check(set.moveset_id == MovesetCatalog.TWIRL and set.flow_max == MovesetCatalog.TWIRL_FLOW_MAX, "the Whirling Greatsword style gives the twirl moveset")
	_player.global_position = Vector3.ZERO
	var facing := _player.rotation.y
	var behind := EnemyRoster.create_unit("unchartered_brigand")
	_arena.add_child(behind)
	behind.global_position = _player.global_position + _player.global_transform.basis.z * 1.6
	behind.move_speed = 0.0
	behind.evasion_value = 0.0
	behind.health.max_health = 1.0e6
	behind.health.current_health = 1.0e6
	var em := behind.get_node_or_null("MeleeAttack")
	if em:
		em.set_physics_process(false)
	await _frames(3)
	var melee := _player.melee_attack
	melee.direction.add_motion(Vector2(-90, 0))
	melee.direction.note_press()
	melee.try_light_jab()
	_check(melee.current_move() != null and melee.current_move().clip == &"PIROUETTE", "side swing is a pirouette")
	var turned := 0.0
	var frames := 0
	while not melee.is_idle() and frames < 400:
		await get_tree().physics_frame
		frames += 1
		turned = maxf(turned, absf(wrapf(_player.rotation.y - facing, -PI, PI)))
	_check(turned < 0.01, "pirouette never turns the view (%.3f rad)" % turned)
	_check(behind.health.current_health < 1.0e6, "pirouette hits an enemy behind")
	behind.queue_free()
