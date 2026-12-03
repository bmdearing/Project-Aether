extends RefCounted
class_name FlatDamage
## "Adds X to Y <Type> Damage": a typed flat range on weapons (local, that
## weapon's hits only: local_added_<type>_damage) and rings ("to Attacks",
## every weapon hit: added_<type>_damage). Each end of the range rolls on its
## own, so two items of the same level rarely match.
##
## Every type has its own shape. Lightning is wild (a tiny low end, a huge
## high end), Cold is tight, Explosive is chunky, Entropic swings wide.
## PROFILES rows are [low end, high end] ranges at item level 1 and at
## TOP_LEVEL, for a one-handed weapon; rings get RING_SHARE of that and
## two-handed weapons TWO_HANDED_SCALE.

const TOP_LEVEL := 83
const RING_SHARE := 0.45
const TWO_HANDED_SCALE := 1.6
## An item of level L rolls each end between the curve at FLOOR_SHARE x L and at L.
const FLOOR_SHARE := 0.45
## Share of weapon and ring drops (and craft pools) each type is offered on,
## so nine new lines don't crowd out the rest.
const OFFER_CHANCE := 0.35

const PROFILES := {
	Constants.DamageType.LIGHTNING: [Vector2(1, 1), Vector2(5, 9), Vector2(2, 9), Vector2(118, 150)],
	Constants.DamageType.FIRE: [Vector2(2, 3), Vector2(4, 6), Vector2(36, 46), Vector2(70, 86)],
	Constants.DamageType.COLD: [Vector2(2, 3), Vector2(3, 5), Vector2(44, 52), Vector2(58, 68)],
	Constants.DamageType.KINETIC: [Vector2(2, 3), Vector2(4, 5), Vector2(40, 48), Vector2(62, 72)],
	Constants.DamageType.PIERCING: [Vector2(1, 2), Vector2(4, 6), Vector2(26, 34), Vector2(80, 96)],
	Constants.DamageType.EXPLOSIVE: [Vector2(3, 4), Vector2(4, 6), Vector2(56, 66), Vector2(70, 80)],
	Constants.DamageType.AETHERIC: [Vector2(2, 3), Vector2(4, 6), Vector2(34, 42), Vector2(70, 82)],
	Constants.DamageType.ENTROPIC: [Vector2(1, 2), Vector2(5, 7), Vector2(10, 18), Vector2(100, 124)],
	Constants.DamageType.PALE: [Vector2(2, 2), Vector2(4, 6), Vector2(30, 38), Vector2(74, 88)],
}

static func type_name(damage_type: int) -> String:
	return String(Constants.DAMAGE_TYPE_NAME.get(damage_type, "Kinetic"))

static func local_key(damage_type: int) -> String:
	return "local_added_%s_damage" % type_name(damage_type).to_lower()

static func global_key(damage_type: int) -> String:
	return "added_%s_damage" % type_name(damage_type).to_lower()

## The damage type a flat key adds, or -1 when it isn't one.
static func type_of_key(stat_key: String) -> int:
	for t: int in PROFILES:
		if stat_key == local_key(t) or stat_key == global_key(t):
			return t
	return -1

static func is_flat_key(stat_key: String) -> bool:
	return type_of_key(stat_key) != -1

static func is_local_key(stat_key: String) -> bool:
	return stat_key.begins_with("local_added_")

static func text(damage_type: int, lo: float, hi: float, local: bool) -> String:
	return "Adds %d to %d %s Damage%s" % [roundi(lo), roundi(hi), type_name(damage_type), "" if local else " to Attacks"]

## The template the crafting/library code formats ("Adds %d to %d ...").
static func template(damage_type: int, local: bool) -> String:
	return "Adds %%d to %%d %s Damage%s" % [type_name(damage_type), "" if local else " to Attacks"]

## Damage grows a little faster than linear with level.
static func _t(level: float) -> float:
	return pow(clampf((level - 1.0) / float(TOP_LEVEL - 1), 0.0, 1.0), 1.15)

