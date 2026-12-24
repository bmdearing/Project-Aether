extends RefCounted
class_name CraftResolver
## Style crafting (overhaul Phase D): what a plan needs, its rarity, stats and
## steering, its failure chance, and the craft itself. Every roll is seeded
## from the plan and CraftingProgress.nonce, so reopening a screen can't reroll.

const MAIN := &"main"
const ENHANCEMENT := &"enhancement"
## A worn piece's material lines and main ingots against a body armour or
## weapon of the same style: a helmet is a smaller part than a breastplate.
const PIECE_SHARE := {
	Constants.EquipmentSlot.HELMET: 0.5, Constants.EquipmentSlot.GLOVES: 0.4,
	Constants.EquipmentSlot.BOOTS: 0.4, Constants.EquipmentSlot.OFFHAND: 0.6,
}

## The PIECE_SHARE of what the plan makes.
static func piece_share(plan: CraftPlan) -> float:
	return float(PIECE_SHARE.get(plan.piece if plan.piece >= 0 else int(plan.style.equipment_slot), 1.0))

## Stack key -> units the plan consumes (fuel included).
static func needed(plan: CraftPlan) -> Dictionary:
	var result := {}
	for slot in plan.style.material_slots() + plan.style.addition_slots():
		var key: StringName = plan.picks.get(slot["role"], &"")
		if key == &"":
			continue
		_add(result, key, slot_count(plan, slot))
	if plan.fuel != &"":
		_add(result, plan.fuel, 1)
	for gem in plan.gems:
		_add(result, gem, 1)
	return result

## The additions the plan fills.
static func additions_used(plan: CraftPlan) -> int:
	var n := 0
	for role in plan.style.additions:
		if plan.picks.get(role, &"") != &"":
			n += 1
	return n

## The grade a craft works at: the style's learned grade, held back by the
## item level and, for Master's, a missing workbench. Also its addition limit.
static func working_grade(plan: CraftPlan, progress: CraftingProgress) -> int:
	var result := mini(progress.grade(plan.style.id), plan.style.max_grade())
	while result > 0 and plan.level < Constants.STYLE_GRADE_LEVELS[result]:
		result -= 1
	if result == Constants.STYLE_GRADE_LEVELS.size() - 1 and not progress.has_upgrade(plan.style.station):
		result -= 1
	return result

## Units one slot takes: the style's count x the result tier's multiplier.
## A smaller armour piece or a shield takes its share of the ingots.
static func slot_count(plan: CraftPlan, slot: Dictionary) -> int:
	var mult: float = Constants.CRAFT_TIER_UNIT_MULT[tier(plan)]
	if int(slot.get("count_rule", StyleDef.CountRule.ONE)) == StyleDef.CountRule.INGOTS:
		mult *= piece_share(plan)
	return ceili(StyleDef.count_for(slot, plan.level) * mult - 0.001)

## The first Master's material the plan uses, or &"".
static func master_material(plan: CraftPlan) -> StringName:
	for key in needed(plan):
		if MaterialCatalog.is_master(key):
			return key
	return &""

static func _add(d: Dictionary, key: StringName, n: int) -> void:
	d[key] = int(d.get(key, 0)) + n

## The materials as weighted layers: {role, key, share, ceiling}. Fuel adds
## its share to compatible materials; a Damascus billet main is two layers.
static func layers(plan: CraftPlan) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var fuel_def := MaterialCatalog.def_of(plan.fuel) if plan.fuel != &"" else null
	var fuel_slot := plan.style.fuel_slot()
	var bonus: float = float(fuel_slot.get("share", Constants.FUEL_SHARE_BONUS))
	for slot in plan.style.material_slots():
		var role: StringName = slot["role"]
		var key: StringName = plan.picks.get(role, &"")
		if key == &"":
			continue
		var share: float = slot["share"]
		var keys: Array[StringName] = [key]
		var ceiling := 1.0
		if role == MAIN and Damascus.is_billet(key):
			keys = Damascus.metals_of(key)
			share *= Constants.DAMASCUS_LAYER_SHARE
			ceiling = Damascus.ceiling(key)
		for k in keys:
			var layer_share := share
			if fuel_boosts(fuel_def, MaterialCatalog.def_of(k)):
				layer_share += bonus
			result.append({"role": role, "key": k, "share": layer_share, "ceiling": ceiling})
	for slot in plan.style.addition_slots():
		var key: StringName = plan.picks.get(slot["role"], &"")
		if key != &"":
			result.append({"role": slot["role"], "key": key, "share": float(slot["share"]), "ceiling": 1.0, "addition": true})
	for gem in plan.gems:
		result.append({"role": ENHANCEMENT, "key": gem, "share": Constants.GEM_ENHANCEMENT_SHARE, "ceiling": 1.0})
	return result

