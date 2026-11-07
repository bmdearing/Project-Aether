extends RefCounted
class_name PerkCatalog
## Monster Infrequent perks: behaviour an item can only get by dropping from
## one of the perk's source enemies (EnemyDefinition file names). Each perk
## rolls one number in [min, max] ("%d" in its text). PerkEffects runs them.
## Names and numbers are placeholders.

const S := Constants.EquipmentSlot

## kinds: optional weapon kinds ("melee", "ranged", "throwing", "conduit").
## boss: a Pinnacle boss's perk. It never drops; a Vestige craft at the Siphon
## puts it on any non-unique gear ("slots" empty = every slot), one per item.
const PERKS := {
	&"reload_on_kill": {"name": "Brigand's Haste", "text": "Kills have a %d%% chance to fully reload your weapon", "min": 15.0, "max": 25.0,
		"slots": [S.PRIMARY_WEAPON], "kinds": ["ranged"], "sources": ["unchartered_brigand"]},
	&"opening_strike": {"name": "Cutthroat's Patience", "text": "Your first hit after 2 seconds without attacking deals %d%% more damage", "min": 40.0, "max": 60.0,
		"slots": [S.GLOVES], "sources": ["unchartered_cutthroat"]},
	&"ricochet": {"name": "Javelineer's Ricochet", "text": "Thrown weapon hits ricochet to a nearby enemy for %d%% of the damage", "min": 40.0, "max": 60.0,
		"slots": [S.PRIMARY_WEAPON], "kinds": ["throwing"], "sources": ["unchartered_javelineer"]},
	&"heavy_knockback": {"name": "Enforcer's Weight", "text": "Heavy and charged melee hits knock enemies back and deal %d%% more damage", "min": 10.0, "max": 20.0,
		"slots": [S.PRIMARY_WEAPON], "kinds": ["melee"], "sources": ["unchartered_enforcer"]},
	&"elite_battle_cry": {"name": "Chieftain's Roar", "text": "Killing an Elite or stronger enemy lets out a roar that Stuns enemies within %d metres for 2 seconds (bosses, heavies and Champions resist)", "min": 6.0, "max": 10.0,
		"slots": [S.AMULET], "sources": ["unchartered_chieftain"]},
	&"last_round": {"name": "Soldier's Last Round", "text": "The last round in your magazine explodes on hit, dealing %d%% of its damage to enemies within 3.5 metres", "min": 100.0, "max": 150.0,
		"slots": [S.PRIMARY_WEAPON], "kinds": ["ranged"], "sources": ["directorate_soldier"]},
	&"adjudicator_mark": {"name": "Adjudicator's Mark", "text": "Weapon hits Mark enemies; your spells deal %d%% more damage to Marked enemies, consuming the Mark", "min": 20.0, "max": 35.0,
		"slots": [S.GLOVES], "sources": ["directorate_adjudicator"]},
	&"block_shockwave": {"name": "Dreadknight's Rebuke", "text": "Blocking releases a shockwave that knocks back nearby enemies and deals %d%% of your strongest recent hit as Kinetic damage", "min": 100.0, "max": 150.0,
		"slots": [S.OFFHAND], "kinds": ["shield"], "sources": ["legion_dreadknight"]},
	&"landing_strike": {"name": "Threshold Landing", "text": "Landing from a jump or a fall deals %d%% of your strongest recent hit as Kinetic damage around you (once a second)", "min": 60.0, "max": 100.0,
		"slots": [S.BOOTS], "sources": ["legion_threshold_knight"]},
	&"ember_trail": {"name": "Ember Stride", "text": "While sprinting, you Ignite enemies near you as if hit for %d%% of your strongest recent hit", "min": 30.0, "max": 50.0,
		"slots": [S.BOOTS], "sources": ["synod_ember_golem"]},
	&"free_spell": {"name": "Aether Golem's Core", "text": "Every %dth spell you cast costs no Mana", "min": 6.0, "max": 4.0,
		"slots": [S.AMULET], "sources": ["synod_aether_golem"]},
	&"big_hit_ward": {"name": "Warden's Bulwark", "text": "When a hit takes more than 20%% of your Life, gain Ward equal to %d%% of it", "min": 30.0, "max": 50.0,
		"slots": [S.BODY_ARMOUR], "sources": ["synod_warden_golem"]},
	&"airborne_mana": {"name": "Exarch's Ascent", "text": "Kills while airborne restore %d Mana", "min": 8.0, "max": 15.0,
		"slots": [S.AMULET], "sources": ["synod_exarch"]},
	&"ignite_spread": {"name": "Vindicator's Pyre", "text": "Melee hits on Ignited enemies spread Ignite to a nearby enemy for %d%% of the hit", "min": 60.0, "max": 100.0,
		"slots": [S.PRIMARY_WEAPON], "kinds": ["melee"], "sources": ["synod_vindicator"]},
	&"curse_spread": {"name": "Cantor's Refrain", "text": "When a Cursed enemy dies, its Curses spread to a nearby enemy at %d%% strength", "min": 70.0, "max": 100.0,
		"slots": [S.GLOVES], "sources": ["veilborne_cantor"]},
	&"control_burst": {"name": "Mindbender's Collapse", "text": "Enemies killed while Chilled, Shocked, Electrocuted, Unraveling or Pallid explode for %d%% of their maximum Life as Aetheric damage", "min": 5.0, "max": 10.0,
		"slots": [S.HELMET], "sources": ["veilborne_mindbender"]},
	&"hollow_life": {"name": "Shambler's Hunger", "text": "Kills restore %d%% of your maximum Life", "min": 2.0, "max": 4.0,
		"slots": [S.HELMET], "sources": ["hollowed_shambler"]},
	&"element_shift": {"name": "Orb's Rotation", "text": "An elemental hit of a different element than your last deals %d%% more damage", "min": 15.0, "max": 25.0,
		"slots": [S.RING], "sources": ["element_orb"]},
	&"sand_burst": {"name": "Sand Globe's Burst", "text": "Kills release a sand burst that Chills enemies within %d metres", "min": 3.0, "max": 5.0,
		"slots": [S.BELT], "sources": ["sand_globe"]},
	&"ignite_erupt": {"name": "Golem's Eruption", "text": "Fire hits on Ignited enemies erupt for %d%% of the hit to enemies around them", "min": 30.0, "max": 50.0,
		"slots": [S.GLOVES], "sources": ["aurelia_fire_golem"]},
	&"riposte": {"name": "Enforcer's Riposte", "text": "After you block, your next melee hit within 3 seconds deals %d%% more damage", "min": 50.0, "max": 80.0,
		"slots": [S.OFFHAND], "kinds": ["shield"], "sources": ["unchartered_enforcer"]},
	&"cursed_extra": {"name": "Cantor's Dirge", "text": "Your hits deal %d%% extra damage to Cursed enemies", "min": 15.0, "max": 25.0,
		"slots": [S.AMULET], "sources": ["veilborne_cantor"]},
	&"melee_leech": {"name": "Ghoul's Cannibalism", "text": "Melee hits restore Life equal to %d%% of the damage dealt", "min": 2.0, "max": 4.0,
		"slots": [S.GLOVES], "sources": ["hollowed_ghoul"]},
	&"stench_aura": {"name": "Abomination's Stench", "text": "Enemies within 3 metres of you take %d%% of your strongest recent hit as Entropic damage per second", "min": 15.0, "max": 25.0,
		"slots": [S.BODY_ARMOUR], "sources": ["hollowed_abomination"]},
	&"web_chill": {"name": "Crypt Fiend's Web", "text": "Ranged and thrown weapon hits Chill enemies as if hit for %d%% of the damage", "min": 50.0, "max": 100.0,
		"slots": [S.GLOVES], "sources": ["hollowed_crypt_fiend"]},
	&"long_shot": {"name": "Rifleman's Long Shot", "text": "Ranged weapon hits against enemies more than 15 metres away have a %d%% chance to Pin them for 1.5 seconds (once every 4 seconds per enemy; bosses, heavies and Champions resist)", "min": 30.0, "max": 50.0,
		"slots": [S.PRIMARY_WEAPON], "kinds": ["ranged"], "sources": ["directorate_rifleman"]},
	&"low_life_fury": {"name": "Berserker's Fury", "text": "Dropping below half of your maximum Life lets out a roar that knocks back enemies within 5 metres and grants %d%% more damage for 6 seconds (once every 20 seconds)", "min": 20.0, "max": 35.0,
		"slots": [S.BELT], "sources": ["unchartered_berserker"]},
	&"war_stomp": {"name": "Doom Guard's War Stomp", "text": "Every 10 seconds, your next melee hit stomps the ground, knocking back enemies within 4 metres and dealing %d%% of the hit to each", "min": 100.0, "max": 150.0,
		"slots": [S.AMULET], "sources": ["legion_doom_guard"]},
	&"phase_shift": {"name": "Faerie Dragon's Phase Shift", "text": "Spell hits against you have a %d%% chance to be avoided", "min": 10.0, "max": 20.0,
		"slots": [S.RING], "sources": ["veilborne_faerie_dragon"]},
	&"fork": {"name": "Arcanist's Fork", "text": "Gun, bow and crossbow hits split into 2 shots that fly on at an angle, each dealing %d%% of the hit's damage (splits don't split again)", "min": 50.0, "max": 70.0,
		"slots": [S.RING], "sources": ["synod_arcanist"]},
	# Conditional Gain as Extra (PerkEffects.extra_damage_gain()), added to the
	# gear's gain_as_extra_* through StatSheet.get_extra_damage_gain().
	&"cinder_gain": {"name": "Infernal's Cinders", "text": "Gain %d%% of Damage as Extra Fire Damage against Ignited enemies", "min": 20.0, "max": 30.0,
		"slots": [S.BOOTS], "sources": ["legion_infernal"]},
	&"rime_gain": {"name": "Frost Adept's Rime", "text": "Gain %d%% of Damage as Extra Cold Damage against Chilled enemies", "min": 20.0, "max": 30.0,
		"slots": [S.HELMET], "sources": ["synod_frost_adept"]},
	&"sentence_gain": {"name": "Justicar's Sentence", "text": "Spell hits gain %d%% of Damage as Extra Pale Damage", "min": 15.0, "max": 25.0,
		"slots": [S.RING], "sources": ["directorate_justicar"]},
	&"blight_gain": {"name": "Dread Matron's Blight", "text": "Gain %d%% of Damage as Extra Entropic Damage against enemies below half of their maximum Life", "min": 20.0, "max": 30.0,
		"slots": [S.BELT], "sources": ["legion_dread_matron"]},
	&"first_thrust_gain": {"name": "Pikeman's First Thrust", "text": "Gain %d%% of Damage as Extra Piercing Damage against enemies at full Life", "min": 30.0, "max": 45.0,
		"slots": [S.BODY_ARMOUR], "sources": ["directorate_pikeman"]},
	&"broadside_gain": {"name": "Sea Dog's Broadside", "text": "Ranged weapon hits against enemies within 6 metres gain %d%% of Damage as Extra Explosive Damage", "min": 25.0, "max": 40.0,
		"slots": [S.PRIMARY_WEAPON], "kinds": ["ranged"], "sources": ["unchartered_sea_dog"]},
	&"overflow_gain": {"name": "Destroyer's Overflow", "text": "While above 80%% of your maximum Mana, gain %d%% of Damage as Extra Aetheric Damage", "min": 15.0, "max": 25.0,
		"slots": [S.RING], "sources": ["veilborne_destroyer"]},
	&"sealed_verdict": {"name": "The Sealed King's Verdict", "text": "Your hits kill non-boss enemies left below %d%% of their maximum Life", "min": 8.0, "max": 12.0,
		"slots": [], "boss": true, "sources": ["almighty"]},
	&"falling_sun": {"name": "Ataras's Falling Sun", "text": "Every 8 seconds, your next hit calls down a sun that deals %d%% of the hit as Fire to enemies around the target", "min": 150.0, "max": 250.0,
		"slots": [], "boss": true, "sources": ["ataras"]},
	&"earth_wheel": {"name": "Aurelia's Earth Wheel", "text": "Every 5th weapon hit sends a ring of stone out from you that knocks enemies back and deals %d%% of the hit as Kinetic damage", "min": 100.0, "max": 160.0,
		"slots": [], "boss": true, "sources": ["aurelia"]},
	&"convergence": {"name": "The Lord's Convergence", "text": "Your Fire, Cold and Lightning hits also inflict the other two elements' ailments at %d%% strength", "min": 25.0, "max": 40.0,
		"slots": [], "boss": true, "sources": ["lord_of_the_elements"]},
	&"herald_maw": {"name": "The Herald's Maw", "text": "Kills open a void, at most once every 4 seconds, that pulls nearby enemies in and deals %d%% of the slain enemy's maximum Life as Entropic damage", "min": 15.0, "max": 25.0,
		"slots": [], "boss": true, "sources": ["xalatath"]},
}

