extends Node
class_name StatusEffectComponent
## Status effects on a Player or Enemy. Ailments (AILMENT_IDS) roll to land
## (try_apply()); stance riders always land. Numbers are placeholders.

signal effect_applied(effect_id: String)
signal effect_expired(effect_id: String)

const IGNITE_DURATION := 4.0
## Bleed: Physical DoT that ignores Armor.
const BLEED_DURATION := 4.0
## Each stack strips Armor; every new stack refreshes the duration.
const ARMOR_SHRED_PER_STACK := 0.15
const ARMOR_SHRED_MAX_STACKS := 5
const ARMOR_SHRED_DURATION := 6.0
## Machine Pistol Suppression: -8% move speed per stack, up to 5, 3 s.
const SUPPRESSED_SLOW_PER_STACK := 0.08
const SUPPRESSED_MAX_STACKS := 5
const SUPPRESSED_DURATION := 3.0
## Pallid: reduced damage dealt.
const PALLID_DAMAGE_REDUCTION := 0.2
const PALLID_DURATION := 4.0
## "enhanced:<id>" (Fetish's Status Amplifier page) lasts this much longer.
const ENHANCED_DURATION_MULTIPLIER := 1.5
## Damage over time is dealt every frame (damage per second x frame time);
## its damage events and numbers are batched this often.
const DOT_REPORT_INTERVAL := 0.5
const BLEED_DAMAGE_PERCENT := 1.0
const IGNITE_DAMAGE_PERCENT := 0.9  # total DoT damage = 90% of the triggering hit, spread across the duration

const CHILL_DURATION := 2.5
const CHILL_MOVE_SLOW_PERCENT := 0.35
const CHILL_STACKS_TO_FREEZE := 3

const FREEZE_DURATION := 1.2

const ELECTROCUTE_DURATION := 1.0

## Bosses: once Electrocute or Freeze wears off they are Steadfast (immune to
## both) for this long, so stuns can't be chained.
const BOSS_STUN_IMMUNITY := 6.0
const BOSS_STUN_EFFECTS := ["electrocute", "freeze"]

const UNRAVELING_DURATION := 5.0
const UNRAVELING_DAMAGE_TAKEN_PERCENT := 0.3  # all Esoteric damage

## Aetherburn: an Aetheric DoT (the hit's share spread over its duration) that
## also burns the target's Ward (an enemy) or Mana (the player) by as much.
const AETHERBURN_DURATION := 4.0
const AETHERBURN_DAMAGE_PERCENT := 0.8

## Caltrops' slow, refreshed every tick while standing in the field, so the
## duration only needs to outlast one tick.
const SLOW_DURATION := 0.75
const SLOW_MOVE_SLOW_PERCENT := 0.35

## Shock: more damage taken of every type; doesn't stun, unlike Electrocute.
const SHOCK_DURATION := 4.0
const SHOCK_DAMAGE_INCREASE := 0.25

## Scorch: stacking Fire damage taken (Ignite ticks included). Each
## application refreshes every stack.
const SCORCH_DURATION := 4.0
const SCORCH_MAX_STACKS := 5
const SCORCH_DAMAGE_PER_STACK := 0.08

## Resistance Shred: each application is an independent source.
const RESISTANCE_SHRED_DURATION := 8.0

## Curses (PlayerAbilityCast._cast_curse()): timed debuffs whose strength is
## set per cast (apply_curse()). Values are at strength 1.
const MEAGER_DAMAGE_DEALT := 0.15
const MEAGER_EVASION := 0.3
const FRACTURING_ARMOR := 0.3
const FRACTURING_PHYSICAL_TAKEN := 0.15
const DECOMPOSE_RESISTANCE := 25.0
const ELEMENTAL_FRAGILITY_RESISTANCE := 20.0
## Linger: a Pale damage-over-time spell effect (not a curse) that boggles the mind (slower
## movement and actions). PlayerAbilityCast spreads it when the target dies.
const LINGER_SLOW := 0.25

## Ailment Threshold: a non-damaging ailment (THRESHOLD_AILMENT_IDS) lands
## only once the hits that could cause it have built up this much damage on
## the owner; a successful chance roll then lands it and spends the build-up.
## Damaging ailments and zero-damage applications (field ticks, stance
## riders) skip it. Enemies: a share of max Life, more for rarer and bosses.
## The player: half max Life plus gear (ailment_threshold[_increased]).
const THRESHOLD_AILMENT_IDS := ["chill", "freeze", "shock", "electrocute", "unraveling", "pallid", "scorch"]
const ENEMY_THRESHOLD_LIFE_SHARE := 0.25
const ENEMY_THRESHOLD_RARITY := {
	Constants.EnemyRarity.NORMAL: 1.0, Constants.EnemyRarity.ELITE: 1.3,
	Constants.EnemyRarity.CHAMPION: 1.6, Constants.EnemyRarity.ASCENDANT: 2.0,
}
const ENEMY_THRESHOLD_BOSS := 2.5
const PLAYER_THRESHOLD_LIFE_SHARE := 0.5
## Each Chill needs this share of the threshold, so a Freeze (three Chills)
## costs one full threshold.
const CHILL_THRESHOLD_SHARE := 1.0 / 3.0
## Build-up holds this long after the last hit, then drains this share per second.
const BUILDUP_HOLD := 3.0
const BUILDUP_DRAIN := 0.5
## Category of each ailment, for the player's "reduced effect of X Ailments".
const AILMENT_CATEGORY_TYPE := {
	"ignite": Constants.DamageType.FIRE, "scorch": Constants.DamageType.FIRE,
	"chill": Constants.DamageType.COLD, "freeze": Constants.DamageType.COLD,
	"shock": Constants.DamageType.LIGHTNING, "electrocute": Constants.DamageType.LIGHTNING,
	"bleed": Constants.DamageType.KINETIC, "aetherburn": Constants.DamageType.AETHERIC,
	"unraveling": Constants.DamageType.ENTROPIC, "pallid": Constants.DamageType.PALE,
}
const REDUCED_EFFECT_KEYS := {
	Constants.DamageCategory.PHYSICAL: "reduced_physical_ailment_effect",
	Constants.DamageCategory.ELEMENTAL: "reduced_elemental_ailment_effect",
	Constants.DamageCategory.ESOTERIC: "reduced_esoteric_ailment_effect",
}
## Scales this owner's Ailment Threshold (tests set 0 for huge-Life dummies).
var threshold_scale := 1.0
var _buildup: Dictionary = {}  # effect_id -> damage built up
var _forced := false

