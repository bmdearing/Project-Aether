extends RefCounted
class_name MonsterArmoury
## What each monster wields and wears, as crafted item parts (EnemyLoadout
## builds them). A kit lists pieces; an enemy without a kit (beasts,
## constructs, most Hollowed) carries no gear and drops none.
##
## Piece: {base, style?, chance?, weight?}
## - base: a weapon type ("greataxe" = any greataxe_lineN), an exact line id
##   ("helmet_line1"), or an Array of either to pick one at random.
## - style: the StyleDef whose material slots the piece uses; weapons take
##   STYLE_FOR_WEAPON when it is left out, armour and shields must name one.
## - chance: worn at this chance (default 1). Better enemies and Item Rarity
##   raise it (OPTIONAL_LIFT).
## - weight: how likely this piece is the one dropped (default by slot).

## Weapon type -> the style its parts follow.
const STYLE_FOR_WEAPON := {
	"dagger": &"blade", "shortsword": &"blade", "cutlass": &"blade", "saber": &"blade", "rapier": &"blade",
	"katana": &"blade", "claymore": &"blade", "greatsword": &"blade", "athame": &"blade", "throwing_knives": &"blade",
	"greataxe": &"hafted", "impact_hatchet": &"hafted", "mace": &"hafted", "maul": &"hafted", "war_pick": &"hafted",
	"spear": &"hafted", "halberd": &"hafted", "shock_lance": &"hafted", "whip": &"hafted", "pressure_javelin": &"hafted",
	"shortbow": &"bow", "longbow": &"bow", "crossbow": &"bow",
	"service_pistol": &"firearm", "revolver": &"firearm", "machine_pistol": &"firearm", "submachine_gun": &"firearm",
	"bolt_action_rifle": &"firearm", "lever_action_rifle": &"firearm", "battle_rifle": &"firearm", "machine_gun": &"firearm",
	"loaded_shotgun": &"firearm", "pump_action_shotgun": &"firearm", "grenade_launcher": &"firearm",
	"staff": &"caster", "wand": &"caster", "rod": &"caster", "tome": &"caster", "grimoire": &"caster",
	"fetish": &"caster", "talisman": &"caster",
	"pressure_fist": &"fist", "spell_gauntlet": &"fist",
}

## Armour line sets, so kits read as outfits. Plate = Armour lines, Aegis =
## Armour/Ward, Battle = Armour/Evasion, Crude = Evasion (studded: a metal
## main part), Mystic = Evasion/Ward, Aetherial = Ward.
const PLATE := {"body": "body_armour_line2", "heavy_body": "body_armour_line1", "helmet": "helmet_line2", "light_helmet": "helmet_line1", "gloves": "gloves_line1", "boots": "boots_line1"}
const AEGIS := {"body": "body_armour_line8", "helmet": "helmet_line7", "gloves": "gloves_line6", "boots": "boots_line7"}
const BATTLE := {"body": "body_armour_line6", "helmet": "helmet_line5", "gloves": "gloves_line4", "boots": "boots_line5"}
const CRUDE := {"body": "body_armour_line3", "coat": "body_armour_line4", "helmet": "helmet_line3", "gloves": "gloves_line2", "boots": "boots_line2"}
const MYSTIC := {"body": "body_armour_line7", "helmet": "helmet_line6", "gloves": "gloves_line5", "boots": "boots_line6"}
const AETHERIAL := {"body": "body_armour_line5", "helmet": "helmet_line4", "gloves": "gloves_line3", "boots": "boots_line3"}

