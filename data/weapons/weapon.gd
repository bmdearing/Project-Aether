extends Item
class_name Weapon
## Weapon base per Section 07/22. equip_slot decides which slot it fills;
## is_ranged decides melee vs ranged attack behavior independently of
## slot - Player.get_active_weapon() + is_ranged drive attack dispatch,
## so a ranged weapon can sit in either weapon slot.

@export var weapon_type: String = "Greatsword"

## Per-hit damage range: every hit rolls its base damage uniformly within
## [base_damage_min, base_damage_max] (roll_damage()). rolled_base_damage
## (a single per-drop roll, Patch v3.7) is no longer used for damage -
## kept only so older saves/.tres still load.
@export var base_damage_min: float = 0.0
@export var base_damage_max: float = 0.0
@export var rolled_base_damage: float = 0.0

## The base's own range, before this weapon's modifiers.
## Per-type damage scale for ranged weapons, so sustained single-target DPS
## lands near melee's instead of 2-8x above it (full-auto guns fired 10-15
## base-damage shots a second). Tuned with tests/balance/probe_dps.tscn:
## (v4.72b) unaimed bows sit around 220-230 DPS and guns (which spend ammo)
## around 255-280, against melee's 280-315 with cleave on top. Hitscan guns
## (HITSCAN_TYPES) hit hardest, about 305-325, since every shot must be aimed
## and nothing adds projectiles to them.
## Aiming still adds AIMED_DAMAGE_MULTIPLIER. Applies to the shown range too.
const RANGED_DAMAGE_SCALE := {
	"Machine Gun": 0.338, "Machine Pistol": 0.491, "Submachine Gun": 0.503,
	"Battle Rifle": 0.949, "Service Pistol": 1.141, "Revolver": 1.606,
	"Loaded Shotgun": 1.481, "Lever Action Rifle": 1.494, "Bolt Action Rifle": 1.990,
	"Pump Action Shotgun": 2.023, "Longbow": 1.572, "Shortbow": 1.612, "Bow": 1.612,
	"Crossbow": 3.285, "Grenade Launcher": 2.6,
	"Throwing Knife": 0.9, "Throwing Axe": 1.0, "Javelin": 1.35, "Grenade": 1.1,
}

## Throwing weapons (v5.12): wielded in the main hand, thrown with Attack from
## a small "magazine" that a reload restocks. No stance; never dual wielded.
## Knives and axes fly straight, javelins arc and pierce, grenades arc and
## explode (PlayerRangedAttack.THROW_PROFILES).
const THROWING_TYPES: Array[String] = ["Throwing Knife", "Throwing Axe", "Javelin", "Grenade"]

func is_throwing() -> bool:
	return THROWING_TYPES.has(weapon_type)

## Guns whose shots land instantly along the aim line instead of flying.
const HITSCAN_TYPES: Array[String] = ["Revolver", "Bolt Action Rifle"]

func is_hitscan() -> bool:
	return is_ranged and HITSCAN_TYPES.has(weapon_type)

## Quality (Orb of Tempering) multiplies the weapon's damage: +1% per point.
func get_quality_multiplier() -> float:
	return 1.0 + quality / 100.0

## Honed (a corruption outcome): the weapon's base damage is HONED_DAMAGE_MULTIPLIER x.
@export var honed: bool = false
const HONED_DAMAGE_MULTIPLIER := 1.2

func damage_scale() -> float:
	return (RANGED_DAMAGE_SCALE.get(weapon_type, 1.0) if is_ranged else 1.0) * (HONED_DAMAGE_MULTIPLIER if honed else 1.0)

func get_base_range() -> Vector2:
	return Vector2(base_damage_min, base_damage_max) * damage_scale()

## Per-hit range: the base plus flat added damage from its own modifiers
## (untyped and typed).
func get_damage_range() -> Vector2:
	var r := get_base_range() + get_flat_added_damage()
	var typed := get_local_typed_damage()
	for t: int in typed:
		r += typed[t]
	return r

## The per-hit range with gear's global "Adds X to Y Damage to Attacks".
func get_hit_range(stat_sheet: StatSheet) -> Vector2:
	var flat := roundf(stat_sheet.get_misc_bonus("added_attack_damage")) if stat_sheet else 0.0
	var r := get_damage_range() + Vector2(flat, roundf(flat * ItemRoller.FLAT_DAMAGE_SPREAD)) * damage_scale()
	var global := get_global_typed_damage(stat_sheet)
	for t: int in global:
		r += global[t]
	return r

