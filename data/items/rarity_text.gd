extends Resource
class_name RarityText
## Player-facing names of the crafted rarity tiers.

const PATH := "res://data/items/rarity_text.tres"

@export var crafted: Dictionary = {}

static var _instance: RarityText

static func get_instance() -> RarityText:
	if _instance == null:
		_instance = load(PATH) as RarityText
		if _instance == null:
			_instance = RarityText.new()
	return _instance

static func crafted_name(tier: int) -> String:
	return get_instance().crafted.get(tier, str(tier))
