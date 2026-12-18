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

static func station_name(id: StringName) -> String:
	return get_instance().stations.get(String(id), String(id).capitalize())

static func profession_name(id: StringName) -> String:
	return get_instance().professions.get(String(id), String(id).capitalize())

static func role_name(role: StringName) -> String:
	return get_instance().roles.get(String(role), String(role).capitalize())

static func recipe_name(id: StringName) -> String:
	var pouch: int = ProcessingRecipes.RECIPES.get(id, {}).get("pouch", -1)
	if pouch >= 0:
		return MaterialsPouch.name_of(pouch)
	var bag: int = ProcessingRecipes.RECIPES.get(id, {}).get("bag", -1)
	if bag >= 0:
		return InventoryBag.name_of(bag)
	return get_instance().recipes.get(String(id), String(id).capitalize())