## A scripted effect that always lands (a boss's guaranteed Freeze): skips the
## Ailment Threshold, though Unaffected and ignore chance still apply.
func apply_forced(effect_id: String, source: Node = null, hit_damage: float = 0.0) -> void:
	_forced = true
	apply_effect(effect_id, source, hit_damage)
	_forced = false

var _buildup_hold := 0.0

## Effects this owner ignores (an Ascendant Juggernaut's crowd control).
var immune_to: Array = []
var _timers: Dictionary = {}  # effect_id -> float seconds remaining
var _chill_stacks: int = 0
var _scorch_stacks: int = 0
## Damage per second of each damaging effect while it lasts.
var _ignite_dps: float = 0.0
var _ignite_source: Node
var _bleed_dps: float = 0.0
var _bleed_source: Node
## The running Bleed's whole damage (per second x its full duration), for Rake.
var _bleed_total: float = 0.0
var _aetherburn_dps: float = 0.0
var _aetherburn_source: Node
var _linger_dps: float = 0.0
var _linger_source: Node
## Forbidden Flame on an enemy (Arkanus' Elemental Fire): Fire damage per second.
## The player's own Forbidden Fire burns through ForbiddenFire.gd instead.
var _forbidden_dps: float = 0.0
var _forbidden_source: Node
## Damage over time waiting to be reported: key -> {"amount", "elapsed", "type", "source"}.
var _dot_report: Dictionary = {}
## effect_id -> strength when applied (1.0 = base), from the source's
## "effectiveness" gear (effect_multiplier()).
var _magnitude: Dictionary = {}
var _armor_shred_stacks: int = 0
## Earth's Answer (Sundering web node): a share of Armour broken for
## EARTH_BREAK_DURATION. A stronger break replaces a weaker one; any hit refreshes it.
const EARTH_BREAK_DURATION := 6.0
var _earth_break := 0.0
var _earth_break_left := 0.0
var _suppressed_stacks: int = 0
var _resistance_shred_sources: Array = []  # each {"value": float, "remaining": float}

@onready var _owner: Node = get_parent()

func _process(delta: float) -> void:
	_burn(delta)
	for effect_id in _timers.keys().duplicate():
		_timers[effect_id] -= delta
		if _timers[effect_id] <= 0.0:
			_expire(effect_id)
	_tick_resistance_shred(delta)
	if _earth_break_left > 0.0:
		_earth_break_left -= delta
		if _earth_break_left <= 0.0:
			_earth_break = 0.0
	_drain_buildup(delta)

func _drain_buildup(delta: float) -> void:
	if _buildup.is_empty():
		return
	_buildup_hold -= delta
	if _buildup_hold > 0.0:
		return
	for id in _buildup.keys():
		_buildup[id] *= maxf(1.0 - BUILDUP_DRAIN * delta, 0.0)
		if _buildup[id] < 1.0:
			_buildup.erase(id)

## The damage hits must build up before effect_id can land on this owner.
func ailment_threshold(effect_id: String = "") -> float:
	var threshold := 0.0
	if _owner is Player:
		var sheet: StatSheet = _owner.stat_sheet
		threshold = _owner.health.max_health * PLAYER_THRESHOLD_LIFE_SHARE + sheet.get_misc_bonus("ailment_threshold")
		threshold *= 1.0 + sheet.get_misc_bonus("ailment_threshold_increased") / 100.0
	elif _owner is Enemy:
		var enemy := _owner as Enemy
		var mult := ENEMY_THRESHOLD_BOSS if enemy.rank == Constants.EnemyRank.BOSS else 1.0
		if enemy.rarity_component:
			mult = maxf(mult, ENEMY_THRESHOLD_RARITY.get(enemy.rarity_component.rarity, 1.0))
		threshold = enemy.health.max_health * ENEMY_THRESHOLD_LIFE_SHARE * mult
	return threshold * threshold_scale * (CHILL_THRESHOLD_SHARE if effect_id == "chill" else 1.0)

## Adds a hit's damage to effect_id's build-up; true once it reaches the
## threshold (always true for ungated ailments and zero-damage applications).
func _builds_up(effect_id: String, hit_damage: float, weight: float = 1.0) -> bool:
	if hit_damage <= 0.0 or not THRESHOLD_AILMENT_IDS.has(effect_id):
		return true
	_buildup_hold = BUILDUP_HOLD
	var total: float = float(_buildup.get(effect_id, 0.0)) + hit_damage * weight
	_buildup[effect_id] = total
	return total >= ailment_threshold(effect_id)