static func has(id: StringName) -> bool:
	return PERKS.has(id)

static func name_of(id: StringName) -> String:
	return PERKS.get(id, {}).get("name", String(id))

## The perk's card line with `value` filled in.
static func text_of(id: StringName, value: float) -> String:
	var text: String = PERKS.get(id, {}).get("text", String(id))
	return text % roundi(value) if "%d" in text else text

static func is_boss(id: StringName) -> bool:
	return bool(PERKS.get(id, {}).get("boss", false))

## The perk a Vestige of this boss (its definition file name) grants, or &"".
static func boss_perk(boss_id: String) -> StringName:
	for id in PERKS:
		if is_boss(id) and (PERKS[id]["sources"] as Array).has(boss_id):
			return id
	return &""

## Perks the enemy with this definition file name can drop (never a boss perk).
static func perks_from(source: String) -> Array[StringName]:
	var result: Array[StringName] = []
	for id in PERKS:
		if not is_boss(id) and (PERKS[id]["sources"] as Array).has(source):
			result.append(id)
	return result

## Display names of a perk's source enemies (from their definitions).
static func source_names(id: StringName) -> Array[String]:
	var names: Array[String] = []
	for source in PERKS.get(id, {}).get("sources", []):
		names.append(MonsterInfrequent.source_display_name(source))
	return names

