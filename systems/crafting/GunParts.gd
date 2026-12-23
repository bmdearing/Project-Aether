extends RefCounted
class_name GunParts
## Gun building at the Engineering Bench. A gun style has part slots (body,
## barrel, grip, stock, sight); each part's material adds its normal material
## benefits (CraftResolver.parts) and also bends the gun's handling by its
## category, scaled by the material's tier. The plan's gunmaker sets a
## signature lean and trait and names the gun, and each part can roll a perk
## on better crafts.

const PARTS: Array[StringName] = [&"body", &"barrel", &"grip", &"stock", &"sight"]

## Handling fields a part or maker can scale (fraction added: -0.2 = 20% less).
## damage scales base damage; magazine, reload, spread, rate scale the
## Weapon fields (rate is fire_rate, or 1 / cycle_time for cycled guns).
const FIELDS: Array[StringName] = [&"damage", &"magazine", &"reload", &"spread", &"rate"]

## Gunmaker id -> name, signature lean (FIELDS fractions), trait affix.
const MAKERS := {
	&"ironvale": {"name": "Ironvale Foundry", "short": "Ironvale", "trait": "Heavy rounds",
		"lean": {&"damage": 0.18, &"rate": -0.12, &"magazine": -0.2},
		"affix": {"stat_key": "stagger_chance", "value": 12.0}},
	&"freehold": {"name": "Freehold Armoury", "short": "Freehold", "trait": "Service grade",
		"lean": {&"magazine": 0.4, &"reload": -0.15, &"damage": -0.08},
		"affix": {"stat_key": "reload_speed", "value": 10.0}},
	&"kestrel": {"name": "Kestrel & Vane", "short": "Kestrel", "trait": "Precision bore",
		"lean": {&"spread": -0.4, &"magazine": -0.25},
		"affix": {"stat_key": "local_flat_crit_chance", "value": 3.0}},
	&"cinderwright": {"name": "Cinderwright Works", "short": "Cinderwright", "trait": "Elemental shot",
		"lean": {&"reload": 0.15, &"damage": 0.05},
		"affix": {"stat_key": "control_ailment_chance", "value": 10.0}},
	&"hollowmere": {"name": "Hollowmere Aetherworks", "short": "Hollowmere", "trait": "Aether-fed action",
		"lean": {&"rate": 0.22, &"magazine": 0.2, &"spread": 0.25, &"damage": -0.1},
		"affix": {"stat_key": "damaging_ailment_chance", "value": 8.0}},
}
const MAKER_ORDER: Array[StringName] = [&"ironvale", &"freehold", &"kestrel", &"cinderwright", &"hollowmere"]

## Part -> material category -> FIELDS fractions at material tier 0. Each
## tier above adds PART_TIER_STEP of the base. Missing category: no handling.
const PART_EFFECTS := {
	&"body": {
		&"metal": {&"damage": 0.04},
		&"alloy": {&"damage": 0.03, &"reload": -0.04},
		&"wood": {&"reload": -0.06},
	},
	&"barrel": {
		&"metal": {&"damage": 0.05},
		&"alloy": {&"spread": -0.12, &"damage": 0.02},
	},
	&"grip": {
		&"wood": {&"reload": -0.08},
		&"leather": {&"reload": -0.06, &"rate": 0.03},
		&"fabric": {&"rate": 0.05},
		&"trophy": {&"reload": -0.05, &"damage": 0.02},
		&"stone": {&"spread": -0.06},
		&"mineral": {&"spread": -0.06},
	},
	&"stock": {
		&"wood": {&"spread": -0.15},
		&"metal": {&"spread": -0.2, &"reload": 0.05},
		&"alloy": {&"spread": -0.18},
		&"leather": {&"spread": -0.08, &"reload": -0.04},
		&"trophy": {&"spread": -0.1, &"damage": 0.02},
	},
	&"sight": {
		&"gem": {&"crit": 1.5},
		&"mineral": {&"crit": 1.0},
		&"stone": {&"crit": 0.6},
		&"metal": {&"spread": -0.08},
		&"alloy": {&"spread": -0.1},
	},
}
const PART_TIER_STEP := 0.15

