extends RefCounted
class_name ItemRoller
## Picks a real base item for a drop or a shop (Enemy.gd, GearShop): the
## generated tiered catalogue (tools/generate_base_types.gd, tagged item_level
## + base_line_id) plus hand-authored singles. Gear has no rolled modifiers:
## a base keeps its own implicits, and Phase B onward builds stats from
## materials. power_level is the target item level: _pick_base_item() takes
## each line's best tier at or under it, then rolls uniformly among those and
## the singles. Also holds the socket rules and the tier maths Lens and Slate
## modifier pools share.

const BASE_ITEM_DIRS := [
	"res://data/weapons/instances/",
	"res://data/armor/instances/",
	"res://data/shields/instances/",
	"res://data/items/instances/",
]
## Craft-only bases (jewellery): loaded by path, never rolled as drops.
const CRAFTED_BASE_DIR := "res://data/items/crafted/"

## Base lines that never roll, matched as substrings of Item.base_line_id.
## Infusion Grenades are retired: their bases stay so old saves load, but they never roll or show in the Wiki.
const EXCLUDED_ITEM_TYPES := ["infusion_grenade"]
## Retired single bases (no base line), matched on item_id. Kept so old saves and Unique bases load.
## tarnished_ring (+4 Agility) was the weakest accessory by far: pure vendor fodder.
const EXCLUDED_BASE_IDS := ["iron_ring", "swift_ring", "ward_ring", "tarnished_ring"]
## The untiered starter weapons and armour (Worn Dagger, Battered Helm...)
## stop dropping past this item level; their tiered lines replace them.
const STARTER_DROP_MAX_LEVEL := 12

static func _is_excluded_line(base_line_id: String) -> bool:
	for excluded in EXCLUDED_ITEM_TYPES:
		if base_line_id.contains(excluded):
			return true
	return false

## Fills a pool entry's "%d" placeholder. A binary mod ("Triggers Retaliation
## on Block") has none, and formatting it anyway is a script error that aborts
## the whole roll.
static func format_desc(desc: String, value: float) -> String:
	return desc % round(value) if "%" in desc else desc

## Which Constants.MAX_SOCKETS_BY_CATEGORY row an item falls in.
static func get_socket_category(item: Item) -> String:
	if item is Weapon:
		var weapon := item as Weapon
		if weapon.is_conduit:
			if weapon.is_offhand:
				return "conduit_offhand"
			return "conduit_two_handed" if weapon.is_two_handed else "conduit_main_hand"
		if weapon.is_ranged:
			return "two_handed_ranged" if weapon.is_two_handed else "one_handed_ranged"
		return "two_handed_melee" if weapon.is_two_handed else "one_handed_melee"
	if item is Shield:
		return "shield"
	match item.equip_slot:
		Constants.EquipmentSlot.BODY_ARMOUR: return "body_armour"
		Constants.EquipmentSlot.HELMET: return "helmet"
		Constants.EquipmentSlot.GLOVES: return "gloves"
		Constants.EquipmentSlot.BOOTS: return "boots"
		Constants.EquipmentSlot.RING: return "ring"
		Constants.EquipmentSlot.AMULET: return "amulet"
		Constants.EquipmentSlot.BELT: return "belt"
		Constants.EquipmentSlot.OFFHAND: return "shield"
	return ""

## 0 for anything with no socket category (throwables, currency).
static func get_socket_cap(item: Item) -> int:
	return Constants.MAX_SOCKETS_BY_CATEGORY.get(get_socket_category(item), 0)

## The ceiling Corruption can lift an item to.
static func get_corrupted_socket_cap(item: Item) -> int:
	var cap := get_socket_cap(item)
	return Constants.corrupted_socket_cap(cap) if cap > 0 else 0

## A drop's socket count, 0..max_sockets, weighted low (SOCKET_ROLL_CHANCE).
static func roll_socket_count(max_sockets: int) -> int:
	var count := 0
	while count < max_sockets and randf() < Constants.SOCKET_ROLL_CHANCE:
		count += 1
	return count

