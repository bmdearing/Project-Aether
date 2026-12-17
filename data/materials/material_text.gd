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

static func family_name(family: StringName) -> String:
	return get_instance().families.get(String(family), String(family))
