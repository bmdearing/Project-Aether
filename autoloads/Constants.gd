extends Node
## Global constants and enums derived from Project Aether Master doc.
## Single source of truth for anything referenced across systems.

enum DamageCategory { PHYSICAL, ELEMENTAL, ESOTERIC }

enum DamageType {
	KINETIC, PIERCING, EXPLOSIVE,      # Physical
	FIRE, COLD, LIGHTNING,             # Elemental
	AETHERIC, ENTROPIC, PALE           # Esoteric
}

const DAMAGE_TYPE_CATEGORY := {
	DamageType.KINETIC: DamageCategory.PHYSICAL,
	DamageType.PIERCING: DamageCategory.PHYSICAL,
	DamageType.EXPLOSIVE: DamageCategory.PHYSICAL,
	DamageType.FIRE: DamageCategory.ELEMENTAL,
	DamageType.COLD: DamageCategory.ELEMENTAL,
	DamageType.LIGHTNING: DamageCategory.ELEMENTAL,
	DamageType.AETHERIC: DamageCategory.ESOTERIC,
	DamageType.ENTROPIC: DamageCategory.ESOTERIC,
	DamageType.PALE: DamageCategory.ESOTERIC,
}

# Damage type display names and UI colors.
const DAMAGE_TYPE_NAME := {
	DamageType.KINETIC: "Kinetic",
	DamageType.PIERCING: "Piercing",
	DamageType.EXPLOSIVE: "Explosive",
	DamageType.FIRE: "Fire",
	DamageType.COLD: "Cold",
	DamageType.LIGHTNING: "Lightning",
	DamageType.AETHERIC: "Aetheric",
	DamageType.ENTROPIC: "Entropic",
	DamageType.PALE: "Pale",
}

const DAMAGE_TYPE_COLOR := {
	DamageType.KINETIC: Color(0.55, 0.55, 0.58),
	DamageType.PIERCING: Color(0.75, 0.75, 0.8),
	DamageType.EXPLOSIVE: Color(0.85, 0.55, 0.15),
	DamageType.FIRE: Color(0.75, 0.15, 0.1),
	DamageType.COLD: Color(0.6, 0.85, 0.95),
	DamageType.LIGHTNING: Color(0.9, 0.85, 0.2),
	DamageType.AETHERIC: Color(0.3, 0.6, 0.65),
	DamageType.ENTROPIC: Color(0.35, 0.15, 0.45),
	DamageType.PALE: Color(0.85, 0.83, 0.75),
}

## Lowercase tag string -> DamageType. Non-damage tags ("spell", "attack",
## "generic") are intentionally absent.
const DAMAGE_TYPE_TAGS := {
	"kinetic": DamageType.KINETIC,
	"piercing": DamageType.PIERCING,
	"explosive": DamageType.EXPLOSIVE,
	"fire": DamageType.FIRE,
	"cold": DamageType.COLD,
	"lightning": DamageType.LIGHTNING,
	"aetheric": DamageType.AETHERIC,
	"entropic": DamageType.ENTROPIC,
	"pale": DamageType.PALE,
}

## Strength scales weapon damage and Intellect spell power, regardless of
## damage type. Pre-v4.8 names (Prowess/Finesse/Resolve) are migrated on
## load by ItemSerializer.
enum Stat { STRENGTH, AGILITY, INTELLECT }

const STAT_NAME := {
	Stat.STRENGTH: "Strength",
	Stat.AGILITY: "Agility",
	Stat.INTELLECT: "Intellect",
}

# Per-point effects shown in the Alt-hover tooltip (formulas live in StatSheet).
const STAT_GLOSSARY := {
	Stat.STRENGTH: "+1% increased Weapon Damage, +4 Life per point.",
	Stat.AGILITY: "+1% increased Attack Speed, +1% increased Evasion, +1% increased Critical Strike Chance, +2 Accuracy Rating per point.",
	Stat.INTELLECT: "+1% increased Spell Damage, +3 Mana, +0.5% increased Ward per point.",
}

# Status effect -> damage type, used for its color.
const STATUS_EFFECT_DAMAGE_TYPE := {
	"ignite": DamageType.FIRE,
	"chill": DamageType.COLD,
	"freeze": DamageType.COLD,
	"electrocute": DamageType.LIGHTNING,
	"unraveling": DamageType.ENTROPIC,
	"slow": DamageType.PIERCING,  # Caltrops
	"shock": DamageType.LIGHTNING,
	"scorch": DamageType.FIRE,
	"aetherburn": DamageType.AETHERIC,
	"pallid": DamageType.PALE,
	"forbidden_fire": DamageType.ENTROPIC,
}

## The physical crafting items: Tempering, the Stone of Vharos (id
## shard_of_tharsis) and Dust of Dreams. Stackable currency.
const CRAFTING_CONSUMABLE_IDS := ["tempering", "shard_of_tharsis", "dust_of_dreams"]

## Every reserve is unlimited; ARROW weapons also have no
## magazine. THROWN: throwing weapons.
enum AmmoType { PISTOL, REVOLVER, SHOTGUN, RIFLE, AUTOMATIC, CROSSBOW_BOLT, ARROW, THROWN }

## SEMI_AUTO: one shot per click. FULL_AUTO: fires while held (Weapon.
## fire_rate). BOLT/LEVER/PUMP_ACTION and SINGLE_ACTION (revolver hammer,
## crossbow): a Weapon.cycle_time delay between shots.
enum FireMode { SEMI_AUTO, FULL_AUTO, BOLT_ACTION, LEVER_ACTION, PUMP_ACTION, SINGLE_ACTION }

