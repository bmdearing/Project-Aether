extends RefCounted
class_name ProcessingRecipes
## Smelter, Tannery and Refinery recipes (overhaul Phase D). An input is a
## material id (any grade of a Trophy counts) or "@category" for any one
## material of that category, never one of the last (LastOf). Processing never fails.

const RECIPES := {
	&"steel": {"station": &"smelter", "inputs": [[&"iron", 1], [&"coal_coke", 1]], "output": [&"steel", 1]},
	&"bronze": {"station": &"smelter", "inputs": [[&"copper", 1], [&"tin", 1]], "output": [&"bronze", 1]},
	&"darksteel": {"station": &"smelter", "inputs": [[&"steel", 1], [&"abyssium", 1]], "output": [&"darksteel", 1]},
	## Placeholder: a high alloy needs fuel, magical materials and the Orichalcum catalyst.
	&"adamantium": {"station": &"smelter", "inputs": [[&"mithril", 1], [&"titanium", 1], [&"fluxed_coal", 1], [&"orichalcum", 1]], "output": [&"adamantium", 1]},
	&"rugged_leather": {"station": &"tannery", "profession": &"tanner", "inputs": [[&"hide", 1], [&"salt", 1]], "output": [&"rugged_leather", 1]},
	&"fine_leather": {"station": &"tannery", "profession": &"tanner", "inputs": [[&"hide", 1], [&"salt", 1], [&"@herb", 1]], "output": [&"fine_leather", 1]},
	&"pristine_leather": {"station": &"tannery", "profession": &"tanner", "master": true, "inputs": [[&"hide", 3], [&"salt", 1], [&"@herb", 1]], "output": [&"pristine_leather", 1]},
	&"refined_naphtha": {"station": &"refinery", "inputs": [[&"crude_oil", 1]], "output": [&"refined_naphtha", 1], "byproduct": [&"rime_tar", 1, StyleCatalog.CONDENSER]},
	## Materials pouches: "pouch" is the grade it makes. One at a time, each
	## needs the grade below carried, and it replaces that pouch.
	&"pouch_1": {"station": &"tannery", "profession": &"tanner", "pouch": 1, "inputs": [[&"rugged_leather", 4], [&"@fabric", 2]], "output": []},
	&"pouch_2": {"station": &"tannery", "profession": &"tanner", "pouch": 2, "inputs": [[&"rugged_leather", 8], [&"@fabric", 4]], "output": []},
	&"pouch_3": {"station": &"tannery", "profession": &"tanner", "pouch": 3, "inputs": [[&"fine_leather", 6], [&"@fabric", 6]], "output": []},
	&"pouch_4": {"station": &"tannery", "profession": &"tanner", "pouch": 4, "inputs": [[&"fine_leather", 12], [&"@fabric", 10]], "output": []},
	&"pouch_5": {"station": &"tannery", "profession": &"tanner", "pouch": 5, "inputs": [[&"pristine_leather", 8], [&"@fabric", 12], [&"@gem", 2]], "output": []},
	&"pouch_6": {"station": &"tannery", "profession": &"tanner", "pouch": 6, "inputs": [[&"pristine_leather", 12], [&"@fabric", 16], [&"@gem", 4]], "output": []},
	&"pouch_7": {"station": &"tannery", "profession": &"tanner", "pouch": 7, "inputs": [[&"pristine_leather", 16], [&"@fabric", 20], [&"@gem", 6]], "output": []},
	## Bags past what the Gear Shop sells: "bag" is the grade made.
	&"bag_5": {"station": &"tannery", "profession": &"tanner", "bag": 5, "inputs": [[&"pristine_leather", 10], [&"@fabric", 14], [&"@gem", 2]], "output": []},
	&"bag_6": {"station": &"tannery", "profession": &"tanner", "bag": 6, "inputs": [[&"pristine_leather", 14], [&"@fabric", 18], [&"@gem", 4]], "output": []},
	&"bag_7": {"station": &"tannery", "profession": &"tanner", "bag": 7, "inputs": [[&"pristine_leather", 18], [&"@fabric", 24], [&"@gem", 6]], "output": []},
}

