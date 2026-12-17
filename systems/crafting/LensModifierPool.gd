extends RefCounted
class_name LensModifierPool
## The modifiers a Lens rolls (LensRoller). Each entry's min/max is its Tier 1
## range; "scaled" entries take VALUE_SCALE of it, "fixed" ones keep it at
## every tier. Each tier below keeps TIER_DECAY of the one above. Tiers are
## gated by item level: Tier 3 from level 1, Tier 2 from 41, Tier 1 from 80.

const TIER_COUNT := 3
const TIER_DECAY := 0.9
const VALUE_SCALE := 0.6
## Roll weight per tier (index 0 = Tier 1).
const TIER_WEIGHTS: Array[int] = [15, 35, 50]

const ENTRIES := [
	{"stat_key": "flat_strength", "min": 20.0, "max": 25.0, "desc": "+%d Strength", "suffix": true, "scaled": true},
	{"stat_key": "flat_agility", "min": 20.0, "max": 25.0, "desc": "+%d Agility", "suffix": true, "scaled": true},
	{"stat_key": "flat_intellect", "min": 20.0, "max": 25.0, "desc": "+%d Intellect", "suffix": true, "scaled": true},
	{"stat_key": "flat_life", "min": 80.0, "max": 100.0, "desc": "+%d to Life", "suffix": false, "scaled": true},
	{"stat_key": "flat_mana", "min": 68.0, "max": 90.0, "desc": "+%d to Mana", "suffix": false, "scaled": true},
	{"stat_key": "life_regen_flat", "min": 28.0, "max": 36.0, "desc": "Regenerate %d Life per second", "suffix": true, "scaled": true},
	{"stat_key": "mana_regen", "min": 1.0, "max": 2.0, "desc": "+%.1f Mana Regeneration per second", "suffix": true, "scaled": true},
	{"stat_key": "flat_armor", "min": 75.0, "max": 85.0, "desc": "+%d Armor", "suffix": false, "scaled": true},
	{"stat_key": "flat_evasion", "min": 112.0, "max": 128.0, "desc": "+%d Evasion", "suffix": false, "scaled": true},
	{"stat_key": "flat_ward", "min": 45.0, "max": 52.0, "desc": "+%d Ward", "suffix": false, "scaled": true},
	{"stat_key": "increased_physical_damage", "min": 24.0, "max": 30.0, "desc": "+%d%% increased Physical damage", "suffix": false, "scaled": true},
	{"stat_key": "increased_spell_damage", "min": 24.0, "max": 30.0, "desc": "+%d%% increased Spell damage", "suffix": false, "scaled": true},
	{"stat_key": "elemental_dmg_increased", "min": 24.0, "max": 30.0, "desc": "+%d%% increased Elemental damage", "suffix": false, "scaled": true},
	{"stat_key": "esoteric_dmg_increased", "min": 24.0, "max": 30.0, "desc": "+%d%% increased Esoteric damage", "suffix": false, "scaled": true},
	{"stat_key": "increased_area_damage", "min": 24.0, "max": 30.0, "desc": "+%d%% increased Area damage", "suffix": false, "scaled": true},
	{"stat_key": "dot_multiplier", "min": 28.0, "max": 33.0, "desc": "+%d%% to Damage over Time Multiplier", "suffix": false, "scaled": true},
	{"stat_key": "minion_damage", "min": 28.0, "max": 34.0, "desc": "+%d%% increased Minion damage", "suffix": false, "scaled": true},
	{"stat_key": "fire_resistance", "min": 28.0, "max": 34.0, "desc": "+%d%% to Fire Resistance", "suffix": true, "scaled": true},
	{"stat_key": "cold_resistance", "min": 28.0, "max": 34.0, "desc": "+%d%% to Cold Resistance", "suffix": true, "scaled": true},
	{"stat_key": "lightning_resistance", "min": 28.0, "max": 34.0, "desc": "+%d%% to Lightning Resistance", "suffix": true, "scaled": true},
	{"stat_key": "esoteric_resistance", "min": 22.0, "max": 28.0, "desc": "+%d%% to Esoteric Resistance", "suffix": true, "scaled": true},
	{"stat_key": "max_fire_resistance", "min": 1.0, "max": 1.0, "desc": "+%d%% to maximum Fire Resistance", "suffix": true, "fixed": true},
	{"stat_key": "max_cold_resistance", "min": 1.0, "max": 1.0, "desc": "+%d%% to maximum Cold Resistance", "suffix": true, "fixed": true},
	{"stat_key": "max_lightning_resistance", "min": 1.0, "max": 1.0, "desc": "+%d%% to maximum Lightning Resistance", "suffix": true, "fixed": true},
	{"stat_key": "max_esoteric_resistance", "min": 1.0, "max": 1.0, "desc": "+%d%% to maximum Esoteric Resistance", "suffix": true, "fixed": true},
	{"stat_key": "life_increased", "min": 3.0, "max": 3.0, "desc": "+%d%% increased Life", "suffix": false, "fixed": true},
	{"stat_key": "attack_speed", "min": 12.0, "max": 15.0, "desc": "+%d%% increased Attack Speed", "suffix": true},
	{"stat_key": "cast_speed", "min": 10.0, "max": 14.0, "desc": "+%d%% increased Cast Speed", "suffix": true, "scaled": true},
	{"stat_key": "move_speed", "min": 4.0, "max": 8.0, "desc": "+%d%% increased Move Speed", "suffix": true, "scaled": true},
	{"stat_key": "increased_attack_damage", "min": 34.0, "max": 40.0, "desc": "+%d%% increased Weapon Damage", "suffix": false},
	{"stat_key": "crit_chance_increased", "min": 16.0, "max": 20.0, "desc": "+%d%% increased Critical Strike Chance", "suffix": true},
	{"stat_key": "crit_damage_increased", "min": 38.0, "max": 44.0, "desc": "+%d%% increased Critical Strike Bonus", "suffix": false, "scaled": true},
	{"stat_key": "flat_accuracy", "min": 230.0, "max": 270.0, "desc": "+%d to Accuracy Rating", "suffix": true, "scaled": true},
	{"stat_key": "increased_accuracy", "min": 28.0, "max": 34.0, "desc": "+%d%% increased Accuracy Rating", "suffix": true, "scaled": true},
	{"stat_key": "increased_aoe_radius", "min": 34.0, "max": 40.0, "desc": "+%d%% increased Area of Effect", "suffix": false, "scaled": true},
	{"stat_key": "skill_effect_duration", "min": 28.0, "max": 34.0, "desc": "+%d%% increased Skill Effect Duration", "suffix": true, "scaled": true},
	{"stat_key": "debuff_effectiveness", "min": 8.0, "max": 12.0, "desc": "+%d%% Debuff Effectiveness", "suffix": true, "scaled": true},
	{"stat_key": "ward_recovery_increased", "min": 28.0, "max": 34.0, "desc": "+%d%% increased Ward Recovery", "suffix": false, "scaled": true},
	{"stat_key": "reload_speed", "min": 12.0, "max": 16.0, "desc": "+%d%% increased Reload Speed", "suffix": true},
	{"stat_key": "fire_rate", "min": 12.0, "max": 15.0, "desc": "+%d%% increased Fire Rate", "suffix": true},
	{"stat_key": "crit_multiplier", "min": 6.0, "max": 8.0, "desc": "+%d%% to Critical Strike Multiplier", "suffix": true},
	{"stat_key": "life_recovery_rate", "min": 8.0, "max": 12.0, "desc": "+%d%% increased Life Recovery rate", "suffix": false},
	{"stat_key": "mana_recovery_rate", "min": 8.0, "max": 12.0, "desc": "+%d%% increased Mana Recovery rate", "suffix": false},
	{"stat_key": "item_rarity", "min": 14.0, "max": 20.0, "desc": "%d%% increased Item Rarity", "suffix": true, "scaled": true},
	{"stat_key": "damaging_ailment_chance", "min": 20.0, "max": 26.0, "desc": "+%d%% chance to inflict Bleed, Ignite and Aetherburn", "suffix": true, "scaled": true},
	{"stat_key": "control_ailment_chance", "min": 20.0, "max": 26.0, "desc": "+%d%% chance to inflict Chill, Shock, Electrocute, Unraveling and Pallid", "suffix": true, "scaled": true},
	{"stat_key": "increased_ailment_damage_bleed", "min": 38.0, "max": 44.0, "desc": "+%d%% increased Bleed damage", "suffix": false, "scaled": true},
	{"stat_key": "increased_ailment_damage_ignite", "min": 38.0, "max": 44.0, "desc": "+%d%% increased Ignite damage", "suffix": false, "scaled": true},
	{"stat_key": "increased_ailment_damage_aetherburn", "min": 38.0, "max": 44.0, "desc": "+%d%% increased Aetherburn damage", "suffix": false, "scaled": true},
]