## Socket ceiling per item category (ItemRoller.get_socket_category()) for
## drops and crafts. Only Corruption's AddExtraSocket goes past it
## (corrupted_socket_cap()).
const MAX_SOCKETS_BY_CATEGORY := {
	"one_handed_melee": 2,
	"two_handed_melee": 4,
	"one_handed_ranged": 2,   # pistols, revolvers, machine pistols
	"two_handed_ranged": 4,   # rifles, bows, shotguns, SMG, machine gun
	"conduit_main_hand": 2,
	"conduit_two_handed": 4,  # staves, like other two-handed weapons
	"conduit_offhand": 2,
	"shield": 2,
	"body_armour": 2,
	"helmet": 2,
	"gloves": 2,
	"boots": 2,
	"ring": 1,
	"amulet": 2,
	"belt": 2,
}

## Corruption's ceiling: 2 -> 4, 4 -> 6, a ring's 1 -> 2.
static func corrupted_socket_cap(base_cap: int) -> int:
	return base_cap + 2 if base_cap >= 2 else base_cap + 1

## Each further socket on a drop rolls this chance and the first miss stops
## the chain, so most drops have none and a full set is rare.
const SOCKET_ROLL_CHANCE := 0.3

const STATUS_EFFECT_NAME := {
	"ignite": "Ignite",
	"chill": "Chill",
	"freeze": "Freeze",
	"electrocute": "Electrocute",
	"unraveling": "Unraveling",
	"slow": "Slowed",
	"intimidated": "Intimidated",
	"shock": "Shocked",
	"scorch": "Scorched",
	"guard_break": "Guard Broken",
	"stun": "Stunned",
	"bleed": "Bleeding",
	"armor_shred": "Armor Shred",
	"entangle": "Entangled",
	"suppressed": "Suppressed",
	"marked": "Marked",
	"pallid": "Pallid",
	"aetherburn": "Aetherburn",
	"meager": "Meager",
	"fracturing": "Fracturing",
	"decompose": "Decompose",
	"elemental_fragility": "Elemental Fragility",
	"vendetta": "Vendetta",
	"linger": "Linger",
	"forbidden_fire": "Forbidden Fire",
	"steadfast": "Steadfast",
	"drenched": "Drenched",
	"stone_skin": "Stone Skin",
	"punctured": "Punctured",
	"arach_mark": "Mark of Arach",
}

# Thematic stat per damage type (SlateRoller's Main Stat line). Damage
# scaling doesn't use it.
const DAMAGE_TYPE_MAIN_STAT := {
	DamageType.KINETIC: Stat.STRENGTH,
	DamageType.PIERCING: Stat.STRENGTH,
	DamageType.EXPLOSIVE: Stat.STRENGTH,
	DamageType.FIRE: Stat.INTELLECT,
	DamageType.COLD: Stat.INTELLECT,
	DamageType.LIGHTNING: Stat.INTELLECT,
	DamageType.AETHERIC: Stat.INTELLECT,
	DamageType.ENTROPIC: Stat.INTELLECT,
	DamageType.PALE: Stat.INTELLECT,
}


# Chain Bonus System - Section 10. Tuple: (tile_range_start, tile_range_end, bonus_per_tile)
# v5.7.0: reversed (was 1% / 0.75% / 0.5% / 0.25%) so big late chains pay
# most and small early boards less.
const CHAIN_BONUS_TIERS := [
	{"min": 1, "max": 20, "per_tile": 0.0025},
	{"min": 21, "max": 40, "per_tile": 0.005},
	{"min": 41, "max": 60, "per_tile": 0.0075},
	{"min": 61, "max": 999999, "per_tile": 0.010},
]
## Mastery: every Slate tile of a damage type gives this much more damage of
## that type, times (1 + the Chain Bonus of the chain it's in).
const MASTERY_PER_TILE := 0.002

enum SlateRarity { COMMON, UNCOMMON, RARE, VERY_RARE, UNIQUE, MYTHIC }

# ITEM_RARITY_COLOR's palette plus violet for VERY_RARE.
const SLATE_RARITY_COLOR := {
	SlateRarity.COMMON: Color(0.9, 0.9, 0.9),
	SlateRarity.UNCOMMON: Color(0.3, 0.55, 0.95),
	SlateRarity.RARE: Color(0.95, 0.85, 0.2),
	SlateRarity.VERY_RARE: Color(0.7, 0.4, 0.9),
	SlateRarity.UNIQUE: Color(0.9, 0.55, 0.15),
	SlateRarity.MYTHIC: Color(0.98, 0.75, 0.75),
}

# OFFHAND holds a Shield or an offhand Weapon. Values are explicit because
# .tres files store equip_slot as a raw int - never renumber (5/7/8 are
# retired slots).
enum EquipmentSlot {
	HELMET = 0, BODY_ARMOUR = 1, GLOVES = 2, BOOTS = 3,
	PRIMARY_WEAPON = 4, OFFHAND = 6,
	AMULET = 9, BELT = 10, RING = 11,
}

enum ItemRarity { COMMON, UNCOMMON, RARE, UNIQUE, MYTHIC }

# White/Blue/Yellow/Orange/Peach.
const ITEM_RARITY_COLOR := {
	ItemRarity.COMMON: Color(0.9, 0.9, 0.9),
	ItemRarity.UNCOMMON: Color(0.3, 0.55, 0.95),
	ItemRarity.RARE: Color(0.95, 0.85, 0.2),
	ItemRarity.UNIQUE: Color(0.9, 0.55, 0.15),
	ItemRarity.MYTHIC: Color(0.98, 0.75, 0.75),
}
## Monster Infrequents (items with a perk) show green over their rarity colour.
const MONSTER_INFREQUENT_COLOR := Color(0.3, 0.85, 0.35)

