extends RefCounted
class_name AreaLevel
## Area Level: the one number a Figment's monsters, drops and XP follow.
## Player level never feeds monster stats; it only gates equipping gear (and
## sets the XP gap below), so a strong build can push content above its level.
##
## Fragmented Reality levels through Depths 1-23 (Area Level 1-67, 3 per
## Depth) before the endgame; the Campaign levels in the open world to 20,
## then climbs the Depths from Area Level 19. Both share the endgame: Tier N is Area Level 68 + N (T1 = 69,
## T21 = 89), and Pinnacle bosses are 90 unless Pinnacle.area_level says
## otherwise.
## In the Campaign's open world each region has its own (WorldRegions).

const DEPTHS := 23
const LEVELS_PER_DEPTH := 3
const ENDGAME_BASE := 68
const PINNACLE := 90

## Content past 100 (harder Figments, empowered Pinnacles) plugs in through
## FigmentItem.area_level_bonus() and Pinnacle.area_level; the monster, XP
## and Gold curves keep compounding. This is only a sanity ceiling.
const MAX_AREA_LEVEL := 200
## Drops roll at most this item level, so 100+ areas don't outscale gear until
## their own rewards are designed. Raise it (or special-case) to reward them.
const ITEM_LEVEL_CAP := 100

## Monster stats compound per level above 1. Fitted 2026-11-06 to real saves
## (a level 29 and a level 53 character): their hits grow about 5% a level
## faster than the old 1.037 health curve, so whites died in one hit. At
## 1.085 a white standard takes about 3 average hits at both levels, and at
## 1.047 its hit is about 11% of the character's Life. XP and Gold compound too.
## Late Figments are survived through defences (Armour, Evasion,
## Resistances, Block, Ward, parrying) as well as Life.
const HEALTH_GROWTH := 1.085
const DAMAGE_GROWTH := 1.047
## Per Figment Tier on top (x7.4 Life, x2.3 damage at T21), for crafted
## endgame builds; Depths and Pinnacles don't ramp (tests/balance/probe_map_mobs).
const TIER_HEALTH_GROWTH := 1.1
const TIER_DAMAGE_GROWTH := 1.04
const XP_GROWTH := 1.165
const GOLD_GROWTH := 1.02

## XP gap: the zone is 7 + 10% of the player's level. Monsters below the
## player taper from 100% to 0% across the zone; above, XP rises to +20% at
## the zone's edge and no further.
const XP_ZONE_BASE := 7
const XP_ZONE_PER_LEVEL := 0.1
const XP_ABOVE_BONUS := 0.2

static func of_figment(figment: FigmentItem) -> int:
	if figment == null:
		return 0
	var level := ENDGAME_BASE + clampi(figment.tier, 1, FigmentMods.MAX_TIER)
	if figment.depth > 0:
		level = clampi(figment.depth, 1, DEPTHS) * LEVELS_PER_DEPTH - (LEVELS_PER_DEPTH - 1)
	return clampi(level + figment.area_level_bonus(), 1, MAX_AREA_LEVEL)

## Area Level where the player stands in the open world (CampaignWorld), or 0.
static var world_level := 0

## The current area's level: the active Figment, a Pinnacle arena, the open
## world's region, or 0 (Hub, test scenes: monsters keep their definition's own level).
static func current() -> int:
	if GameState.active_map:
		return of_figment(GameState.active_map)
	if GameState.in_pinnacle:
		return clampi(Pinnacle.area_level, 1, MAX_AREA_LEVEL)
	return world_level

## Item level a drop at `level` rolls at (capped at ITEM_LEVEL_CAP).
static func drop_level(level: int) -> int:
	return mini(level, ITEM_LEVEL_CAP)

## The active Figment's Tier, or 0 (a Depth, a Pinnacle, the Hub).
static func current_tier() -> int:
	var figment: FigmentItem = GameState.active_map
	return clampi(figment.tier, 1, FigmentMods.MAX_TIER) if figment and figment.depth <= 0 else 0

## Flat Life bonus on top of the curve: +10% at level 1 rising to +20% at
## the Pinnacle level.
const LIFE_BONUS_LOW := 1.1
const LIFE_BONUS_HIGH := 1.2