static func for_station(station: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	for id in RECIPES:
		if RECIPES[id]["station"] == station:
			result.append(id)
	return result

static func _matches(want: StringName, key: StringName) -> bool:
	var def := MaterialCatalog.def_of(key)
	if def == null:
		return false
	if String(want).begins_with("@"):
		return not LastOf.is_limited(key) and def.category_key() == StringName(String(want).substr(1))
	return MaterialCatalog.id_of(key) == want

## Concrete stacks for each input, cheapest first: [[key, n], ...], or [] when short.
static func pick_inputs(id: StringName, source: MaterialSource, times: int = 1) -> Array:
	var picked: Array = []
	var reserved := {}
	for input in RECIPES[id]["inputs"]:
		var want: StringName = input[0]
		var n: int = int(input[1]) * times
		var keys := source.material_keys(func(_d: MaterialDef) -> bool: return true).filter(func(k: StringName) -> bool: return _matches(want, k))
		keys.sort_custom(func(a: StringName, b: StringName) -> bool: return MaterialCatalog.value_of(a) < MaterialCatalog.value_of(b))
		for key in keys:
			var free := source.count(key) - int(reserved.get(key, 0))
			var take := mini(free, n)
			if take > 0:
				picked.append([key, take])
				reserved[key] = int(reserved.get(key, 0)) + take
				n -= take
			if n == 0:
				break
		if n > 0:
			return []
	return picked

## Marked master, or its output is a Master's material (only at stations
## that take a Master's workbench).
static func needs_master(id: StringName) -> bool:
	var recipe: Dictionary = RECIPES.get(id, {})
	if recipe.is_empty() or not StyleCatalog.has_master(recipe["station"]):
		return false
	if recipe.get("master", false):
		return true
	var out: Array = recipe.get("output", [])
	var def := MaterialCatalog.def_of(out[0]) if not out.is_empty() else null
	return def != null and def.master

static func error(id: StringName, progress: CraftingProgress, source: MaterialSource, times: int = 1) -> String:
	var recipe: Dictionary = RECIPES.get(id, {})
	if recipe.is_empty():
		return "Unknown recipe."
	if recipe.has("bag") and times > 1:
		return "One bag at a time."
	if recipe.has("pouch"):
		var grade: int = recipe["pouch"]
		if GameState.pouch_grade >= grade:
			return "You already carry this pouch or a bigger one."
		if GameState.pouch_grade < grade - 1:
			return "Needs the %s first." % MaterialsPouch.name_of(grade - 1)
		if times > 1:
			return "One pouch at a time."
	if needs_master(id) and not progress.has_upgrade(recipe["station"]):
		return "Needs the %s's Master's workbench." % StyleText.station_name(recipe["station"])
	if pick_inputs(id, source, times).is_empty():
		return "Not enough materials."
	return ""

## Consumes the inputs and adds the output (and any byproduct). Returns
## {ok, error, made: {key: n}}.
static func process(id: StringName, progress: CraftingProgress, source: MaterialSource, times: int = 1) -> Dictionary:
	var why := error(id, progress, source, times)
	if why != "":
		return {"ok": false, "error": why}
	var recipe: Dictionary = RECIPES[id]
	for pair in pick_inputs(id, source, times):
		source.remove(pair[0], pair[1])
	if recipe.has("bag"):
		var bag := InventoryBag.make(int(recipe["bag"]))
		if not GameState.add_to_inventory(bag):
			GameState.stash.store_anywhere(bag)
		progress.add_xp(recipe.get("profession", &""), Constants.CRAFT_XP_BY_TIER[bag.grade])
		return {"ok": true, "made": {}, "bag": bag.grade}
	if recipe.has("pouch"):
		GameState.upgrade_pouch(int(recipe["pouch"]))
		progress.add_xp(recipe.get("profession", &""), Constants.CRAFT_XP_BY_TIER[int(recipe["pouch"])])
		return {"ok": true, "made": {}, "pouch": int(recipe["pouch"])}
	var made := {}
	var out: Array = recipe["output"]
	made[out[0]] = int(out[1]) * times
	var by: Array = recipe.get("byproduct", [])
	if not by.is_empty() and progress.has_upgrade(by[2]):
		made[by[0]] = int(by[1]) * times
	for key in made:
		source.add(key, made[key])
	progress.add_xp(recipe.get("profession", &""), Constants.CRAFT_XP_BY_TIER[0] * times)
	return {"ok": true, "made": made}