## 0-1: how far effect_id's build-up is toward its threshold.
func buildup_fraction(effect_id: String) -> float:
	var threshold := ailment_threshold(effect_id)
	return clampf(float(_buildup.get(effect_id, 0.0)) / threshold, 0.0, 1.0) if threshold > 0.0 else 0.0

## The player's "reduced effect of <Category> Ailments": scales an ailment's
## strength (and a stun's length) on the player. 1 on enemies.
func _incoming_scale(effect_id: String) -> float:
	if not _owner is Player:
		return 1.0
	var damage_type: int = AILMENT_CATEGORY_TYPE.get(effect_id, -1)
	if damage_type < 0:
		return 1.0
	var key: String = REDUCED_EFFECT_KEYS.get(Constants.DAMAGE_TYPE_CATEGORY.get(damage_type), "")
	return clampf(1.0 - _owner.stat_sheet.get_misc_bonus(key) / 100.0, 0.1, 1.0)

## The player's "Unaffected by X" (Chill's line covers Freeze).
func _unaffected(effect_id: String) -> bool:
	if not _owner is Player or _owner.stat_sheet == null:
		return false
	return _owner.stat_sheet.get_misc_bonus("unaffected_" + ("chill" if effect_id == "freeze" else effect_id)) > 0.0

## This frame's share of every damaging effect, up to the end of its duration.
func _burn(delta: float) -> void:
	if _owner is Enemy and not _owner.health.is_alive():
		return
	if has_effect("ignite"):
		_deal_dot("ignite", _ignite_dps, minf(delta, _timers["ignite"]), Constants.DamageType.FIRE, _ignite_source, true)
	if has_effect("bleed"):
		_deal_dot("bleed", _bleed_dps * (1.0 + PUNCTURED_BLEED_TAKEN if has_effect("punctured") else 1.0), minf(delta, _timers["bleed"]), Constants.DamageType.KINETIC, _bleed_source, false)
	if has_effect("aetherburn"):
		var burned := _deal_dot("aetherburn", _aetherburn_dps, minf(delta, _timers["aetherburn"]), Constants.DamageType.AETHERIC, _aetherburn_source, true)
		if _owner is Player:
			_owner.mana.spend(burned)
		elif _owner is Enemy:
			_owner.drain_ward(burned)
	if has_effect("linger"):
		_deal_dot("linger", _linger_dps, minf(delta, _timers["linger"]), Constants.DamageType.PALE, _linger_source, true)
	if has_effect("forbidden_fire") and _forbidden_dps > 0.0:
		_deal_dot("forbidden_fire", _forbidden_dps, minf(delta, _timers["forbidden_fire"]), Constants.DamageType.FIRE, _forbidden_source, true)

## Deals dps x seconds of `damage_type` damage over time to the owner (never
## evaded; the player's Resilience applies) and returns what was dealt.
## is_spell: an enemy skips the Composure Break bonus, like spell hits.
func _deal_dot(key: String, dps: float, seconds: float, damage_type: int, source: Node, is_spell: bool) -> float:
	var dmg := dps * seconds
	if dmg <= 0.0:
		return 0.0
	if _owner is Player:
		dmg *= 1.0 - _owner.get_dot_mitigation()
		_owner.take_damage(dmg, damage_type, source if is_instance_valid(source) else null, Player.HitKind.DOT)
	elif _owner is Enemy:
		_owner.take_damage(dmg, damage_type, is_spell, false, true)
	report_dot(key, dmg, damage_type, source, seconds)
	return dmg

## Batches damage over time dealt to the owner into one damage event per
## DOT_REPORT_INTERVAL per key (on-damage listeners see DoT as emitting_dot).
func report_dot(key: String, amount: float, damage_type: int, source: Node, seconds: float) -> void:
	var entry: Dictionary = _dot_report.get(key, {"amount": 0.0, "elapsed": 0.0})
	entry["amount"] += amount
	entry["elapsed"] += seconds
	entry["type"] = damage_type
	entry["source"] = source
	_dot_report[key] = entry
	if entry["elapsed"] >= DOT_REPORT_INTERVAL:
		_flush_dot(key)

func _flush_dot(key: String) -> void:
	var entry: Dictionary = _dot_report.get(key, {})
	_dot_report.erase(key)
	if entry.is_empty() or entry["amount"] <= 0.0:
		return
	var source: Node = entry["source"] if is_instance_valid(entry["source"]) else null
	emitting_dot = true
	DamageMeter.label = Constants.STATUS_EFFECT_NAME.get(key, key.capitalize())
	EventBus.damage_dealt.emit(source, _owner, entry["amount"], entry["type"], false, false)
	emitting_dot = false

## "+% faster Ailment Tick Rate": a damaging ailment deals the same total
## damage over a proportionally shorter time.
func _ailment_speed(source: Node) -> float:
	var player := source as Player
	return 1.0 + player.stat_sheet.get_ailment_tick_rate_bonus() if player and player.stat_sheet else 1.0

func apply_resistance_shred(percent: float) -> void:
	_resistance_shred_sources.append({"value": percent, "remaining": RESISTANCE_SHRED_DURATION})

## Largest source at full value, every other at half its own value
## (20/15/10 -> 20 + 7.5 + 5 = 32.5).
func get_resistance_shred() -> float:
	if _resistance_shred_sources.is_empty():
		return 0.0
	var values: Array = []
	for entry in _resistance_shred_sources:
		values.append(entry["value"])
	values.sort()
	values.reverse()
	var total: float = values[0]
	for i in range(1, values.size()):
		total += values[i] * 0.5
	return total

