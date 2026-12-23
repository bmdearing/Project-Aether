extends RefCounted
class_name MaterialCatalog
## Every MaterialDef by id, and the stack keys materials are stored under.
## A plain material stacks by its id. A Trophy's key also carries its grade
## (CraftedRarity index) and source enemy: "teeth#3@orc_grunt", so only
## matching Trophies stack. A Damascus billet's key carries its folds and two
## metals (Damascus.key); "damascus" isn't in IDS, so it never drops or rolls.

const DIR := "res://data/materials/%s.tres"
const IDS: Array[StringName] = [
	&"soranite", &"iron", &"copper", &"tin", &"silver", &"mithril", &"pharamsite", &"titanium", &"palladium", &"starlite",
	&"tungsten", &"abyssium", &"steel", &"bronze", &"adamantium", &"darksteel", &"sulfur", &"salt", &"orichalcum", &"coal", &"coal_coke",
	&"crude_oil", &"refined_naphtha", &"fluxed_coal", &"rime_tar", &"alabaster", &"limestone", &"marble", &"granite", &"ruby", &"sapphire",
	&"emerald", &"jasper", &"diamond", &"tourmaline", &"onyx", &"opal", &"iolite", &"topaz", &"moss_agate", &"amphyere",
	&"godseye", &"zircon", &"bloodstone", &"bloody_heart", &"kilaxes", &"dewbloom", &"bitter_lovage", &"arcane_sage", &"sour_grass", &"cucorel",
	&"thornsorrel", &"muddy_rue", &"baveolote", &"flax", &"cotton", &"corn", &"spelt_wheat", &"oranges", &"lemons", &"entwood",
	&"oak", &"mahogany", &"ebony", &"aspen", &"rosewood", &"ivorywood", &"snakewood", &"birch", &"acacia", &"rugged_leather",
	&"fine_leather", &"pristine_leather", &"hardy_leather", &"nubuck_leather", &"hardened_leather", &"soft_leather", &"drakeshide", &"farradine", &"red_dragonhide", &"gold_dragonhide",
	&"black_dragonhide", &"blue_dragonhide", &"green_dragonhide", &"orange_dragonhide", &"purple_dragonhide", &"salamander_skin", &"frostmaw_hide", &"stormhide", &"basilisk_leather", &"manticore_hide",
	&"wraithskin", &"krakenskin", &"linen", &"silk", &"aetherweave", &"demonhair", &"pale_cloth", &"wool", &"fyrweave", &"temporal_silk",
	&"glaciersilk", &"canvas", &"hemp", &"jute", &"burlap", &"velvet", &"brocade", &"muslin", &"firecloth", &"voided_silk",
	&"stormlinen", &"spidersilk", &"blood", &"hair", &"bone", &"wingspan", &"organ", &"teeth", &"claws", &"brain",
	&"core", &"ichor", &"scales", &"horn", &"hide", &"voltaic_slurry", &"aether_distillate", &"grave_pitch", &"pallid_ether",
	&"frost_cordite",
]

static var _defs: Dictionary = {}

static func get_def(id: StringName) -> MaterialDef:
	if not _defs.has(id):
		_defs[id] = load(DIR % id) as MaterialDef if IDS.has(id) or id == Damascus.ID else null
	return _defs[id]

static var _all: Array[MaterialDef] = []

## Every MaterialDef in IDS order (a shared list: don't change it).
static func all() -> Array[MaterialDef]:
	if _all.is_empty():
		for id in IDS:
			var def := get_def(id)
			if def:
				_all.append(def)
	return _all

static func of_category(category: MaterialDef.Category) -> Array[MaterialDef]:
	return all().filter(func(d: MaterialDef) -> bool: return d.category == category)

## ---- Stack keys ------------------------------------------------------------

static func stack_key(id: StringName, grade: int = -1, source: StringName = &"") -> StringName:
	if grade < 0:
		return id
	return StringName("%s#%d@%s" % [id, grade, source])

static func id_of(key) -> StringName:
	if Damascus.is_billet(key):
		return Damascus.ID
	var s := String(key)
	var cut := s.find("#")
	return StringName(s if cut < 0 else s.substr(0, cut))

static func grade_of(key) -> int:
	var s := String(key)
	var cut := s.find("#")
	if cut < 0:
		return -1
	var at := s.find("@", cut)
	return int(s.substr(cut + 1, (at - cut - 1) if at >= 0 else -1))

static func source_of(key) -> StringName:
	var s := String(key)
	var at := s.find("@")
	return StringName(s.substr(at + 1)) if at >= 0 else &""

static func is_material(content) -> bool:
	return content is StringName and (IDS.has(id_of(content)) or Damascus.is_billet(content))

static func def_of(key) -> MaterialDef:
	return get_def(id_of(key))

## A Master's material, or a billet folded from one.
static func is_master(key) -> bool:
	for metal in Damascus.metals_of(key):
		if is_master(metal):
			return true
	var def := def_of(key)
	return def != null and def.master

## Rarity value of one unit: a Trophy's comes from its grade, a billet's is
## the mean of its two metals.
static func value_of(key) -> float:
	var metals := Damascus.metals_of(key)
	if metals.size() == 2:
		return (value_of(metals[0]) + value_of(metals[1])) * 0.5
	var def := def_of(key)
	if def == null:
		return 0.0
	var grade := grade_of(key)
	if def.is_trophy() and grade >= 0:
		return Constants.TROPHY_GRADE_VALUE[clampi(grade, 0, Constants.TROPHY_GRADE_VALUE.size() - 1)]
	return def.rarity_value

## The material's rarity tier (Constants.CraftedRarity): the band its value falls in.
static func tier_of(key) -> int:
	return RarityScore.tier_for(value_of(key))

static func name_of(key) -> String:
	var metals := Damascus.metals_of(key)
	if metals.size() == 2:
		var folds := Damascus.folds_of(key)
		return "%s-%s Damascus (%d fold%s)" % [name_of(metals[0]), name_of(metals[1]), folds, "" if folds == 1 else "s"]
	var name := MaterialText.name_of(id_of(key))
	var grade := grade_of(key)
	return name if grade < 0 else "%s %s" % [RarityText.crafted_name(grade), name]

## Category, affinity and (Trophies) source, one per line.
static func description_of(key) -> String:
	var def := def_of(key)
	if def == null:
		return ""
	var text := MaterialText.get_instance()
	var lines: Array[String] = [MaterialText.category_name(def.category_key())]
	if Damascus.is_billet(key):
		lines.append("Folded at the Forge. In a main slot it counts as both metals.")
	if def.affinity != &"":
		lines.append(text.steers % MaterialText.family_name(def.affinity))
	var source := source_of(key)
	if source != &"":
		lines.append(text.trophy_source % Trophies.source_name(source))
	return "\n".join(lines)

static func color_of(key) -> Color:
	var metals := Damascus.metals_of(key)
	if metals.size() == 2:
		return color_of(metals[0]).lerp(color_of(metals[1]), 0.5)
	var grade := grade_of(key)
	if grade >= 0:
		return Constants.CRAFTED_RARITY_COLOR.get(grade, Color.WHITE)
	var def := def_of(key)
	return def.icon_color if def else Color.WHITE
