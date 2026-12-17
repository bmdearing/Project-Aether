extends RefCounted
class_name TownMarket
## A town's demand for what you sell it (materials and monster loot). Each
## unit sold adds pressure on that good in this town; the price is base x
## local factors / (1 + pressure / depth), and pressure eases with play time.
## Goods above the town's tier have thin demand (smaller depth) and pay less,
## so dumping high-tier stock in a low town crashes fast. plentiful / scarce
## (material categories or loot ids) stand in for distance from a good's
## source until towns sit on the world map.

var id: StringName
## Area Level the town trades at; 0 follows the player's level (the hub).
var level: int = 0
var plentiful: Array[StringName] = []
var scarce: Array[StringName] = []

static func make(market_id: StringName, market_level: int = 0, plenty: Array[StringName] = [], short: Array[StringName] = []) -> TownMarket:
	var m := TownMarket.new()
	m.id = market_id
	m.level = market_level
	m.plentiful = plenty
	m.scarce = short
	return m

static func sells(content) -> bool:
	return MonsterLoot.is_loot(content) or MaterialCatalog.is_material(content)

func town_level() -> int:
	return level if level > 0 else GameState.player_level

func town_tier() -> int:
	return RarityScore.tier_for(town_level() * Constants.LOOT_TIER_PER_LEVEL)

static func group_of(key) -> StringName:
	return MonsterLoot.id_of(key) if MonsterLoot.is_loot(key) else MaterialCatalog.id_of(key)

static func tier_of(key) -> int:
	if MonsterLoot.is_loot(key):
		return MonsterLoot.tier_of(key)
	var grade := MaterialCatalog.grade_of(key)
	return grade if grade >= 0 else MaterialCatalog.tier_of(key)

## Copper per unit with no demand effects.
static func base_price(key) -> int:
	if MonsterLoot.is_loot(key):
		return MonsterLoot.sell_price(key)
	return Constants.MATERIAL_SELL_PRICE[tier_of(key)]

func _local(key) -> StringName:
	if MonsterLoot.is_loot(key):
		return MonsterLoot.id_of(key)
	var def := MaterialCatalog.def_of(key)
	return def.category_key() if def else &""

## Plenty, scarcity and a poor town's ceiling on goods above its tier.
func local_mult(key) -> float:
	var mult := 1.0
	var local := _local(key)
	if plentiful.has(local) or plentiful.has(group_of(key)):
		mult *= Constants.MARKET_PLENTIFUL_MULT
	elif scarce.has(local) or scarce.has(group_of(key)):
		mult *= Constants.MARKET_SCARCE_MULT
	return mult * pow(Constants.MARKET_OVER_TIER_MULT, maxi(tier_of(key) - town_tier(), 0))

## Units the town absorbs before the price halves.
func depth(key) -> float:
	return Constants.MARKET_DEMAND_DEPTH * pow(0.5, maxi(tier_of(key) - town_tier(), 0))

func _state() -> Dictionary:
	if not GameState.markets.has(String(id)):
		GameState.markets[String(id)] = {}
	return GameState.markets[String(id)]

## Current pressure on a good, eased by the play time since it was last set.
func pressure(key) -> float:
	var entry: Array = _state().get(String(group_of(key)), [0.0, 0.0])
	var dt := maxf(GameState.play_time - float(entry[1]), 0.0)
	return float(entry[0]) * exp(-dt / Constants.MARKET_RECOVERY_SECONDS)

func unit_price(key, extra: float = 0.0) -> int:
	var raw := base_price(key) * local_mult(key) / (1.0 + (pressure(key) + extra) / depth(key))
	return maxi(roundi(raw), 1)

## Copper for selling count units now, each one after the last.
func quote(key, count: int) -> int:
	var total := 0
	for i in count:
		total += unit_price(key, float(i))
	return total

## Demand left, 0-100: what the next unit pays against a fresh market.
func demand_percent(key) -> int:
	return roundi(100.0 / (1.0 + pressure(key) / depth(key)))

## Sells count units: returns the copper and records the pressure.
func sell(key, count: int) -> int:
	var price := quote(key, count)
	_state()[String(group_of(key))] = [pressure(key) + count, GameState.play_time]
	return price
