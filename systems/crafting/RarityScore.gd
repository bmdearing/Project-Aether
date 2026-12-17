extends RefCounted
class_name RarityScore
## Crafted rarity from materials. A slot is {"share": float, "values":
## Array of its units' rarity values, "category": StringName}; a slot's value
## is the mean of its units. Gems and fuel are left out.

static func score(slots: Array) -> float:
	var weighted := 0.0
	var shares := 0.0
	for slot: Dictionary in slots:
		if Constants.RARITY_EXCLUDED_CATEGORIES.has(StringName(slot.get("category", &""))):
			continue
		var values: Array = slot.get("values", [])
		var share := float(slot.get("share", 0.0))
		if values.is_empty() or share <= 0.0:
			continue
		var total := 0.0
		for v in values:
			total += float(v)
		weighted += share * total / values.size()
		shares += share
	return clampf(weighted / shares, 0.0, Constants.RARITY_SCORE_MAX) if shares > 0.0 else 0.0

static func tier_for(value: float) -> int:
	var tier := 0
	for i in Constants.RARITY_BANDS.size():
		if value >= Constants.RARITY_BANDS[i]:
			tier = i
	return tier

## Smooth on the score, so every material step counts, not just tier changes.
static func multiplier(value: float) -> float:
	var curve := Constants.RARITY_MULT_CURVE
	var t := clampf(value / Constants.RARITY_SCORE_MAX, 0.0, 1.0)
	return float(curve["min"]) + (float(curve["max"]) - float(curve["min"])) * pow(t, float(curve["exponent"]))

static func apply(item: Item, value: float) -> void:
	item.rarity_score = value
	item.crafted_rarity = tier_for(value) as Constants.CraftedRarity