func _tick_resistance_shred(delta: float) -> void:
	for i in range(_resistance_shred_sources.size() - 1, -1, -1):
		_resistance_shred_sources[i]["remaining"] -= delta
		if _resistance_shred_sources[i]["remaining"] <= 0.0:
			_resistance_shred_sources.remove_at(i)

## True while a damage-over-time tick's damage_dealt is being emitted, so
## on-hit effects (GearEffects) can skip ticks.
static var emitting_dot := false

const AILMENT_IDS := ["ignite", "bleed", "chill", "shock", "electrocute", "unraveling", "pallid", "scorch", "aetherburn"]
## Ailments that deal damage over time.
const DAMAGING_AILMENT_IDS := ["ignite", "bleed", "aetherburn"]
## Everything _burn() ticks.
const DOT_EFFECT_IDS := ["ignite", "bleed", "aetherburn", "linger", "forbidden_fire"]
## Ailments with no gear chance stat of their own borrow another's.
const CHANCE_STAT_ALIAS := {"scorch": "ignite"}
## Ailments a plain hit can cause from "+% chance to cause X" gear alone.
const GEAR_PROC_AILMENTS := ["ignite", "bleed", "chill", "shock", "electrocute", "unraveling", "pallid", "aetherburn"]

## The damage a hit must deal to cause each ailment from gear chance alone:
## a Kinetic Tornado can't Unravel just because the caster has Unraveling
## chance. Bleed comes from any physical hit.
const AILMENT_DAMAGE_TYPES := {
	"ignite": [Constants.DamageType.FIRE],
	"chill": [Constants.DamageType.COLD],
	"shock": [Constants.DamageType.LIGHTNING],
	"electrocute": [Constants.DamageType.LIGHTNING],
	"unraveling": [Constants.DamageType.ENTROPIC],
	"aetherburn": [Constants.DamageType.AETHERIC],
	"pallid": [Constants.DamageType.PALE],
	"bleed": [Constants.DamageType.KINETIC, Constants.DamageType.PIERCING, Constants.DamageType.EXPLOSIVE],
}

## Whether a hit of damage_type can cause effect_id through gear chance.
static func damage_can_cause(effect_id: String, damage_type: int) -> bool:
	var types: Array = AILMENT_DAMAGE_TYPES.get(effect_id.trim_prefix("enhanced:"), [])
	return types.is_empty() or types.has(damage_type)

static func is_ailment(effect_id: String) -> bool:
	return AILMENT_IDS.has(effect_id.trim_prefix("enhanced:"))

## The source's "+% chance to cause X" gear, as a fraction.
static func get_chance_bonus(source: Node, effect_id: String) -> float:
	var player := source as Player
	if player == null or player.stat_sheet == null:
		return 0.0
	return player.stat_sheet.get_ailment_chance_bonus(CHANCE_STAT_ALIAS.get(effect_id, effect_id))

## Ailments (and Freeze) build up against the Ailment Threshold, then roll
## base_chance + the source's gear chance; anything else always lands.
## buildup_weight: how much each point of hit_damage counts toward the threshold.
func try_apply(effect_id: String, source: Node, hit_damage: float, base_chance: float, buildup_weight: float = 1.0) -> bool:
	var base_id := effect_id.trim_prefix("enhanced:")
	if AILMENT_IDS.has(base_id) or base_id == "freeze":
		if not _owner is Player and not _builds_up(base_id, hit_damage, buildup_weight):
			return false
		if randf() >= base_chance + get_chance_bonus(source, base_id):
			return false
		_buildup.erase(base_id)
	apply_effect(effect_id, source, hit_damage)
	return true

## Weapon hits (and spells, for ailments they don't already carry) proc
## ailments purely from the attacker's "+% chance to cause X" gear, but only
## those the hit's damage_type can cause (AILMENT_DAMAGE_TYPES).
func roll_gear_ailments(source: Node, hit_damage: float, damage_type: int, skip: Array = []) -> void:
	if not source is Player:
		return
	_ailment_hit_type = damage_type
	for effect_id in GEAR_PROC_AILMENTS:
		if skip.has(effect_id) or skip.has("enhanced:" + effect_id) or not damage_can_cause(effect_id, damage_type):
			continue
		var chance := get_chance_bonus(source, effect_id)
		if chance <= 0.0 or not _builds_up(effect_id, hit_damage):
			continue
		if randf() < chance:
			_buildup.erase(effect_id)
			apply_effect(effect_id, source, hit_damage)
	_ailment_hit_type = -1

## The damage type of the hit applying gear Ailments right now, -1 outside
## roll_gear_ailments() (then the Ailment's own type stands in).
var _ailment_hit_type := -1

func _ailment_pool_type(effect_id: String) -> int:
	if _ailment_hit_type >= 0:
		return _ailment_hit_type
	var types: Array = AILMENT_DAMAGE_TYPES.get(effect_id.trim_prefix("enhanced:"), [Constants.DamageType.FIRE])
	return types[0]

