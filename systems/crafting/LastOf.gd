extends RefCounted
class_name LastOf
## The last of the top-tier materials (MaterialDef.limited). Each has one
## source holding a fixed amount, listed in data/world/last_sources.json:
## {material, amount, name, model, "site": a quest area} or {.., "node": a
## Holding}. A character takes from it until it is gone. What was taken is
## kept with the quest area (GameState.world_sites[site].taken), so it saves
## with the character. Holding sources can't be worked until Holdings can.

const PATH := "res://data/world/last_sources.json"

static var _list: Array[Dictionary] = []

static func sources() -> Array[Dictionary]:
	if _list.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			for s: Variant in (parsed as Dictionary).get("sources", []):
				if s is Dictionary and (s as Dictionary).has_all(["material", "amount", "name"]):
					_list.append(s)
	return _list

static func at_site(site_id: String) -> Dictionary:
	for s in sources():
		if str(s.get("site", "")) == site_id:
			return s
	return {}

static func of_material(id: StringName) -> Dictionary:
	for s in sources():
		if StringName(str(s.material)) == id:
			return s
	return {}

static func left(source: Dictionary) -> int:
	if source.is_empty():
		return 0
	var state: Dictionary = GameState.world_sites.get(str(source.get("site", "")), {})
	return maxi(int(source.amount) - int(state.get("taken", 0)), 0)

## Moves what fits into the player's bags and returns how much; the rest stays.
static func take(source: Dictionary) -> int:
	var here := left(source)
	if here <= 0 or not source.has("site"):
		return 0
	var got := here - GameState.carry(StringName(str(source.material)), here)
	if got > 0:
		var id := str(source.site)
		if not GameState.world_sites.has(id):
			GameState.world_sites[id] = {"seen": false, "dead": [], "cleared": false}
		GameState.world_sites[id]["taken"] = int(GameState.world_sites[id].get("taken", 0)) + got
	return got

## Whether a stack is one of the last materials, or a billet folded from one.
static func is_limited(key: Variant) -> bool:
	if not (key is StringName or key is String):
		return false
	if Damascus.is_billet(key):
		return Damascus.metals_of(key).any(func(m: StringName) -> bool: return is_limited(m))
	var def := MaterialCatalog.def_of(key)
	return def != null and def.limited

## The limited part of a stack key -> units list.
static func kept(materials: Dictionary) -> Dictionary:
	var result := {}
	for key in materials:
		if is_limited(key):
			result[key] = materials[key]
	return result

static func holds(content: Variant) -> bool:
	return not kept((content as Item).craft_materials).is_empty() if content is Item else is_limited(content)

static func names(materials: Dictionary) -> String:
	var parts: Array[String] = []
	for key in materials:
		parts.append("%d %s" % [int(materials[key]), MaterialCatalog.name_of(key)])
	return ", ".join(parts)

## "The last of it: the Abyssium Seam. 52 of 100 left."
static func line(def: MaterialDef) -> String:
	var text := MaterialText.get_instance()
	if def.processed_only:
		for input in ProcessingRecipes.RECIPES.get(def.id, {}).get("inputs", []):
			if is_limited(input[0]):
				return text.last_alloy % [MaterialText.name_of(input[0]), left(of_material(input[0]))]
		return text.processed_only
	var source := of_material(def.id)
	return "" if source.is_empty() else text.last_of % [source.name, left(source), int(source.amount)]
