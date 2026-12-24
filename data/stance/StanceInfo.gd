class_name StanceInfo
## Player-facing stance names and descriptions, from Patch v3.4's melee and
## ranged stance tables. Keyed by Weapon.weapon_type; melee entries are
## [Stance A, Stance B]; ranged entries are the aim stance (RANGED_B for the
## bows' second page). Shown on the inventory's Behaviors tab and the HUD.

const MELEE := {
	"Rapier": [
		{"name": "Charged Thrust", "desc": "Hold RMB to charge a lunge of up to 4 m. It fires at full charge, or shorter if you let go early."},
		{"name": "Ready Parry", "desc": "Significantly wider parry window while held."},
	],
	"Dual Wield": [
		{"name": "Crossguard", "desc": "Hold to guard with both blades. The parry window is twice as wide, and a riposte strikes once with each blade."},
		{"name": "Flurry", "desc": "Charge, then release a burst of alternating cuts (3 to 7 with charge) that ends in a cross-cut with both blades."},
	],
	"Dagger": [
		{"name": "Slice and Dice", "desc": "LMB becomes a rapid multi-hit flurry. Low damage per hit, high total on full execution."},
		{"name": "Stealth", "desc": "Reduces detection radius while held. Moving slowly maintains stealth. The first attack from stealth deals bonus damage."},
	],
	"Greatsword": [
		{"name": "Execute", "desc": "Fully charged slam into a small area. Very high damage. Must hold the full charge to release."},
		{"name": "Guard", "desc": "Blocks 80% of incoming melee damage while held."},
	],
	"Mace": [
		{"name": "Overhead Slam", "desc": "Charge and release a devastating overhead blow. An aftershock detonates 1.5 s after impact for the same damage again."},
		{"name": "Fortify", "desc": "Plant the weapon, rooting yourself. Significant damage reduction aura while rooted."},
	],
	"Maul": [
		{"name": "Overhead Slam", "desc": "Charge and release a two-handed overhead blow over a wide area. An aftershock detonates 1.5 s after impact for the same damage again."},
		{"name": "Fortify", "desc": "Plant the weapon, rooting yourself. Heavy damage reduction aura while rooted."},
	],
	"Cutlass": [
		{"name": "Water Slices", "desc": "LMB releases projectile slashes. Each deals 40% of its damage again as Cold."},
		{"name": "Parry Ready", "desc": "Widened parry window while held."},
	],
	"War Pick": [
		{"name": "Armor Pierce", "desc": "Stance strikes ignore all Armor and leave a stacking Armor Shred debuff."},
		{"name": "Hooking Strike", "desc": "LMB pulls the target toward you, interrupting their current action."},
	],
	"Halberd": [
		{"name": "Sweep", "desc": "Wide 270 degree arc around you. Hits every enemy in range and knocks them back. Fires on LMB in stance or on letting go of RMB."},
		{"name": "Brace", "desc": "Plant the halberd. Enemies that charge into you take Piercing damage and are staggered."},
	],
	"Spear": [
		{"name": "Lunge", "desc": "Gap close with longer range than the Rapier. A full charge goes further but recovers slower."},
		{"name": "Phalanx", "desc": "Projects a damage-absorbing barrier in front of you. Frontal attacks only."},
	],
	"Shock Lance": [
		{"name": "Discharge", "desc": "Builds electrical charge while held. Release to send a Lightning shockwave along the ground."},
		{"name": "Repulse", "desc": "LMB releases an electrical burst that pushes nearby enemies away and Electrocutes them."},
	],
	"Whip": [
		{"name": "Crack", "desc": "Charged strike at maximum whip range. Applies Bleed and briefly interrupts the target."},
		{"name": "Entangle", "desc": "Wraps the target, rooting it for 2 s. No damage, pure control."},
	],
	"Greataxe": [
		{"name": "Earthquake", "desc": "A heavy slam that leaves a wide field of rough ground. When you leave the field or use a Warcry it ruptures for 60% of the slam's damage."},
		{"name": "Shatter", "desc": "A crushing overhead blow that breaks Armour (3 Armour Shred). Enemies it kills shatter, hitting those around them for 40% of the blow."},
	],
	"Katana": [
		{"name": "Hidden Strike", "desc": "Hold RMB to channel for as long as you like; the strike grows for 3 s. Let go to release a wide draw-cut through everything in front of you."},
		{"name": "Flowing Cuts", "desc": "Each cut that lands builds Flow (up to 5): the next cut is 8% faster and deals 6% more per stack. At full Flow your next cut is a cross-cut through a wide arc for 1.8x, and Flow resets. A cut that misses, or 1.5 s without cutting, drops it."},
	],
	"Pressure Fist": [
		{"name": "Pressure Blast", "desc": "Charge internal pressure, then release a point-blank cone of force. Massive Stagger, sends enemies flying."},
		{"name": "Stance B", "desc": "Not designed yet."},
	],
}