## Part perks: part -> perk id -> {name, text, lean (FIELDS fractions), affix?}.
const PERKS := {
	&"body": {
		&"extended_drum": {"name": "Extended Drum", "text": "+50% magazine size", "lean": {&"magazine": 0.5}},
		&"hair_trigger": {"name": "Hair Trigger", "text": "+20% fire rate", "lean": {&"rate": 0.2}},
	},
	&"barrel": {
		&"long_bore": {"name": "Long Bore", "text": "", "lean": {}, "affix": {"stat_key": "damage_at_range", "value": 20.0}},
		&"rifled_bore": {"name": "Rifled Bore", "text": "", "lean": {&"spread": -0.25}, "affix": {"stat_key": "local_increased_crit_chance", "value": 25.0}},
		&"heavy_bore": {"name": "Heavy Bore", "text": "+15% damage", "lean": {&"damage": 0.15}},
	},
	&"grip": {
		&"quickhand": {"name": "Quickhand Grip", "text": "25% faster reload", "lean": {&"reload": -0.25}},
		&"duelists_grip": {"name": "Duelist's Grip", "text": "", "lean": {}, "affix": {"stat_key": "crit_chance_increased", "value": 20.0}},
	},
	&"stock": {
		&"braced": {"name": "Braced Stock", "text": "40% less spread", "lean": {&"spread": -0.4}},
		&"shock_stock": {"name": "Shock Stock", "text": "", "lean": {}, "affix": {"stat_key": "stagger_chance", "value": 15.0}},
	},
	&"sight": {
		&"deadeye": {"name": "Deadeye Glass", "text": "", "lean": {}, "affix": {"stat_key": "crit_damage_increased", "value": 25.0}},
		&"hunters_glass": {"name": "Hunter's Glass", "text": "", "lean": {}, "affix": {"stat_key": "local_flat_crit_chance", "value": 3.0}},
	},
}
## Chance per filled part to roll a perk, by CraftedRarity tier; at most
## MAX_PERKS per gun.
const PERK_CHANCE_BY_TIER := [0.0, 0.0, 0.08, 0.15, 0.22, 0.3, 0.38, 0.45]
const MAX_PERKS := 2

static func is_gun(style: StyleDef) -> bool:
	return style != null and not style.get_slot(&"body").is_empty()

static func maker_name(id: StringName) -> String:
	return MAKERS[id]["name"] if MAKERS.has(id) else ""

static func perk_def(id: StringName) -> Dictionary:
	for part in PERKS:
		if PERKS[part].has(id):
			return PERKS[part][id]
	return {}

static func perk_text(id: StringName) -> String:
	var def := perk_def(id)
	if def.is_empty():
		return ""
	if def.has("affix"):
		var affix: Dictionary = def["affix"]
		var text := StatText.describe(affix["stat_key"], float(affix["value"]))
		return text if String(def["text"]) == "" else "%s, %s" % [def["text"], text]
	return def["text"]

const FIELD_NAMES := {&"damage": "damage", &"magazine": "magazine size", &"reload": "reload time", &"spread": "spread", &"rate": "fire rate"}

## "+18% damage, -12% fire rate" for a FIELDS lean.
static func lean_text(lean: Dictionary) -> String:
	var bits: Array[String] = []
	for field in FIELDS:
		if lean.has(field):
			bits.append("%+d%% %s" % [roundi(float(lean[field]) * 100.0), FIELD_NAMES[field]])
	return ", ".join(bits)

## A maker's lean and trait, for the picker and the card.
static func maker_text(id: StringName) -> String:
	if not MAKERS.has(id):
		return ""
	var m: Dictionary = MAKERS[id]
	return "%s. %s: %s." % [lean_text(m["lean"]), m["trait"], StatText.describe(m["affix"]["stat_key"], float(m["affix"]["value"]))]

static func random_maker(rng: RandomNumberGenerator) -> StringName:
	return MAKER_ORDER[rng.randi() % MAKER_ORDER.size()]