## Crafted gear's rarity ladder, set by its materials' rarity score
## (RarityScore). Uniques and Mythics stay on ItemRarity, off this ladder.
enum CraftedRarity { BASIC, GRAND, RARE, HEROIC, EPIC, ARCANA, CELESTIAL, DIVINE }

const CRAFTED_RARITY_COLOR := {
	CraftedRarity.BASIC: Color(0.82, 0.8, 0.76),
	CraftedRarity.GRAND: Color(0.5, 0.7, 0.95),
	CraftedRarity.RARE: Color(0.95, 0.85, 0.25),
	CraftedRarity.HEROIC: Color(0.92, 0.34, 0.28),
	CraftedRarity.EPIC: Color(0.72, 0.42, 0.98),
	CraftedRarity.ARCANA: Color(0.22, 0.88, 0.84),
	CraftedRarity.CELESTIAL: Color(0.86, 0.94, 1.0),
	CraftedRarity.DIVINE: Color(1.0, 0.8, 0.38),
}
## Drop beam per tier: 0 is the thin column, else a LootBeam tier (1-3).
const CRAFTED_RARITY_BEAM := {
	CraftedRarity.BASIC: 0, CraftedRarity.GRAND: 0, CraftedRarity.RARE: 0,
	CraftedRarity.HEROIC: 1, CraftedRarity.EPIC: 1, CraftedRarity.ARCANA: 2,
	CraftedRarity.CELESTIAL: 2, CraftedRarity.DIVINE: 3,
}
## Item card frame per tier: border width and how many inner frame lines.
const CRAFTED_RARITY_FRAME := {
	CraftedRarity.BASIC: Vector2i(2, 1), CraftedRarity.GRAND: Vector2i(2, 1),
	CraftedRarity.RARE: Vector2i(2, 1), CraftedRarity.HEROIC: Vector2i(3, 1),
	CraftedRarity.EPIC: Vector2i(3, 2), CraftedRarity.ARCANA: Vector2i(3, 2),
	CraftedRarity.CELESTIAL: Vector2i(4, 3), CraftedRarity.DIVINE: Vector2i(4, 4),
}
## Rarity score runs 0..RARITY_SCORE_MAX. RARITY_BANDS[i] is the lowest
## score of CraftedRarity i.
const RARITY_SCORE_MAX := 100.0
const RARITY_BANDS: Array[float] = [0.0, 12.0, 25.0, 38.0, 50.0, 62.0, 74.0, 87.0]
## Benefit multiplier: min + (max - min) * (score / RARITY_SCORE_MAX) ^ exponent.
const RARITY_MULT_CURVE := {"min": 1.0, "max": 1.73, "exponent": 1.6}
## Item level's share of crafted power: a material line is x1 at item level 1
## and rises evenly to this at level 100, by the stat's class. Tier (material
## growth and the curve above) carries about as much.
const LEVEL_MULT_MAX := {&"flat": 4.2, &"attribute": 2.75, &"percent": 2.2, &"fixed": 1.7}
## Stat key -> class; the rest (resistances, Move Speed, conversion, Trophy
## effects) are "fixed": their materials don't grow by tier either.
const LEVEL_STAT_CLASS := {
	"flat_armor": &"flat", "flat_evasion": &"flat", "flat_ward": &"flat", "flat_life": &"flat",
	"flat_mana": &"flat", "flat_resilience": &"flat", "life_regen_flat": &"flat",
	"flat_strength": &"attribute", "flat_agility": &"attribute", "flat_intellect": &"attribute",
	"local_increased_weapon_damage": &"percent", "local_increased_spell_damage": &"percent",
	"local_increased_crit_chance": &"percent", "local_increased_attack_speed": &"percent",
	"local_increased_cast_speed": &"percent", "life_increased": &"percent", "mana_increased": &"percent",
	"esoteric_dmg_increased": &"percent", "item_rarity": &"percent", "ailment_chance_ignite": &"percent",
	"increased_ailment_duration_ignite": &"percent", "mana_on_ignite": &"percent",
	"chill_effect": &"percent", "ward_on_chill": &"percent",
	"shock_effect": &"percent", "increased_ailment_duration_shock": &"percent",
	"increased_ailment_damage_aetherburn": &"percent", "increased_ailment_duration_aetherburn": &"percent",
	"increased_ailment_duration_unraveling": &"percent", "unraveled_damage_reduction": &"percent",
	"ward_on_pallid": &"percent", "pallid_damage_taken": &"percent",
	"mana_on_electrocute": &"percent", "increased_ailment_damage_bleed": &"percent",
}
## Material categories left out of the rarity score.
const RARITY_EXCLUDED_CATEGORIES: Array[StringName] = [&"gem", &"fuel"]

