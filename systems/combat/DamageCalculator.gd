extends RefCounted
class_name DamageCalculator
## Damage formula:
##   Final Damage = Base x Motion Value x (1 + sum Increased%) x
##     product(More multipliers)
## Weapon._base_hit() folds only local Weapon Damage and quality into the base.
## Strength (attacks) and Intellect (spells) are ordinary increases in the
## pool. Increases learnt after the roll (Riposte, Minion, Ailment,
## conditional) join it through StatSheet.fold_increased().
## Increased% is an additive pool, More multipliers stack multiplicatively.

class DamageResult:
	var final_damage: float = 0.0
	var damage_type: Constants.DamageType
	var breakdown: Dictionary = {}   # for the debug overlay

static func calculate(
	base_weapon_damage: float,
	motion_value: float,
	increased_percents: Array[float],   # additive pool, each e.g. 8.0 for 8%
	more_multipliers: Array[float],     # each e.g. 1.3 for a 30% More multiplier
	damage_type: Constants.DamageType
) -> DamageResult:
	var increased_sum := 0.0
	for pct in increased_percents:
		increased_sum += pct
	var increased_multiplier := 1.0 + (increased_sum / 100.0)

	var more_multiplier := 1.0
	for m in more_multipliers:
		more_multiplier *= m

	var result := DamageResult.new()
	result.damage_type = damage_type
	result.final_damage = base_weapon_damage * motion_value * increased_multiplier * more_multiplier
	result.breakdown = {
		"base_weapon_damage": base_weapon_damage,
		"motion_value": motion_value,
		"increased_multiplier": increased_multiplier,
		"more_multiplier": more_multiplier,
	}
	return result

## Damage Reduction = Armor / (Armor + ARMOUR_HIT_FACTOR x Hit Damage), for all
## Physical types. v5.3.2: 6 -> 30, armour about 5x weaker everywhere (starter
## gear was stopping ~80% of on-level hits).
const ARMOUR_HIT_FACTOR := 30.0

static func physical_mitigation(armor: float, hit_damage: float) -> float:
	if armor <= 0.0 or hit_damage <= 0.0:
		return 0.0
	return armor / (armor + ARMOUR_HIT_FACTOR * hit_damage)

## The player's Armour (v5.5): the hit is measured in level-1 units, divided
## by the attacker's AreaLevel.damage_scale(), so bases stay small while
## monster damage compounds. Tier damage and the level-gap multiplier stay in
## the hit, so they still punch through.
const PLAYER_ARMOUR_HIT_FACTOR := 50.0
const PLAYER_ARMOUR_CAP := 0.9

static func player_physical_mitigation(armor: float, hit_damage: float, attacker_level: int) -> float:
	if armor <= 0.0 or hit_damage <= 0.0:
		return 0.0
	var relative_hit := hit_damage / AreaLevel.damage_scale(attacker_level)
	return minf(armor / (armor + PLAYER_ARMOUR_HIT_FACTOR * relative_hit), PLAYER_ARMOUR_CAP)

## A standard monster hit in level-1 units, for tooltips and the wiki.
const STANDARD_RELATIVE_HIT := 14.0

## Evasion. Dodge: an attack hit deals nothing. Deflection: the hit lands but is reduced by
## deflection_mitigation(). Caps are hard ceilings on the curves.
const DODGE_CHANCE_DIVISOR := 3800.0
const DODGE_CHANCE_CAP := 0.65
const DEFLECTION_CHANCE_DIVISOR := 2333.0
const DEFLECTION_CHANCE_CAP := 0.75
const DEFLECTION_MITIGATION_DIVISOR := 13000.0
const DEFLECTION_MITIGATION_CAP := 0.35

## Enemy Evasion vs the player's Accuracy: an enemy evades a weapon attack
## with Evasion / (Evasion + Accuracy). Enemy Evasion grows with Area Level
## at the same rate as base Accuracy grows with player level, so an
## unspecced player at a matched level sees the same evade chance throughout
## (Duelist ~21%, typical units 6-9%).
const PLAYER_BASE_ACCURACY := 600.0
const ACCURACY_PER_LEVEL := 36.0
const ACCURACY_PER_AGILITY := 2.0
const ENEMY_EVASION_GROWTH := 0.06
const ENEMY_EVADE_CAP := 0.6

## Enemy Armour grows with Area Level at the rate monster Life does, which is
## the rate an on-level player's hits are fitted to grow, so a unit's
## Armour stops the same share of an on-level hit at every level. Before
## 2026-12-17 it stayed flat: a 400-Armour golem stopped about half of a
## level-1 hit and almost nothing past level 30.
static func enemy_armour_at_level(base_armour: float, level: int) -> float:
	return base_armour * pow(AreaLevel.HEALTH_GROWTH, maxi(level, 1) - 1)

static func enemy_evasion_at_level(base_evasion: float, level: int) -> float:
	return base_evasion * (1.0 + ENEMY_EVASION_GROWTH * (maxi(level, 1) - 1))

