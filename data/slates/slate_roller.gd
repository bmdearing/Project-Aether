extends RefCounted
class_name SlateRoller
## Rolls a random Slate for loot: tag, shape, size, modifier count and
## values. No base type underneath. Only damage-type tags are rolled.

## Size brackets and their rarity, picked uniformly: size is a tradeoff
## (small = rare, no stats; big = common, stats), not a power axis.
const SIZE_BRACKETS := [
	{"min_tiles": 2, "max_tiles": 4, "rarities": [Constants.SlateRarity.RARE, Constants.SlateRarity.VERY_RARE]},
	{"min_tiles": 5, "max_tiles": 9, "rarities": [Constants.SlateRarity.COMMON, Constants.SlateRarity.UNCOMMON]},
	{"min_tiles": 10, "max_tiles": 11, "rarities": [Constants.SlateRarity.COMMON]},
]

## Fixed stats per tile (not rolled); placed Slates' chains amplify them.
## Main Stat follows the tag; Random Stat may match it. Kept low so chains
## carry more of a board's attributes.
const MAIN_STAT_PER_TILE := 0.3
const RANDOM_STAT_PER_TILE := 0.15

const HYBRID_CHANCE := 0.15

## Aether cost = tile count + a per-rarity bonus.
const RARITY_AETHER_BONUS := {
	Constants.SlateRarity.COMMON: 0,
	Constants.SlateRarity.UNCOMMON: 1,
	Constants.SlateRarity.RARE: 3,
	Constants.SlateRarity.VERY_RARE: 5,
	Constants.SlateRarity.UNIQUE: 8,
	Constants.SlateRarity.MYTHIC: 12,
}

const REAL_DAMAGE_TYPES: Array[Constants.DamageType] = [
	Constants.DamageType.KINETIC, Constants.DamageType.PIERCING, Constants.DamageType.EXPLOSIVE,
	Constants.DamageType.FIRE, Constants.DamageType.COLD, Constants.DamageType.LIGHTNING,
	Constants.DamageType.AETHERIC, Constants.DamageType.ENTROPIC, Constants.DamageType.PALE,
]

## Shapes from 2-11 tiles, one orientation each (rotated/flipped on placement).
const SHAPE_TEMPLATES := [
	[Vector2i(0, 0), Vector2i(1, 0)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(2, 1)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(1, 2), Vector2i(2, 2)],
	[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(1, -1)],
]

## power_level is currently unused.
## rarity_multiplier is Item Rarity (Loot.multipliers()): a drop rolls its
## rarity like gear does, and Uncommon/Rare drops get modifiers from the
## Slate pool, the same way the matching Orbs would add them.
static func roll(power_level: int = 1, rarity_multiplier: float = 1.0) -> Slate:
	if randf() < minf(UniqueCatalog.UNIQUE_SLATE_CHANCE * rarity_multiplier, UniqueCatalog.UNIQUE_SLATE_CHANCE_CAP):
		var unique := UniqueRoller.roll_slate()
		if unique:
			return unique
	var bracket: Dictionary = SIZE_BRACKETS[randi() % SIZE_BRACKETS.size()]
	var template := _pick_shape_template(bracket)
	if template.is_empty():
		return null
	var tile_count: int = template.size()

	var slate := Slate.new()
	slate.slate_id = "rolled_slate_%d" % randi()
	# Copy element-wise: the template arrays are untyped, shape_cells is typed.
	var shape: Array[Vector2i] = []
	for cell in template:
		shape.append(cell)
	slate.shape_cells = shape
	slate.tag = REAL_DAMAGE_TYPES[randi() % REAL_DAMAGE_TYPES.size()]
	slate.is_hybrid = randf() < HYBRID_CHANCE
	if slate.is_hybrid:
		var others := REAL_DAMAGE_TYPES.filter(func(t): return t != slate.tag)
		slate.secondary_tag = others[randi() % others.size()]
	# Rev2: rarity comes from modifiers - it starts Common and
	# roll_rarity_modifiers() below raises it. The size bracket sets the cost.
	var bracket_rarity: Constants.SlateRarity = bracket["rarities"][randi() % bracket["rarities"].size()]
	slate.rarity = Constants.SlateRarity.COMMON
	slate.display_name = "%s Slate" % Constants.DAMAGE_TYPE_NAME.get(slate.tag, "?")

	slate.modifiers = _roll_modifiers(slate.tag, tile_count, power_level)
	slate.aether_cost = tile_count + RARITY_AETHER_BONUS.get(bracket_rarity, 0)
	slate.sockets = _roll_sockets(tile_count)
	roll_rarity_modifiers(slate, Loot.roll_rarity(rarity_multiplier), null, rarity_multiplier)
	return slate