static func health_scale(level: int, tier: int = 0) -> float:
	var bonus := lerpf(LIFE_BONUS_LOW, LIFE_BONUS_HIGH, clampf(float(maxi(level, 1) - 1) / float(PINNACLE - 1), 0.0, 1.0))
	return bonus * pow(HEALTH_GROWTH, maxi(level, 1) - 1) * pow(TIER_HEALTH_GROWTH, tier)

## Early Figments hit softer so a fresh melee character can learn to fight:
## x0.45 at level 1, back to the full curve by LOW_DAMAGE_UNTIL.
const LOW_DAMAGE_FLOOR := 0.45
const LOW_DAMAGE_UNTIL := 25
## Ascendant packs only roll from this Area Level up.
const ASCENDANT_MIN_LEVEL := 20

static func damage_scale(level: int, tier: int = 0) -> float:
	var soften := lerpf(LOW_DAMAGE_FLOOR, 1.0, clampf(float(maxi(level, 1) - 1) / float(LOW_DAMAGE_UNTIL - 1), 0.0, 1.0))
	return soften * pow(DAMAGE_GROWTH, maxi(level, 1) - 1) * pow(TIER_DAMAGE_GROWTH, tier)

## Monsters further above you than your XP zone hit harder still: x1.04 per
## level past it. A level 14 takes ~12% of their Life from a standard hit 20
## levels up, ~63% at 40 and is one-shot from about 50 (289% at 60).
const GAP_DAMAGE_GROWTH := 1.04

static func gap_damage_multiplier(monster_level: int, player_level: int) -> float:
	var over := monster_level - player_level - xp_zone(player_level)
	return pow(GAP_DAMAGE_GROWTH, over) if over > 0 else 1.0

static func xp_scale(level: int) -> float:
	return pow(XP_GROWTH, maxi(level, 1) - 1)

## Copper per coin drop point by monster level (log-interpolated). A common
## monster rolls ~2-8 points: Copper early, low Silver at 30-50, two-digit
## Silver at 60-90; elites roll ~15-45, pinnacle bosses ~150-250.
const COIN_PER_POINT: Array[Vector2] = [Vector2(1, 3), Vector2(10, 5), Vector2(20, 10), Vector2(30, 20), Vector2(40, 35), Vector2(50, 60), Vector2(60, 250), Vector2(75, 400), Vector2(90, 600), Vector2(100, 800)]
## From this level a monster has RARE_GOLD_CHANCE to drop a whole Gold on top.
const RARE_GOLD_LEVEL := 90
const RARE_GOLD_CHANCE := 0.01

static func coin_per_point(level: int) -> float:
	var l := float(maxi(level, 1))
	for i in range(1, COIN_PER_POINT.size()):
		var a := COIN_PER_POINT[i - 1]
		var b := COIN_PER_POINT[i]
		if l <= b.x:
			return exp(lerpf(log(a.y), log(b.y), (l - a.x) / (b.x - a.x)))
	return COIN_PER_POINT[-1].y

## Copper for a drop roll of `points` at `level`, with the rare Gold. Unless
## `boss`, the roll stops just short of a Gold, so Gold only comes rarely.
static func coin_drop(points: int, level: int, boss := false) -> int:
	var copper := roundi(points * coin_per_point(level))
	if not boss:
		copper = mini(copper, Coin.COPPER_PER_GOLD - 1)
	if level >= RARE_GOLD_LEVEL and randf() < RARE_GOLD_CHANCE:
		copper += Coin.COPPER_PER_GOLD
	return copper

static func gold_scale(level: int) -> float:
	return pow(GOLD_GROWTH, maxi(level, 1) - 1)

static func xp_zone(player_level: int) -> int:
	return XP_ZONE_BASE + floori(player_level * XP_ZONE_PER_LEVEL)

## XP multiplier for killing a monster of `monster_level` at `player_level`.
static func xp_multiplier(monster_level: int, player_level: int) -> float:
	var zone := float(xp_zone(player_level))
	var gap := monster_level - player_level
	if gap >= 0:
		return 1.0 + XP_ABOVE_BONUS * minf(gap / zone, 1.0)
	return maxf(1.0 + gap / zone, 0.0)
