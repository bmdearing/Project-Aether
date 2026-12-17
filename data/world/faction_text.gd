extends Resource
class_name FactionText
## The overhaul's faction list (names only). Existing enemies keep their old
## faction ids until a remap pass.

const PATH := "res://data/world/faction_text.tres"

@export var names: Dictionary = {}

static var _instance: FactionText

static func get_instance() -> FactionText:
	if _instance == null:
		_instance = load(PATH) as FactionText
		if _instance == null:
			_instance = FactionText.new()
	return _instance

static func name_of(id: StringName) -> String:
	return get_instance().names.get(String(id), String(id))