## "Adds X to Y <Type> Damage" on this weapon: {DamageType: Vector2(lo, hi)}.
func get_local_typed_damage() -> Dictionary:
	var out := {}
	for affix in affixes:
		if affix.value_high > 0.0 and FlatDamage.is_local_key(affix.stat_key):
			var t := FlatDamage.type_of_key(affix.stat_key)
			out[t] = (out.get(t, Vector2.ZERO) as Vector2) + Vector2(affix.value, affix.value_high) * damage_scale()
	return out

## Rings' "Adds X to Y <Type> Damage to Attacks": {DamageType: Vector2(lo, hi)}.
func get_global_typed_damage(stat_sheet: StatSheet) -> Dictionary:
	var out := {}
	if stat_sheet == null:
		return out
	for t: int in FlatDamage.PROFILES:
		var key := FlatDamage.global_key(t)
		var lo := stat_sheet.get_misc_bonus(key)
		if lo > 0.0:
			out[t] = Vector2(lo, maxf(stat_sheet.get_misc_bonus(key + "_high"), lo)) * damage_scale()
	return out

## Each typed flat source's share of an average hit: {DamageType: fraction}.
## Enemy.take_damage() splits weapon hits by it, so the typed part is
## mitigated (and shown) as its own type.
func typed_damage_shares(stat_sheet: StatSheet) -> Dictionary:
	var typed := get_local_typed_damage()
	var global := get_global_typed_damage(stat_sheet)
	if typed.is_empty() and global.is_empty():
		return {}
	var total := get_hit_range(stat_sheet)
	var avg_total := (total.x + total.y) / 2.0
	if avg_total <= 0.0:
		return {}
	var shares := {}
	for source: Dictionary in [typed, global]:
		for t: int in source:
			var v: Vector2 = source[t]
			shares[t] = float(shares.get(t, 0.0)) + (v.x + v.y) / 2.0 / avg_total
	return shares

## Average damage (the range midpoint).
func get_base_damage() -> float:
	var r := get_damage_range()
	return (r.x + r.y) / 2.0

## "Adds X to Y" from this weapon's flat and hybrid damage modifiers.
func get_flat_added_damage() -> Vector2:
	var added := Vector2.ZERO
	for affix in affixes:
		var flat := 0.0
		match affix.key():
			"local_flat_weapon_damage":
				flat = roundf(affix.value)
			"local_hybrid_weapon_damage":
				flat = maxf(roundf(affix.value * ItemRoller.HYBRID_FLAT_PER_PERCENT), 1.0)
		if flat > 0.0:
			added += Vector2(flat, roundf(flat * ItemRoller.FLAT_DAMAGE_SPREAD))
	return added * damage_scale()

## The type this weapon's hits deal: its Infusion when infused, else native.
func get_damage_type() -> Constants.DamageType:
	return infused_damage_type if infused_damage_type != -1 else native_damage_type

## A Conduit adds no flat spell damage (spells carry their own). Its local
## "increased Spell damage" applies to every spell; implicit/global spell
## damage is already summed by EquipmentComponent.compute_misc_bonuses().
func get_conduit_spell_damage_bonus() -> float:
	if not is_conduit:
		return 0.0
	return (get_local_multiplier("local_increased_spell_damage") - 1.0) * 100.0

## A Conduit's local "Spells fire +N additional Projectiles".
func get_conduit_additional_projectiles() -> int:
	return get_local_count("local_additional_spell_projectiles") if is_conduit else 0

## A Conduit's local "increased Cast Speed", as a percent.
func get_conduit_cast_speed_bonus() -> float:
	if not is_conduit:
		return 0.0
	return (get_local_multiplier("local_increased_cast_speed") - 1.0) * 100.0

@export var native_damage_type: Constants.DamageType = Constants.DamageType.KINETIC
@export var infused_damage_type: Constants.DamageType = -1  # -1 = not infused, uses native scaling
## Fist weapons arm both hands, so they're always two-handed.
const FIST_TYPES: Array[String] = ["Gauntlet", "Pressure Fist", "Spell Gauntlet"]
@export var is_two_handed: bool = false:
	get:
		return is_two_handed or FIST_TYPES.has(weapon_type)
@export var is_ranged: bool = false

