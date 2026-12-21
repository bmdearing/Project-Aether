extends Resource
class_name Ability
## A spell. Damage comes from its per-level base damage
## (base_damage_min/max); tags decide which gear modifiers apply.

@export var ability_id: String
@export var display_name: String
@export var description: String                 # player-facing flavor text only - no tips/cross-refs per style rules
@export var damage_type: Constants.DamageType
@export var cooldown_seconds: float = 0.0
@export var resource_cost: float = 0.0
@export var can_trigger_riposte: bool = false
@export var is_auto_cast_eligible: bool = true   # false for e.g. Riposte itself
@export var applies_status_effects: Array[String] = []  # status effect ids, e.g. "chill", "ignite"
## Chance each applies_status_effects entry lands per hit, before the
## caster's "+% chance to cause X" gear.
@export var status_chance: float = 0.25
## Each point of hit damage counts this much toward the Ailment Threshold
## for this spell's own ailments (Frost Nova freezes far sooner).
@export var ailment_buildup_weight: float = 1.0
## Set on a cast's copy (CasterStance Pallid page): these always land.
var guaranteed_statuses: Array[String] = []
## Hold the hotkey to aim a ground reticle, release to cast there.
@export var is_ground_targeted: bool = false
## An Unleash conduit's stance fires several copies of it.
@export var unleashable: bool = false
## Per-cast "more" damage multiplier set on a cast's copy (CasterStance buffs).
var extra_more: float = 1.0

## Skills (not Spells): need a melee weapon in the main hand (one of
## skill_weapon_types when listed), play its swing, and take
## attack_time_multiplier x that weapon's swing time (after attack speed)
## instead of a cast time. PlayerAbilityCast sets skill_cast_time per cast.
@export var is_skill: bool = false
@export var skill_weapon_types: Array[String] = []
@export var attack_time_multiplier: float = 1.0
var skill_cast_time: float = -1.0

## Why `weapon` can't use this Skill, or "" when it can.
func skill_weapon_error(weapon: Weapon) -> String:
	if weapon == null or weapon.is_ranged or weapon.is_conduit or not weapon.can_attack():
		return "Needs a melee weapon"
	if not skill_weapon_types.is_empty() and not skill_weapon_types.has(weapon.weapon_type):
		return "Needs a " + ", ".join(skill_weapon_types)
	return ""

## AoE radius in meters - invented, not doc-sourced, loosely sized off
## each ability's flavor text.
@export var radius: float = 5.0

## CAST_TIME waits out an interruptible windup (CastTimeHandler). CHANNELED
## fires immediately like INSTANT; channel loops live in PlayerAbilityCast.
enum CastType { INSTANT, CAST_TIME, CHANNELED }
@export var cast_type: CastType = CastType.INSTANT
@export var base_cast_time: float = 0.0       # seconds - CAST_TIME only
@export var base_recovery_time: float = 0.3   # fixed post-cast lockout - not yet consumed anywhere
@export var channel_duration: float = 0.0     # seconds - CHANNELED only, not yet consumed anywhere

@export var base_crit_chance: float = 0.05

## Base damage per hit at level 1, before any modifier.
@export var base_damage_min: float = 0.0
@export var base_damage_max: float = 0.0
## Flat damage each level adds to the base (level_steps() levels' worth).
## Left at 0 on a damaging spell, it falls back to DEFAULT_PER_LEVEL_SHARE x base.
@export var damage_per_level_min: float = 0.0
@export var damage_per_level_max: float = 0.0

## What this spell is, and so which modifiers apply to it (see TAG_*).
## The damage type and "Spell" are implied and not listed here.
@export var tags: Array[StringName] = []

## Limit-tagged spells: how many can be active at once, before bonuses.
@export var base_limit: int = 0

## Skill web points spent (SkillWeb): node id -> points. Lives on the shared
## .tres like level; GameState.skill_webs persists it.
var web_points: Dictionary = {}

## Sum of an effect's per-point value over every allocated web node.
func web_value(effect: StringName) -> float:
	if web_points.is_empty():
		return 0.0
	var total := 0.0
	for node: SkillWeb.WebNode in SkillWeb.nodes_for(self):
		if node.effect == effect and web_points.has(node.id):
			total += node.per_point * int(web_points[node.id])
	return total

## A behaviour-changing web node (twist) has a point in it.
func has_twist(node_id: String) -> bool:
	return int(web_points.get(node_id, 0)) > 0