const RANGED := {
	"Service Pistol": {"name": "Steady Aim", "desc": "Tightens accuracy and increases crit chance while held."},
	"Revolver": {"name": "Active Reload", "desc": "Fires as fast as you can pull the trigger. While reloading, press R as the marker crosses the zone to finish at once; hit the bright start of the zone for a Perfect reload and 25% more damage on the next cylinder. Miss and the cylinder jams, slowing the reload."},
	"Machine Pistol": {"name": "Suppression", "desc": "Each hit applies a stacking movement slow."},
	"Submachine Gun": {"name": "Full Auto Burst", "desc": "Dumps the magazine in a continuous stream. Staggers enemies hit repeatedly."},
	"Loaded Shotgun": {"name": "Point Blank", "desc": "Bonus damage the closer the target. Maximum at melee range."},
	"Pump Action Shotgun": {"name": "Brace", "desc": "Plant your feet, negating self-knockback. The next shot has double spread and hits everything in a wide cone."},
	"Shortbow": {"name": "Rapid Fire", "desc": "LMB fires one arrow per tap at high speed. Low damage per arrow."},
	"Longbow": {"name": "Snipe", "desc": "High damage arrow that pierces every enemy in a line."},
	"Lever Action Rifle": {"name": "Marksman", "desc": "Longer aim before firing means a bigger hit."},
	"Bolt Action Rifle": {"name": "Breath Control", "desc": "No movement. Removes damage falloff and pierces one target."},
	"Machine Gun": {"name": "Dig In", "desc": "Roots you completely. Massively increased fire rate, reduced recoil."},
	"Battle Rifle": {"name": "Tracer Round", "desc": "The first shot marks the target. Further shots deal increased damage to it for 4 s."},
}

## The bows' second aim stance (Hold X switches, as for melee).
const RANGED_B := {
	"Shortbow": {"name": "Kiting Shot", "desc": "No movement penalty while moving away from where you aim."},
	"Longbow": {"name": "Rain of Arrows", "desc": "Fires in a high arc; volleys rain down on the spot you aim at."},
}