## Implementation Brief v4.2 - ranged ammo/fire behavior, values set per
## weapon_type by tools/apply_ranged_weapon_stats.gd. Ignored by melee
## weapons. magazine_size 0 = no magazine (bows - ARROW is infinite).
@export var ammo_type: Constants.AmmoType = Constants.AmmoType.PISTOL
@export var magazine_size: int = 12
@export var fire_mode: Constants.FireMode = Constants.FireMode.SEMI_AUTO
@export var pellet_count: int = 1                 # shotguns fire 8-10, each rolling its own crit/spread
@export var pellet_spread_degrees: float = 0.0    # half-angle of the spread cone
@export var fire_rate: float = 0.0                # shots/sec for FULL_AUTO
@export var cycle_time: float = 0.0               # delay between shots for bolt/lever/pump/single-action (per shell when reload_per_shell)
@export var reload_time: float = 1.4
@export var reload_per_shell: bool = false        # pump shotgun loads one shell at a time

## Brief v4.2 table, weapon_type -> [ammo, magazine, mode, pellets, spread, fire_rate, cycle, reload, per_shell]
## "Bow" is the legacy single worn_bow.tres, not in the brief's table - it
## takes the Shortbow row.
const RANGED_PROFILES := {
	"Service Pistol": [Constants.AmmoType.PISTOL, 12, Constants.FireMode.SEMI_AUTO, 1, 0.0, 0.0, 0.0, 1.4, false],
	"Revolver": [Constants.AmmoType.REVOLVER, 6, Constants.FireMode.SINGLE_ACTION, 1, 0.0, 0.0, 0.3, 2.0, false],
	"Machine Pistol": [Constants.AmmoType.PISTOL, 20, Constants.FireMode.FULL_AUTO, 1, 3.0, 12.0, 0.0, 1.2, false],
	"Submachine Gun": [Constants.AmmoType.AUTOMATIC, 30, Constants.FireMode.FULL_AUTO, 1, 2.0, 10.0, 0.0, 1.4, false],
	"Loaded Shotgun": [Constants.AmmoType.SHOTGUN, 6, Constants.FireMode.SEMI_AUTO, 8, 14.0, 0.0, 0.0, 2.2, false],
	"Pump Action Shotgun": [Constants.AmmoType.SHOTGUN, 6, Constants.FireMode.PUMP_ACTION, 10, 16.0, 0.0, 0.6, 3.0, true],
	"Lever Action Rifle": [Constants.AmmoType.RIFLE, 8, Constants.FireMode.LEVER_ACTION, 1, 0.0, 0.0, 0.5, 2.4, false],
	"Bolt Action Rifle": [Constants.AmmoType.RIFLE, 5, Constants.FireMode.BOLT_ACTION, 1, 0.0, 0.0, 0.8, 2.8, false],
	"Battle Rifle": [Constants.AmmoType.RIFLE, 20, Constants.FireMode.SEMI_AUTO, 1, 0.5, 0.0, 0.0, 2.0, false],
	"Machine Gun": [Constants.AmmoType.AUTOMATIC, 60, Constants.FireMode.FULL_AUTO, 1, 4.0, 15.0, 0.0, 3.5, false],
	"Crossbow": [Constants.AmmoType.CROSSBOW_BOLT, 1, Constants.FireMode.SINGLE_ACTION, 1, 0.0, 0.0, 2.5, 0.0, false],
	# A crossbow that lobs a grenade: explodes on impact (PlayerRangedAttack.LAUNCHER_*).
	"Grenade Launcher": [Constants.AmmoType.CROSSBOW_BOLT, 1, Constants.FireMode.SINGLE_ACTION, 1, 0.0, 0.0, 2.5, 0.0, false],
	# v4.7: bow cycle = draw time between shots (0.6s / 1.0s Longbow).
	# 2026-10-08: draw slowed to 0.8s / 1.3s Longbow with the other non-gun weapons.
	"Shortbow": [Constants.AmmoType.ARROW, 0, Constants.FireMode.SEMI_AUTO, 1, 1.0, 0.0, 0.8, 0.0, false],
	"Bow": [Constants.AmmoType.ARROW, 0, Constants.FireMode.SEMI_AUTO, 1, 1.0, 0.0, 0.8, 0.0, false],
	"Longbow": [Constants.AmmoType.ARROW, 0, Constants.FireMode.SEMI_AUTO, 1, 0.0, 0.0, 1.3, 0.0, false],
	"Throwing Knife": [Constants.AmmoType.THROWN, 6, Constants.FireMode.SEMI_AUTO, 1, 1.0, 0.0, 0.0, 1.6, false],
	"Throwing Axe": [Constants.AmmoType.THROWN, 4, Constants.FireMode.SEMI_AUTO, 1, 1.5, 0.0, 0.35, 1.8, false],
	"Javelin": [Constants.AmmoType.THROWN, 3, Constants.FireMode.SEMI_AUTO, 1, 0.0, 0.0, 0.6, 2.2, false],
	"Grenade": [Constants.AmmoType.THROWN, 2, Constants.FireMode.SEMI_AUTO, 1, 0.0, 0.0, 0.6, 2.8, false],
}