## Cast time after the web's Swiftness (cast speed) and gear.
func get_cast_time(stat_sheet: StatSheet = null) -> float:
	if is_skill and skill_cast_time >= 0.0:
		return skill_cast_time
	var t := base_cast_time / (1.0 + web_value(SkillWeb.COOLDOWN) / 100.0)
	return stat_sheet.get_effective_cast_time(t) if stat_sheet else t

const TAG_AREA := &"area"
const TAG_PROJECTILE := &"projectile"
const TAG_DURATION := &"duration"
const TAG_LIMIT := &"limit"
const TAG_CHANNELLING := &"channelling"
const TAG_MOVEMENT := &"movement"
const TAG_UTILITY := &"utility"
const TAG_WARCRY := &"warcry"
const TAG_MINION := &"minion"
const TAG_CURSE := &"curse"
const TAG_AURA := &"aura"
const TAG_NAMES := {
	TAG_AREA: "Area of Effect", TAG_PROJECTILE: "Projectile", TAG_DURATION: "Duration",
	TAG_LIMIT: "Limit", TAG_CHANNELLING: "Channelling", TAG_MOVEMENT: "Movement", TAG_UTILITY: "Utility",
	TAG_WARCRY: "Warcry", TAG_MINION: "Minion", TAG_CURSE: "Curse", TAG_AURA: "Aura",
}

## Spell level 1-20, raised with gold + Crystallized Aether. Gear's
## "+N to level of Spells" adds on top (get_effective_level()) and can push
## past MAX_LEVEL, where the over-cap bonuses below apply. Lives on the
## shared .tres; GameState.ability_levels persists it.
@export var level: int = 1
## Arkanus spells: always this level (> 0), ignoring gear's +levels, and
## always this Mana cost (>= 0), ignoring cost growth and reduction.
@export var fixed_level: int = 0
@export var fixed_mana_cost: float = -1.0
const MAX_LEVEL := 20
## Fallback per-level damage as a share of the level 1 base (x6.07 at 20).
const DEFAULT_PER_LEVEL_SHARE := 0.2668
## Levels past MAX_LEVEL add more than one level's worth each: the n-th adds
## 1 + OVERCAP_RATE_MAX x n / (n + OVERCAP_RATE_HALF) (x1.4, x1.67, x1.86 ...
## approaching x3).
const OVERCAP_RATE_MAX := 2.0
const OVERCAP_RATE_HALF := 4.0

## Damage of the n-th level past MAX_LEVEL, in levels' worth.
static func overcap_rate(n: int) -> float:
	return 1.0 + OVERCAP_RATE_MAX * n / (n + OVERCAP_RATE_HALF)

## Levels' worth of per-level damage at `at_level` (0 at level 1): one per
## level up to MAX_LEVEL, then overcap_rate() each.
static func level_steps(at_level: int) -> float:
	var steps := float(clampi(at_level, 1, MAX_LEVEL) - 1)
	for n in range(1, at_level - MAX_LEVEL + 1):
		steps += overcap_rate(n)
	return steps

## Levels' worth the level after `at_level` adds.
static func next_level_steps(at_level: int) -> float:
	return level_steps(at_level + 1) - level_steps(at_level)

## Flat (min, max) damage one level adds.
func get_damage_per_level() -> Vector2:
	if damage_per_level_min > 0.0 or damage_per_level_max > 0.0:
		return Vector2(damage_per_level_min, damage_per_level_max)
	return Vector2(base_damage_min, base_damage_max) * DEFAULT_PER_LEVEL_SHARE

## Per level above MAX_LEVEL (damage comes from level_steps()).
const OVERCAP_AREA := 0.02
const OVERCAP_DURATION := 0.03
const OVERCAP_PROJECTILE_SPEED := 0.03
const OVERCAP_COOLDOWN_REDUCTION := 0.01
const OVERCAP_LEVELS_PER_LIMIT := 4

## Upgrade cost from level L to L+1: cheap at 1, ~120 Aether for 19 -> 20.
const AETHER_COST_MIN := 2.0
const AETHER_COST_MAX := 120.0
const AETHER_COST_CURVE := 1.6
## Level-up coin cost in Copper: GOLD_COST_BASE x level ^ GOLD_COST_EXPONENT.
const GOLD_COST_BASE := 200.0
const GOLD_COST_EXPONENT := 1.4
const AETHER_CURRENCY := &"crystallized_aether"

func get_effective_level(stat_sheet: StatSheet) -> int:
	if fixed_level > 0:
		return fixed_level
	if stat_sheet == null:
		return level
	return level + stat_sheet.get_skill_level_bonus(damage_type) + int(stat_sheet.get_misc_bonus(FateStars.ability_level_key(ability_id)))

