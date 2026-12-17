extends RefCounted
class_name MobScalingModel
## Paper model of a regular monster against an on-level player, from its
## EnemyDefinition and the live curves (AreaLevel, DamageCalculator).
## The reference player hits so a plain standard unit takes REF_HITS hits,
## with base Accuracy for its level and REF_LIFE_SHARE-sized pools.
## Power = effective Life x damage per second, over the archetype's plain
## unit (multipliers 1, no Armour, Evasion or Ward, melee at REF_COOLDOWN).

const REF_HITS := 4.0
const REF_COOLDOWN := 1.5

## The plain unit's seconds per attack: a melee unit at REF_COOLDOWN.
static func ref_cycle() -> float:
	return REF_COOLDOWN + MELEE_TELEGRAPH + MELEE_STRIKE
const DIR := "res://data/enemies/definitions/"
## Boss adds and summons, tuned with their fights.
const SKIP := ["aurelia_fire_golem", "element_orb", "sand_globe"]

static func regular_ids() -> Array[String]:
	var ids: Array[String] = []
	for file in DirAccess.get_files_at(DIR):
		if not file.ends_with(".tres"):
			continue
		var id := file.get_basename()
		var def := load(DIR + file) as EnemyDefinition
		if def and def.archetype_category != "boss" and not SKIP.has(id):
			ids.append(id)
	ids.sort()
	return ids

static func definition(id: String) -> EnemyDefinition:
	return load(DIR + id + ".tres") as EnemyDefinition

static func player_hit(level: int) -> float:
	return float(Constants.MOB_BASE_HEALTH["standard"]) * AreaLevel.health_scale(level) / REF_HITS

static func player_accuracy(level: int) -> float:
	return DamageCalculator.PLAYER_BASE_ACCURACY + DamageCalculator.ACCURACY_PER_LEVEL * (maxi(level, 1) - 1)

## tier: the Figment Tier ramp on top (the reference player doesn't grow with it).
static func life(def: EnemyDefinition, level: int, tier: int = 0) -> float:
	return float(Constants.MOB_BASE_HEALTH.get(def.archetype_category, 55.0)) * def.health_multiplier * AreaLevel.health_scale(level, tier) * (1.0 + def.ward_percent)

static func armour_share(def: EnemyDefinition, level: int) -> float:
	return DamageCalculator.physical_mitigation(DamageCalculator.enemy_armour_at_level(def.armor_value, level), player_hit(level))

static func evade_chance(def: EnemyDefinition, level: int) -> float:
	return DamageCalculator.enemy_evade_chance(DamageCalculator.enemy_evasion_at_level(def.evasion_value, level), player_accuracy(level))

## Armour only stops physical hits, Evasion only weapon attacks and a front
## guard only hits from the front, so each counts at DEFENCE_WEIGHT (about
## half a mixed build's damage, or half the time spent in front).
const DEFENCE_WEIGHT := 0.5

static func effective_life(def: EnemyDefinition, level: int, tier: int = 0) -> float:
	return life(def, level, tier) / maxf((1.0 - DEFENCE_WEIGHT * armour_share(def, level)) * (1.0 - DEFENCE_WEIGHT * evade_chance(def, level)) * (1.0 - DEFENCE_WEIGHT * def.front_guard), 0.05)

## Life over what a Kinetic weapon hit from the front actually deals.
static func frontal_hits_to_kill(def: EnemyDefinition, level: int, tier: int = 0) -> float:
	return life(def, level, tier) / maxf((1.0 - armour_share(def, level)) * (1.0 - evade_chance(def, level)) * (1.0 - def.front_guard), 0.05) / player_hit(level)

static func hit(def: EnemyDefinition, level: int, tier: int = 0) -> float:
	return float(Constants.MOB_BASE_DAMAGE.get(def.archetype_category, 10.0)) * def.damage_multiplier * AreaLevel.damage_scale(level, tier)

## Seconds per attack: a melee unit winds up (MeleeUnit.tscn's telegraph),
## strikes, then recovers for its attack_cooldown; a ranged one winds up,
## then cools down.
const MELEE_TELEGRAPH := 0.75
const MELEE_STRIKE := 0.15
const RANGED_WINDUP := 0.5

static func cycle(def: EnemyDefinition) -> float:
	return maxf(def.attack_cooldown, 0.3) + (RANGED_WINDUP if def.is_ranged else MELEE_TELEGRAPH + MELEE_STRIKE)

static func dps(def: EnemyDefinition, level: int, tier: int = 0) -> float:
	return hit(def, level, tier) / cycle(def)

## Player hits to kill it.
static func hits_to_kill(def: EnemyDefinition, level: int) -> float:
	return effective_life(def, level) / player_hit(level)

static func plain_power(category: String, level: int) -> float:
	var h := float(Constants.MOB_BASE_HEALTH.get(category, 55.0)) * AreaLevel.health_scale(level)
	var d := float(Constants.MOB_BASE_DAMAGE.get(category, 10.0)) * AreaLevel.damage_scale(level) / ref_cycle()
	return h * d

## Power over its archetype's plain unit (1.0 = on budget).
static func power_index(def: EnemyDefinition, level: int) -> float:
	return effective_life(def, level) * dps(def, level) / plain_power(def.archetype_category, level)

## Budget caps: a unit's effective Life and damage per second may each be at
## most CAP x its archetype's plain unit's, and its power stays in
## [POWER_MIN, POWER_MAX]. FODDER units sit under the floor on purpose.
const CAP := 1.6
const POWER_MIN := 0.85
const POWER_MAX := 1.9
const FODDER := ["unchartered_peon"]
const PROBE_LEVEL := 50

static func life_ratio(def: EnemyDefinition, level: int = PROBE_LEVEL) -> float:
	return effective_life(def, level) / (float(Constants.MOB_BASE_HEALTH.get(def.archetype_category, 55.0)) * AreaLevel.health_scale(level))

static func dps_ratio(def: EnemyDefinition, level: int = PROBE_LEVEL) -> float:
	return dps(def, level) * ref_cycle() / (float(Constants.MOB_BASE_DAMAGE.get(def.archetype_category, 10.0)) * AreaLevel.damage_scale(level))

## [health_multiplier, damage_multiplier] that bring def inside the budget.
static func fitted(def: EnemyDefinition) -> Array[float]:
	var h := def.health_multiplier
	var d := def.damage_multiplier
	var lr := life_ratio(def)
	var dr := dps_ratio(def)
	if lr > CAP:
		h *= CAP / lr
		lr = CAP
	if dr > CAP:
		d *= CAP / dr
		dr = CAP
	var power := lr * dr
	if power > POWER_MAX:
		# Trim whichever ratio is larger.
		if lr >= dr:
			h *= POWER_MAX / power
		else:
			d *= POWER_MAX / power
	elif power < POWER_MIN and not FODDER.has(def.resource_path.get_file().get_basename()):
		d *= POWER_MIN / power
	return [snappedf(h, 0.05), snappedf(d, 0.05)]