## hit_damage sets Ignite/Bleed's DoT total; other effects ignore it.
func apply_effect(effect_id: String, source: Node = null, hit_damage: float = 0.0) -> void:
	if immune_to.has(effect_id.trim_prefix("enhanced:")):
		return
	if has_effect("steadfast") and BOSS_STUN_EFFECTS.has(effect_id.trim_prefix("enhanced:")):
		return
	# "enhanced:" re-enters with the base id, which is checked then.
	if _owner is Player and not effect_id.begins_with("enhanced:") and (is_ailment(effect_id) or effect_id == "freeze"):
		if _unaffected(effect_id) or randf() < _owner.stat_sheet.get_ailment_ignore_chance():
			return
		# Enemy hits build up against the player's Ailment Threshold here.
		if not _forced and not _builds_up(effect_id, hit_damage):
			return
		_buildup.erase(effect_id)
	if effect_id.begins_with("enhanced:"):
		var base_id := effect_id.trim_prefix("enhanced:")
		var before: float = _timers.get(base_id, -1.0)
		apply_effect(base_id, source, hit_damage)
		if _timers.has(base_id) and _timers[base_id] != before:
			_timers[base_id] *= ENHANCED_DURATION_MULTIPLIER
		return
	match effect_id:
		"ignite":
			_apply_ignite(source, hit_damage)
		"chill":
			_apply_chill(source)
		"freeze":
			_apply_freeze(source)
		"electrocute":
			_apply_timed("electrocute", ELECTROCUTE_DURATION, source)
			_emit_applied("electrocute")
		"unraveling":
			_apply_timed("unraveling", UNRAVELING_DURATION, source)
			_emit_applied("unraveling")
		"slow":
			_apply_timed("slow", SLOW_DURATION, source)
			_emit_applied("slow")
		"shock":
			_apply_timed("shock", SHOCK_DURATION, source)
			_emit_applied("shock")
		"bleed":
			var speed := _ailment_speed(source)
			var dps := hit_damage * BLEED_DAMAGE_PERCENT * _ailment_damage_multiplier(source, "bleed") * effect_multiplier(source, "bleed") / BLEED_DURATION * speed * _incoming_scale("bleed")
			if not _takes_hold("bleed", dps, _bleed_dps):
				return
			_bleed_source = source
			_bleed_dps = dps
			_timers["bleed"] = BLEED_DURATION * _duration_multiplier(source, "bleed") / speed
			_bleed_total = dps * _timers["bleed"]
			_emit_applied("bleed")
		"armor_shred":
			_armor_shred_stacks = mini(_armor_shred_stacks + 1, ARMOR_SHRED_MAX_STACKS)
			_magnitude["armor_shred"] = effect_multiplier(source, "armor_shred")
			_timers["armor_shred"] = ARMOR_SHRED_DURATION
			_emit_applied("armor_shred", _armor_shred_stacks)
		"suppressed":
			_suppressed_stacks = mini(_suppressed_stacks + 1, SUPPRESSED_MAX_STACKS)
			_timers["suppressed"] = SUPPRESSED_DURATION
			_emit_applied("suppressed", _suppressed_stacks)
		"pallid":
			_apply_timed("pallid", PALLID_DURATION, source)
			_emit_applied("pallid")
		"aetherburn":
			var speed := _ailment_speed(source)
			var dps := hit_damage * AETHERBURN_DAMAGE_PERCENT * _ailment_damage_multiplier(source, "aetherburn") * effect_multiplier(source, "aetherburn") / AETHERBURN_DURATION * speed * _incoming_scale("aetherburn")
			if not _takes_hold("aetherburn", dps, _aetherburn_dps):
				return
			_aetherburn_source = source
			_aetherburn_dps = dps
			_timers["aetherburn"] = AETHERBURN_DURATION * _duration_multiplier(source, "aetherburn") / speed
			_emit_applied("aetherburn")
		"guard_break":
			_timers["guard_break"] = ShieldBlock.GUARD_BREAK_STUN
			_emit_applied("guard_break")
		"scorch":
			_scorch_stacks = mini(_scorch_stacks + 1, SCORCH_MAX_STACKS)
			_timers["scorch"] = SCORCH_DURATION * _duration_multiplier(source, "scorch")
			_emit_applied("scorch", _scorch_stacks)

## Fixed-length effects with no other logic (Whip's Entangle root).
func apply_timed_effect(effect_id: String, duration: float) -> void:
	if immune_to.has(effect_id):
		return
	_timers[effect_id] = maxf(_timers.get(effect_id, 0.0), duration)
	_emit_applied(effect_id)

## A curse at `strength` (1 = the base values above) times the source's
## effectiveness gear. Recasting refreshes it at the new strength.
## Curses: an enemy holds CURSE_LIMIT of them (+ the source's "additional
## Curses"); a new one pushes out the oldest. evict = false (aura pulses)
## only lands when there's room or it's already on.
const CURSE_IDS := ["meager", "fracturing", "decompose", "elemental_fragility", "vendetta"]
const CURSE_LIMIT := 1
var _curse_order: Array[String] = []

static func curse_limit(source: Node) -> int:
	var player := source as Player
	var extra := int(player.stat_sheet.get_misc_bonus("additional_curses")) if player and player.stat_sheet else 0
	return CURSE_LIMIT + maxi(extra, 0)

## False when the curse can't land (full and evict is off).
func _make_room_for_curse(effect_id: String, source: Node, evict: bool) -> bool:
	if not CURSE_IDS.has(effect_id) or has_effect(effect_id):
		return true
	_curse_order.assign(_curse_order.filter(func(id: String): return has_effect(id)))
	var limit := curse_limit(source)
	if _curse_order.size() >= limit and not evict:
		return false
	while _curse_order.size() >= limit:
		_expire(_curse_order[0])
	_curse_order.append(effect_id)
	return true

func get_curses() -> Array[String]:
	_curse_order.assign(_curse_order.filter(func(id: String): return has_effect(id)))
	return _curse_order.duplicate()

func apply_curse(effect_id: String, source: Node, duration: float, strength: float, evict: bool = true) -> void:
	if immune_to.has(effect_id):
		return
	if not _make_room_for_curse(effect_id, source, evict):
		return
	_magnitude[effect_id] = strength * effect_multiplier(source, effect_id)
	_timers[effect_id] = maxf(_timers.get(effect_id, 0.0), duration)
	_emit_applied(effect_id)