static func fuel_boosts(fuel: MaterialDef, mat: MaterialDef) -> bool:
	return fuel != null and mat != null and fuel.fuel_compatible.has(mat.category_key())

static func score(plan: CraftPlan) -> float:
	var slots: Array = []
	for layer in layers(plan):
		if layer.has("addition"):
			continue
		var def := MaterialCatalog.def_of(layer["key"])
		slots.append({"share": layer["share"], "values": [MaterialCatalog.value_of(layer["key"])], "category": def.category_key() if def else &""})
	return RarityScore.score(slots)

static func tier(plan: CraftPlan) -> int:
	return RarityScore.tier_for(score(plan))

## stat_key -> value: the sum of every part's results.
static func stats(plan: CraftPlan) -> Dictionary:
	return sum_parts(parts(plan))

static func sum_parts(item_parts: Array) -> Dictionary:
	var totals := {}
	for part: Dictionary in item_parts:
		for b: Dictionary in part["benefits"]:
			totals[b["stat_key"]] = float(totals.get(b["stat_key"], 0.0)) + float(b["value"])
	return totals

## What each part gives: {role, key, factors: [[label, x]], benefits:
## [{stat_key, base, level, value}]}, value = base x every factor x level
## (level_multiplier, by stat). Weapons and armour: share x rarity (x folds on
## a Damascus main).
static func parts(plan: CraftPlan) -> Array[Dictionary]:
	if plan.style.is_jewellery():
		return jewellery_parts(plan)
	var mult := RarityScore.multiplier(score(plan))
	var kind := "weapon" if plan.style.is_weapon() else "armour"
	var result: Array[Dictionary] = []
	for layer in layers(plan):
		var def := MaterialCatalog.def_of(layer["key"])
		if def == null:
			continue
		var factors := [["share", float(layer["share"])], ["rarity", mult]]
		if not is_equal_approx(float(layer["ceiling"]), 1.0):
			factors.append(["folds", float(layer["ceiling"])])
		result.append(_part(layer["role"], layer["key"], def.benefits_for(plan.style.benefit_role(layer["role"], def)), kind, factors, plan.level))
	var fuel_part := _fuel_part(plan, kind, mult)
	if not fuel_part.is_empty():
		result.append(fuel_part)
	return result

## A fuel's own "fuel" lines (conversion and gain as extra), at the fuel
## slot's share x rarity. {} when the fuel has none.
static func _fuel_part(plan: CraftPlan, kind: String, mult: float) -> Dictionary:
	var def := MaterialCatalog.def_of(plan.fuel) if plan.fuel != &"" else null
	if def == null or not def.role_benefits.has(&"fuel"):
		return {}
	var share: float = float(plan.style.fuel_slot().get("share", Constants.FUEL_SHARE_BONUS))
	return _part(&"fuel", plan.fuel, def.role_benefits[&"fuel"], kind, [["share", share], ["rarity", mult]], plan.level)

## What item level multiplies a stat's line by.
static func level_multiplier(stat: String, level: int) -> float:
	var top: float = Constants.LEVEL_MULT_MAX[Constants.LEVEL_STAT_CLASS.get(stat, &"fixed")]
	return lerpf(1.0, top, clampf((level - 1) / 99.0, 0.0, 1.0))

static func _part(role: StringName, key: StringName, benefits: Array, kind: String, factors: Array, level: int) -> Dictionary:
	var scale := 1.0
	for f in factors:
		scale *= float(f[1])
	var lines: Array[Dictionary] = []
	for benefit in benefits:
		if String(benefit.get("on", kind)) != kind:
			continue
		var base := float(benefit["value"])
		var stat := String(benefit["stat_key"])
		var by_level := level_multiplier(stat, level)
		lines.append({"stat_key": stat, "base": base, "level": by_level, "value": base * scale * by_level})
	return {"role": role, "key": key, "factors": factors, "benefits": lines}