static var _cache: Dictionary = {}  # "<stat_key>|<best tier>" -> ModifierDef

static func best_tier_for(item_level: int) -> int:
	return ItemRoller.best_tier_for_level(maxi(item_level, 1), TIER_COUNT)

static func defs_for(lens: Item) -> Array[ModifierDef]:
	var best_tier := best_tier_for(lens.item_level)
	var defs: Array[ModifierDef] = []
	for entry in ENTRIES:
		defs.append(_def_for(entry, best_tier))
	return defs

static func tier_range(entry: Dictionary, tier: int) -> Vector2:
	if entry.get("fixed", false):
		return Vector2(entry["min"], entry["max"])
	var scale: float = (VALUE_SCALE if entry.get("scaled", false) else 1.0) * pow(TIER_DECAY, tier - 1)
	return Vector2(entry["min"] * scale, entry["max"] * scale)

static func _def_for(entry: Dictionary, best_tier: int) -> ModifierDef:
	var key := "%s|%d" % [entry["stat_key"], best_tier]
	if _cache.has(key):
		return _cache[key]
	var def := ModifierDef.new()
	def.id = StringName(entry["stat_key"])
	def.group = def.id
	def.stat_key = entry["stat_key"]
	def.text = entry["desc"]
	def.affix_type = ModifierDef.AffixType.SUFFIX if entry["suffix"] else ModifierDef.AffixType.PREFIX
	def.item_types = [&"lens"]
	var whole: bool = not String(entry["desc"]).contains("%.1f")
	for t in range(best_tier, TIER_COUNT + 1):
		var range_ := tier_range(entry, t)
		if whole:
			range_ = Vector2(roundf(range_.x), maxf(roundf(range_.y), roundf(range_.x)))
		var tier := ModifierTier.new()
		tier.tier = t
		tier.value_min = range_.x
		tier.value_max = range_.y
		tier.weight = TIER_WEIGHTS[t - 1]
		def.tiers.append(tier)
	_cache[key] = def
	return def