## Lens and Slate modifier pools: tier counts and level bands.
const TIER_COUNT := 6
const TIER_DECAY := 0.8
const TOP_TIER_LEVEL := 80
const GEAR_TIER_LEVELS: Array[int] = [83, 72, 61, 40, 21, 1]

## A pool entry's tier1 range is Tier 2's; Tier 1 is it over TIER_DECAY and
## each tier below is TIER_DECAY of the one above.
static func _tier_range(tier1_min: float, tier1_max: float, tier: int) -> Vector2:
	var scale: float = pow(TIER_DECAY, tier - 2)
	return Vector2(tier1_min * scale, tier1_max * scale)

static func tier_min_level(tier: int, tier_count: int = TIER_COUNT, top_level: int = TOP_TIER_LEVEL) -> int:
	if tier_count == TIER_COUNT and top_level == TOP_TIER_LEVEL:
		return GEAR_TIER_LEVELS[clampi(tier, 1, TIER_COUNT) - 1]
	return _spread_level(tier, tier_count, top_level)

## Tiers' levels spread evenly from top_level (tier 1) down to 1.
static func _spread_level(tier: int, tier_count: int, top_level: int) -> int:
	if tier_count <= 1:
		return 1
	return 1 + roundi((top_level - 1) * float(tier_count - tier) / float(tier_count - 1))

## Best (lowest-numbered) tier an item of this level can roll.
static func best_tier_for_level(level: int, tier_count: int = TIER_COUNT, top_level: int = TOP_TIER_LEVEL) -> int:
	for t in range(1, tier_count + 1):
		if tier_min_level(t, tier_count, top_level) <= level:
			return t
	return tier_count

## base_filter narrows the base (Monster Infrequents); forced_rarity skips
## the rarity roll. Rolled gear is Common unless it rolls a Unique.
static func roll(power_level: int = 1, loot_rarity_multiplier: float = 1.0, base_filter: Callable = Callable(), forced_rarity: int = -1) -> Item:
	var base := _pick_base_item(power_level, base_filter)
	if base == null:
		return null
	var item: Item = base.duplicate(true)
	item.item_id = "%s_rolled_%d" % [base.item_id, randi()]
	item.base_level = base.item_level
	item.item_level = maxi(power_level, base.item_level)
	item.max_sockets = 0
	item.sockets = 0
	item.affixes = item.affixes.filter(func(a: ItemAffix): return a.is_implicit)
	var rarity := Loot.roll_rarity(loot_rarity_multiplier) if forced_rarity < 0 else forced_rarity
	if rarity >= Constants.ItemRarity.UNIQUE:
		var unique := UniqueRoller.roll(rarity, power_level)
		if unique:
			return unique
	item.rarity = rarity if forced_rarity >= 0 and forced_rarity < Constants.ItemRarity.UNIQUE else Constants.ItemRarity.COMMON
	# Item Rarity also rolls drop quality on weapons, armour and shields.
	if item is Weapon or item is Armor or item is Shield:
		item.quality = maxi(item.quality, Loot.roll_quality(loot_rarity_multiplier))
	return item

## "longsword" for a Longsword base: its line id without "_line", else its type.
static func weapon_type_key(weapon: Weapon) -> String:
	if weapon.base_line_id != "":
		var underscore := weapon.base_line_id.rfind("_line")
		return weapon.base_line_id.substr(0, underscore) if underscore != -1 else weapon.base_line_id
	if weapon.weapon_type != "":
		return weapon.weapon_type.to_lower().replace(" ", "_")
	return ""

static func weapon_kind(weapon: Weapon) -> String:
	if weapon.is_conduit:
		return "conduit"
	return "ranged" if weapon.is_ranged else "melee"

static var _candidate_meta_cache: Dictionary = {}

## base_line_id -> its [item_level, path] pairs, so base_for_line doesn't scan every base.
static var _line_index: Dictionary = {}

