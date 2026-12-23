extends Resource
class_name MaterialText
## Player-facing material names, category names, affinity family names and
## the Trophy source line.

const PATH := "res://data/materials/material_text.tres"

@export var names: Dictionary = {}
@export var categories: Dictionary = {}
@export var families: Dictionary = {}
@export var trophy_source: String = "Taken from %s."
@export var steers: String = "Steers toward %s."
@export var holding_only: String = "Only from Holdings: %s."
@export var last_of: String = "The last of it: %s. %d of %d left."
@export var last_alloy: String = "Only made by processing %s, %d left."
@export var processed_only: String = "Only made by processing."

static var _instance: MaterialText

static func get_instance() -> MaterialText:
	if _instance == null:
		_instance = load(PATH) as MaterialText
		if _instance == null:
			_instance = MaterialText.new()
	return _instance

static func name_of(id: StringName) -> String:
	return get_instance().names.get(String(id), String(id))

static func category_name(key: StringName) -> String:
	return get_instance().categories.get(String(key), String(key))

## Where a material that never drops comes from, or "" for one that does.
static func holding_line(def: MaterialDef) -> String:
	if def.limited:
		return LastOf.line(def)
	if def.processed_only:
		return get_instance().processed_only
	return "" if def.holding_only == &"" else get_instance().holding_only % WorldNodes.KIND_NAMES.get(String(def.holding_only), String(def.holding_only))

static func family_name(family: StringName) -> String:
	return get_instance().families.get(String(family), String(family))
