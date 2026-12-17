extends Node
## Monster scaling checks.
## Paper (MobScalingModel): every regular monster sits inside its
## archetype's budget, and its hits to kill, Armour share and evade chance
## against an on-level player stay flat from Area Level 1 to 89.
## Live: every regular monster spawned in Depths and Tiers takes the Area
## Level, and its Life, Armour, Evasion and hit match the curves.
## Run: Godot --headless --path . res://tests/balance/test_mob_scaling.tscn --quit-after 20000

const LEVELS := [1, 20, 45, 67, 89]
## Depths (Area Level 1, 34, 67) and Tiers 1 and 21.
const FIGMENTS := [[1, 0], [12, 0], [23, 0], [0, 1], [0, 21]]
const FLAT_TOLERANCE := 0.1

var _checks := 0
var _failures := 0

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: " + what)

func _run() -> void:
	_test_budget()
	_test_flat()
	_test_curves()
	await _test_live()
	GameState.active_map = null
	print("mob scaling tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func _test_budget() -> void:
	for id in MobScalingModel.regular_ids():
		var def := MobScalingModel.definition(id)
		var lr := MobScalingModel.life_ratio(def)
		var dr := MobScalingModel.dps_ratio(def)
		var power := lr * dr
		_check(lr <= MobScalingModel.CAP + 0.05, "%s: effective Life x%.2f over the archetype cap" % [id, lr])
		_check(dr <= MobScalingModel.CAP + 0.05, "%s: damage per second x%.2f over the archetype cap" % [id, dr])
		_check(power <= MobScalingModel.POWER_MAX + 0.08, "%s: power %.2f over budget" % [id, power])
		if not MobScalingModel.FODDER.has(id):
			_check(power >= MobScalingModel.POWER_MIN - 0.08, "%s: power %.2f under budget" % [id, power])

func _test_flat() -> void:
	for id in MobScalingModel.regular_ids():
		var def := MobScalingModel.definition(id)
		var mid := MobScalingModel.hits_to_kill(def, 45)
		for level in LEVELS:
			var htk := MobScalingModel.hits_to_kill(def, level)
			_check(absf(htk / mid - 1.0) <= FLAT_TOLERANCE, "%s: hits to kill %.1f at L%d vs %.1f at L45" % [id, htk, level, mid])
			_check(absf(MobScalingModel.armour_share(def, level) - MobScalingModel.armour_share(def, 45)) <= 0.03, "%s: Armour share drifts at L%d" % [id, level])
			_check(absf(MobScalingModel.evade_chance(def, level) - MobScalingModel.evade_chance(def, 45)) <= 0.03, "%s: evade chance drifts at L%d" % [id, level])

## The curves themselves: monotonic growth, the early damage softening, and
## Tiers on top of Area Level 89.
func _test_curves() -> void:
	for level in range(1, 90):
		_check(AreaLevel.health_scale(level + 1) > AreaLevel.health_scale(level), "Life grows from L%d" % level)
		_check(AreaLevel.damage_scale(level + 1) > AreaLevel.damage_scale(level), "damage grows from L%d" % level)
	_check(is_equal_approx(AreaLevel.damage_scale(1), AreaLevel.LOW_DAMAGE_FLOOR), "level 1 hits are softened")
	var on_curve := AreaLevel.damage_scale(AreaLevel.LOW_DAMAGE_UNTIL + 1) / AreaLevel.damage_scale(AreaLevel.LOW_DAMAGE_UNTIL)
	_check(is_equal_approx(on_curve, AreaLevel.DAMAGE_GROWTH), "past the softening, damage compounds at DAMAGE_GROWTH")
	_check(AreaLevel.health_scale(89, 21) / AreaLevel.health_scale(89) > 7.0, "Tier 21 Life ramp")

func _figment(depth: int, tier: int) -> FigmentItem:
	var f := FigmentItem.new()
	f.depth = depth
	f.tier = tier
	return f

func _test_live() -> void:
	for spec in FIGMENTS:
		GameState.active_map = _figment(spec[0], spec[1])
		var level := AreaLevel.current()
		var tier := AreaLevel.current_tier()
		var life_mult := GameState.active_map.monster_life_mult()
		for id in MobScalingModel.regular_ids():
			var def := MobScalingModel.definition(id)
			var e := EnemyRoster.create_unit(id)
			e.process_mode = Node.PROCESS_MODE_DISABLED
			add_child(e)
			await get_tree().process_frame
			var where := "%s at AL%d T%d" % [id, level, tier]
			_check(e.level == level, "%s: level %d" % [where, e.level])
			var want_life := float(Constants.MOB_BASE_HEALTH[def.archetype_category]) * def.health_multiplier * AreaLevel.health_scale(level, tier) * life_mult
			var rarity := e.rarity_component.get_health_multiplier() if e.rarity_component else 1.0
			_check(absf(e.health.max_health / (want_life * rarity) - 1.0) < 0.01, "%s: Life %.0f, curve %.0f" % [where, e.health.max_health, want_life * rarity])
			_check(is_equal_approx(e.armor_value, DamageCalculator.enemy_armour_at_level(def.armor_value, level)), "%s: Armour %.0f" % [where, e.armor_value])
			_check(is_equal_approx(e.evasion_value, DamageCalculator.enemy_evasion_at_level(def.evasion_value, level)), "%s: Evasion %.0f" % [where, e.evasion_value])
			var attack: Node = e.get_node_or_null("MeleeAttack")
			if attack == null:
				attack = e.get_node_or_null("RangedAttack")
			if attack:
				var want_hit := float(Constants.MOB_BASE_DAMAGE[def.archetype_category]) * def.damage_multiplier * AreaLevel.damage_scale(level, tier)
				_check(absf(float(attack.damage_amount) / want_hit - 1.0) < 0.01, "%s: hit %.1f, curve %.1f" % [where, float(attack.damage_amount), want_hit])
			e.queue_free()
		await get_tree().process_frame