## Each end's range at `level`: {"lo_min", "lo_max", "hi_min", "hi_max"}.
## ring: the "to Attacks" ring version; two_handed: a two-handed weapon's.
static func range_at(damage_type: int, level: int, ring: bool, two_handed: bool = false) -> Dictionary:
	var p: Array = PROFILES.get(damage_type, PROFILES[Constants.DamageType.KINETIC])
	var cap := _t(level)
	var floor_t := _t(level * FLOOR_SHARE)
	var scale := (RING_SHARE if ring else 1.0) * (TWO_HANDED_SCALE if two_handed and not ring else 1.0)
	var lo1: Vector2 = p[0]
	var hi1: Vector2 = p[1]
	var lo_top: Vector2 = p[2]
	var hi_top: Vector2 = p[3]
	var out := {
		"lo_min": lerpf(lo1.x, lo_top.x, floor_t), "lo_max": lerpf(lo1.y, lo_top.y, cap),
		"hi_min": lerpf(hi1.x, hi_top.x, floor_t), "hi_max": lerpf(hi1.y, hi_top.y, cap),
	}
	for k: String in out:
		out[k] = maxf(roundf(float(out[k]) * scale), 1.0)
	out["lo_max"] = maxf(out["lo_max"], out["lo_min"])
	out["hi_max"] = maxf(out["hi_max"], out["hi_min"])
	return out

## A rolled line. rarity: Item Rarity, which tilts both ends toward the top.
static func roll(damage_type: int, level: int, local: bool, two_handed: bool = false, rarity: float = 1.0, rng: RandomNumberGenerator = null) -> ItemAffix:
	var r := range_at(damage_type, level, not local, two_handed)
	var affix := ItemAffix.new()
	affix.stat_key = local_key(damage_type) if local else global_key(damage_type)
	affix.affix_id = "flat_added_%s%s" % [type_name(damage_type).to_lower(), "" if local else "_attacks"]
	affix.modifier_id = StringName(affix.affix_id)
	affix.damage_type = damage_type as Constants.DamageType
	affix.is_local = local
	affix.is_prefix = true
	affix.value_min = r["lo_min"]
	affix.value_max = r["lo_max"]
	affix.value_high_min = r["hi_min"]
	affix.value_high_max = r["hi_max"]
	affix.value = roundf(lerpf(r["lo_min"], r["lo_max"], ModRange.skewed(rarity, rng)))
	affix.value_high = roundf(lerpf(r["hi_min"], r["hi_max"], ModRange.skewed(rarity, rng)))
	affix.value_high = maxf(affix.value_high, affix.value + 1.0)
	affix.description = text(damage_type, affix.value, affix.value_high, local)
	return affix

## Library entries for the weapon affix cache (ItemRoller), one per type.
static func weapon_library_entries() -> Array[ItemAffix]:
	var out: Array[ItemAffix] = []
	for t: int in PROFILES:
		var r := range_at(t, TOP_LEVEL, false)
		var a := ItemAffix.new()
		a.affix_id = "flat_added_%s" % type_name(t).to_lower()
		a.stat_key = local_key(t)
		a.display_name = "Added %s Damage" % type_name(t)
		a.description = template(t, true)
		a.value_min = r["lo_min"]
		a.value_max = r["lo_max"]
		a.is_prefix = true
		a.is_generic = true
		a.is_local = true
		a.damage_type = t as Constants.DamageType
		out.append(a)
	return out

## AFFIX_POOL-style entries for rings ("to Attacks").
static func ring_pool_entries() -> Array:
	var out := []
	for t: int in PROFILES:
		var r := range_at(t, TOP_LEVEL, true)
		out.append({"stat_key": global_key(t), "tier1_min": r["lo_min"], "tier1_max": r["lo_max"], "desc": template(t, false),
			"applies_to": ["item"], "slots": [Constants.EquipmentSlot.RING], "brand_tags": [type_name(t).to_lower()], "flat_damage": t})
	return out

## Re-rolls a crafted or library-rolled flat line at `level`.
static func reroll(affix: ItemAffix, level: int, two_handed: bool = false, rng: RandomNumberGenerator = null) -> void:
	var t := type_of_key(affix.stat_key)
	if t == -1:
		return
	var fresh := roll(t, level, is_local_key(affix.stat_key), two_handed, 1.0, rng)
	affix.value = fresh.value
	affix.value_high = fresh.value_high
	affix.value_min = fresh.value_min
	affix.value_max = fresh.value_max
	affix.value_high_min = fresh.value_high_min
	affix.value_high_max = fresh.value_high_max
	affix.damage_type = fresh.damage_type
	affix.is_local = fresh.is_local
	affix.description = fresh.description
	affix.tier = 0