## Conduits, by conduit_stance_type (Patch v3.4 caster stances, v3.6 lines);
## a line's spell_page_modifier / stance_buff picks a more specific entry.
const CONDUIT := {
	"spell_library": {"name": "Spell Library", "desc": "While RMB is held, keys 1-4 cast your Stance Page - four more spells (set on the Abilities screen)."},
	"unleash": {"name": "Unleash", "desc": "Unleashable spells cast while RMB is held fire several copies at once. Mana is paid per copy."},
	"mana_stars": {"name": "Mana Stars", "desc": "Hold RMB; each LMB fires a Mana Star using the gauntlet's damage and infusion, scaled by Spell Power."},
	"battlemage_staff": {"name": "Battlemage", "desc": "RMB strikes out with the staff's reach."},
	"battlemage_gauntlet": {"name": "Battlemage", "desc": "Hold RMB to punch with LMB; a punch that lands sends a Mana Star after it."},
	"spell_damage": {"name": "Stance Buff", "desc": "Spells cast while RMB is held deal 25% more damage."},
	"esoteric_damage": {"name": "Pale Focus", "desc": "Esoteric spells cast while RMB is held deal 30% more damage."},
	"ward_restore": {"name": "Ward Buff", "desc": "Each spell cast while RMB is held restores 8% of your Ward."},
	"double_status": {"name": "Dark Knowledge", "desc": "Stance Page spells apply their status effects twice."},
	"enhanced_status": {"name": "Status Amplifier", "desc": "Stance Page spells' status effects last 50% longer."},
	"pallid": {"name": "Pallid Page", "desc": "Stance Page spells always apply Pallid (enemies deal less damage)."},
	"passive": {"name": "Passive", "desc": "No stance; boosts the main hand's casting."},
	"time_stop": {"name": "Time Stop", "desc": "Press RMB to stop time: every enemy and enemy shot freezes for 4 seconds (2 while a Pinnacle boss is alive). 60 second cooldown."},
	"arkanus": {"name": "Elemental Aether", "desc": "Press RMB to cast Elemental Aether: Aether detonates on the enemy you look at, 40% more damage for each element on it. 2 Mana, 4 second cooldown."},
}

## {name, desc} for a conduit's stance, with its page restriction appended.
static func for_conduit(conduit: Weapon) -> Dictionary:
	if conduit == null or not conduit.is_conduit:
		return {}
	var key := conduit.get_conduit_stance_type()
	if key == "time_stop":
		return CONDUIT["time_stop"].duplicate()
	if key == "arkanus":
		return CONDUIT["arkanus"].duplicate()
	if key == "battlemage":
		key = "battlemage_gauntlet" if conduit.weapon_type == "Spell Gauntlet" else "battlemage_staff"
	if conduit.spell_page_modifier != "":
		key = conduit.spell_page_modifier
	elif conduit.stance_buff != "":
		key = conduit.stance_buff
	var info: Dictionary = CONDUIT.get(key, {}).duplicate()
	if info.is_empty():
		return info
	if conduit.conduit_stance_type == "spell_library" and conduit.spell_page_tag in ["esoteric", "elemental"]:
		info["desc"] += " Only %s spells." % conduit.spell_page_tag.capitalize()
	if conduit.conduit_stance_type == "unleash":
		info["desc"] += " %d copies." % maxi(conduit.unleash_copy_count, CasterStance.MIN_UNLEASH_COPIES)
	return info

## Dual-wielded melee has its own stance pages under this key.
const DUAL_WIELD := "Dual Wield"

## {name, desc} for the weapon's stance on `page` (0 = A, 1 = B), or {} if none is designed.
## dual: the player is dual wielding melee (DUAL_WIELD's pages).
static func for_weapon(weapon: Weapon, page: int, dual: bool = false) -> Dictionary:
	if weapon == null:
		return {}
	if dual:
		return MELEE[DUAL_WIELD][page]
	if weapon.is_ranged:
		if page == 1 and RANGED_B.has(weapon.weapon_type):
			return RANGED_B[weapon.weapon_type]
		return RANGED.get(weapon.weapon_type, {})
	var ms_stance := moveset_stance(weapon)
	if not ms_stance.is_empty():
		return ms_stance if page == 0 else {}
	var pages: Array = MELEE.get(weapon.weapon_type, [])
	return pages[page] if page < pages.size() else {}

