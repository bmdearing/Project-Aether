extends RefCounted
class_name Salvage
## Salvage Station: breaks crafted gear down. Each material unit in the item
## comes back on its own roll, the last materials (LastOf) always; a Monster Infrequent's perks are destroyed.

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
		if LastOf.is_limited(key):
			returned[key] = int(item.craft_materials[key])
			continue
		var n := 0
		for i in int(item.craft_materials[key]):
			if rng.randf() < p:
				n += 1
		if n > 0:
			returned[key] = n
	return returned

## Breaks down every carried item marked for Salvage (the Salvage Station
## runs this when it opens). Returns {items, units, materials: key -> units}.
static func salvage_marked(progress: CraftingProgress) -> Dictionary:
	var result := {"items": 0, "units": 0, "materials": {}}
	var source := MaterialSource.player()
	for entry in GameState.inventory.get_entries():
		var item := entry.content as Item
		if item == null or item.mark != Item.Mark.SALVAGE or not can_salvage(item):
			continue
		if not GameState.inventory.remove_content(item):
			continue
		var back := salvage(item, progress)
		result["items"] += 1
		for key in back:
			source.add(key, back[key])
			result["materials"][key] = int(result["materials"].get(key, 0)) + int(back[key])
			result["units"] += int(back[key])
	return result