## Linger: dps Pale damage per second for duration.
## A spell, not a curse: it doesn't count toward the curse limit.
func apply_linger(source: Node, dps: float, duration: float) -> void:
	if immune_to.has("linger"):
		return
	_linger_source = source
	# A weaker recast (or second trigger) never lowers the burn.
	_linger_dps = maxf(dps, _linger_dps) if has_effect("linger") else dps
	_magnitude["linger"] = effect_multiplier(source, "linger")
	_timers["linger"] = duration
	_emit_applied("linger")

func get_linger_dps() -> float:
	return _linger_dps if has_effect("linger") else 0.0

## Forbidden Flame: dps Fire damage per second for duration; a stronger flame
## replaces a weaker one. From the player (Elemental Fire) it counts as an
## ailment for Ailment damage and the DoT multiplier.
func apply_forbidden_flame(source: Node, dps: float, duration: float) -> void:
	_forbidden_source = source
	if source is Player:
		dps *= _ailment_damage_multiplier(source, "forbidden_fire")
	_forbidden_dps = maxf(dps, _forbidden_dps) if has_effect("forbidden_fire") else dps
	_timers["forbidden_fire"] = maxf(_timers.get("forbidden_fire", 0.0), duration)
	_emit_applied("forbidden_fire")

## Rake: tears the Bleed out, returning its whole damage (0 when not Bleeding).
func tear_bleed() -> float:
	if not has_effect("bleed"):
		return 0.0
	var total := _bleed_total
	_expire("bleed")
	return total

## Ends an effect now (Elemental Lightning shattering a Freeze).
func remove_effect(effect_id: String) -> void:
	if has_effect(effect_id):
		_expire(effect_id)

## Intimidating Shout: takes more damage of every type.
const INTIMIDATED_DAMAGE_TAKEN := 0.2
## Puncture's debuff: Bleeding deals this much more to the enemy.
const PUNCTURED_BLEED_TAKEN := 0.4

## Pallid and Meager enemies deal less damage.
func get_outgoing_damage_multiplier() -> float:
	var multiplier := 1.0
	if has_effect("pallid"):
		multiplier *= 1.0 - minf(PALLID_DAMAGE_REDUCTION * get_magnitude("pallid"), 0.9)
	if has_effect("meager"):
		multiplier *= 1.0 - minf(MEAGER_DAMAGE_DEALT * get_magnitude("meager"), 0.9)
	return multiplier

func get_armor_multiplier() -> float:
	var multiplier := maxf(1.0 - ARMOR_SHRED_PER_STACK * _armor_shred_stacks * get_magnitude("armor_shred"), 0.0) if has_effect("armor_shred") else 1.0
	if has_effect("fracturing"):
		multiplier *= maxf(1.0 - FRACTURING_ARMOR * get_magnitude("fracturing"), 0.0)
	if _earth_break > 0.0:
		multiplier *= 1.0 - _earth_break
	return multiplier

## Meager: less chance to evade.
func get_evasion_multiplier() -> float:
	return maxf(1.0 - MEAGER_EVASION * get_magnitude("meager"), 0.0) if has_effect("meager") else 1.0

## Decompose / Elemental Fragility: resistance lowered for damage_type, in
## percent, on top of Resistance Shred.
func get_curse_resistance_shred(damage_type: Constants.DamageType) -> float:
	var shred := 0.0
	if has_effect("decompose") and damage_type == Constants.DamageType.ENTROPIC:
		shred += DECOMPOSE_RESISTANCE * get_magnitude("decompose")
	if has_effect("elemental_fragility") and Constants.DAMAGE_TYPE_CATEGORY.get(damage_type) == Constants.DamageCategory.ELEMENTAL:
		shred += ELEMENTAL_FRAGILITY_RESISTANCE * get_magnitude("elemental_fragility")
	return shred

func has_effect(effect_id: String) -> bool:
	return _timers.has(effect_id)

## Every effect on now, in the order they landed (StatusIconRow).
func active_effects() -> Array:
	return _timers.keys()

## Seconds left on an effect (0 when it's off).
func remaining(effect_id: String) -> float:
	return maxf(float(_timers.get(effect_id, 0.0)), 0.0)

## Stacks for the stacking effects, 1 for the rest, 0 when off.
func stacks(effect_id: String) -> int:
	if not has_effect(effect_id):
		return 0
	match effect_id:
		"chill": return _chill_stacks
		"scorch": return _scorch_stacks
		"armor_shred": return _armor_shred_stacks
		"suppressed": return _suppressed_stacks
	return 1

## Shatter: every ailment on this owner and what breaking it is worth,
## [effect_id, weight, damage type], removing each. Harder-to-apply ailments
## weigh more; Scorch counts per stack.
const SHATTER_VALUES := {
	"freeze": [3.0, Constants.DamageType.COLD],
	"chill": [1.0, Constants.DamageType.COLD],
	"ignite": [1.2, Constants.DamageType.FIRE],
	"scorch": [0.4, Constants.DamageType.FIRE],
	"shock": [1.0, Constants.DamageType.LIGHTNING],
	"electrocute": [2.0, Constants.DamageType.LIGHTNING],
	"unraveling": [1.5, Constants.DamageType.ENTROPIC],
	"bleed": [1.0, Constants.DamageType.KINETIC],
	"pallid": [1.5, Constants.DamageType.PALE],
	"aetherburn": [1.5, Constants.DamageType.AETHERIC],
}

