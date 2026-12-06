extends RefCounted
class_name BaseUnlocks
## The Area Level each base type starts dropping at, so new types keep
## turning up as the game goes on instead of all dropping from the first
## zone. A tier of a line drops from max(its item level, the line's unlock).
##
## Weapons and offhands: TYPE_LEVELS for the type's first line; each later
## line (dagger_line2, ...) unlocks LINE_STEP levels after the one before.
## Armour slots: by defence (ARMOUR_LINE_LEVELS): one basic Armour, Evasion
## and Ward line from the start, the second pure lines later, then hybrids.
## Rings, amulets and belts: by base id (ACCESSORY_LEVELS).

const LINE_STEP := 6

const TYPE_LEVELS := {
	# From the start: one or two of every playstyle.
	"shortsword": 1, "dagger": 1, "mace": 1, "shortbow": 1, "service_pistol": 1,
	"wand": 1, "staff": 1, "grenade": 1, "throwing_knives": 1, "buckler": 1, "kite_shield": 1,
	"spear": 4, "impact_hatchet": 4, "rapier": 4, "tome": 4, "quiver": 4, "pouch": 4,
	"saber": 8, "greatsword": 8, "longbow": 8, "revolver": 8, "athame": 8, "rune_shield": 8, "tower_shield": 8,
	"maul": 12, "claymore": 12, "cutlass": 12, "bolt_action_rifle": 12, "rod": 12, "crossbow": 12, "spiked_shield": 12,
	"halberd": 16, "whip": 16, "war_pick": 16, "submachine_gun": 16, "fetish": 16, "pressure_javelin": 16,
	"greataxe": 20, "katana": 20, "lever_action_rifle": 20, "pump_action_shotgun": 20, "grimoire": 20, "warded_barrier": 20,
	"battle_rifle": 25, "machine_pistol": 25, "pressure_fist": 25, "spell_gauntlet": 25, "talisman": 25, "great_shield": 25,
	"loaded_shotgun": 30, "shock_lance": 30, "grenade_launcher": 30, "pavise": 30,
	"machine_gun": 36,
}

const ARMOUR_LINE_LEVELS := {
	# Body Armour: Padded, Reinforced, Crude Vest, Drifter's, Aetheric Wrap, Brigandine, Occult Vest, Runed Coat.
	"body_armour_line1": 1, "body_armour_line2": 12, "body_armour_line3": 1, "body_armour_line4": 12,
	"body_armour_line5": 1, "body_armour_line6": 18, "body_armour_line7": 24, "body_armour_line8": 30,
	# Helmets: Crude Helm, Reinforced Helm, Crude Hood, Aetheric Cap, Crude Cap, Occult Hood, Runed Helm.
	"helmet_line1": 1, "helmet_line2": 12, "helmet_line3": 1, "helmet_line4": 1,
	"helmet_line5": 18, "helmet_line6": 24, "helmet_line7": 30,
	# Gloves: Gauntlets, Gloves, Aetheric Wraps, Mitts, Occult Gloves, Runed Gauntlets.
	"gloves_line1": 1, "gloves_line2": 1, "gloves_line3": 1,
	"gloves_line4": 18, "gloves_line5": 24, "gloves_line6": 30,
	# Boots: Crude Boots, Crude Shoes, Aetheric Shoes, Swift Shoes, Greaves, Occult Slippers, Runed Boots.
	"boots_line1": 1, "boots_line2": 1, "boots_line3": 1, "boots_line4": 12,
	"boots_line5": 18, "boots_line6": 24, "boots_line7": 30,
}

const ACCESSORY_LEVELS := {
	"steel_ring": 1, "vital_ring": 1, "vitality_pendant": 1, "agility_pendant": 1, "leather_belt": 1, "frayed_belt": 1,
	"ember_ring": 6, "frost_ring": 6, "volt_ring": 6, "intellect_pendant": 6, "iron_belt": 6,
	"aetheric_conduit": 10,
	"strength_belt": 14, "vital_pendant": 14, "bastion_ring": 14,
	"occult_ring": 22, "void_ring": 22, "resonant_ring": 22, "resonant_pendant": 22,
	"prism_ring": 30, "convergence_pendant": 30,
}

## Area Level a base line (or a standalone base's id) starts dropping at.
static func line_level(base_line_id: String, item_id: String = "") -> int:
	if base_line_id == "":
		return int(ACCESSORY_LEVELS.get(item_id, 1))
	if ARMOUR_LINE_LEVELS.has(base_line_id):
		return ARMOUR_LINE_LEVELS[base_line_id]
	var cut := base_line_id.rfind("_line")
	if cut < 0:
		return 1
	var type := base_line_id.substr(0, cut)
	var index := maxi(base_line_id.substr(cut + 5).to_int(), 1)
	return int(TYPE_LEVELS.get(type, 1)) + (index - 1) * LINE_STEP

## Area Level this exact base (one tier of a line) starts dropping at.
static func area_level(base: Item) -> int:
	return maxi(base.item_level, line_level(base.base_line_id, base.item_id))