## The band metal's multiplier: JEWEL_BAND_MULT_BASE + per tier.
static func band_multiplier(band: StringName) -> float:
	return Constants.JEWEL_BAND_MULT_BASE + Constants.JEWEL_BAND_MULT_PER_TIER * MaterialCatalog.tier_of(band)

## Jewellery: the band multiplies the setting's benefits; with no setting the
## band gives its own small benefit, multiplied too. A chain and enhancement
## gems add their own benefits on top.
static func jewellery_parts(plan: CraftPlan) -> Array[Dictionary]:
	var mult := RarityScore.multiplier(score(plan))
	var result: Array[Dictionary] = []
	var band: StringName = plan.picks.get(&"band", &"")
	var setting: StringName = plan.picks.get(&"setting", &"")
	var main_key := setting if setting != &"" else band
	var main_def := MaterialCatalog.def_of(main_key) if main_key != &"" else null
	if main_def:
		var role := &"setting" if setting != &"" else &"band"
		var share: float = Constants.JEWEL_SETTING_SHARE if setting != &"" else Constants.JEWEL_BARE_BAND_SHARE
		var factors := [["share", share]]
		if band != &"":
			factors.append(["band", band_multiplier(band)])
		factors.append(["rarity", mult])
		result.append(_part(role, main_key, main_def.benefits_for(plan.style.benefit_role(role, main_def)), "jewellery", factors, plan.level))
	var chain: StringName = plan.picks.get(&"chain", &"")
	var chain_def := MaterialCatalog.def_of(chain) if chain != &"" else null
	if chain_def:
		result.append(_part(&"chain", chain, chain_def.benefits_for(plan.style.benefit_role(&"chain", chain_def)), "jewellery", [["share", Constants.JEWEL_CHAIN_SHARE], ["rarity", mult]], plan.level))
	for gem in plan.gems:
		var gem_def := MaterialCatalog.def_of(gem)
		if gem_def:
			result.append(_part(ENHANCEMENT, gem, gem_def.benefits_for(ENHANCEMENT), "jewellery", [["share", Constants.JEWEL_ENHANCEMENT_SHARE], ["rarity", mult]], plan.level))
	return result

static func affinity(plan: CraftPlan) -> Dictionary:
	var slots: Array = []
	for layer in layers(plan):
		slots.append({"share": layer["share"], "materials": [layer["key"]]})
	return MaterialAffinity.blend(slots)

## The damage type the materials push hardest, or fallback when none do.
static func dominant_damage_type(plan: CraftPlan, fallback: int) -> int:
	var weights := {}
	for layer in layers(plan):
		var def := MaterialCatalog.def_of(layer["key"])
		if def and def.damage_type >= 0:
			weights[def.damage_type] = float(weights.get(def.damage_type, 0.0)) + float(layer["share"])
	var best := fallback
	var best_weight := 0.0
	for t in weights:
		if float(weights[t]) > best_weight:
			best_weight = weights[t]
			best = t
	return best

## Base by tier, x expertise, station, Master's and folds, then + the soft
## gate and each addition.
static func failure_chance(plan: CraftPlan, progress: CraftingProgress) -> float:
	var t := tier(plan)
	var level := progress.expertise(plan.style.profession)
	var chance: float = Constants.CRAFT_FAILURE_BASE[t]
	chance *= lerpf(1.0, Constants.EXPERTISE_MAX_FAILURE_MULT, float(level) / Constants.EXPERTISE_MAX_LEVEL)
	chance *= Constants.STATION_FAILURE_MULT
	if progress.has_upgrade(plan.style.station):
		chance *= Constants.MASTER_FAILURE_MULT
	chance *= 1.0 + Constants.DAMASCUS_FOLD_FAILURE * Damascus.folds_of(plan.picks.get(MAIN, &""))
	chance += maxi(Constants.CRAFT_EXPERTISE_REQUIRED[t] - level, 0) * Constants.EXPERTISE_SOFT_GATE
	chance += additions_used(plan) * Constants.STYLE_ADDITION_FAILURE
	return clampf(chance, 0.0, Constants.CRAFT_FAILURE_CAP)

static func loss_scope(result_tier: int) -> float:
	return Constants.FAILURE_LOSS_SCOPE[clampi(result_tier, 0, Constants.FAILURE_LOSS_SCOPE.size() - 1)]