## Ranges perks had before a rework. An old roll moves to the same spot in
## the new range on load; rolls already in the new range are left alone.
const OLD_RANGES := {
	&"elite_battle_cry": [15.0, 25.0], &"last_round": [60.0, 100.0], &"block_shockwave": [4.0, 8.0],
	&"landing_strike": [15.0, 25.0], &"ember_trail": [10.0, 20.0], &"stench_aura": [2.0, 4.0],
}

static func migrate_value(id: StringName, value: float) -> float:
	if not OLD_RANGES.has(id):
		return value
	var def: Dictionary = PERKS[id]
	var lo: float = minf(def["min"], def["max"])
	var hi: float = maxf(def["min"], def["max"])
	if value >= lo and value <= hi:
		return value
	var old: Array = OLD_RANGES[id]
	var t := clampf(inverse_lerp(float(old[0]), float(old[1]), value), 0.0, 1.0)
	return float(roundi(lerpf(lo, hi, t)))

static func roll_value(id: StringName, rng: RandomNumberGenerator = null) -> float:
	var def: Dictionary = PERKS[id]
	var lo: float = minf(def["min"], def["max"])
	var hi: float = maxf(def["min"], def["max"])
	return float(rng.randi_range(int(lo), int(hi)) if rng else randi_range(int(lo), int(hi)))

## Whether `item` is a base this perk can roll on.
static func fits(id: StringName, item: Item) -> bool:
	var def: Dictionary = PERKS[id]
	if item == null or not item.is_equipment() or item.unique_id != "":
		return false
	if (def["slots"] as Array).is_empty():
		return true
	if not (def["slots"] as Array).has(int(item.equip_slot)):
		return false
	var kinds: Array = def.get("kinds", [])
	if kinds.is_empty():
		return not item is Weapon or item.equip_slot != S.OFFHAND
	if kinds.has("shield"):
		return item is Shield
	if not item is Weapon:
		return false
	var weapon := item as Weapon
	if kinds.has("throwing") and weapon.is_throwing():
		return true
	return not weapon.is_throwing() and kinds.has(ItemRoller.weapon_kind(weapon))