## ---- Materials (overhaul Phase C) -------------------------------------------
## Affinity weight a material's own family gets, and what its broad lean adds
## to the lean's family group (MaterialAffinity.blend).
const AFFINITY_STRONG := 1.0
const AFFINITY_BROAD := 0.35
## Chance an enemy with Trophies drops one; Bosses always drop one.
const TROPHY_DROP_CHANCE := 0.08
## Monster loot (MonsterLoot): chance per kill (Bosses drop LOOT_BOSS_COUNT),
## copper multiplier per tier, and the per-unit salvage return (worse than gear).
const LOOT_DROP_CHANCE := 0.3
const LOOT_BOSS_COUNT := 3
## Chance loot keeps its rolled tier (MonsterLoot.scarcity_step); a miss drops
## it a tier and checks again, so top tiers stay rare in their own zones and
## Basic and Grand still drop everywhere.
## Item Rarity multiplies the chance, counted up to LOOT_KEEP_RARITY_MAX: past
## that Divine would outnumber Celestial.
const LOOT_TIER_KEEP: Array[float] = [1.0, 0.8, 0.55, 0.4, 0.18, 0.08, 0.04, 0.02]
const LOOT_KEEP_RARITY_MAX := 2.0
const LOOT_TIER_SELL_MULT: Array[float] = [1.0, 3.0, 8.0, 18.0, 35.0, 60.0, 100.0, 160.0]
const LOOT_SALVAGE_CHANCE := 0.35
## Loot tier centre = the band of Area Level x this; Item Rarity lifts the roll.
const LOOT_TIER_PER_LEVEL := 0.9
## Jewellery (CraftResolver.jewellery_parts): the band multiplies the
## setting's benefits by BASE + PER_TIER x the band's tier; a bare band gives
## its own benefits at BARE_BAND_SHARE (multiplied too). Chain and enhancement
## gems add theirs unmultiplied.
const JEWEL_BAND_MULT_BASE := 1.2
const JEWEL_BAND_MULT_PER_TIER := 0.05
const JEWEL_SETTING_SHARE := 1.0
const JEWEL_BARE_BAND_SHARE := 0.6
const JEWEL_CHAIN_SHARE := 0.5
const JEWEL_ENHANCEMENT_SHARE := 0.5
## Town demand (TownMarket). Materials sell for MATERIAL_SELL_PRICE[tier]
## Copper; each unit sold adds pressure, the price is / (1 + pressure / depth)
## and pressure eases by e^(-seconds / MARKET_RECOVERY_SECONDS) of play time.
## Depth halves and the price takes MARKET_OVER_TIER_MULT per tier above the town's.
const MATERIAL_SELL_PRICE: Array[int] = [3, 9, 24, 54, 105, 180, 300, 480]
const MARKET_DEMAND_DEPTH := 25.0
const MARKET_RECOVERY_SECONDS := 1800.0
const MARKET_OVER_TIER_MULT := 0.85
const MARKET_PLENTIFUL_MULT := 0.6
const MARKET_SCARCE_MULT := 1.4
## Trophy grade (CraftedRarity index) weights at monster level 0.
const TROPHY_GRADE_WEIGHTS: Array[float] = [500.0, 250.0, 120.0, 60.0, 24.0, 8.0, 2.5, 0.4]
## Each grade's weight is scaled by (1 + bias * level) ^ grade.
const TROPHY_LEVEL_BIAS := 0.004
## A Trophy's rarity value by grade: the middle of each rarity band.
const TROPHY_GRADE_VALUE: Array[float] = [6.0, 18.5, 31.5, 44.0, 56.0, 68.0, 80.5, 93.5]
## Damage range per DamageType (a wider spread has a lower average): average = avg_mult * (1 + spread * floor_bias);
## min = avg_mult * (1 - spread * (1 - floor_bias)), max = avg_mult * (1 + spread * (1 + floor_bias)).
const DAMAGE_RANGE_PROFILES := {
	DamageType.KINETIC: {"avg_mult": 1.0, "spread": 0.1, "floor_bias": 0.0},
	DamageType.PIERCING: {"avg_mult": 0.96, "spread": 0.3, "floor_bias": -0.2},
	DamageType.EXPLOSIVE: {"avg_mult": 0.73, "spread": 0.45, "floor_bias": 0.3},
	DamageType.FIRE: {"avg_mult": 0.95, "spread": 0.25, "floor_bias": 0.0},
	DamageType.COLD: {"avg_mult": 0.97, "spread": 0.12, "floor_bias": 0.0},
	DamageType.LIGHTNING: {"avg_mult": 0.8, "spread": 0.7, "floor_bias": 0.0},
	DamageType.AETHERIC: {"avg_mult": 0.89, "spread": 0.35, "floor_bias": 0.0},
	DamageType.ENTROPIC: {"avg_mult": 1.05, "spread": 0.4, "floor_bias": -0.5},
	DamageType.PALE: {"avg_mult": 1.02, "spread": 0.05, "floor_bias": 0.0},
}

