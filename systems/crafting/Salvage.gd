extends RefCounted
class_name Salvage
## Salvage Station: breaks crafted gear down. Each material unit in the item
## comes back on its own roll; a Monster Infrequent's perks are destroyed.

static func chance(item: Item, progress: CraftingProgress) -> float:
	var style := StyleCatalog.get_def(item.crafted_style)
	var expertise := progress.expertise(style.profession) if style else 0
	var p := Constants.SALVAGE_CHANCE + Constants.SALVAGE_EXPERTISE_BONUS * expertise + Constants.SALVAGE_STATION_BONUS
	return minf(p, Constants.SALVAGE_CAP)

static func can_salvage(item) -> bool:
	return item is Item and (item as Item).is_equipment() and (item as Item).unique_id == ""

## Rolls the returns: stack key -> units. The caller removes the item.
static func salvage(item: Item, progress: CraftingProgress, rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.seed = hash("%d|salvage|%s" % [progress.nonce, item.item_id])
	progress.nonce += 1
	var p := chance(item, progress)
	var returned := {}
	for key in item.craft_materials:
		var n := 0
		for i in int(item.craft_materials[key]):
			if rng.randf() < p:
				n += 1
		if n > 0:
			returned[key] = n
	return returned