static func enemy_evade_chance(evasion: float, accuracy: float) -> float:
	if evasion <= 0.0:
		return 0.0
	return minf(evasion / (evasion + maxf(accuracy, 1.0)), ENEMY_EVADE_CAP)

static func dodge_chance(evasion: float) -> float:
	if evasion <= 0.0:
		return 0.0
	return min(evasion / (evasion + DODGE_CHANCE_DIVISOR), DODGE_CHANCE_CAP)

static func deflection_chance(evasion: float) -> float:
	if evasion <= 0.0:
		return 0.0
	return min(evasion / (evasion + DEFLECTION_CHANCE_DIVISOR), DEFLECTION_CHANCE_CAP)

static func deflection_mitigation(evasion: float) -> float:
	if evasion <= 0.0:
		return 0.0
	return min(evasion / (evasion + DEFLECTION_MITIGATION_DIVISOR), DEFLECTION_MITIGATION_CAP)

## The player's Evasion (v5.5): same curves and caps on the smaller base scale.
## Enemies keep the divisors above.
const PLAYER_DODGE_DIVISOR := 3000.0
const PLAYER_DEFLECTION_CHANCE_DIVISOR := 1845.0
const PLAYER_DEFLECTION_MITIGATION_DIVISOR := 10260.0

static func player_dodge_chance(evasion: float) -> float:
	return minf(evasion / (evasion + PLAYER_DODGE_DIVISOR), DODGE_CHANCE_CAP) if evasion > 0.0 else 0.0

static func player_deflection_chance(evasion: float) -> float:
	return minf(evasion / (evasion + PLAYER_DEFLECTION_CHANCE_DIVISOR), DEFLECTION_CHANCE_CAP) if evasion > 0.0 else 0.0

static func player_deflection_mitigation(evasion: float) -> float:
	return minf(evasion / (evasion + PLAYER_DEFLECTION_MITIGATION_DIVISOR), DEFLECTION_MITIGATION_CAP) if evasion > 0.0 else 0.0

## Negative Resistance (from Shred) amplifies damage taken.
const RESISTANCE_FLOOR := -200.0
const RESISTANCE_CEILING := 95.0
static func resistance_mitigation(resistance_percent: float) -> float:
	return clamp(resistance_percent, RESISTANCE_FLOOR, RESISTANCE_CEILING) / 100.0

## Penetration applies first, then Resistance Shred (Enemy.take_damage()).
## attacker_stats may be null.
static func get_effective_resistance(base_resistance: float, damage_type: Constants.DamageType, attacker_stats: StatSheet, resistance_shred: float = 0.0) -> float:
	var pen: float = attacker_stats.get_penetration(damage_type) if attacker_stats else 0.0
	var after_penetration: float = max(-200.0, base_resistance - pen)
	return after_penetration - resistance_shred

## Physical Shred scales the Armor value itself, not the mitigation percent.
static func get_effective_armor(base_armor: float, attacker_stats: StatSheet) -> float:
	var shred_percent: float = attacker_stats.get_physical_shred() if attacker_stats else 0.0
	return base_armor * (1.0 - shred_percent)

## Increased crit chance multiplies the base, it doesn't add points.
static func get_crit_chance(base_crit_chance: float, finesse_crit_bonus: float) -> float:
	return base_crit_chance * (1.0 + finesse_crit_bonus)

## Base 150% plus "+% to Critical Strike Multiplier" (base_bonus), then
## scaled by the increased Critical Strike Bonus (StatSheet.get_crit_damage_bonus()).
static func get_crit_damage_multiplier(bonus_fraction: float = 0.0, base_bonus: float = 0.0) -> float:
	return (1.5 + base_bonus) * (1.0 + bonus_fraction)

## Resilience / (Resilience + RESILIENCE_DIVISOR), capped at 50%. Reduces DoT ticks.
const RESILIENCE_DIVISOR := 150.0
static func dot_mitigation(resilience: float) -> float:
	if resilience <= 0.0:
		return 0.0
	return min(0.5, resilience / (resilience + RESILIENCE_DIVISOR))

## roll_t: fixed 0.0-1.0 for reproducible rolls, or omit (< 0) to roll randomly.
static func apply_crit(base_damage: float, crit_chance: float, crit_damage_multiplier: float, roll_t: float = -1.0) -> Dictionary:
	var t: float = roll_t if roll_t >= 0.0 else randf()
	var is_critical: bool = t < crit_chance
	return {
		"final_damage": base_damage * crit_damage_multiplier if is_critical else base_damage,
		"is_critical": is_critical,
		"crit_multiplier": crit_damage_multiplier,
	}

## Expected-value blend (not a random roll) for stat-card "Predicted Damage" display.
static func get_expected_damage(base_damage: float, crit_chance: float, crit_damage_multiplier: float) -> float:
	return base_damage * (1.0 + clamp(crit_chance, 0.0, 1.0) * (crit_damage_multiplier - 1.0))