## Definition file name -> kit. Built from each unit's lore and model.
static var KITS := {
	# Directorate: drilled, issued gear.
	"directorate_soldier": [_w("shortsword"), _a(PLATE.body, &"plate"), _a(PLATE.helmet, &"plate"), _a(PLATE.gloves, &"plate", 0.5), _a(PLATE.boots, &"plate", 0.5)],
	"directorate_legionary": [_w("shortsword"), _a("kite_shield_line1", &"plate"), _a(PLATE.body, &"plate"), _a(PLATE.light_helmet, &"plate")],
	"directorate_pikeman": [_w("spear"), _a(BATTLE.body, &"gambeson"), _a(PLATE.light_helmet, &"plate", 0.7)],
	"directorate_rifleman": [_w("bolt_action_rifle"), _a(BATTLE.body, &"gambeson"), _a(BATTLE.helmet, &"gambeson", 0.6)],
	"directorate_duelist": [_w("rapier"), _w("rapier", 1.0, 0.6), _a(BATTLE.body, &"gambeson"), _a(BATTLE.helmet, &"gambeson", 0.4)],
	"directorate_captain": [_w("saber"), _a("kite_shield_line2", &"plate", 0.7), _a(PLATE.heavy_body, &"plate"), _a(PLATE.helmet, &"plate"), _a(PLATE.gloves, &"plate"), _a(PLATE.boots, &"plate")],
	"directorate_adjudicator": [_w("saber"), _a(AEGIS.body, &"plate"), _a(AEGIS.helmet, &"plate"), _a(AEGIS.gloves, &"plate", 0.6), _a(AEGIS.boots, &"plate", 0.6)],
	"directorate_justicar": [_w("maul"), _a(AEGIS.body, &"plate"), _a(AEGIS.helmet, &"plate"), _a(AEGIS.gloves, &"plate", 0.6), _a(AEGIS.boots, &"plate", 0.6)],
	"maw_touched_soldier": [_w("shortsword"), _a(PLATE.body, &"plate", 0.7), _a(PLATE.helmet, &"plate", 0.6)],
	# Freeholds watch.
	"freehold_guard": [_w("halberd"), _a(BATTLE.body, &"gambeson"), _a(BATTLE.helmet, &"gambeson"), _a(BATTLE.gloves, &"gambeson", 0.4)],
	# Unchartered raiders: mismatched, scavenged.
	"unchartered_bandit": [_w("war_pick"), _a(CRUDE.body, &"gambeson"), _a(CRUDE.helmet, &"gambeson", 0.6)],
	"unchartered_berserker": [_w("impact_hatchet"), _a(CRUDE.body, &"gambeson", 0.7)],
	"unchartered_brigand": [_w("spear"), _w("shortsword", 1.0, 0.5), _a(BATTLE.body, &"gambeson"), _a(BATTLE.helmet, &"gambeson", 0.5)],
	"unchartered_chieftain": [_w("greataxe"), _a(PLATE.body, &"plate"), _a(PLATE.light_helmet, &"plate"), _a(BATTLE.gloves, &"gambeson"), _a(BATTLE.boots, &"gambeson")],
	"unchartered_cutthroat": [_w("war_pick"), _w("war_pick", 1.0, 0.8), _a(CRUDE.body, &"gambeson")],
	"unchartered_enforcer": [_w("mace"), _a(BATTLE.body, &"gambeson"), _a(PLATE.gloves, &"plate", 0.6)],
	"unchartered_grunt": [_w("maul"), _a(BATTLE.body, &"gambeson"), _a(BATTLE.helmet, &"gambeson", 0.6)],
	"unchartered_javelineer": [_w("pressure_javelin"), _a(CRUDE.body, &"gambeson"), _a(CRUDE.helmet, &"gambeson", 0.5)],
	"unchartered_peon": [_w(["war_pick", "mace", "dagger"]), _a(CRUDE.body, &"gambeson", 0.4)],
	"unchartered_sea_dog": [_w("cutlass"), _a(CRUDE.coat, &"gambeson"), _a(BATTLE.helmet, &"gambeson", 0.3)],
	"unchartered_turncloak": [_w("shortsword"), _w("shortsword", 1.0, 0.8), _a(BATTLE.body, &"gambeson"), _a(CRUDE.helmet, &"gambeson")],
	"aether_touched_bandit": [_w("war_pick"), _a(CRUDE.body, &"gambeson"), _a(CRUDE.helmet, &"gambeson", 0.5)],
	# Orc warband.
	"orc_runt": [_w("shortsword"), _a(CRUDE.body, &"gambeson", 0.5)],
	"orc_grunt": [_w("greataxe"), _a(CRUDE.body, &"gambeson")],
	"orc_blade_dancer": [_w("cutlass"), _w("cutlass"), _a(CRUDE.body, &"gambeson", 0.7)],
	"orc_archer": [_w("shortbow"), _a(CRUDE.body, &"gambeson"), _a(CRUDE.helmet, &"gambeson")],
	# Synod casters and agents.
	"synod_arcanist": [_w("staff"), _a(AETHERIAL.body, &"cloth_robe"), _a(AETHERIAL.helmet, &"cloth_robe", 0.5), _a(AETHERIAL.gloves, &"cloth_robe", 0.4)],
	"synod_frost_adept": [_w("wand"), _a(AETHERIAL.body, &"cloth_robe"), _a(AETHERIAL.gloves, &"cloth_robe", 0.4)],
	"synod_exarch": [_w("staff"), _a(MYSTIC.body, &"cloth_robe"), _a(MYSTIC.helmet, &"cloth_robe"), _a(MYSTIC.gloves, &"cloth_robe"), _a(MYSTIC.boots, &"cloth_robe")],
	"synod_vindicator": [_w("saber"), _a("buckler_line1", &"plate"), _a(AEGIS.body, &"plate"), _a(AEGIS.helmet, &"plate")],
	# Karvis Legion officers.
	"legion_doom_guard": [_w("greatsword"), _a(PLATE.heavy_body, &"plate"), _a(PLATE.helmet, &"plate"), _a(PLATE.gloves, &"plate"), _a(PLATE.boots, &"plate")],
	"legion_threshold_knight": [_w("claymore"), _a(PLATE.heavy_body, &"plate"), _a(PLATE.helmet, &"plate"), _a(PLATE.gloves, &"plate"), _a(PLATE.boots, &"plate")],
	"legion_dreadknight": [_w("claymore"), _a(AEGIS.body, &"plate"), _a(AEGIS.helmet, &"plate")],
	"legion_dread_matron": [_w("rod"), _a(MYSTIC.body, &"cloth_robe"), _a(MYSTIC.helmet, &"cloth_robe", 0.5)],
	# Hollowed that kept their kit.
	"hollowed_remnant": [_w("shortsword"), _a(PLATE.body, &"plate", 0.6), _a(PLATE.light_helmet, &"plate", 0.5)],
	# Bosses.
	"almighty": [_w("greatsword"), _a(PLATE.heavy_body, &"plate"), _a(PLATE.helmet, &"plate"), _a(PLATE.gloves, &"plate"), _a(PLATE.boots, &"plate")],
}