## ---- Styles, stations and crafting (overhaul Phase D) --------------------------
## Main-slot ingots: 1 + ceil(level / STYLE_INGOT_LEVEL_STEP).
const STYLE_INGOT_LEVEL_STEP := 9.0
## Share a fuel adds to every slot whose material it's compatible with.
const FUEL_SHARE_BONUS := 0.4
## Share of each gem in an enhancement socket (benefits and steering only).
const GEM_ENHANCEMENT_SHARE := 0.5
## Damascus billets (folded at the Forge, see Damascus): in a main slot each
## of the two metals keeps this fraction of the slot's share.
const DAMASCUS_LAYER_SHARE := 0.6
const DAMASCUS_MAX_FOLDS := 5
## One unit of each metal makes this many billets.
const DAMASCUS_BILLETS_PER_PAIR := 2
## Each fold: main-layer benefits x (1 + this), fuel units per pair folded,
## and the failure of crafts using the billet x (1 + this).
const DAMASCUS_FOLD_CEILING := 0.05
const DAMASCUS_FOLD_FUEL := 1
const DAMASCUS_FOLD_FAILURE := 0.1
## Material units a craft takes, x this by its result tier (rounded up).
## Fuel and gems stay at one.
const CRAFT_TIER_UNIT_MULT: Array[float] = [1.0, 1.0, 1.0, 1.25, 1.5, 2.0, 2.5, 3.0]
## Base failure chance by the result's CraftedRarity.
const CRAFT_FAILURE_BASE: Array[float] = [0.0, 0.05, 0.1, 0.2, 0.3, 0.45, 0.6, 0.75]
const CRAFT_FAILURE_CAP := 0.95
## Failure lost on a failed craft, by result tier: the share of every input
## stack (rounded up) that's destroyed; the rest comes back.
const FAILURE_LOSS_SCOPE: Array[float] = [0.5, 0.5, 0.5, 1.0, 1.0, 1.0, 1.0, 1.0]
## Hub stations (until Connections workshops) and the Master's upgrade.
const STATION_FAILURE_MULT := 1.0
const MASTER_FAILURE_MULT := 0.7
const CONDENSER_UPGRADE_COST := 4000
## Expertise: level from crafting XP; failure x lerp(1, EXPERTISE_MAX_FAILURE_MULT, level / max).
const EXPERTISE_MAX_LEVEL := 10
const EXPERTISE_XP_BASE := 100.0
const EXPERTISE_XP_EXPONENT := 1.5
const EXPERTISE_MAX_FAILURE_MULT := 0.5
## Expertise a result tier asks for; each level short adds this much failure.
const CRAFT_EXPERTISE_REQUIRED: Array[int] = [0, 0, 1, 2, 4, 6, 8, 9]
const EXPERTISE_SOFT_GATE := 0.15
## Crafting XP per successful craft by result tier (a failure gives half).
const CRAFT_XP_BY_TIER: Array[float] = [10.0, 15.0, 22.0, 32.0, 45.0, 60.0, 80.0, 100.0]
## Salvage: each material unit returns on its own roll.
const SALVAGE_CHANCE := 0.4
const SALVAGE_EXPERTISE_BONUS := 0.02
const SALVAGE_STATION_BONUS := 0.1
const SALVAGE_CAP := 0.7
## Style grades (Field, Guild, Master's): the item level each works from; the
## grade is also how many additions a craft can take. Master's needs the workbench.
const STYLE_GRADE_LEVELS: Array[int] = [1, 25, 50]
## Additions (StyleDef.ADDITIONS): slot share, and failure points each adds.
const STYLE_ADDITION_SHARE := 0.2
const STYLE_ADDITION_FAILURE := 0.03
## StyleRecipe drops: chance per drop roll, and weight = 1 / (1 + min_level / falloff).
const STYLE_RECIPE_DROP_CHANCE := 0.004
## Master's Plans (MasterPlans): chance per drop roll from this Area Level up;
## bosses roll at x MASTER_PLANS_BOSS_MULT.
const MASTER_PLANS_DROP_CHANCE := 0.0015
const MASTER_PLANS_MIN_LEVEL := 30
const MASTER_PLANS_BOSS_MULT := 10.0
const STYLE_RECIPE_WEIGHT_FALLOFF := 20.0

## ---- Drops, enemy gear, infrequents, Slates (overhaul Phase E) ------------------
## Enemy loadouts: one item, plus a second at this chance by enemy rarity
## (Bosses always carry two).
const ENEMY_GEAR_SECOND_CHANCE := {EnemyRarity.NORMAL: 0.25, EnemyRarity.ELITE: 0.6, EnemyRarity.CHAMPION: 1.0, EnemyRarity.ASCENDANT: 1.0}
## Gear quality steps by enemy rarity (a Boss adds ENEMY_GEAR_BOSS_QUALITY).
const ENEMY_GEAR_QUALITY := {EnemyRarity.NORMAL: 0, EnemyRarity.ELITE: 1, EnemyRarity.CHAMPION: 2, EnemyRarity.ASCENDANT: 3}
const ENEMY_GEAR_BOSS_QUALITY := 2
## Each carried item past the first rolls at the last chance times this,
## so counts stay low but have no cap (the chance starts at
## ENEMY_GEAR_SECOND_CHANCE x Item Rarity).
const ENEMY_GEAR_EXTRA_DECAY := 0.4
## Each quality step tilts material picks toward higher rarity values and
## adds this much to the Trophy grade roll's Item Rarity.
const ENEMY_GEAR_QUALITY_BIAS := 0.5
## Item Rarity's lean toward higher-value materials: (rarity mult - 1) x this.
const ENEMY_GEAR_RARITY_BIAS := 1.0
## How hard lean tilts picks: weight 1 + lean x this x value / RARITY_SCORE_MAX.
const ENEMY_GEAR_VALUE_LEAN := 4.0
## A slot that takes Trophies uses one of the enemy's own at this chance.
const ENEMY_GEAR_TROPHY_CHANCE := 0.35
const ENEMY_GEAR_GEM_CHANCE := 0.1
## A material is carried from item level rarity_value x this.
const MATERIAL_LEVEL_PER_VALUE := 0.8
## Trophy grade lift from Item Rarity: x (1 + bias x (rarity mult - 1)).
const TROPHY_RARITY_BIAS := 0.3
## Cap on the whole grade lift; under 2 every grade stays rarer than the one below.
const TROPHY_LIFT_MAX := 1.6
## Weight of each material tier when enemy gear picks a material, shared by the
## tier's materials in the pool, so a tier with many isn't more common.
const MATERIAL_TIER_WEIGHT: Array[float] = [1.0, 0.9, 0.8, 0.35, 0.1, 0.03, 0.01, 0.004]
## Every MonsterInfrequent.DROP_CHANCE rate is scaled by this.
const MI_RARITY_SCALE := 0.5
const EXTRACT_COST := 500
## Slate and Lens drops: modifier count, value luck (x Item Rarity) and the
## pairing weight for modifiers sharing a damage type or family, by rarity.
const RARITY_MOD_COUNT := {ItemRarity.COMMON: 2, ItemRarity.UNCOMMON: 3, ItemRarity.RARE: 4}
const RARITY_VALUE_LUCK := {ItemRarity.COMMON: 1.0, ItemRarity.UNCOMMON: 1.75, ItemRarity.RARE: 2.5}
const SLATE_PAIRING := {ItemRarity.COMMON: 1.0, ItemRarity.UNCOMMON: 2.0, ItemRarity.RARE: 4.0}