func shatter_ailments() -> Array:
	var broken: Array = []
	for effect_id in SHATTER_VALUES:
		if not has_effect(effect_id):
			continue
		var value: Array = SHATTER_VALUES[effect_id]
		var weight: float = value[0] * (_scorch_stacks if effect_id == "scorch" else 1)
		broken.append([effect_id, weight, value[1]])
		_expire(effect_id)
	return broken

## Damage over time on a corpse is wasted work: drops it once on-death
## effects (Linger spreading, Haunting bursts) have read it.
func clear_damage_over_time() -> void:
	for effect_id in DOT_EFFECT_IDS:
		if has_effect(effect_id):
			_expire(effect_id)

## Purge: expires every effect (firing the normal expiry signals).
func clear_all_effects() -> void:
	for effect_id in _timers.keys().duplicate():
		_expire(effect_id)
	_resistance_shred_sources.clear()
	_earth_break = 0.0
	_earth_break_left = 0.0

func apply_earth_break(fraction: float) -> void:
	_earth_break = clampf(maxf(_earth_break, fraction), 0.0, 0.9)
	_earth_break_left = EARTH_BREAK_DURATION

func get_earth_break() -> float:
	return _earth_break

func is_stunned() -> bool:
	return has_effect("electrocute") or has_effect("freeze") or has_effect("guard_break") or has_effect("stun")

func get_move_speed_multiplier() -> float:
	if is_stunned() or has_effect("entangle"):
		return 0.0
	var multiplier := 1.0
	if has_effect("chill"):
		multiplier *= 1.0 - minf(CHILL_MOVE_SLOW_PERCENT * get_magnitude("chill"), 0.9)
	if has_effect("slow"):
		multiplier *= 1.0 - SLOW_MOVE_SLOW_PERCENT
	if has_effect("suppressed"):
		multiplier *= 1.0 - SUPPRESSED_SLOW_PER_STACK * _suppressed_stacks
	if has_effect("linger"):
		multiplier *= 1.0 - minf(LINGER_SLOW * get_magnitude("linger"), 0.9)
	return multiplier

func get_action_speed_multiplier() -> float:
	return get_move_speed_multiplier()

func get_damage_taken_multiplier(damage_type: Constants.DamageType) -> float:
	var multiplier := 1.0
	if has_effect("unraveling") and Constants.DAMAGE_TYPE_CATEGORY.get(damage_type) == Constants.DamageCategory.ESOTERIC:
		multiplier *= 1.0 + UNRAVELING_DAMAGE_TAKEN_PERCENT * get_magnitude("unraveling")
	if has_effect("intimidated"):
		multiplier *= 1.0 + INTIMIDATED_DAMAGE_TAKEN
	multiplier *= get_shock_multiplier()
	if has_effect("fracturing") and Constants.DAMAGE_TYPE_CATEGORY.get(damage_type) == Constants.DamageCategory.PHYSICAL:
		multiplier *= 1.0 + FRACTURING_PHYSICAL_TAKEN * get_magnitude("fracturing")
	if damage_type == Constants.DamageType.FIRE:
		multiplier *= get_scorch_multiplier()
	return multiplier

func get_scorch_stacks() -> int:
	return _scorch_stacks if has_effect("scorch") else 0

func get_scorch_multiplier() -> float:
	return 1.0 + SCORCH_DAMAGE_PER_STACK * get_scorch_stacks()

## Lightning only; the caller applies it on top of get_damage_taken_multiplier().
func get_shock_multiplier() -> float:
	if has_effect("shock"):
		return 1.0 + SHOCK_DAMAGE_INCREASE * get_magnitude("shock")
	return 1.0

func _apply_timed(effect_id: String, base_duration: float, source: Node) -> void:
	var scale := _incoming_scale(effect_id)
	var duration := base_duration * _duration_multiplier(source, effect_id) * (scale if BOSS_STUN_EFFECTS.has(effect_id) else 1.0)
	_magnitude[effect_id] = effect_multiplier(source, effect_id) * scale
	_timers[effect_id] = max(_timers.get(effect_id, 0.0), duration)

## Freeze straight away (Frost Nova), clearing any Chill.
func _apply_freeze(source: Node) -> void:
	if has_effect("chill"):
		_timers.erase("chill")
		_emit_expired("chill")
	_chill_stacks = 0
	_apply_timed("freeze", FREEZE_DURATION, source)
	_emit_applied("freeze")

## The CHILL_STACKS_TO_FREEZE-th Chill upgrades to Freeze.
func _apply_chill(source: Node) -> void:
	if has_effect("freeze"):
		return
	_chill_stacks += 1
	# Drenched (Elemental Water) Freezes one Chill sooner.
	var needed := maxi(1, freeze_stacks_needed(source) - (1 if has_effect("drenched") else 0))
	if _chill_stacks >= needed and not has_effect("steadfast"):
		if has_effect("chill"):
			_timers.erase("chill")
			_emit_expired("chill")
		_chill_stacks = 0
		_apply_timed("freeze", FREEZE_DURATION, source)
		_emit_applied("freeze")
	else:
		_apply_timed("chill", CHILL_DURATION, source)
		_emit_applied("chill")

## Damaging ailments don't stack: only the strongest takes hold (see
## _takes_hold()). Damage and speed bonuses come from the source's gear; a
## faster Ignite deals the same total sooner.
func _apply_ignite(source: Node, hit_damage: float) -> void:
	var total_damage := hit_damage * IGNITE_DAMAGE_PERCENT * effect_multiplier(source, "ignite") * _incoming_scale("ignite")
	if source is Player:
		total_damage *= _ailment_damage_multiplier(source, "ignite")
	var speed := _ailment_speed(source)
	var dps := total_damage / IGNITE_DURATION * speed
	if not _takes_hold("ignite", dps, _ignite_dps):
		return
	_ignite_source = source
	_ignite_dps = dps
	_timers["ignite"] = IGNITE_DURATION * _duration_multiplier(source, "ignite") / speed
	_emit_applied("ignite")