## Bow draw time (0 for everything else). Read from RANGED_PROFILES, not
## cycle_time: the bow base .tres files bake cycle_time = 0 from before
## bows had a draw, and the profile table is the source of truth.
func get_draw_time() -> float:
	if not is_ranged or ammo_type != Constants.AmmoType.ARROW:
		return 0.0
	var row: Array = RANGED_PROFILES.get(weapon_type, [])
	return row[6] if not row.is_empty() else cycle_time

## Sets the ammo/fire fields above from RANGED_PROFILES for this weapon_type.
## Used by ItemSerializer for rolled weapons saved before these fields
## existed (they'd otherwise all load as a default semi-auto pistol).
func apply_ranged_profile() -> void:
	var row: Array = RANGED_PROFILES.get(weapon_type, [])
	if row.is_empty():
		return
	ammo_type = row[0]
	magazine_size = row[1]
	fire_mode = row[2]
	pellet_count = row[3]
	pellet_spread_degrees = row[4]
	fire_rate = row[5]
	cycle_time = row[6]
	reload_time = row[7]
	reload_per_shell = row[8]

## Rounds currently loaded. Runtime only (not exported/saved): -1 means
## "never fired yet" and reads as a full magazine, so a fresh or freshly
## loaded weapon starts full. Lives on the Weapon, not PlayerRangedAttack,
## so swapping weapon sets doesn't refill or lose a magazine.
var current_magazine: int = -1

func get_current_magazine() -> int:
	return magazine_size if current_magazine < 0 else current_magazine
@export var skill_ids: Array[String] = []

## Patch v3.5: which weapon slot this equips into, now that Sidearm/
## Conduit are gone as their own slots - EquipmentComponent.equip()
## routes a Weapon by these instead of equip_slot. Every melee/ranged
## weapon and main-hand caster type (Wand/Staff/Athame/Spell Gauntlet)
## keeps the default; only offhand-type caster foci (Rod/Tome/Fetish/
## Charm/Grimoire/Talisman) set is_offhand = true.
@export var is_main_hand: bool = true
@export var is_offhand: bool = false

## Patch v3.6b Section 3: Conduit (caster weapon) identity. conduit_
## stance_type values: "spell_library", "unleash", "battlemage",
## "mana_stars", "stance_buff", "passive". spell_page_tag (only meaningful
## for stance_type == "spell_library"): "esoteric", "elemental", "generic".
## unleash_copy_count only meaningful for stance_type == "unleash".
@export var is_conduit: bool = false
@export var conduit_stance_type: String = ""
## The stance this conduit really has: a unique can replace its base's
## (UniqueCatalog "conduit_stance_type", e.g. Sands of Time's Time Stop).
func get_conduit_stance_type() -> String:
	if unique_id != "":
		var def := UniqueCatalog.get_def(unique_id)
		if def.has("conduit_stance_type"):
			return def["conduit_stance_type"]
	return conduit_stance_type
@export var spell_page_tag: String = ""
@export var unleash_copy_count: int = 0
## Patch v3.6 per-line extras (see CasterStance). spell_page_modifier changes
## what page-2 spells do: "double_status", "enhanced_status", "pallid".
## stance_buff: "spell_damage", "ward_restore", "esoteric_damage".
@export var spell_page_modifier: String = ""
@export var stance_buff: String = ""

## Dual wielding: any one-handed melee weapon or gun can go in the offhand
## slot beside another. Conduits keep their own offhand foci.
func can_dual_wield() -> bool:
	return is_main_hand and not is_offhand and not is_two_handed and not is_conduit and not is_throwing()

## Offhand Conduits (Rod, Tome, Grimoire, Talisman, Fetish) are never swung
## or fired, so hit damage, crit and attack speed mean nothing on them.
func can_attack() -> bool:
	return not (is_conduit and is_offhand)

func get_base_crit_chance() -> float:
	return Constants.WEAPON_BASE_CRIT_CHANCE.get(weapon_type, Constants.DEFAULT_BASE_CRIT_CHANCE)

## v4.10 local mods: 1 + (this weapon's own "local_*" affix value)% for
## stat_key (e.g. "local_increased_weapon_damage"). Never enters the global
## StatSheet pools - only this weapon's own numbers.
func get_local_multiplier(stat_key: String) -> float:
	var mult := 1.0
	for affix in affixes:
		var key := affix.key()
		if key == stat_key or (stat_key == "local_increased_weapon_damage" and key == "local_hybrid_weapon_damage"):
			mult += affix.value / 100.0
	return mult

