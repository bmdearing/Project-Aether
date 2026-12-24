extends RefCounted
class_name ItemRoller
## Picks a plain item for a drop or a shop (Enemy.gd, GearShop): one file per
## line (base_line_id), scaled to the item level by its level_curve, plus
## hand-authored singles. Gear has no rolled modifiers: it keeps its own
## implicits, and crafting builds stats from materials. _pick_base_item()
## rolls uniformly among the lines and singles unlocked at power_level.
## Also holds the socket rules and the tier maths Lens and Slate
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
## Lines that are now one weapon type: each rolls the type's recipes
## (StyleCatalog.roll_weapon) on the RECIPE_BASE line's numbers. The other
## files stay so old saves load, and keep the type as common as it was.
const RECIPE_LINES := {
	"greatsword_line1": &"greatsword", "greatsword_line2": &"greatsword", "greatsword_line3": &"greatsword",
	"greatsword_line4": &"greatsword", "claymore_line1": &"greatsword", "claymore_line2": &"greatsword",
}
const RECIPE_BASE := {&"greatsword": "greatsword_line1"}

static func is_merged_line(line: String) -> bool:
	return RECIPE_LINES.has(line) and RECIPE_BASE[RECIPE_LINES[line]] != line

## Retired single bases (no base line), matched on item_id. Kept so old saves and Unique bases load.
## tarnished_ring (+4 Agility) was the weakest accessory by far: pure vendor fodder.
const EXCLUDED_BASE_IDS := ["iron_ring", "swift_ring", "ward_ring", "tarnished_ring"]
## The untiered starter weapons and armour (Worn Dagger, Battered Helm...)
## stop dropping past this item level; their lines replace them.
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
	var group: StringName = RECIPE_LINES.get(base.base_line_id, &"")
	if group != &"":
		base = base_for_line(RECIPE_BASE[group], power_level)
	var item: Item = base.duplicate(true)
	if group != &"":
		StyleCatalog.stamp(item as Weapon, StyleCatalog.roll_weapon(group, power_level))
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

## base_line_id -> path, so base_for_line doesn't scan every file.
static var _line_index: Dictionary = {}

static var _levelled: Dictionary = {}

## The base at an item level: its curve's numbers, and its late implicits when
## reached. Shared and cached, so duplicate it before changing it. A base with
## no curve comes back as it is.
static func at_level(base: Item, level: int) -> Item:
	if base == null or (base.level_curve.is_empty() and base.late_affixes.is_empty()):
		return base
	level = maxi(level, 1)
	var key := "%s|%d" % [base.base_line_id, level]
	if _levelled.has(key):
		return _levelled[key]
	var item: Item = base.duplicate(true)
	item.item_level = level
	item.level_curve = {}
	item.late_affixes = []
	for prop: String in base.level_curve:
		var value := curve_value(base.level_curve[prop], level)
		if prop == "implicit":
			_scale_implicit(item, value)
		else:
			item.set(prop, snappedf(value, 0.01) if prop == "block_chance" else roundf(value))
	if level >= base.late_level:
		for affix in base.late_affixes:
			item.affixes.append(affix.duplicate())
	_levelled[key] = item
	return item

## A level curve at a level: straight between its points, flat past the last.
static func curve_value(points: PackedVector2Array, level: int) -> float:
	for i in range(1, points.size()):
		if level < points[i].x:
			return lerpf(points[i - 1].y, points[i].y, (level - points[i - 1].x) / (points[i].x - points[i - 1].x))
	return points[-1].y

static func _scale_implicit(item: Item, value: float) -> void:
	var affix: ItemAffix = item.affixes[0].duplicate()
	affix.description = affix.description.replace(str(roundi(affix.value)), str(roundi(value)))
	affix.value = roundf(value)
	affix.value_min = affix.value
	affix.value_max = affix.value
	item.affixes[0] = affix

## A line's file (its numbers at item level 1), or null.
static func line_base(line_id: String) -> Item:
	if _candidate_meta_cache.is_empty():
		_build_candidate_meta_cache()
	if _line_index.is_empty():
		for path in _candidate_meta_cache:
			_line_index[_candidate_meta_cache[path]["base_line_id"]] = path
	return load(_line_index[line_id]) as Item if line_id != "" and _line_index.has(line_id) else null

## A line at an item level (crafting styles), or null. A line id that is a
## res:// path loads that base directly (craft-only bases outside
## BASE_ITEM_DIRS, so they never drop).
static func base_for_line(line_id: String, level: int) -> Item:
	if line_id.begins_with("res://"):
		return load(line_id) as Item if ResourceLoader.exists(line_id) else null
	return at_level(line_base(line_id), level)

static func _pick_base_item(target_item_level: int, base_filter: Callable = Callable()) -> Item:
	if _candidate_meta_cache.is_empty():
		_build_candidate_meta_cache()
	# Each line or single waits for its item level and its BaseUnlocks Area Level.
	var pool: Array[String] = []
	for path in _candidate_meta_cache:
		var meta: Dictionary = _candidate_meta_cache[path]
		if maxi(meta["item_level"], meta["unlock"]) > target_item_level or (meta["starter"] and target_item_level > STARTER_DROP_MAX_LEVEL):
			continue
		pool.append(path)
	if base_filter.is_valid():
		pool = pool.filter(func(path: String) -> bool: return base_filter.call(at_level(load(path) as Item, target_item_level)))
	if pool.is_empty():
		return null
	return at_level(load(pool[randi() % pool.size()]) as Item, target_item_level)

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