## The best tier of a base line at or under level (crafting styles), or null.
## A line id that is a res:// path loads that base directly (craft-only bases
## outside BASE_ITEM_DIRS, so they never drop).
static func base_for_line(line_id: String, level: int) -> Item:
	if line_id == "":
		return null
	if line_id.begins_with("res://"):
		return load(line_id) as Item if ResourceLoader.exists(line_id) else null
	if _candidate_meta_cache.is_empty():
		_build_candidate_meta_cache()
	if _line_index.is_empty():
		for path in _candidate_meta_cache:
			var meta: Dictionary = _candidate_meta_cache[path]
			_line_index.get_or_add(String(meta["base_line_id"]), []).append([int(meta["item_level"]), String(path)])
	var best_path := ""
	var best_level := -1
	var lowest_path := ""
	var lowest_level := 1 << 30
	for pair: Array in _line_index.get(line_id, []):
		var item_level: int = pair[0]
		if item_level <= level and item_level > best_level:
			best_level = item_level
			best_path = pair[1]
		if item_level < lowest_level:
			lowest_level = item_level
			lowest_path = pair[1]
	var path := best_path if best_path != "" else lowest_path
	return load(path) as Item if path != "" else null

static func _pick_base_item(target_item_level: int, base_filter: Callable = Callable()) -> Item:
	if _candidate_meta_cache.is_empty():
		_build_candidate_meta_cache()
	if _candidate_meta_cache.is_empty():
		return null

	# Group tiered-line candidates (base_line_id != "") down to just the
	# single highest-item_level tier still <= target_item_level per line -
	# "always drop the current-tier base this level has unlocked," the
	# same ilvl-gated-base principle PoE-style tiered bases follow.
	# Standalone hand-authored items (base_line_id == "", every pre-
	# Section-25 base) are never grouped - always their own candidate,
	# gated only by their own item_level (1 by default, i.e. always in).
	# Each line (or standalone base) also waits for its BaseUnlocks Area Level.
	var best_per_line: Dictionary = {}  # base_line_id -> {"path": String, "item_level": int}
	var pool: Array[String] = []
	for path in _candidate_meta_cache:
		var meta: Dictionary = _candidate_meta_cache[path]
		var item_level: int = meta["item_level"]
		if item_level > target_item_level or int(meta["unlock"]) > target_item_level:
			continue
		var line_id: String = meta["base_line_id"]
		if line_id == "":
			if not (meta["starter"] and target_item_level > STARTER_DROP_MAX_LEVEL):
				pool.append(path)
			continue
		var current: Dictionary = best_per_line.get(line_id, {})
		if current.is_empty() or item_level > int(current["item_level"]):
			best_per_line[line_id] = {"path": path, "item_level": item_level}
	for entry in best_per_line.values():
		pool.append(entry["path"])
	if base_filter.is_valid():
		pool = pool.filter(func(path: String) -> bool: return base_filter.call(load(path) as Item))
	if pool.is_empty():
		return null
	return load(pool[randi() % pool.size()]) as Item

static func _build_candidate_meta_cache() -> void:
	for dir_path in BASE_ITEM_DIRS:
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		dir.list_dir_begin()
		var file_name := dir.get_next().trim_suffix(".remap")
		while file_name != "":
			if file_name.ends_with(".tres"):
				var path: String = dir_path + file_name
				var item := load(path) as Item
				if item and not _is_excluded_line(item.base_line_id) and not EXCLUDED_BASE_IDS.has(item.item_id):
					_candidate_meta_cache[path] = {"item_level": item.item_level, "base_line_id": item.base_line_id, "item_type": String(item.get_item_type()), "equip_slot": item.equip_slot,
						"starter": item.base_line_id == "" and dir_path != "res://data/items/instances/",
						"unlock": BaseUnlocks.line_level(item.base_line_id, item.item_id)}
			file_name = dir.get_next().trim_suffix(".remap")
		dir.list_dir_end()
