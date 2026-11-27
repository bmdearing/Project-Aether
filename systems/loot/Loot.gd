extends RefCounted
class_name Loot
## Item Quantity and Item Rarity, and the rolls they feed.
## Quantity scales how many drop rolls a kill gets (every drop category);
## it comes only from the active Figment's own mods. Rarity is the one loot
## modifier gear, the Figment Tree, Figments and enemy affixes give: it
## scales the Uncommon/Rare weights of each drop, the odds of better
## modifier tiers (tier_weight_scale()) and the quality gear drops with
## (roll_quality()).

## Retired gear lines that now count as Item Rarity: one point of Magic Find
## or of the old gear Item Quantity is worth this much Item Rarity (%).
const MAGIC_FIND_RARITY := 2.0
const LEGACY_QUANTITY_RARITY := 3.0

## Base rarity weights; Item Rarity multiplies every weight but Common's.
## Unique and Mythic roll a UniqueCatalog item (UniqueRoller).
const RARITY_WEIGHTS := {
	Constants.ItemRarity.COMMON: 72.0,
	Constants.ItemRarity.UNCOMMON: 22.0,
	Constants.ItemRarity.RARE: 6.0,
	Constants.ItemRarity.UNIQUE: 1.5,
	Constants.ItemRarity.MYTHIC: 0.1,
}

## Drop rolls per kill by rank, plus extra for Elite/Champion/Ascendant.
## Each roll gives at most one drop (see Enemy._roll_drop()). 1.15 keeps the
## average of the removed hidden Normal/Magic/Rare roll (80/16/4 at 1/1.5/2.5).
## The extras absorb the Item Quantity enemy affixes used to give.
const RANK_DROP_ROLLS := {
	Constants.EnemyRank.NORMAL: 1.15,
	Constants.EnemyRank.BOSS: 5.0,
}
const RARITY_EXTRA_ROLLS := {
	Constants.EnemyRarity.ELITE: 0.65,
	Constants.EnemyRarity.CHAMPION: 1.9,
	Constants.EnemyRarity.ASCENDANT: 4.25,
}

## Gear stat keys (EquipmentComponent.MISC_BONUS_KEYS).
const QUANTITY_KEY := "item_quantity"
const RARITY_KEY := "item_rarity"
const MAGIC_FIND_KEY := "magic_find"

## % increased Item Rarity from a misc-bonus dictionary; old Magic Find and
## gear Item Quantity lines count toward it.
static func rarity_percent(bonuses: Dictionary) -> float:
	return bonuses.get(RARITY_KEY, 0.0) + bonuses.get(MAGIC_FIND_KEY, 0.0) * MAGIC_FIND_RARITY \
		+ bonuses.get(QUANTITY_KEY, 0.0) * LEGACY_QUANTITY_RARITY

## % increased Item Quantity in the active Figment (its mods are the only source).
static func map_quantity_percent() -> float:
	var map := GameState.active_map
	return (map.loot_quantity_multiplier - 1.0) * 100.0 if map else 0.0

static func player_bonuses() -> Dictionary:
	var equipment: Variant = GameState.player_equipment
	if not is_instance_valid(equipment):
		return {}  # no live player (between scenes)
	return (equipment as EquipmentComponent).compute_misc_bonuses()

## {"quantity": multiplier, "rarity": multiplier} for a kill. Quantity is
## the active Figment's mods alone; Rarity adds the player's gear, the
## Figment, the Figment Tree and the enemy's affixes together.
static func multipliers(enemy_rarity: EnemyRarityComponent = null, player_override: Variant = null) -> Dictionary:
	var player: Dictionary = player_override if player_override is Dictionary else player_bonuses()
	var quantity := map_quantity_percent()
	var rarity := rarity_percent(player)
	var map := GameState.active_map
	if map:
		rarity += (map.loot_rarity_multiplier - 1.0) * 100.0
		rarity += FigmentTree.effect("map_rarity") + FigmentTree.effect("family_rarity:" + MapTileset.family_of(map.tileset_id))
	if enemy_rarity:
		rarity += enemy_rarity.get_effective_rarity_bonus()
		var enemy := enemy_rarity.get_parent() as Enemy
		if enemy and enemy.definition:
			rarity += FigmentTree.effect("faction_rarity:" + enemy.definition.faction)
	return {"quantity": maxf(1.0 + quantity / 100.0, 0.0), "rarity": maxf(1.0 + rarity / 100.0, 0.0)}