## ---- Figment crafting (overhaul Phase F) ---------------------------------------
## A Hellscape (Stone of Vharos on a Figment): monster Life, damage and speed
## (movement, attack, cast) multipliers, and % Item Rarity added on every kill.
const HELLSCAPE_LIFE_MULT := 1.5
const HELLSCAPE_DAMAGE_MULT := 1.5
const HELLSCAPE_SPEED_MULT := 1.2
const HELLSCAPE_RARITY_BONUS := 100.0

# Base crit chance keyed by Weapon.weapon_type; unlisted types (e.g. Bow)
# use DEFAULT_BASE_CRIT_CHANCE.
const WEAPON_BASE_CRIT_CHANCE := {
	"Dagger": 0.08,
	"Rapier": 0.07,
	"Shortsword": 0.06,
	"Saber": 0.06,
	"Katana": 0.07,
	"Cutlass": 0.05,
	"Mace": 0.03,
	"War Pick": 0.04,
	"Greatsword": 0.04,
	"Claymore": 0.04,
	"Greataxe": 0.05,
	"Maul": 0.04,
	"Halberd": 0.05,
	"Spear": 0.06,
	"Shock Lance": 0.05,
	"Whip": 0.04,
	"Pressure Fist": 0.03,
	"Service Pistol": 0.06,
	"Revolver": 0.07,
	"Machine Pistol": 0.03,
	"Crossbow": 0.08,
	"Grenade Launcher": 0.05,
	"Throwing Knife": 0.07,
	"Throwing Axe": 0.05,
	"Javelin": 0.06,
	"Grenade": 0.02,
	"Bolt Action Rifle": 0.08,
	"Lever Action Rifle": 0.07,
	"Loaded Shotgun": 0.03,
	"Pump Action Shotgun": 0.03,
	"Battle Rifle": 0.05,
	"Submachine Gun": 0.03,
	"Machine Gun": 0.02,
	"Wand": 0.06,
	"Staff": 0.04,
	"Gauntlet": 0.06,
}
const DEFAULT_BASE_CRIT_CHANCE := 0.05

## Enemy rank: boss or not, set by boss scenes. BOSS keeps value 3 so
## scenes saved with the old four-rank enum still load as bosses.
enum EnemyRank { NORMAL, BOSS = 3 }

## Rarity drives stat multipliers, affixes, auras, drop rolls, drop item
## level and Aether drops.
enum EnemyRarity { NORMAL, ELITE, CHAMPION, ASCENDANT }

const ENEMY_RARITY_NAME := {
	EnemyRarity.NORMAL: "Normal",
	EnemyRarity.ELITE: "Elite",
	EnemyRarity.CHAMPION: "Champion",
	EnemyRarity.ASCENDANT: "Ascendant",
}

const ENEMY_RARITY_NAME_COLOR := {
	EnemyRarity.NORMAL: Color.WHITE,
	EnemyRarity.ELITE: Color(0.4, 0.6, 1.0),
	EnemyRarity.CHAMPION: Color(1.0, 0.85, 0.0),
	EnemyRarity.ASCENDANT: Color(1.0, 0.5, 0.0),
}

## Placeholder health/damage multipliers; NORMAL is absent (no scaling).
const ENEMY_RARITY_HEALTH_MULT := {
	EnemyRarity.ELITE: 1.5,
	EnemyRarity.CHAMPION: 3.0,
	EnemyRarity.ASCENDANT: 3.0,  # on top of an elite-class unit (280 base Life), not a 55 Life brigand
}
const ENEMY_RARITY_DAMAGE_MULT := {
	EnemyRarity.ELITE: 1.2,
	EnemyRarity.CHAMPION: 1.6,
	EnemyRarity.ASCENDANT: 1.5,
}

## Level-1 monster stats per archetype_category. Monster level is the Area
## Level (or EnemyDefinition.mob_level outside one); the curves compound per
## level (AreaLevel.HEALTH_GROWTH / DAMAGE_GROWTH).
## v4.14 retune: a level-1 standard mob takes ~4 hits from the starter
## weapon (~14 per hit), a light one ~2, a heavy ~8.
## v5.3.1: monster damage x1.5 (bosses excepted); on-level hits were too safe.
## v5.6.1: light 7.5 -> 10, standard 13.5 -> 18; on-level hits were only 1.5-4% of Life.
const MOB_BASE_HEALTH := {
	"light": 30.0,
	"standard": 55.0,
	"heavy": 110.0,
	"elite": 280.0,
	"boss": 1600.0,
}
const MOB_BASE_DAMAGE := {
	"light": 10.0,
	"standard": 18.0,
	"heavy": 22.5,
	"elite": 36.0,
	"boss": 45.0,
}