## Faction -> materials its gear prefers, and the chance a part strays to any
## material carried at its level instead (loot, trade, scavenging).
static var FACTION_MATERIALS := {
	"directorate": {"stray": 0.1, "ids": [&"iron", &"steel", &"bronze", &"titanium", &"palladium", &"pharamsite", &"mithril", &"adamantium", &"oak", &"ebony", &"hardy_leather", &"hardened_leather", &"fine_leather", &"wool", &"linen", &"canvas", &"velvet", &"brocade", &"silver", &"marble"]},
	"freeholds": {"stray": 0.15, "ids": [&"iron", &"steel", &"bronze", &"titanium", &"oak", &"birch", &"aspen", &"hardy_leather", &"nubuck_leather", &"wool", &"linen", &"canvas", &"velvet", &"silver", &"copper"]},
	"unchartered": {"stray": 0.4, "ids": [&"iron", &"copper", &"bronze", &"tin", &"steel", &"soranite", &"aspen", &"oak", &"mahogany", &"rugged_leather", &"soft_leather", &"fine_leather", &"nubuck_leather", &"canvas", &"wool", &"hemp", &"jasper", &"moss_agate", &"zircon"]},
	"aether_touched": {"stray": 0.3, "ids": [&"iron", &"steel", &"soranite", &"rugged_leather", &"canvas", &"zircon", &"iolite", &"opal"]},
	"orcs": {"stray": 0.1, "ids": [&"iron", &"copper", &"tin", &"bronze", &"steel", &"darksteel", &"birch", &"oak", &"acacia", &"rugged_leather", &"hardy_leather", &"hardened_leather", &"burlap", &"hemp", &"jute", &"granite", &"onyx", &"bloodstone"]},
	"synod": {"stray": 0.1, "ids": [&"silver", &"mithril", &"palladium", &"pharamsite", &"titanium", &"orichalcum", &"starlite", &"rosewood", &"snakewood", &"ivorywood", &"ebony", &"silk", &"linen", &"stormlinen", &"glaciersilk", &"aetherweave", &"sapphire", &"iolite", &"opal", &"diamond", &"topaz", &"alabaster", &"marble"]},
	"karvis_legion": {"stray": 0.1, "ids": [&"steel", &"darksteel", &"abyssium", &"adamantium", &"ebony", &"snakewood", &"demonhair", &"firecloth", &"fyrweave", &"voided_silk", &"salamander_skin", &"wraithskin", &"red_dragonhide", &"black_dragonhide", &"onyx", &"bloodstone", &"ruby"]},
	"maw": {"stray": 0.2, "ids": [&"iron", &"steel", &"canvas", &"wool", &"voided_silk", &"onyx"]},
	"hollowed": {"stray": 0.2, "ids": [&"iron", &"tin", &"copper", &"rugged_leather", &"burlap", &"linen", &"pale_cloth"]},
	"refined_aetherial": {"stray": 0.1, "ids": [&"starlite", &"orichalcum", &"mithril", &"adamantium", &"temporal_silk", &"aetherweave", &"godseye", &"diamond", &"amphyere"]},
}