## Units of each input a failure destroys. The last materials (LastOf) survive.
static func failure_loss(plan: CraftPlan) -> Dictionary:
	var scope := loss_scope(tier(plan))
	var lost := {}
	var need := needed(plan)
	for key in need:
		if LastOf.is_limited(key):
			continue
		lost[key] = ceili(int(need[key]) * scope)
	return lost

static func socket_count(style: StyleDef, level: int, piece: int = -1) -> int:
	if style.socket_count >= 0:
		return style.socket_count
	var base := ItemRoller.base_for_line(style.line_for(piece), level)
	return ItemRoller.get_socket_cap(base) if base else 0

## Why the plan can't be crafted, or "".
static func error(plan: CraftPlan, progress: CraftingProgress, source: MaterialSource) -> String:
	if plan.style == null:
		return "Pick a style."
	if not progress.knows(plan.style.id):
		return "You haven't learned this style."
	if plan.level < plan.style.min_level:
		return "This style needs level %d." % plan.style.min_level
	if ItemRoller.base_for_line(plan.line(), plan.level) == null:
		return "This style has no base item yet."
	if GunParts.is_gun(plan.style) and not GunParts.MAKERS.has(plan.maker):
		return "Pick a gunmaker."
	var bench := StyleText.station_name(plan.style.station)
	if not progress.has_upgrade(plan.style.station):
		if plan.style.master:
			return "A Master's style: needs the %s's Master's workbench." % bench
		var master_key := master_material(plan)
		if master_key != &"":
			return "%s is a Master's material: needs the %s's Master's workbench." % [MaterialCatalog.name_of(master_key), bench]
	for slot in plan.style.material_slots():
		var role: StringName = slot["role"]
		var key: StringName = plan.picks.get(role, &"")
		if key == &"":
			if plan.style.is_optional(role):
				continue
			return "Pick a %s material." % StyleText.role_name(role).to_lower()
		if Damascus.is_billet(key) and role != MAIN:
			return "Damascus only goes in the main slot."
		if not plan.style.allows(role, MaterialCatalog.def_of(key)):
			return "%s can't go in the %s slot." % [MaterialCatalog.name_of(key), StyleText.role_name(role).to_lower()]
	for role in plan.style.additions:
		var key: StringName = plan.picks.get(role, &"")
		if key != &"" and not plan.style.allows(role, MaterialCatalog.def_of(key)):
			return "%s can't go in the %s slot." % [MaterialCatalog.name_of(key), StyleText.role_name(role).to_lower()]
	var limit := working_grade(plan, progress)
	if additions_used(plan) > limit:
		return "This craft can take %d addition%s." % [limit, "" if limit == 1 else "s"]
	if plan.fuel != &"" and not plan.style.allows(&"fuel", MaterialCatalog.def_of(plan.fuel)):
		return "%s isn't a fuel." % MaterialCatalog.name_of(plan.fuel)
	if plan.gems.size() > socket_count(plan.style, plan.level, plan.piece):
		return "Too many gems for the sockets."
	for gem in plan.gems:
		var def := MaterialCatalog.def_of(gem)
		if def == null or def.category != MaterialDef.Category.GEM:
			return "Only gems go in the sockets."
	if tier(plan) >= Constants.CraftedRarity.CELESTIAL and not progress.has_upgrade(plan.style.station):
		return "Celestial and Divine crafts need the %s's Master's workbench." % bench
	var need := needed(plan)
	for key in need:
		if source.count(key) < int(need[key]):
			return "Need %d %s (have %d)." % [need[key], MaterialCatalog.name_of(key), source.count(key)]
	return ""

static func rng_for(plan: CraftPlan, progress: CraftingProgress) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d|%s" % [progress.nonce, plan.describe()])
	return rng