## Rarity is rolled per pack (EnemyRarityComponent.roll_pack_rarity()):
## Elite = the whole pack, Champion = one leader, Ascendant = one of
## ASCENDANT_UNITS with up to ASCENDANT_ESCORTS Normal escorts.
const ENEMY_PACK_RARITY_WEIGHTS := {
	EnemyRarity.NORMAL: 70.0,
	EnemyRarity.ELITE: 20.0,
	EnemyRarity.CHAMPION: 8.0,
	EnemyRarity.ASCENDANT: 2.0,
}
const ASCENDANT_UNITS := ["synod_vindicator", "legion_dreadknight", "synod_gilded_sentinel"]
const ASCENDANT_ESCORTS := 2

## Placeholder pack tables for GeneratedMap, rolled by EnemyRoster.roll_pack().
## Each unit entry is [unit_id or Array of unit_ids, min, max] - an Array
## picks a random id per unit. Unit ids are data/enemies/definitions/ files.
const UNCHARTERED_RAIDERS := ["unchartered_cutthroat", "unchartered_javelineer", "unchartered_brigand"]
const SYNOD_GOLEMS := ["synod_warden_golem", "synod_ember_golem", "synod_aether_golem"]
const DIRECTORATE_LINE := ["directorate_legionary", "directorate_pikeman"]
const ENEMY_PACKS_NORMAL := [
	{"weight": 1.0, "units": [["unchartered_brigand", 1, 1], ["unchartered_javelineer", 1, 2]]},
	{"weight": 1.0, "units": [["unchartered_enforcer", 1, 1], ["unchartered_cutthroat", 1, 2]]},
	{"weight": 1.0, "units": [[UNCHARTERED_RAIDERS, 2, 3]]},
	{"weight": 0.8, "units": [["hollowed_shambler", 3, 5]]},
	{"weight": 0.6, "units": [[SYNOD_GOLEMS, 1, 1], ["hollowed_shambler", 0, 2]]},
	{"weight": 0.8, "units": [["hollowed_ghoul", 3, 5]]},
	{"weight": 0.6, "units": [["hollowed_abomination", 1, 1], ["hollowed_ghoul", 2, 3]]},
	{"weight": 0.6, "units": [["hollowed_crypt_fiend", 1, 2], [["hollowed_ghoul", "hollowed_shambler"], 1, 3]]},
	{"weight": 0.8, "units": [["unchartered_grunt", 1, 2], ["unchartered_peon", 2, 3]]},
	{"weight": 0.6, "units": [["unchartered_berserker", 1, 2], ["unchartered_grunt", 1, 1]]},
	{"weight": 0.7, "units": [["directorate_rifleman", 2, 3]]},
	{"weight": 0.4, "units": [["legion_infernal", 1, 1], ["hollowed_ghoul", 1, 3]]},
	{"weight": 0.3, "units": [["legion_doom_guard", 1, 1], ["legion_infernal", 0, 1]]},
	{"weight": 0.7, "units": [["unchartered_sea_dog", 2, 3], ["unchartered_javelineer", 0, 1]]},
	{"weight": 0.3, "units": [["synod_gilded_sentinel", 1, 1], [SYNOD_GOLEMS, 0, 1]]},
	{"weight": 0.9, "units": [["directorate_legionary", 2, 3], ["directorate_pikeman", 1, 2]]},
	{"weight": 0.6, "units": [["directorate_captain", 1, 1], [DIRECTORATE_LINE, 2, 3]]},
	{"weight": 0.6, "units": [["directorate_duelist", 2, 3], ["directorate_rifleman", 0, 1]]},
	{"weight": 0.35, "units": [["directorate_justicar", 1, 1], [DIRECTORATE_LINE, 1, 2]]},
	{"weight": 0.6, "units": [["unchartered_turncloak", 2, 3], ["unchartered_cutthroat", 0, 1]]},
	{"weight": 0.6, "units": [["synod_arcanist", 2, 3], [SYNOD_GOLEMS, 0, 1]]},
	{"weight": 0.35, "units": [["legion_dread_matron", 1, 1], ["legion_infernal", 0, 1]]},
	{"weight": 0.6, "units": [["synod_frost_adept", 2, 3], [SYNOD_GOLEMS, 0, 1]]},
	# facet roster
	{"weight": 0.7, "units": [["directorate_soldier", 2, 3], ["directorate_rifleman", 0, 1]]},
	{"weight": 0.7, "units": [["freehold_guard", 2, 4]]},
	{"weight": 0.8, "units": [["unchartered_bandit", 2, 4], ["unchartered_cutthroat", 0, 1]]},
	{"weight": 0.7, "units": [["hollowed_unmade", 2, 4], ["hollowed_shambler", 0, 2]]},
	{"weight": 0.5, "units": [["hollowed_remnant", 1, 2], ["hollowed_unmade", 1, 3]]},
	{"weight": 0.5, "units": [["hollowed_lurcher", 2, 4]]},
	{"weight": 0.35, "units": [["hollowed_hush", 1, 2], ["hollowed_unmade", 1, 2]]},
	{"weight": 0.5, "units": [["aetherial_shardling", 2, 3]]},
	{"weight": 0.8, "units": [["dire_wolf", 3, 5]]},
	{"weight": 0.6, "units": [["bristleback_boar", 1, 3]]},
	{"weight": 0.4, "units": [["maw_hound", 2, 3], ["maw_touched_soldier", 0, 1]]},
	{"weight": 0.25, "units": [["maw_gape", 1, 1], ["maw_hound", 1, 2]]},
	{"weight": 0.4, "units": [["crystal_wolf", 2, 3], ["aether_touched_bandit", 0, 2]]},
	{"weight": 0.35, "units": [["clockwork_tripod", 1, 1], ["directorate_soldier", 1, 2]]},
	{"weight": 0.6, "units": [["orc_runt", 3, 5], ["orc_grunt", 0, 1], ["orc_archer", 0, 1]]},
	{"weight": 0.5, "units": [["orc_grunt", 1, 2], ["orc_blade_dancer", 1, 2], ["orc_archer", 1, 2]]},
]