## Default drop weight by slot: the weapon is the likeliest drop.
const SLOT_DROP_WEIGHT := {
	Constants.EquipmentSlot.PRIMARY_WEAPON: 3.0, Constants.EquipmentSlot.OFFHAND: 2.0,
	Constants.EquipmentSlot.BODY_ARMOUR: 2.0, Constants.EquipmentSlot.HELMET: 1.0,
	Constants.EquipmentSlot.GLOVES: 1.0, Constants.EquipmentSlot.BOOTS: 1.0,
}
## A worn piece's material lines against a body armour or weapon of the same
## style: a helmet is a smaller part than a breastplate.
const PIECE_SHARE := {
	Constants.EquipmentSlot.HELMET: 0.5, Constants.EquipmentSlot.GLOVES: 0.4,
	Constants.EquipmentSlot.BOOTS: 0.4, Constants.EquipmentSlot.OFFHAND: 0.6,
}
## Optional pieces: chance x (1 + this x (quality steps + Item Rarity - 1)).
const OPTIONAL_LIFT := 0.35
## Spares (extra pieces from the kit, a pack of them): chance = the enemy's
## ENEMY_GEAR_SECOND_CHANCE x this x Item Rarity; each further spare rolls at
## the last chance x Constants.ENEMY_GEAR_EXTRA_DECAY, so there is no cap.
const SPARE_SCALE := 0.3

static func _w(base, chance: float = 1.0, weight: float = -1.0) -> Dictionary:
	return {"base": base, "chance": chance, "weight": weight}

static func _a(line: String, style: StringName, chance: float = 1.0) -> Dictionary:
	return {"base": line, "style": style, "chance": chance, "weight": -1.0}

static func key_of(definition: EnemyDefinition) -> String:
	return definition.resource_path.get_file().get_basename() if definition else ""

static func kit_for(definition: EnemyDefinition) -> Array:
	return KITS.get(key_of(definition), [])

static func has_kit(definition: EnemyDefinition) -> bool:
	return not kit_for(definition).is_empty()

static func palette_for(definition: EnemyDefinition) -> Dictionary:
	return FACTION_MATERIALS.get(definition.faction if definition else "", {})

## The line ids a base names: "greataxe" -> every greataxe_lineN; an exact
## line id -> itself.
static var _lines: Dictionary = {}

static func lines_for(base: String) -> Array[String]:
	if _lines.has(base):
		return _lines[base]
	var result: Array[String] = []
	_lines[base] = result
	if base.contains("_line"):
		result.append(base)
		return result
	for i in range(1, 10):
		var line := "%s_line%d" % [base, i]
		if ItemRoller.base_for_line(line, 1 << 20) != null:
			result.append(line)
	return result

static func style_for(piece: Dictionary, base: String) -> StyleDef:
	var id: StringName = piece.get("style", &"")
	if id == &"":
		id = STYLE_FOR_WEAPON.get(base.substr(0, base.rfind("_line")) if base.contains("_line") else base, &"")
	return StyleCatalog.get_def(id) if id != &"" else null

static func piece_share(item: Item) -> float:
	return float(PIECE_SHARE.get(item.equip_slot, 1.0)) if item else 1.0

static func drop_weight(item: Item) -> float:
	return float(item.get_meta(&"drop_weight", SLOT_DROP_WEIGHT.get(item.equip_slot, 1.0)))

## Every problem in the kit table: unknown definitions, bases without lines,
## missing styles, a weapon style on armour or the reverse. Empty when sound.
static func validate() -> Array[String]:
	var errors: Array[String] = []
	for key in KITS:
		var path := "res://data/enemies/definitions/%s.tres" % key
		if not ResourceLoader.exists(path):
			errors.append("%s: no such enemy definition" % key)
			continue
		var faction := (load(path) as EnemyDefinition).faction
		if not FACTION_MATERIALS.has(faction):
			errors.append("%s: faction '%s' has no material palette" % [key, faction])
		for piece: Dictionary in KITS[key]:
			var bases: Array = piece["base"] if piece["base"] is Array else [piece["base"]]
			for base: String in bases:
				var lines := lines_for(base)
				if lines.is_empty():
					errors.append("%s: base '%s' has no lines" % [key, base])
					continue
				var style := style_for(piece, lines[0])
				if style == null:
					errors.append("%s: base '%s' has no style" % [key, base])
					continue
				var item := ItemRoller.base_for_line(lines[0], 1)
				if style.is_weapon() != (item is Weapon):
					errors.append("%s: style '%s' doesn't fit base '%s'" % [key, style.id, base])
				if style.is_jewellery():
					errors.append("%s: jewellery style '%s' in a kit" % [key, style.id])
	for faction in FACTION_MATERIALS:
		for id: StringName in FACTION_MATERIALS[faction]["ids"]:
			if MaterialCatalog.get_def(id) == null:
				errors.append("palette %s: unknown material '%s'" % [faction, id])
	return errors