## The finished item (no materials are consumed here).
static func build_item(plan: CraftPlan, rng: RandomNumberGenerator = null) -> Item:
	var base := ItemRoller.base_for_line(plan.line(), plan.level)
	if base == null:
		return null
	var item: Item = base.duplicate(true)
	if item is Weapon and plan.style.weapon_group != &"":
		WeaponRecipe.apply(item as Weapon, plan.style)
	item.item_id = "%s_rolled_%d" % [base.item_id, rng.randi() if rng else randi()]
	item.base_level = base.item_level
	item.item_level = maxi(plan.level, base.item_level)
	item.max_sockets = 0
	item.sockets = 0
	item.quality = 0
	item.rarity = Constants.ItemRarity.COMMON
	item.display_name = item_name(plan, base)
	var affixes: Array[ItemAffix] = item.affixes.filter(func(a: ItemAffix) -> bool: return a.is_implicit)
	var item_parts := parts(plan)
	var totals := sum_parts(item_parts)
	item.craft_parts = item_parts
	var keys := totals.keys()
	keys.sort()
	for key in keys:
		var line := ItemAffix.new()
		line.stat_key = key
		line.value = totals[key]
		line.affix_id = "material_%s" % key
		line.description = StatText.describe(key, totals[key])
		affixes.append(line)
	item.affixes = affixes
	_apply_piece_share(item)
	RarityScore.apply(item, score(plan))
	item.crafted_style = plan.style.id
	item.pairing = Pairings.active(plan)
	var used := needed(plan)
	if plan.fuel != &"":
		used.erase(plan.fuel)
	item.craft_materials = used
	if item is Weapon:
		var weapon := item as Weapon
		var damage_type := dominant_damage_type(plan, weapon.native_damage_type)
		var bounds := DamageRangeProfile.bounds(damage_type, (weapon.base_damage_min + weapon.base_damage_max) * 0.5)
		weapon.native_damage_type = damage_type as Constants.DamageType
		weapon.base_damage_min = bounds.x
		weapon.base_damage_max = bounds.y
		if GunParts.is_gun(plan.style):
			GunParts.apply(weapon, plan, rng if rng else RandomNumberGenerator.new())
	return item

## "Grand Iron Stiletto": the tier, the material that makes most of it (a
## jewel's setting, else its band) and what it is.
static func item_name(plan: CraftPlan, base: Item) -> String:
	var key: StringName = plan.picks.get(MAIN, plan.picks.get(&"setting", plan.picks.get(&"band", &"")))
	if key == &"":
		key = plan.picks.get(&"band", &"")
	var material := "Damascus" if Damascus.is_billet(key) else MaterialCatalog.name_of(key) if key != &"" else ""
	# A weapon recipe names what it makes ("Headsman's Claymore").
	var kind := StyleText.style_name(plan.style.id) if plan.style.weapon_group != &"" else base.display_name.trim_prefix("Wrought ")
	return " ".join([RarityText.crafted_name(tier(plan)), material, kind].filter(func(s: String) -> bool: return s != ""))

## Scales the material lines by the item's PIECE_SHARE; the card's Alt
## breakdown shows it as a "piece" factor.
static func _apply_piece_share(item: Item) -> void:
	var share := float(PIECE_SHARE.get(item.equip_slot, 1.0))
	if is_equal_approx(share, 1.0):
		return
	for part: Dictionary in item.craft_parts:
		(part["factors"] as Array).append(["piece", share])
		for b: Dictionary in part["benefits"]:
			b["value"] = float(b["value"]) * share
	for affix in item.affixes:
		if affix.affix_id.begins_with("material_"):
			affix.value *= share
			affix.description = StatText.describe(affix.stat_key, affix.value)

## Runs the craft. Returns {ok, error, failed, item, lost, consumed_item}:
## a success consumes every input; a failure destroys failure_loss() of each
## and any input item. Both advance progress.nonce and give expertise XP.
static func craft(plan: CraftPlan, progress: CraftingProgress, source: MaterialSource) -> Dictionary:
	var why := error(plan, progress, source)
	if why != "":
		return {"ok": false, "error": why}
	var rng := rng_for(plan, progress)
	progress.nonce += 1
	var result_tier := tier(plan)
	var failed := rng.randf() < failure_chance(plan, progress)
	var xp: float = Constants.CRAFT_XP_BY_TIER[result_tier]
	var result := {"ok": true, "failed": failed, "item": null, "lost": {}, "consumed_item": plan.input_item}
	if failed:
		var lost := failure_loss(plan)
		for key in lost:
			source.remove(key, lost[key])
		result["lost"] = lost
		progress.add_xp(plan.style.profession, xp * 0.5)
		return result
	var need := needed(plan)
	for key in need:
		source.remove(key, need[key])
	result["lost"] = need
	result["item"] = build_item(plan, rng)
	progress.add_xp(plan.style.profession, xp)
	return result
