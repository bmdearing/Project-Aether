extends Resource
class_name StyleText
## Player-facing names for styles, stations, professions and material roles.

const PATH := "res://data/styles/style_text.tres"

@export var styles: Dictionary = {}
@export var stations: Dictionary = {}
## Style list groups (StyleDef.category), in the order shown.
@export var categories: Dictionary = {}
@export var station_descriptions: Dictionary = {}
@export var professions: Dictionary = {}
@export var roles: Dictionary = {}
## Style grade names, by CraftingProgress.grade().
@export var grades: Array[String] = ["Field", "Guild", "Master's"]
@export var recipes: Dictionary = {}
@export var recipe_item: String = "Style: %s"
@export var recipe_hint: String = "Right-click to learn this style."

static var _instance: StyleText

static func get_instance() -> StyleText:
	if _instance == null:
		_instance = load(PATH) as StyleText
		if _instance == null:
			_instance = StyleText.new()
	return _instance

static func style_name(id: StringName) -> String:
	return get_instance().styles.get(String(id), String(id).capitalize())

static func category_name(id: StringName) -> String:
	return get_instance().categories.get(String(id), String(id).capitalize())

## An armour family's pieces, by EquipmentSlot.
const PIECES := {
	Constants.EquipmentSlot.HELMET: "Helmet", Constants.EquipmentSlot.BODY_ARMOUR: "Body",
	Constants.EquipmentSlot.GLOVES: "Gloves", Constants.EquipmentSlot.BOOTS: "Boots",
}

static func piece_name(piece: int) -> String:
	return PIECES.get(piece, "")

## The defences a base gives: "Armour + Evasion".
static func defence_text(base: Armor) -> String:
	var parts: Array[String] = []
	if base.armor_value > 0.0:
		parts.append("Armour")
	if base.evasion_value > 0.0:
		parts.append("Evasion")
	if base.ward_value > 0.0:
		parts.append("Ward")
	return " + ".join(parts)

static func station_name(id: StringName) -> String:
	return get_instance().stations.get(String(id), String(id).capitalize())

static func profession_name(id: StringName) -> String:
	return get_instance().professions.get(String(id), String(id).capitalize())

static func role_name(role: StringName) -> String:
	return get_instance().roles.get(String(role), String(role).capitalize())

static func grade_name(grade: int) -> String:
	var names := get_instance().grades
	return names[clampi(grade, 0, names.size() - 1)]

## What a grade allows: "1 addition per craft, from item level 25".
static func grade_text(grade: int) -> String:
	if grade <= 0:
		return "no additions"
	var text := "%d addition%s per craft, from item level %d" % [grade, "" if grade == 1 else "s", Constants.STYLE_GRADE_LEVELS[grade]]
	return text + (" with the Master's workbench" if grade == Constants.STYLE_GRADE_LEVELS.size() - 1 else "")

static func recipe_name(id: StringName) -> String:
	var pouch: int = ProcessingRecipes.RECIPES.get(id, {}).get("pouch", -1)
	if pouch >= 0:
		return MaterialsPouch.name_of(pouch)
	var bag: int = ProcessingRecipes.RECIPES.get(id, {}).get("bag", -1)
	if bag >= 0:
		return InventoryBag.name_of(bag)
	return get_instance().recipes.get(String(id), String(id).capitalize())
