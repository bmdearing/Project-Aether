extends RefCounted
class_name ModRoller
## Rolls modifiers from ModifierDef pools for the items that keep a modifier
## system of their own: Lenses (LensModifierPool) and Slates
## (SlateModifierPool). Gear has none.

## Up to `count` new modifiers on `affixes`, skipping groups already present
## and affix types that are full under `limits` (prefixes, suffixes).
## rarity: Item Rarity, tilting each modifier toward its better tiers.
## pairing: weight for modifiers that pair with one already there (pairs()).
static func add_random(affixes: Array[ItemAffix], defs: Array[ModifierDef], count: int, limits: Vector2i, rng: RandomNumberGenerator, rarity: float = 1.0, pairing: float = 1.0) -> void:
	for i in count:
		if affixes.size() >= limits.x + limits.y:
			return
		var cands := candidates(affixes, defs, limits, rarity, pairing)
		if cands.is_empty():
			return
		affixes.append(roll_affix(pick(cands, rng), rng))

## Every {"def", "tier", "weight"} that could be added next.
static func candidates(affixes: Array[ItemAffix], defs: Array[ModifierDef], limits: Vector2i, rarity: float = 1.0, pairing: float = 1.0) -> Array[Dictionary]:
	var groups := affixes.map(func(a: ItemAffix): return a.get_group())
	var prefixes := affixes.filter(func(a: ItemAffix): return a.is_prefix).size()
	var suffixes := affixes.size() - prefixes
	var cands: Array[Dictionary] = []
	for def in defs:
		if groups.has(def.group):
			continue
		var is_prefix := def.affix_type == ModifierDef.AffixType.PREFIX
		if (is_prefix and prefixes >= limits.x) or (not is_prefix and suffixes >= limits.y):
			continue
		var pair_mult := pairing if pairing != 1.0 and pairs_with_any(def, affixes) else 1.0
		var best := 1 << 30
		var worst := 0
		for tier in def.tiers:
			best = mini(best, tier.tier)
			worst = maxi(worst, tier.tier)
		for tier in def.tiers:
			if tier.weight <= 0:
				continue
			var closeness := float(worst - tier.tier) / float(maxi(worst - best, 1))
			cands.append({"def": def, "tier": tier, "weight": maxi(roundi(tier.weight * pair_mult * Loot.tier_weight_scale(rarity, closeness)), 1)})
	return cands

## Placeholder modifier families (stat key fragments) for pairing.
const FAMILIES := {
	"life": ["life"], "mana": ["mana"], "defence": ["armor", "evasion", "ward"],
	"resistance": ["resistance"], "crit": ["crit"], "speed": ["speed", "fire_rate"],
	"ailment": ["ailment", "bleed", "ignite", "aetherburn", "debuff"],
	"attribute": ["strength", "agility", "intellect"], "accuracy": ["accuracy"],
	"area": ["area", "aoe"], "minion": ["minion"],
	"fire": ["fire_"], "cold": ["cold"], "lightning": ["lightning"], "esoteric": ["esoteric"],
	"physical": ["physical"], "spell": ["spell", "cast"], "attack": ["attack"],
}

static func families_of(stat_key: String) -> Array[String]:
	var result: Array[String] = []
	for family in FAMILIES:
		for part in FAMILIES[family]:
			if stat_key.contains(part):
				result.append(family)
				break
	return result

## Whether two modifiers work together: the same damage type or a shared family.
static func pairs(def: ModifierDef, affix: ItemAffix) -> bool:
	if def.damage_type >= 0 and def.damage_type == affix.damage_type:
		return true
	var mine := families_of(def.stat_key)
	for family in families_of(affix.stat_key):
		if mine.has(family):
			return true
	return false

static func pairs_with_any(def: ModifierDef, affixes: Array[ItemAffix]) -> bool:
	for affix in affixes:
		if pairs(def, affix):
			return true
	return false

## Share of adjacent modifier pairs that pair (the pairing rate tests read).
static func pairing_rate(affixes: Array[ItemAffix]) -> float:
	if affixes.size() < 2:
		return 0.0
	var hits := 0
	for i in range(1, affixes.size()):
		var earlier: Array[ItemAffix] = affixes.slice(0, i)
		if affixes[i].def != null and pairs_with_any(affixes[i].def, earlier):
			hits += 1
	return float(hits) / float(affixes.size() - 1)

static func pick(cands: Array[Dictionary], rng: RandomNumberGenerator) -> Dictionary:
	var total := 0
	for c in cands:
		total += c["weight"]
	var roll := rng.randi_range(0, total - 1)
	for c in cands:
		roll -= c["weight"]
		if roll < 0:
			return c
	return cands.back()

static func roll_affix(cand: Dictionary, rng: RandomNumberGenerator) -> ItemAffix:
	var def: ModifierDef = cand["def"]
	var tier: ModifierTier = cand["tier"]
	var affix := ItemAffix.new()
	affix.def = def
	affix.modifier_id = def.id
	affix.group = def.group
	affix.stat_key = def.stat_key
	affix.tier = tier.tier
	affix.value_min = tier.value_min
	affix.value_max = tier.value_max
	affix.value = rng.randf_range(tier.value_min, tier.value_max)
	if not def.text.contains("%.1f"):
		affix.value = roundf(affix.value)
	affix.is_prefix = def.affix_type == ModifierDef.AffixType.PREFIX
	affix.affix_id = String(def.id)
	affix.damage_type = def.damage_type
	affix.is_generic = def.is_generic
	affix.is_local = def.is_local
	describe(affix)
	return affix

static func describe(affix: ItemAffix) -> void:
	var text := template_for(affix)
	if text == "":
		return
	if FlatDamage.is_flat_key(affix.stat_key):
		affix.description = FlatDamage.text(FlatDamage.type_of_key(affix.stat_key), affix.value, affix.value_high, FlatDamage.is_local_key(affix.stat_key))
		return
	affix.description = StatText.describe_value(text, affix.stat_key, affix.value)

## The line's format string: from its ModifierDef, else StatText.
static func template_for(affix: ItemAffix) -> String:
	if FlatDamage.is_flat_key(affix.stat_key):
		return FlatDamage.template(FlatDamage.type_of_key(affix.stat_key), FlatDamage.is_local_key(affix.stat_key))
	if affix.def != null:
		return affix.def.text if affix.def.text != "" else String(affix.def.id)
	return StatText.template(affix.stat_key)