# Combined cap across all cooldown reduction sources (Ability.get_final_cooldown()).
const MAX_COOLDOWN_REDUCTION := 0.75

## Cast Speed affix tiers (percent, T1 best), gated by item level.
const CAST_SPEED_TIERS := [
	{"min": 18.0, "max": 22.0, "item_level": 72},  # T1
	{"min": 14.0, "max": 17.0, "item_level": 56},  # T2
	{"min": 10.0, "max": 13.0, "item_level": 40},  # T3
	{"min": 6.0,  "max": 9.0,  "item_level": 24},  # T4
	{"min": 2.0,  "max": 5.0,  "item_level": 8},   # T5
]

## Dark or light text, whichever reads over bg.
static func get_contrasting_text_color(bg: Color) -> Color:
	var luminance := 0.299 * bg.r + 0.587 * bg.g + 0.114 * bg.b
	return Color(0.05, 0.05, 0.05) if luminance > 0.6 else Color(0.95, 0.95, 0.95)

## ---- Lens and Slate modifier limits -----------------------------------------

## Max prefixes (x) / suffixes (y) per rarity.
const AFFIX_LIMITS_LENS := {
	ItemRarity.COMMON: Vector2i(1, 1),
	ItemRarity.UNCOMMON: Vector2i(2, 2),
	ItemRarity.RARE: Vector2i(2, 2),
}
const AFFIX_LIMITS_SLATE := {
	ItemRarity.COMMON: Vector2i(1, 1),
	ItemRarity.UNCOMMON: Vector2i(2, 2),
	ItemRarity.RARE: Vector2i(2, 2),
}


const QUALITY_CAP := 25
## The "Tempered Limit" corruption outcome raises one item's quality cap by this much.
const CORRUPT_QUALITY_CAP_BONUS := 15
const TEMPERING_QUALITY_GAIN := Vector2i(2, 4)
const ANCHORING_MIN_MODIFIERS := 3
const MAX_ANCHORED_MODIFIERS := 1
## Slate size (tile count) -> best tier it may roll. Empty = no cap.
const SLATE_TIER_CAP_BY_SIZE := {}

## ---- Inventory & stash -------------------------------------------------------
## Width of the carried inventory, and the size of a bare SlotInventory.
const INVENTORY_SIZE := Vector2i(10, 4)
## The carried inventory is bags (GW2 style): a fixed Backpack plus
## BAG_SLOTS slots for InventoryBags, each its own section (GameState.bags).
const BACKPACK_SIZE := 20
const BAG_SLOTS := 4
## Slots per bag grade (CraftedRarity), and Copper to buy one at the Gear Shop.
const BAG_SIZES: Array[int] = [6, 8, 12, 16, 20, 26, 32, 40]
const BAG_PRICES: Array[int] = [20, 80, 200, 450, 900, 1800, 3600, 7200]
const MAX_STACK := 100
const STASH_TAB_COUNT := 4
## Fixed size of a stash tab. The Materials and Currency tabs are unlimited;
## Materials stays sorted (Stash.material_sort).
const STASH_TAB_SIZE := Vector2i(12, 8)

## Materials pouch: carried crafting materials only, one size per crafted
## rarity grade (index = CraftedRarity). Basic is the starter.
const POUCH_SIZES: Array[int] = [6, 8, 12, 16, 20, 26, 32, 40]
const POUCH_WIDTH := 10
## Copper to buy each grade at the Gear Shop (Basic is never sold).
const POUCH_PRICES: Array[int] = [0, 60, 150, 350, 750, 1500, 3000, 6000]

## ---- Portals ---------------------------------------------------------------
## Portals per map run; -1 = unlimited.
const MAX_PORTALS := -1
## Placeholder Orb roll weight per gear tier (index 0 = Tier 1, the rarest).
const GEAR_TIER_WEIGHTS: Array[int] = [2, 4, 10, 20, 30, 36]
## Placeholder Orb roll weight per Slate tier (index 0 = Tier 1).
const SLATE_TIER_WEIGHTS: Array[int] = [10, 30, 60]

## Drop weights for the physical crafting items (chests, secrets).
const CRAFTING_CONSUMABLE_WEIGHTS := {&"tempering": 80.0, &"shard_of_tharsis": 13.0, &"dust_of_dreams": 12.0}

## Dust of Dreams: its own uncommon enemy roll. Item Rarity raises both
## the chance and the pile size.
const DUST_DROP_CHANCE := 0.02
static func roll_dust_count(rarity_mult: float) -> int:
	if randf() >= DUST_DROP_CHANCE * rarity_mult:
		return 0
	return 1 + int(randf() * 2.0 * rarity_mult)

static func roll_currency_drop(_item_level: int = 100) -> StringName:
	var total := 0.0
	for w in CRAFTING_CONSUMABLE_WEIGHTS.values():
		total += w
	var roll := randf() * total
	for id in CRAFTING_CONSUMABLE_WEIGHTS:
		roll -= CRAFTING_CONSUMABLE_WEIGHTS[id]
		if roll < 0:
			return id
	return &"tempering"