func get_levels_over_cap(stat_sheet: StatSheet) -> int:
	return maxi(get_effective_level(stat_sheet) - MAX_LEVEL, 0)

func get_status_chance(effect_id: String) -> float:
	return 1.0 if guaranteed_statuses.has(effect_id) else status_chance + web_value(SkillWeb.STATUS_CHANCE) / 100.0

## Rolls this spell's statuses, then the caster's gear-only ailment chances.
func apply_statuses(enemy: Enemy, source: Node, hit_damage: float) -> void:
	if enemy == null or enemy.status_effects == null:
		return
	for effect_id in applies_status_effects:
		enemy.status_effects.try_apply(effect_id, source, hit_damage, get_status_chance(effect_id.trim_prefix("enhanced:")), ailment_buildup_weight)
	enemy.status_effects.roll_gear_ailments(source, hit_damage, damage_type, applies_status_effects)

func has_tag(tag: StringName) -> bool:
	return tags.has(tag)

## Player-facing tag list: Spell (or Skill), the listed tags, then the damage type.
func get_tag_names() -> PackedStringArray:
	var names := PackedStringArray(["Skill" if is_skill else "Spell"])
	for tag in tags:
		names.append(TAG_NAMES.get(tag, String(tag).capitalize()))
	if deals_damage():
		names.append(Constants.DAMAGE_TYPE_NAME.get(damage_type, "?"))
	return names

func deals_damage() -> bool:
	return is_skill or base_damage_max > 0.0

func get_base_damage_range(stat_sheet: StatSheet = null) -> Vector2:
	if is_skill:
		var w := skill_weapon()
		return (w.get_hit_range(stat_sheet) if stat_sheet else w.get_damage_range()) * skill_motion(w, stat_sheet) if w else Vector2.ZERO
	return Vector2(base_damage_min, base_damage_max) + get_damage_per_level() * level_steps(get_effective_level(stat_sheet))

func get_effective_cooldown(stat_sheet: StatSheet = null) -> float:
	var reduction := get_levels_over_cap(stat_sheet) * OVERCAP_COOLDOWN_REDUCTION + web_value(SkillWeb.COOLDOWN) / 100.0
	if stat_sheet:
		reduction += stat_sheet.get_misc_bonus("cooldown_recovery_rate") / 100.0
	return cooldown_seconds / (1.0 + maxf(reduction, 0.0))

## Cooldown after level/gear reduction and action speed, with the total
## reduction capped at Constants.MAX_COOLDOWN_REDUCTION.
func get_final_cooldown(action_speed_multiplier: float, stat_sheet: StatSheet = null) -> float:
	var safe_multiplier: float = max(action_speed_multiplier, 0.01)
	var reduced: float = get_effective_cooldown(stat_sheet) / safe_multiplier
	var floor_cooldown := cooldown_seconds * (1.0 - Constants.MAX_COOLDOWN_REDUCTION)
	return max(reduced, floor_cooldown)

## v4.72: each level past the first costs MANA_GROWTH_PER_LEVEL more (x1.76 at
## level 20), so a high-level spell can't be cast endlessly for free.
const MANA_GROWTH_PER_LEVEL := 0.04

func get_mana_cost(stat_sheet: StatSheet = null) -> float:
	if fixed_mana_cost >= 0.0:
		return fixed_mana_cost
	return resource_cost * (1.0 + MANA_GROWTH_PER_LEVEL * maxi(level - 1, 0)) * get_mana_cost_multiplier(stat_sheet)

## Gear's mana cost reduction and the web's Efficiency, without the level
## growth (also scales aura drains).
func get_mana_cost_multiplier(stat_sheet: StatSheet = null) -> float:
	var reduction := stat_sheet.get_misc_bonus("mana_cost_reduction") / 100.0 if stat_sheet else 0.0
	var wellspring := stat_sheet.spell_cost_reduction if stat_sheet and not is_skill else 0.0
	return (1.0 - clampf(reduction, -1.0, 0.75)) * (1.0 - clampf(web_value(SkillWeb.MANA_COST) / 100.0, 0.0, 0.6)) * (1.0 - wellspring)  # negative = costs more (Crown of the Ninth Bell)

func get_radius(stat_sheet: StatSheet = null) -> float:
	if not has_tag(TAG_AREA):
		return radius
	var bonus := get_levels_over_cap(stat_sheet) * OVERCAP_AREA + web_value(SkillWeb.AREA) / 100.0
	if stat_sheet:
		bonus += stat_sheet.get_misc_bonus("increased_aoe_radius") / 100.0
	return radius * (1.0 + bonus)