## Expected drop rolls for an enemy before Item Quantity.
static func base_drop_rolls(rank: int, enemy_rarity: EnemyRarityComponent = null) -> float:
	var rolls: float = RANK_DROP_ROLLS.get(rank, 1.0)
	if enemy_rarity:
		rolls += RARITY_EXTRA_ROLLS.get(enemy_rarity.rarity, 0.0)
	return rolls

## A whole number of rolls whose average is `expected` (2.3 -> 2, or 3 30% of the time).
static func roll_count(expected: float, rng: RandomNumberGenerator = null) -> int:
	var whole := floori(expected)
	var fraction := expected - whole
	return whole + (1 if _randf(rng) < fraction else 0)

## Weighted rarity for a rolled item or jewel.
static func roll_rarity(rarity_multiplier: float = 1.0, rng: RandomNumberGenerator = null) -> int:
	var weights := rarity_weights(rarity_multiplier)
	var total := 0.0
	for w in weights.values():
		total += w
	var pick := _randf(rng) * total
	for r in weights:
		pick -= weights[r]
		if pick < 0.0:
			return r
	return Constants.ItemRarity.COMMON

static func rarity_weights(rarity_multiplier: float) -> Dictionary:
	var weights := {}
	for r in RARITY_WEIGHTS:
		weights[r] = RARITY_WEIGHTS[r] * (1.0 if r == Constants.ItemRarity.COMMON else rarity_multiplier)
		if r == Constants.ItemRarity.UNIQUE or r == Constants.ItemRarity.MYTHIC:
			weights[r] *= 1.0 + FigmentTree.effect("reward:uniques") / 100.0
	return weights

## How much Item Rarity favours a modifier's better tiers. A tier's roll
## weight is scaled by 1 + (rarity - 1) x TIER_LUCK x closeness, closeness
## running from 0 (the worst tier allowed) to 1 (the best): at +100% Rarity
## the best tier is twice as likely, the worst unchanged.
const TIER_LUCK := 1.0

static func tier_weight_scale(rarity_multiplier: float, closeness: float) -> float:
	return maxf(1.0 + (rarity_multiplier - 1.0) * TIER_LUCK * clampf(closeness, 0.0, 1.0), 0.1)

## Quality on dropped weapons, armour and shields: QUALITY_CHANCE of drops
## (times Item Rarity, at most QUALITY_CHANCE_MAX) roll 1 to
## QUALITY_PER_RARITY x Rarity, never past QUALITY_DROP_MAX (the rest of
## Constants.QUALITY_CAP is left for crafting).
const QUALITY_CHANCE := 0.15
const QUALITY_CHANCE_MAX := 0.75
const QUALITY_PER_RARITY := 5.0
const QUALITY_DROP_MAX := 20

static func roll_quality(rarity_multiplier: float, rng: RandomNumberGenerator = null) -> int:
	if _randf(rng) >= minf(QUALITY_CHANCE * rarity_multiplier, QUALITY_CHANCE_MAX):
		return 0
	var top := clampi(roundi(QUALITY_PER_RARITY * rarity_multiplier), 1, QUALITY_DROP_MAX)
	return 1 + floori(_randf(rng) * top)

## Chaff culling: from COMMON_CULL_LEVEL up, only COMMON_KEEP_CHANCE of
## Common gear drops survive (enough crafting bases, far less floor
## clutter). Item Rarity already turns more drops Uncommon or better.
const COMMON_CULL_LEVEL := 20
const COMMON_KEEP_CHANCE := 0.35

## Whether a rolled gear drop is chaff that shouldn't hit the floor.
static func is_culled(item: Item, area_level: int, rng: RandomNumberGenerator = null) -> bool:
	if item == null or item.rarity != Constants.ItemRarity.COMMON or area_level < COMMON_CULL_LEVEL:
		return false
	return _randf(rng) >= COMMON_KEEP_CHANCE

static func _randf(rng: RandomNumberGenerator) -> float:
	return rng.randf() if rng else randf()