## Modifiers by rarity (Constants.RARITY_MOD_COUNT, 2-4) from SlateModifierPool
## (the Slate's own tags). Higher rarity rolls better values
## (RARITY_VALUE_LUCK x Item Rarity) and favours pairing modifiers (SLATE_PAIRING).
static func roll_rarity_modifiers(slate: Slate, item_rarity: int, rng: RandomNumberGenerator = null, rarity_multiplier: float = 1.0) -> void:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	item_rarity = mini(item_rarity, Constants.ItemRarity.RARE)
	var target := CraftTarget.wrap(slate)
	target.set_rarity(item_rarity)
	var explicits := target.get_explicits()
	ModRoller.add_random(explicits, SlateModifierPool.defs_for(slate), Constants.RARITY_MOD_COUNT[item_rarity], target.get_affix_limits(item_rarity), rng,
		Constants.RARITY_VALUE_LUCK[item_rarity] * rarity_multiplier, Constants.SLATE_PAIRING[item_rarity])
	target.set_explicits(explicits)

static func _pick_shape_template(bracket: Dictionary) -> Array:
	var candidates: Array = []
	for template in SHAPE_TEMPLATES:
		var size: int = template.size()
		if size >= bracket["min_tiles"] and size <= bracket["max_tiles"]:
			candidates.append(template)
	if candidates.is_empty():
		return []
	return candidates[randi() % candidates.size()]

## Small (2-4 tile) Slates get no modifier lines - "no stat contribution"
## per Section 10 - they only contribute to chains.
static func _roll_modifiers(tag: Constants.DamageType, tile_count: int, _power_level: int) -> Array[SlateModifier]:
	var modifiers: Array[SlateModifier] = []
	if tile_count >= 5:
		modifiers.append(_stat_modifier(Constants.DAMAGE_TYPE_MAIN_STAT.get(tag, Constants.Stat.STRENGTH), tile_count * MAIN_STAT_PER_TILE, "Main Stat"))
		var random_stat: Constants.Stat = Constants.Stat.values()[randi() % Constants.Stat.values().size()]
		modifiers.append(_stat_modifier(random_stat, tile_count * RANDOM_STAT_PER_TILE, "Random Stat"))
	return modifiers

static func _stat_modifier(stat: Constants.Stat, value: float, label: String) -> SlateModifier:
	var stat_key := "flat_%s" % Constants.Stat.keys()[stat].to_lower()
	var modifier := SlateModifier.new()
	modifier.stat_key = stat_key
	modifier.value = value
	modifier.description = "+%.1f %s (%s)" % [value, Constants.Stat.keys()[stat].capitalize(), label]
	return modifier

## Lens sockets: none on small (keystone-sized) Slates; 0-2 from 5 tiles up.
const SOCKET_WEIGHTS := [50, 35, 15]

static func _roll_sockets(tile_count: int) -> int:
	if tile_count < 5:
		return 0
	var pick := randi() % 100
	for i in SOCKET_WEIGHTS.size():
		pick -= SOCKET_WEIGHTS[i]
		if pick < 0:
			return i
	return 0