func get_duration_multiplier(stat_sheet: StatSheet = null) -> float:
	if not has_tag(TAG_DURATION):
		return 1.0
	var bonus := get_levels_over_cap(stat_sheet) * OVERCAP_DURATION + web_value(SkillWeb.DURATION) / 100.0
	if stat_sheet:
		bonus += stat_sheet.get_misc_bonus("skill_effect_duration") / 100.0
	return 1.0 + bonus

func get_projectile_speed_multiplier(stat_sheet: StatSheet = null) -> float:
	if not has_tag(TAG_PROJECTILE):
		return 1.0
	var bonus := get_levels_over_cap(stat_sheet) * OVERCAP_PROJECTILE_SPEED + web_value(SkillWeb.PROJECTILE_SPEED) / 100.0
	if stat_sheet:
		bonus += (stat_sheet.get_misc_bonus("projectile_speed") - stat_sheet.get_misc_bonus("reduced_projectile_speed")) / 100.0
	return maxf(1.0 + bonus, 0.2)

func get_limit(stat_sheet: StatSheet = null) -> int:
	return base_limit + get_levels_over_cap(stat_sheet) / OVERCAP_LEVELS_PER_LIMIT + int(web_value(SkillWeb.LIMIT))

func can_upgrade() -> bool:
	return level < MAX_LEVEL

func get_upgrade_gold_cost() -> int:
	return int(round(GOLD_COST_BASE * pow(level, GOLD_COST_EXPONENT)))

func get_upgrade_aether_cost() -> int:
	var t := float(level - 1) / float(MAX_LEVEL - 2)
	return int(round(AETHER_COST_MIN + (AETHER_COST_MAX - AETHER_COST_MIN) * pow(clampf(t, 0.0, 1.0), AETHER_COST_CURVE)))

## Every "increased" modifier this spell's tags let in, as percents.
func _increased_percents(stat_sheet: StatSheet) -> Array[float]:
	var increased: Array[float] = [
		stat_sheet.get_chain_bonus(damage_type) * 100.0,
		stat_sheet.get_spell_power_from_stats() * 100.0,
		stat_sheet.get_misc_bonus("increased_spell_damage"),
		stat_sheet.conduit_spell_damage_bonus,
		stat_sheet.get_increased_damage_percent(damage_type, false),
	]
	if stat_sheet.in_stance:
		increased.append(stat_sheet.get_misc_bonus("spell_damage_in_stance"))
	if has_tag(TAG_AREA):
		increased.append(stat_sheet.get_misc_bonus("increased_area_damage"))
	return increased

## This ability's whole increased pool in percent: a spell's own, or for a
## Skill its weapon's.
func increased_percent(stat_sheet: StatSheet) -> float:
	if is_skill:
		var w := skill_weapon()
		return w.increased_percent(stat_sheet) if w else 0.0
	var total := 0.0
	for pct in _increased_percents(stat_sheet):
		total += pct
	return total

## Share of flat added damage a hit of this spell gets: its own level 1 base
## against ADDED_DAMAGE_REFERENCE, so fast small hits (Spark) get less per hit.
const ADDED_DAMAGE_REFERENCE := 30.0

func added_damage_effectiveness() -> float:
	return (base_damage_min + base_damage_max) * 0.5 / ADDED_DAMAGE_REFERENCE

func _base_hit(base_damage: float, stat_sheet: StatSheet) -> Dictionary:
	base_damage += stat_sheet.added_damage_from_mana("mana_as_spell_damage") * added_damage_effectiveness()
	var more: Array[float] = [extra_more, stat_sheet.outgoing_more_multiplier(damage_type), 1.0 + web_value(SkillWeb.MORE_DAMAGE) / 100.0, web_twist_more()]
	var result: DamageCalculator.DamageResult = DamageCalculator.calculate(
		base_damage, 1.0, _increased_percents(stat_sheet), more, damage_type
	)
	return {
		"base_damage": result.final_damage,
		"crit_chance": get_crit_chance(stat_sheet),
		"crit_damage_multiplier": stat_sheet.get_crit_damage_multiplier(),
	}

## The live Critical Strike Chance a hit rolls against: base + Precision
## points, times Agility/gear increased crit. A Skill uses its weapon's crit.
func get_crit_chance(stat_sheet: StatSheet) -> float:
	var bonus := stat_sheet.finesse_crit_bonus if stat_sheet else 0.0
	if is_skill:
		var w := skill_weapon()
		return DamageCalculator.get_crit_chance(w.get_local_crit_chance(), bonus) if w else 0.0
	return DamageCalculator.get_crit_chance(base_crit_chance + web_value(SkillWeb.CRIT) / 100.0, bonus)

