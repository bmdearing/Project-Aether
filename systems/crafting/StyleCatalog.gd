extends RefCounted
class_name StyleCatalog
## Every StyleDef, the hub stations and the StyleRecipe drop roll.

const DIR := "res://data/styles/%s.tres"
const IDS: Array[StringName] = [&"plate", &"gambeson", &"runeplate", &"leathers", &"nightweave", &"cloth_robe",
	&"tower_shield", &"kite_shield", &"sigil_barrier", &"buckler", &"mystic_buckler", &"rune_shield",
	&"blade", &"claymore", &"crushing_claymore", &"sundering_claymore", &"headsmans_claymore", &"zweihander", &"wardens_zweihander", &"flamberge", &"whirling_greatsword", &"hafted", &"bow", &"firearm", &"fist", &"caster", &"ring", &"amulet",
	&"revolver", &"machine_pistol", &"smg", &"machine_gun", &"loaded_shotgun", &"pump_shotgun", &"lever_rifle", &"bolt_rifle", &"battle_rifle", &"crossbow"]

## Station -> {kind, master}: kind is craft, process, salvage, extract or
## recombine; crafts marks a processing station that also makes gear; master marks the gear stations that take a Master's upgrade.
const STATIONS := {
	&"smelter": {"kind": &"process", "master": false},
	&"refinery": {"kind": &"process", "master": false},
	&"forge": {"kind": &"craft", "master": true},
	&"tannery": {"kind": &"process", "master": true, "crafts": true},
	&"loom": {"kind": &"craft", "master": true},
	&"gem_bench": {"kind": &"craft", "master": true},
	&"engineering_bench": {"kind": &"craft", "master": true},
	&"laboratory": {"kind": &"craft", "master": true},
	&"salvage_station": {"kind": &"salvage", "master": false},
	&"extractor": {"kind": &"extract", "master": false},
	&"recombinator": {"kind": &"recombine", "master": false},
}
const PROFESSIONS: Array[StringName] = [&"armorsmith", &"weaponsmith", &"jewelsmith", &"tanner", &"tailor", &"engineer", &"tactician", &"alchemist"]
const CONDENSER := &"rime_tar_condenser"

static var _defs: Dictionary = {}

static func get_def(id: StringName) -> StyleDef:
	if not _defs.has(id):
		_defs[id] = load(DIR % id) as StyleDef if IDS.has(id) else null
	return _defs[id]

static func for_station(station: StringName) -> Array[StyleDef]:
	var result: Array[StyleDef] = []
	for id in IDS:
		var def := get_def(id)
		if def and def.station == station:
			result.append(def)
	return result

static func has_master(station: StringName) -> bool:
	return bool(STATIONS.get(station, {}).get("master", false))

## A weapon group's recipe for a looted weapon, by recipe_weight.
static func roll_weapon(group: StringName, level: int, rng: RandomNumberGenerator = null) -> StyleDef:
	var pool: Array[StyleDef] = []
	var total := 0.0
	for id in IDS:
		var def := get_def(id)
		if def and def.weapon_group == group and def.min_level <= level:
			pool.append(def)
			total += def.recipe_weight
	var r := (rng.randf() if rng else randf()) * total
	for def in pool:
		r -= def.recipe_weight
		if r <= 0.0:
			return def
	return pool[-1] if not pool.is_empty() else null

## Gives a plain dropped weapon a recipe: its shape, trait, moveset and name.
static func stamp(weapon: Weapon, style: StyleDef) -> void:
	WeaponRecipe.apply(weapon, style)
	weapon.recipe = style.id
	weapon.display_name = StyleText.style_name(style.id)

## Lower-level styles are more likely: weight = 1 / (1 + min_level / falloff).
static func roll_recipe(level: int, rng: RandomNumberGenerator = null) -> StyleRecipe:
	var pool: Array[StyleDef] = []
	var weights: Array[float] = []
	var total := 0.0
	for id in IDS:
		var def := get_def(id)
		if def and def.min_level <= level:
			var w := def.recipe_weight / (1.0 + def.min_level / Constants.STYLE_RECIPE_WEIGHT_FALLOFF)
			pool.append(def)
			weights.append(w)
			total += w
	if pool.is_empty():
		return null
	var r := (rng.randf() if rng else randf()) * total
	for i in pool.size():
		r -= weights[i]
		if r <= 0.0:
			return StyleRecipe.make(pool[i].id)
	return StyleRecipe.make(pool[-1].id)
