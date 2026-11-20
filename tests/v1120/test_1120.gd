extends Node
## Headless checks for the 2026-11-20 batch: only the strongest damaging
## ailment takes hold, and the Grenade Launcher base line.
## Run: Godot --headless --path . res://tests/v1120/test_1120.tscn --quit-after 2000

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
	GameState.reset_to_defaults()
	await _test_strongest_ailment()
	_test_launcher()
	print("2026-11-20 tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _test_strongest_ailment() -> void:
	var enemy := EnemyRoster.create_unit("unchartered_cutthroat")
	add_child(enemy)
	await get_tree().physics_frame
	var fx := enemy.status_effects
	for id in ["bleed", "ignite", "aetherburn"]:
		var field := "_%s_dps" % id
		fx.apply_effect(id, null, 100.0)
		var strong: float = fx.get(field)
		var left := fx.remaining(id)
		fx.apply_effect(id, null, 20.0)
		_check(is_equal_approx(fx.get(field), strong), "a weaker %s doesn't replace the stronger one" % id)
		_check(fx.remaining(id) <= left, "a weaker %s doesn't refresh the duration" % id)
		fx.apply_effect(id, null, 300.0)
		_check(fx.get(field) > strong * 2.5, "a stronger %s takes over" % id)
		fx.remove_effect(id)
		fx.apply_effect(id, null, 20.0)
		_check(fx.has_effect(id), "%s lands when nothing is running" % id)
	enemy.queue_free()

func _test_launcher() -> void:
	var w := load("res://data/weapons/instances/gen_grenade_launcher_heavy_launcher.tres") as Weapon
	_check(w != null and w.weapon_type == PlayerRangedAttack.LAUNCHER, "the launcher base loads")
	if w == null:
		return
	_check(w.get_damage_type() == Constants.DamageType.EXPLOSIVE, "launchers deal Explosive damage")
	_check(w.get_item_type() == &"grenade_launcher", "item type grenade_launcher")
	_check(GridInventory.footprint_of(w) == Vector2i(2, 3), "a crossbow-sized footprint")
	_check(Weapon.RANGED_PROFILES.has(w.weapon_type) and Weapon.RANGED_DAMAGE_SCALE.has(w.weapon_type), "ranged profile and damage scale")
	_check(w.affixes.any(func(a: ItemAffix) -> bool: return a.is_implicit and a.stat_key == "increased_explosive_damage"), "Explosive damage implicit")
	var round_model := WeaponModelLibrary.build_launcher_round(Color.ORANGE)
	_check(round_model.get_child_count() > 0, "the launcher round has a model")
	round_model.free()
	_check(not Residue.is_free(), "headless runs always pay for crafts")
