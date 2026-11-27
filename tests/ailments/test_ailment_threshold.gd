extends Node
## Ailment Threshold, Rake's Bleed tear, Mage Armor and corpses.
## Run: Godot --headless --path . res://tests/ailments/test_ailment_threshold.tscn --quit-after 3000

var _checks := 0
var _failures := 0
var _finished := 0
const TEST_COUNT := 5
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
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	_arena.add_child(body)
	_player = load("res://entities/player/Player.tscn").instantiate()
	_arena.add_child(_player)
	_player.global_position = Vector3(0, 0, 20)
	await _frames(3)
	_player.set_physics_process(false)
	await _test_threshold()
	await _test_player_defences()
	await _test_rake()
	await _test_mage_armor()
	await _test_corpse()
	_check(_finished == TEST_COUNT, "every test ran to the end (%d/%d)" % [_finished, TEST_COUNT])
	print("ailment threshold tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _dummy(pos: Vector3, life: float) -> Enemy:
	var e := EnemyRoster.create_unit("unchartered_brigand")
	_arena.add_child(e)
	e.global_position = pos
	e.move_speed = 0.0
	e.health.max_health = life
	e.health.current_health = life
	var melee := e.get_node_or_null("MeleeAttack")
	if melee:
		melee.set_physics_process(false)
	return e

func _test_threshold() -> void:
	var e := _dummy(Vector3(0, 0, 0), 1000.0)
	await _frames(2)
	var s := e.status_effects
	var threshold := s.ailment_threshold("shock")
	_check(threshold > 0.0, "an enemy has an Ailment Threshold")
	_check(not s.try_apply("shock", _player, threshold * 0.4, 1.0), "a small hit builds up but doesn't Shock")
	_check(not s.has_effect("shock"), "no Shock yet")
	_check(s.try_apply("shock", _player, threshold * 0.7, 1.0), "enough built-up damage Shocks")
	_check(s.buildup_fraction("shock") == 0.0, "landing spends the build-up")
	_check(s.try_apply("bleed", _player, 1.0, 1.0), "damaging ailments skip the threshold")
	_check(s.try_apply("scorch", _player, 0.0, 1.0), "zero-damage applications skip the threshold")
	_check(s.try_apply("freeze", _player, threshold, 1.0) and s.has_effect("freeze"), "Freeze can be applied directly")
	e.queue_free()
	_finished += 1

func _test_player_defences() -> void:
	var s := _player.status_effects
	var sheet := _player.stat_sheet
	sheet.misc_bonus["unaffected_shock"] = 1.0
	s.apply_effect("shock", null, 1.0e6)
	_check(not s.has_effect("shock"), "Unaffected by Shock stops it")
	sheet.misc_bonus.erase("unaffected_shock")
	s.apply_effect("chill", null, 1.0)
	_check(not s.has_effect("chill"), "a tiny enemy hit doesn't get past the player's threshold")
	s.apply_effect("shock", null, s.ailment_threshold() * 1.1)
	_check(s.has_effect("shock"), "a big enemy hit does")
	sheet.misc_bonus["reduced_elemental_ailment_effect"] = 50.0
	s.remove_effect("shock")
	s.apply_effect("shock", null, s.ailment_threshold() * 1.1)
	_check(absf(s.get_magnitude("shock") - 0.5) < 0.01, "reduced Elemental Ailment effect halves Shock")
	sheet.misc_bonus.erase("reduced_elemental_ailment_effect")
	s.clear_all_effects()
	_finished += 1

func _test_rake() -> void:
	var e := _dummy(_player.global_position + Vector3(0, 0, -2), 1.0e6)
	await _frames(2)
	e.status_effects.apply_effect("bleed", null, 1000.0)
	_check(e.status_effects.has_effect("bleed"), "the dummy Bleeds")
	var torn := e.status_effects.tear_bleed()
	_check(torn > 900.0 and not e.status_effects.has_effect("bleed"), "tearing a Bleed returns its whole damage and ends it (%s)" % torn)
	_check(absf(PlayerAbilityCast.rake_bleed_share(load("res://data/abilities/instances/rake.tres")) - 1.2) < 0.001, "Rake bursts for 120%")
	e.queue_free()
	_finished += 1

func _test_mage_armor() -> void:
	var cast := _player.ability_cast
	_player.mana.current_mana = _player.mana.max_mana
	_check(is_equal_approx(cast.mage_armor_absorb(100.0), 100.0), "off: Mage Armor takes nothing")
	GameState.toggled_spells.append("mage_armor")
	var ability := load("res://data/abilities/instances/mage_armor.tres") as Ability
	_player.ability_loadout.equip(ability, 0)
	var before := _player.mana.current_mana
	var left := cast.mage_armor_absorb(100.0)
	_check(left < 100.0 and left > 50.0, "on: part of the hit is taken off (%s left)" % left)
	_check(is_equal_approx(before - _player.mana.current_mana, 100.0 - left), "Mana pays 1:1 for what it took")
	GameState.toggled_spells.erase("mage_armor")
	_finished += 1

func _test_corpse() -> void:
	var e := _dummy(_player.global_position + Vector3(0, 0, -4), 50.0)
	await _frames(2)
	e.take_damage(1000.0, Constants.DamageType.FIRE)
	_check(e.last_damage_type == Constants.DamageType.FIRE, "the killing blow's type is kept")
	for i in 240:
		await get_tree().physics_frame
		if Corpses.all().has(e):
			break
	_check(Corpses.all().has(e), "a dead enemy lies as a corpse after its death clip")
	_check(not e.is_in_group("enemy"), "a corpse isn't an enemy")
	_finished += 1