## 1 + "increased Weapon Damage" from the jewels in this weapon's sockets.
## It's a global attack increase in combat (added to the other increases);
## cards and compares fold it in so the weapon's own numbers show it.
func get_jewel_attack_multiplier() -> float:
	var total := 0.0
	for jewel in get_socketed_jewels():
		for affix in jewel_affixes(jewel):
			if affix.key() == "increased_attack_damage":
				total += affix.value
	return 1.0 + total / 100.0

## Sum of this weapon's whole-number local modifier, e.g. "local_additional_arrows".
func get_local_count(stat_key: String) -> int:
	var total := 0.0
	for affix in affixes:
		if affix.key() == stat_key:
			total += affix.value
	return int(total)

## Flat Critical Strike Chance from this weapon's own modifiers, as a fraction.
func get_local_flat_crit_chance() -> float:
	var total := 0.0
	for affix in affixes:
		if affix.key() == "local_flat_crit_chance":
			total += affix.value / 100.0
	return total

## Base crit with this weapon's local increased crit applied - what the
## card shows and what _base_hit() rolls against (before Agility/gear).
func get_local_crit_chance() -> float:
	return (get_base_crit_chance() + get_local_flat_crit_chance()) * get_local_multiplier("local_increased_crit_chance")

## Shared groundwork for predict_damage()/roll_damage(), for one base
## damage value within the weapon's range.
## damage = base x local increased x quality x MV x (1 + all increased,
## Strength's included) x more, for every damage type.
func _base_hit(base: float, motion_value: float, stat_sheet: StatSheet) -> Dictionary:
	var damage_type := get_damage_type()
	base += stat_sheet.added_damage_from_mana("mana_as_weapon_damage")
	var boosted_base := base * get_local_multiplier("local_increased_weapon_damage") * get_quality_multiplier()
	var increased: Array[float] = [increased_percent(stat_sheet)]
	var result: DamageCalculator.DamageResult = DamageCalculator.calculate(
		boosted_base, motion_value, increased, [stat_sheet.outgoing_more_multiplier(damage_type)], damage_type
	)
	return {
		"base_damage": result.final_damage,
		"crit_chance": DamageCalculator.get_crit_chance(get_local_crit_chance(), stat_sheet.finesse_crit_bonus),
		"crit_damage_multiplier": stat_sheet.get_crit_damage_multiplier(),
	}

## The hit's whole "% increased" pool in percent: Chain Bonus, Strength and
## every gear/Slate increase for its damage type.
func increased_percent(stat_sheet: StatSheet) -> float:
	var damage_type := get_damage_type()
	return stat_sheet.get_chain_bonus(damage_type) * 100.0 + stat_sheet.get_strength_weapon_multiplier() * 100.0 \
		+ stat_sheet.get_increased_damage_percent(damage_type, true)

## Expected-value blend (not a random roll): the range midpoint (exact,
## since damage is linear in base and the roll is uniform) with crit.
func predict_damage(motion_value: float, stat_sheet: StatSheet) -> float:
	if stat_sheet == null:
		return 0.0
	var r := get_hit_range(stat_sheet)
	var hit := _base_hit((r.x + r.y) / 2.0, motion_value, stat_sheet)
	return DamageCalculator.get_expected_damage(hit["base_damage"], hit["crit_chance"], hit["crit_damage_multiplier"])

## Non-crit (min, max) a hit can deal at this motion value - for cards.
func predict_damage_range(motion_value: float, stat_sheet: StatSheet) -> Vector2:
	if stat_sheet == null:
		return Vector2.ZERO
	var r := get_hit_range(stat_sheet)
	return Vector2(_base_hit(r.x, motion_value, stat_sheet)["base_damage"], _base_hit(r.y, motion_value, stat_sheet)["base_damage"])

## A real hit: rolls base damage within the range, then crit (always, with
## force_crit: a head hit).
func roll_damage(motion_value: float, stat_sheet: StatSheet, force_crit: bool = false) -> Dictionary:
	if stat_sheet == null:
		return {"final_damage": 0.0, "is_critical": false, "crit_multiplier": 1.0}
	var r := get_hit_range(stat_sheet)
	var hit := _base_hit(randf_range(r.x, r.y), motion_value, stat_sheet)
	stat_sheet.note_hit_increased(get_damage_type(), increased_percent(stat_sheet))
	return DamageCalculator.apply_crit(hit["base_damage"], 1.0 if force_crit else hit["crit_chance"], hit["crit_damage_multiplier"])