## The moveset's RMB stance (block or readied parry), or {} for a weapon
## still on its old stances.
static func moveset_stance(weapon: Weapon) -> Dictionary:
	if weapon == null or weapon.is_ranged or not MovesetCatalog.STANCES.has(weapon.weapon_type):
		return {}
	var ms := MovesetCatalog.get_moveset(weapon.weapon_type, {}, WeaponStance.moveset_id_for(weapon))
	if ms.stance == null:
		return {}
	var defence := "Blocks hits from the front, costing Composure" if ms.stance.defence == MeleeStance.Defence.BLOCK \
			else "Parries the next hit from the front and opens the attacker; drains Composure while held"
	var moves := ", ".join(ms.stance.chain.map(func(m: MeleeMove) -> String: return m.move_name.to_lower()))
	return {"name": ms.stance.stance_name, "desc": "%s. LMB: %s." % [defence, moves]}

const BEHAVIOR_DIR := "res://data/stance/instances/"
## Melee stances whose LMB is an instant attack (the rest charge, or are held).
const INSTANT_ATTACKS := [
	MeleeStanceBehavior.MeleeStanceType.WATER_SLICES, MeleeStanceBehavior.MeleeStanceType.SWEEP,
	MeleeStanceBehavior.MeleeStanceType.ARMOR_PIERCE, MeleeStanceBehavior.MeleeStanceType.HOOKING_STRIKE,
	MeleeStanceBehavior.MeleeStanceType.REPULSE,
]
static var _behaviors: Dictionary = {}

## The StanceBehavior data for a weapon's page - same lookup WeaponStance uses.
static func behavior_for(weapon: Weapon, page: int, dual: bool = false) -> StanceBehavior:
	if weapon == null:
		return null
	if _behaviors.is_empty():
		for file in DirAccess.get_files_at(BEHAVIOR_DIR):
			var path := BEHAVIOR_DIR + file.trim_suffix(".remap")
			if path.ends_with(".tres"):
				var b := load(path) as StanceBehavior
				if b:
					_behaviors[b.weapon_type] = b
	if dual:
		return _behaviors.get(DUAL_WIELD + "_b") if page == 1 else _behaviors.get(DUAL_WIELD)
	if page == 1 and _behaviors.has(weapon.weapon_type + "_b"):
		return _behaviors[weapon.weapon_type + "_b"]
	if weapon.base_line_id != "" and _behaviors.has(weapon.base_line_id):
		return _behaviors[weapon.base_line_id]
	return _behaviors.get(weapon.weapon_type)

## One short line of what the stance does, from its data where it's an
## attack ("Charge 1s, 300% weapon damage in a 2.5m area"), else its
## description.
static func effect_line(weapon: Weapon, page: int) -> String:
	var info := for_conduit(weapon) if weapon and weapon.is_conduit else for_weapon(weapon, page)
	var b := behavior_for(weapon, page) as MeleeStanceBehavior
	if not moveset_stance(weapon).is_empty():
		return info.get("desc", "")
	if b == null or b.motion_value_max <= 0.0 or not (b.charge_time > 0.0 or INSTANT_ATTACKS.has(b.stance_type)):
		return info.get("desc", "")
	var damage := "%d%%" % roundi(b.motion_value_max * 100.0)
	if not is_equal_approx(b.motion_value_min, b.motion_value_max):
		damage = "%d-%d%%" % [roundi(b.motion_value_min * 100.0), roundi(b.motion_value_max * 100.0)]
	var hit := "%s weapon damage" % damage
	if b.radius > 0.0:
		hit += " in a %sm area" % _num(b.radius)
	elif b.reach_max > 0.0:
		hit += " up to %sm away" % _num(b.reach_max)
	if b.charge_time > 0.0:
		return "Charge %ss, %s" % [_num(b.charge_time), hit]
	return hit.capitalize().left(1) + hit.substr(1)

static func cooldown_text(weapon: Weapon, page: int) -> String:
	if not moveset_stance(weapon).is_empty():
		return ""  # the old stance's cooldown doesn't apply
	var b := behavior_for(weapon, page)
	return "%ss cooldown" % _num(b.cooldown_seconds) if b and b.cooldown_seconds > 0.0 else ""

static func _num(v: float) -> String:
	return str(int(round(v))) if is_equal_approx(v, round(v)) else "%.1f" % v
