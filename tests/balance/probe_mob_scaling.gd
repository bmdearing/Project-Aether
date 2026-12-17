extends Node
## Prints every regular monster's paper numbers (MobScalingModel): hits to
## kill, Armour and evade share, Life and DPS ratios over its archetype's
## plain unit, power, and the multipliers that fit it into the budget.
## Run: Godot --headless --path . res://tests/balance/probe_mob_scaling.tscn --quit-after 2000

func _ready() -> void:
	var level := MobScalingModel.PROBE_LEVEL
	for id in MobScalingModel.regular_ids():
		var def := MobScalingModel.definition(id)
		var fit := MobScalingModel.fitted(def)
		var flag := "" if is_equal_approx(fit[0], snappedf(def.health_multiplier, 0.05)) and is_equal_approx(fit[1], snappedf(def.damage_multiplier, 0.05)) else "  -> h%.2f d%.2f" % [fit[0], fit[1]]
		print("%-26s %-8s %s htk %5.1f arm %2.0f%% ev %2.0f%% life x%.2f dps x%.2f pow %.2f  (h%.2f d%.2f)%s" % [id, def.archetype_category, "R" if def.is_ranged else "M",
			MobScalingModel.hits_to_kill(def, level), MobScalingModel.armour_share(def, level) * 100.0, MobScalingModel.evade_chance(def, level) * 100.0,
			MobScalingModel.life_ratio(def), MobScalingModel.dps_ratio(def), MobScalingModel.power_index(def, level), def.health_multiplier, def.damage_multiplier, flag])
	print("PROBE DONE")
	get_tree().quit()
