extends RefCounted
class_name ItemRequirements
## What an item needs to be equipped, worked out from the item itself so the
## card and the equip check always agree. Only character level, from item
## level (LEVEL_TIERS); gear has no Strength/Agility/Intellect requirements.

## [min item level, max item level, character level]
const LEVEL_TIERS := [
	[1, 10, 1],
	[11, 20, 8],
	[21, 30, 16],
	[31, 40, 24],
	[41, 50, 34],
	[51, 60, 44],
	[61, 70, 56],
	[71, 80, 68],
	[81, 90, 80],
	[91, 999999, 92],
]

static func _tier(item_level: int) -> Array:
	for tier in LEVEL_TIERS:
		if item_level >= tier[0] and item_level <= tier[1]:
			return tier
	return LEVEL_TIERS[0]

## {"level": int}
static func of(item: Item) -> Dictionary:
	return {"level": _tier(item.requirement_level())[2]}

## "" when the player meets every requirement, else why not.
static func block_reason(item: Item, player_level: int) -> String:
	var req := of(item)
	if player_level < req["level"]:
		return "Requires character level %d" % req["level"]
	return ""