## A new damaging ailment replaces the running one only when it is at least
## as strong; a weaker one does nothing (it doesn't refresh the duration).
func _takes_hold(effect_id: String, new_dps: float, current_dps: float) -> bool:
	return not has_effect(effect_id) or new_dps >= current_dps

## "+% increased X duration" from the source's gear, and the player's Burial
## Shroud on Ailments it takes.
func _duration_multiplier(source: Node, effect_id: String) -> float:
	var taken := 1.0
	if _owner is Player and _owner.pairing_effects and (is_ailment(effect_id) or effect_id == "freeze"):
		taken = _owner.pairing_effects.ailment_duration_multiplier()
	var player := source as Player
	if player == null or player.stat_sheet == null:
		return taken
	return taken * (1.0 + player.stat_sheet.get_ailment_duration_bonus(CHANCE_STAT_ALIAS.get(effect_id, effect_id)))

## "+% increased X damage" and the DoT multiplier from the source's gear.
func _ailment_damage_multiplier(source: Node, effect_id: String) -> float:
	var player := source as Player
	if player == null or player.stat_sheet == null:
		return 1.0
	var more := 1.0 + player.unique_effects.value(UniqueEffects.MORE_AILMENT_DAMAGE) / 100.0 if player.unique_effects else 1.0
	# The Ailment grows from the finished hit, so its increased Ailment damage
	# joins that hit's increased pool; DoT Multiplier is the "more".
	var increased := StatSheet.fold_increased(player.stat_sheet.hit_increased_percent(_ailment_pool_type(effect_id)), player.stat_sheet.get_ailment_damage_bonus(effect_id) * 100.0)
	return increased * (1.0 + player.stat_sheet.get_dot_multiplier()) * more

func _expire(effect_id: String) -> void:
	_timers.erase(effect_id)
	if _dot_report.has(effect_id):
		_flush_dot(effect_id)
	_curse_order.erase(effect_id)
	if effect_id == "armor_shred":
		_armor_shred_stacks = 0
	elif effect_id == "suppressed":
		_suppressed_stacks = 0
	if effect_id == "freeze":
		_chill_stacks = 0
	elif effect_id == "scorch":
		_scorch_stacks = 0
	_emit_expired(effect_id)
	if BOSS_STUN_EFFECTS.has(effect_id) and _owner is Enemy and _owner.rank == Constants.EnemyRank.BOSS:
		_timers["steadfast"] = BOSS_STUN_IMMUNITY
		_emit_applied("steadfast")

func _emit_applied(effect_id: String, stacks: int = 1) -> void:
	EventBus.status_effect_applied.emit(_owner, effect_id, stacks)
	effect_applied.emit(effect_id)

func _emit_expired(effect_id: String) -> void:
	EventBus.status_effect_expired.emit(_owner, effect_id)
	effect_expired.emit(effect_id)

## Debuffs whose strength scales with "debuff effectiveness"; every ailment
## also scales with "ailment effectiveness".
const DEBUFF_IDS := ["chill", "shock", "unraveling", "pallid", "electrocute", "slow", "suppressed", "intimidated",
	"meager", "fracturing", "decompose", "elemental_fragility", "linger", "vendetta"]

## How strong an effect the source applies: 1 + its "<id>_effect" gear
## (Chill/Shock/Unraveling/Pallid effectiveness), plus ailment and debuff
## effectiveness where they apply.
static func effect_multiplier(source: Node, effect_id: String) -> float:
	var player := source as Player
	if player == null or player.stat_sheet == null:
		return 1.0
	var sheet := player.stat_sheet
	var percent := sheet.get_misc_bonus(effect_id + "_effect")
	if is_ailment(effect_id):
		percent += sheet.get_misc_bonus("ailment_effectiveness")
		if not DAMAGING_AILMENT_IDS.has(effect_id):
			percent += sheet.get_misc_bonus("control_ailment_effect")
	# curse_effect reads "Curses and Debuffs" since v5.5.
	if DEBUFF_IDS.has(effect_id):
		percent += sheet.get_misc_bonus("debuff_effectiveness") + sheet.get_misc_bonus("curse_effect")
	elif CURSE_IDS.has(effect_id):
		percent += sheet.get_misc_bonus("curse_effect")
	# Arkanus: more Ailment effect, a separate multiplier. Damaging ailments
	# take its more Ailment damage instead, so they don't get both.
	var arkanus_effect := is_ailment(effect_id) and not DAMAGING_AILMENT_IDS.has(effect_id) and player.unique_effects != null
	var more := 1.0 + player.unique_effects.value(UniqueEffects.MORE_AILMENT_EFFECT) / 100.0 if arkanus_effect else 1.0
	return (1.0 + percent / 100.0) * more

func get_magnitude(effect_id: String) -> float:
	return _magnitude.get(effect_id, 1.0)

## Chill stacks that Freeze, lowered by the source's "reduced Freeze threshold".
static func freeze_stacks_needed(source: Node) -> int:
	var player := source as Player
	var reduction := player.stat_sheet.get_misc_bonus("freeze_threshold_reduction") / 100.0 if player and player.stat_sheet else 0.0
	return maxi(1, roundi(CHILL_STACKS_TO_FREEZE * (1.0 - reduction)))