## Handling the plan's parts give: {field: fraction} plus "crit" (flat %).
static func part_handling(plan: CraftPlan) -> Dictionary:
	var total := {}
	for part in PARTS:
		var key: StringName = plan.picks.get(part, &"")
		var def := MaterialCatalog.def_of(key) if key != &"" else null
		if def == null:
			continue
		var effects: Dictionary = PART_EFFECTS.get(part, {}).get(def.category_key(), {})
		var scale := 1.0 + PART_TIER_STEP * MaterialCatalog.tier_of(key)
		for field in effects:
			total[field] = float(total.get(field, 0.0)) + float(effects[field]) * scale
	return total

## Up to MAX_PERKS {part, id}, rolled from the craft's tier.
static func roll_perks(plan: CraftPlan, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var chance: float = PERK_CHANCE_BY_TIER[clampi(CraftResolver.tier(plan), 0, PERK_CHANCE_BY_TIER.size() - 1)]
	var result: Array[Dictionary] = []
	for part in PARTS:
		if result.size() >= MAX_PERKS:
			break
		if plan.picks.get(part, &"") == &"" or not PERKS.has(part):
			continue
		if rng.randf() < chance:
			var ids: Array = PERKS[part].keys()
			result.append({"part": part, "id": ids[rng.randi() % ids.size()]})
	return result

## Builds the gun on top of the crafted item: maker, part handling and perks.
static func apply(weapon: Weapon, plan: CraftPlan, rng: RandomNumberGenerator) -> void:
	var lean := part_handling(plan)
	var maker: Dictionary = MAKERS.get(plan.maker, {})
	var added: Array[Dictionary] = []
	if not maker.is_empty():
		_add_lean(lean, maker["lean"])
		added.append(maker["affix"])
		var make := RarityText.crafted_name(CraftResolver.tier(plan)) + " "
		weapon.display_name = make + "%s %s" % [maker["short"], weapon.display_name.trim_prefix(make)]
	weapon.gun_maker = plan.maker
	var perks: Array[StringName] = []
	for p in roll_perks(plan, rng):
		var def: Dictionary = PERKS[p["part"]][p["id"]]
		_add_lean(lean, def["lean"])
		if def.has("affix"):
			added.append(def["affix"])
		perks.append(p["id"])
	weapon.gun_perks = perks
	_apply_fields(weapon, lean)
	var crit := float(lean.get(&"crit", 0.0))
	if crit > 0.0:
		added.append({"stat_key": "local_flat_crit_chance", "value": snappedf(crit, 0.1)})
	for a in added:
		_add_affix(weapon, a["stat_key"], float(a["value"]))

static func _add_lean(into: Dictionary, lean: Dictionary) -> void:
	for field in lean:
		into[field] = float(into.get(field, 0.0)) + float(lean[field])

## Handling fractions floor at -60% so stacked cuts never zero a stat.
static func _mult(lean: Dictionary, field: StringName) -> float:
	return maxf(1.0 + float(lean.get(field, 0.0)), 0.4)

static func _apply_fields(w: Weapon, lean: Dictionary) -> void:
	var dmg := _mult(lean, &"damage")
	w.base_damage_min = roundf(w.base_damage_min * dmg)
	w.base_damage_max = roundf(w.base_damage_max * dmg)
	if w.magazine_size > 1:
		w.magazine_size = maxi(roundi(w.magazine_size * _mult(lean, &"magazine")), 1)
	if w.reload_time > 0.0:
		w.reload_time = snappedf(w.reload_time * _mult(lean, &"reload"), 0.05)
	w.pellet_spread_degrees = snappedf(w.pellet_spread_degrees * _mult(lean, &"spread"), 0.05)
	var rate := _mult(lean, &"rate")
	if w.fire_rate > 0.0:
		w.fire_rate = snappedf(w.fire_rate * rate, 0.1)
	if w.cycle_time > 0.0:
		w.cycle_time = snappedf(w.cycle_time / rate, 0.01)

## Adds to an existing line with the same key, or a new one.
static func _add_affix(w: Weapon, stat_key: String, value: float) -> void:
	for a in w.affixes:
		if not a.is_implicit and a.stat_key == stat_key:
			a.value += value
			a.description = StatText.describe(stat_key, a.value)
			return
	var line := ItemAffix.new()
	line.stat_key = stat_key
	line.value = value
	line.affix_id = "gun_%s" % stat_key
	line.description = StatText.describe(stat_key, value)
	w.affixes.append(line)