## "More" damage from twists that trade something for damage.
func web_twist_more() -> float:
	var more := 1.0
	if has_twist("heavy_mass"):
		more *= 1.6
	if has_twist("overcharge"):
		more *= 1.3
	if has_twist("blue_flame"):
		more *= 1.4
	return more

## Expected value (range midpoint, with crit).
func predict_damage(stat_sheet: StatSheet) -> float:
	if stat_sheet == null:
		return 0.0
	if is_skill:
		var w := skill_weapon()
		return w.predict_damage(skill_motion(w, stat_sheet), stat_sheet) * skill_more(stat_sheet) if w else 0.0
	var r := get_base_damage_range(stat_sheet)
	var hit := _base_hit((r.x + r.y) / 2.0, stat_sheet)
	return DamageCalculator.get_expected_damage(hit["base_damage"], hit["crit_chance"], hit["crit_damage_multiplier"])

## Non-crit (min, max) a cast deals with every modifier applied - for cards.
func predict_damage_range(stat_sheet: StatSheet) -> Vector2:
	if stat_sheet == null:
		return get_base_damage_range()
	if is_skill:
		var w := skill_weapon()
		return w.predict_damage_range(skill_motion(w, stat_sheet), stat_sheet) * skill_more(stat_sheet) if w else Vector2.ZERO
	var r := get_base_damage_range(stat_sheet)
	return Vector2(_base_hit(r.x, stat_sheet)["base_damage"], _base_hit(r.y, stat_sheet)["base_damage"])

func roll_damage(stat_sheet: StatSheet) -> Dictionary:
	if stat_sheet == null:
		return {"final_damage": 0.0, "is_critical": false}
	if is_skill:
		return _roll_skill(stat_sheet)
	var r := get_base_damage_range(stat_sheet)
	var hit := _base_hit(randf_range(r.x, r.y), stat_sheet)
	stat_sheet.note_hit_increased(damage_type, increased_percent(stat_sheet))
	return DamageCalculator.apply_crit(hit["base_damage"], hit["crit_chance"], hit["crit_damage_multiplier"])

## ---- Skill damage: the main-hand weapon's hit (every attack modifier and
## its crit), turned into this Skill's damage type, at skill_motion(): the
## weapon type's own swing motion value (PlayerMeleeAttack) x
## skill_motion_value, + SKILL_MOTION_PER_LEVEL per level_steps(). Then the
## web's "more" damage. Spell damage modifiers don't apply.
@export var skill_motion_value: float = 1.0
const SKILL_MOTION_PER_LEVEL := 0.03

func skill_motion(weapon: Weapon, stat_sheet: StatSheet = null) -> float:
	return PlayerMeleeAttack.WEAPON_TYPE_MOTION_VALUE.get(weapon.weapon_type, 2.0) * skill_motion_value * (1.0 + SKILL_MOTION_PER_LEVEL * level_steps(get_effective_level(stat_sheet)))

## The Skill's "more" damage, times increased Area damage folded into the
## weapon's increased pool for an Area Skill.
func skill_more(stat_sheet: StatSheet) -> float:
	var more := extra_more * (1.0 + web_value(SkillWeb.MORE_DAMAGE) / 100.0) * web_twist_more()
	if has_tag(TAG_AREA) and stat_sheet:
		var w := skill_weapon()
		if w:
			more *= StatSheet.fold_increased(w.increased_percent(stat_sheet), stat_sheet.get_misc_bonus("increased_area_damage"))
	return more

## The player's main-hand weapon as this Skill's damage type, or null when
## it can't use the Skill.
func skill_weapon() -> Weapon:
	var equipment = GameState.player_equipment
	var weapon: Weapon = equipment.primary_weapon if equipment else null
	if skill_weapon_error(weapon) != "":
		return null
	var copy := weapon.duplicate() as Weapon
	copy.infused_damage_type = damage_type
	copy.skill_flat_crit = web_value(SkillWeb.CRIT) / 100.0
	return copy

func _roll_skill(stat_sheet: StatSheet) -> Dictionary:
	var w := skill_weapon()
	if w == null:
		return {"final_damage": 0.0, "is_critical": false, "crit_multiplier": 1.0}
	var hit := w.roll_damage(skill_motion(w, stat_sheet), stat_sheet)
	hit["final_damage"] = float(hit["final_damage"]) * skill_more(stat_sheet)
	return hit
