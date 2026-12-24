extends "res://tests/combat/test_combat_feel.gd"
## Hold or toggle for sprint, crouch, aim and stance (HeldActions), the aim
## sensitivities, inverted look and WindowFocus.
## Run: Godot --headless --path . res://tests/combat/test_held_actions.tscn --quit-after 20000

func _tap_action(action: String) -> void:
	Input.action_press(action)
	await _frames(3)
	Input.action_release(action)
	await _frames(3)

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	GameState.shield_on_rmb = false
	await _setup()
	var held := _player.held_actions
	var stance := _player.weapon_stance
	_equip("Longsword")
	await _frames(3)

	GameState.toggles = {}
	Input.action_press("stance")
	await _frames(3)
	_check(stance.is_active, "hold: RMB down holds the stance")
	Input.action_release("stance")
	await _frames(3)
	_check(not stance.is_active, "hold: letting go leaves it")

	GameState.toggles = {"stance": true}
	await _tap_action("stance")
	_check(stance.is_active, "toggle: a press stays in the stance")
	await _tap_action("stance")
	_check(not stance.is_active, "toggle: the next press leaves it")
	await _tap_action("stance")
	stance.cancel()
	await _frames(3)
	await _tap_action("stance")
	_check(stance.is_active, "toggle: one press returns after something else ended it")
	stance.cancel()
	await _frames(3)

	GameState.toggles = {"aim": true}
	Input.action_press("stance")
	await _frames(3)
	Input.action_release("stance")
	await _frames(3)
	_check(not stance.is_active, "the aim option leaves melee held")

	var gun := Weapon.new()
	gun.weapon_type = "Service Pistol"
	gun.is_ranged = true
	gun.equip_slot = Constants.EquipmentSlot.PRIMARY_WEAPON
	_player.equipment.primary_weapon = gun
	await _frames(3)
	await _tap_action("stance")
	_check(stance.is_aiming(), "toggle aim: a press keeps aiming")
	GameState.aim_sensitivity = 0.5
	_check(is_equal_approx(_player._aim_sensitivity(), 0.5), "aiming uses its own sensitivity")
	await _tap_action("stance")
	_check(is_equal_approx(_player._aim_sensitivity(), 1.0) and not stance.is_active, "and the hip its own")
	GameState.aim_sensitivity = 1.0

	GameState.toggles = {"crouch": true, "sprint": true}
	await _tap_action("crouch")
	_check(_player._is_crouching, "toggle crouch: stays down")
	await _tap_action("jump")
	_check(not held.held(&"crouch"), "a jump stands up")
	await _seconds_pass(1.0)
	Input.action_press("move_forward")
	await _frames(3)
	await _tap_action("sprint")
	await _seconds_pass(0.8)
	_check(held.held(&"sprint") and Vector2(_player.velocity.x, _player.velocity.z).length() > _player.move_speed * 1.1, "toggle sprint: keeps running")
	await _tap_action("crouch")
	_check(_player._is_sliding and not held.held(&"crouch"), "crouch out of a sprint slides without staying down")
	await _seconds_pass(1.5)
	_check(not _player._is_crouching, "and stands up after it")
	Input.action_release("move_forward")
	await _frames(3)
	_check(not held.held(&"sprint"), "stopping ends the sprint")
	GameState.toggles = {}

	GameState.invert_look = true
	_check(GameState.look_delta(Vector2(2, 3)) == Vector2(2, -3), "inverted look flips only up and down")
	GameState.invert_look = false

	var menu: PauseMenu = load("res://ui/pause_menu/PauseMenu.tscn").instantiate()
	add_child(menu)
	await _frames(2)
	GameState.pause_unfocused = false
	GameState.mute_unfocused = true
	WindowFocus.focus_lost()
	_check(not get_tree().paused and AudioServer.is_bus_mute(0), "mute alone")
	WindowFocus.focus_gained()
	_check(not AudioServer.is_bus_mute(0) or GameState.master_volume <= 0.0, "sound returns")
	GameState.pause_unfocused = true
	WindowFocus.focus_lost()
	_check(get_tree().paused and menu.visible, "losing the window pauses")
	menu.close()
	print("held actions tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _seconds_pass(s: float) -> void:
	await _frames(int(s * Engine.physics_ticks_per_second))
