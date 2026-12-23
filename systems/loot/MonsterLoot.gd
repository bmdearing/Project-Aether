extends RefCounted
class_name MonsterLoot
## Monster loot: the junk a faction carries. It stacks like a material under
## "loot_<id>#<tier>" (tier = Constants.CraftedRarity, rolled from Area Level
## like a Trophy grade), sells to the Gear Shop for coin, or breaks down at
## the Salvage Station into materials of its tier at the salvage rate.

## yields: [category or material id, units]; a category picks one material
## of it at the loot's tier (the closest below when it has none). An Array of
## material ids, cheapest first, gives all of them at or under the loot's
## tier: the rarest gives the units, each cheaper one a unit more, so the
## rarer stays scarcer at any level. Nothing when all are above the tier.
const DEFS := {
	&"cutpurse_pouch": {"name": "Cutpurse's Pouch", "desc": "A bandit's take, mostly bent coins and buttons.", "factions": ["unchartered", "aether_touched"], "sell": 6, "yields": [[&"metal", 1], [&"leather", 1]], "art": "pouch", "color": Color(0.55, 0.4, 0.26)},
	&"tarred_rope": {"name": "Tarred Rope Coil", "desc": "Ship's rope, stiff with pitch.", "factions": ["unchartered"], "sell": 3, "yields": [[&"fabric", 2]], "art": "cloth", "color": Color(0.36, 0.3, 0.22)},
	&"notched_blade": {"name": "Notched Blade", "desc": "A broken edge, still good steel underneath.", "factions": ["unchartered", "orcs", "freeholds"], "sell": 4, "yields": [[&"metal", 2]], "art": "scrap", "color": Color(0.62, 0.62, 0.66)},
	&"cartridge_brass": {"name": "Spent Cartridge Brass", "desc": "A handful of Directorate casings.", "factions": ["directorate"], "sell": 4, "yields": [[&"alloy", 1], [&"metal", 1]], "art": "scrap", "color": Color(0.85, 0.66, 0.32)},
	&"directorate_insignia": {"name": "Directorate Insignia", "desc": "Stamped rank plate. Collectors pay for these.", "factions": ["directorate"], "sell": 9, "yields": [[&"metal", 1]], "art": "trinket", "color": Color(0.75, 0.72, 0.6)},
	&"inscribed_vellum": {"name": "Inscribed Vellum", "desc": "Synod working notes, the ink still faintly warm.", "factions": ["synod"], "sell": 7, "yields": [[&"fabric", 1], [&"herb", 1]], "art": "cloth", "color": Color(0.86, 0.8, 0.64)},
	&"golem_plating": {"name": "Cracked Golem Plating", "desc": "A shed plate from a Synod construct.", "factions": ["synod", "directorate"], "sell": 6, "yields": [[&"alloy", 2]], "art": "scrap", "color": Color(0.5, 0.58, 0.72)},
	&"tusk_charm": {"name": "Tusk Charm", "desc": "Orc luck, strung on sinew.", "factions": ["orcs"], "sell": 5, "yields": [[&"stone", 1], [&"leather", 1]], "art": "trinket", "color": Color(0.88, 0.84, 0.7)},
	&"patched_tabard": {"name": "Patched Tabard", "desc": "A watchman's coat, mended past counting.", "factions": ["freeholds"], "sell": 3, "yields": [[&"fabric", 2]], "art": "cloth", "color": Color(0.42, 0.5, 0.66)},
	&"brimstone_shard": {"name": "Brimstone Shard", "desc": "Smells of the Legion's forges.", "factions": ["karvis_legion"], "sell": 5, "yields": [[&"sulfur", 2]], "art": "crystal", "color": Color(0.9, 0.78, 0.3)},
	&"blackened_links": {"name": "Blackened Chain Links", "desc": "Scorched mail from a Legion hauberk.", "factions": ["karvis_legion"], "sell": 5, "yields": [[&"metal", 2]], "art": "scrap", "color": Color(0.3, 0.28, 0.3)},
	&"grave_trinket": {"name": "Grave Trinket", "desc": "Something the Hollowed still clutch.", "factions": ["hollowed"], "sell": 6, "yields": [[&"metal", 1], [&"gem", 1]], "art": "trinket", "color": Color(0.6, 0.64, 0.58)},
	&"mouldering_shroud": {"name": "Mouldering Shroud", "desc": "Grave cloth. The weave holds, mostly.", "factions": ["hollowed"], "sell": 2, "yields": [[&"fabric", 1]], "art": "cloth", "color": Color(0.48, 0.46, 0.38)},
	&"bile_etched_buckle": {"name": "Bile-Etched Buckle", "desc": "Swallowed, chewed and spat out by the Maw.", "factions": ["maw"], "sell": 4, "yields": [[&"metal", 1], [&"leather", 1]], "art": "scrap", "color": Color(0.55, 0.62, 0.4)},
	&"aether_cluster": {"name": "Aether Shard Cluster", "desc": "Crystal grown where the Aether runs thick.", "factions": ["refined_aetherial", "aether_touched"], "sell": 8, "yields": [[&"gem", 1], [&"mineral", 1]], "art": "crystal", "color": Color(0.62, 0.5, 0.95)},
	&"gizzard_stones": {"name": "Gizzard Stones", "desc": "Smooth pebbles from a beast's gut.", "factions": ["beasts"], "sell": 2, "yields": [[&"stone", 2]], "art": "crystal", "color": Color(0.6, 0.56, 0.5)},
	&"burr_matted_tuft": {"name": "Burr-Matted Tuft", "desc": "Fur and thistle, good for felting.", "factions": ["beasts"], "sell": 2, "yields": [[&"fabric", 1], [&"herb", 1]], "art": "cloth", "color": Color(0.5, 0.42, 0.3)},
	&"fuel_can": {"name": "Dented Fuel Can", "desc": "Half full and leaking. Smells of the motor pool.", "factions": ["directorate", "freeholds"], "sell": 5, "yields": [[[&"crude_oil", &"coal_coke", &"refined_naphtha", &"frost_cordite", &"rime_tar"], 1]], "art": "scrap", "color": Color(0.6, 0.3, 0.2)},
	&"coal_sack": {"name": "Sooty Coal Sack", "desc": "Fuel for a camp forge.", "factions": ["unchartered", "orcs", "karvis_legion", "freeholds"], "sell": 3, "yields": [[[&"coal", &"coal_coke", &"fluxed_coal"], 1]], "art": "pouch", "color": Color(0.24, 0.22, 0.22)},
	&"power_cell": {"name": "Cracked Power Cell", "desc": "Still sparks if you shake it.", "factions": ["directorate", "synod"], "sell": 7, "yields": [[&"metal", 1], [[&"voltaic_slurry"], 1]], "art": "scrap", "color": Color(0.35, 0.62, 0.78)},
	&"weeping_vial": {"name": "Weeping Vial", "desc": "Liquid Aether beads through the glass.", "factions": ["refined_aetherial", "aether_touched"], "sell": 8, "yields": [[&"gem", 1], [[&"aether_distillate"], 1]], "art": "crystal", "color": Color(0.5, 0.6, 0.98)},
	&"grave_lamp": {"name": "Grave Lamp", "desc": "The pitch inside burns without light.", "factions": ["hollowed"], "sell": 5, "yields": [[&"metal", 1], [[&"grave_pitch"], 1]], "art": "trinket", "color": Color(0.32, 0.36, 0.3)},
	&"pallid_flask": {"name": "Pallid Flask", "desc": "White fumes, cold to breathe.", "factions": ["hollowed", "maw"], "sell": 5, "yields": [[&"herb", 1], [[&"pallid_ether"], 1]], "art": "pouch", "color": Color(0.86, 0.88, 0.84)},
	&"foraged_bundle": {"name": "Foraged Bundle", "desc": "Wild herbs, gathered or grazed.", "factions": ["beasts", "unchartered", "orcs"], "sell": 3, "yields": [[[&"sour_grass", &"bitter_lovage", &"cucorel"], 1]], "art": "cloth", "color": Color(0.4, 0.56, 0.3)},
	&"tarnished_trinket": {"name": "Tarnished Trinket", "desc": "Some small, dull keepsake.", "factions": [], "sell": 3, "yields": [[&"metal", 1]], "art": "trinket", "color": Color(0.66, 0.6, 0.48)},
}

const PREFIX := "loot_"

static func key(id: StringName, tier: int) -> StringName:
	return StringName("%s%s#%d" % [PREFIX, id, tier])

static func is_loot(content) -> bool:
	return content is StringName and String(content).begins_with(PREFIX) and DEFS.has(id_of(content))

static func id_of(k) -> StringName:
	var s := String(k).trim_prefix(PREFIX)
	var cut := s.find("#")
	return StringName(s if cut < 0 else s.substr(0, cut))

static func tier_of(k) -> int:
	var s := String(k)
	var cut := s.find("#")
	return clampi(int(s.substr(cut + 1)), 0, Constants.CraftedRarity.DIVINE) if cut >= 0 else 0

static func def_of(k) -> Dictionary:
	return DEFS.get(id_of(k), {})

static func name_of(k) -> String:
	return "%s %s" % [RarityText.crafted_name(tier_of(k)), def_of(k).get("name", "Loot")]

static func description_of(k) -> String:
	return String(def_of(k).get("desc", ""))

static func color_of(k) -> Color:
	return Constants.CRAFTED_RARITY_COLOR.get(tier_of(k), Color.WHITE)

## Copper one unit sells for.
static func sell_price(k) -> int:
	return roundi(float(def_of(k).get("sell", 1)) * Constants.LOOT_TIER_SELL_MULT[tier_of(k)])

## The loot ids a faction carries (the generic trinket when none name it).
static func ids_for(faction: String) -> Array[StringName]:
	var result: Array[StringName] = []
	for id in DEFS:
		if (DEFS[id]["factions"] as Array).has(faction):
			result.append(id)
	if result.is_empty():
		result.append(&"tarnished_trinket")
	return result

## A loot key for this enemy, or &"" on a miss.
static func roll_for(definition: EnemyDefinition, level: int, rarity_mult: float, rng: RandomNumberGenerator = null) -> StringName:
	var ids := ids_for(definition.faction if definition else "")
	var i := (rng.randi() if rng else randi()) % ids.size()
	return key(ids[i], roll_tier(level, rarity_mult, rng))

## Centred on the Area Level's band: mostly that tier, sometimes one below,
## and one or two above more often with Item Rarity.
static func roll_tier(level: int, rarity_mult: float, rng: RandomNumberGenerator = null) -> int:
	var centre := RarityScore.tier_for(level * Constants.LOOT_TIER_PER_LEVEL)
	var r := rng.randf() if rng else randf()
	var up := 0.12 * maxf(rarity_mult, 1.0)
	var shift := 0
	if r < up * 0.25:
		shift = 2
	elif r < up:
		shift = 1
	elif r > 0.75:
		shift = -1
	return scarcity_step(clampi(centre + shift, 0, Constants.CraftedRarity.DIVINE), rarity_mult, rng)

## High tiers stay scarce even in their own zones: each LOOT_TIER_KEEP check a
## tier fails drops the loot one tier; Item Rarity multiplies the chance.
static func scarcity_step(tier: int, rarity_mult: float, rng: RandomNumberGenerator = null) -> int:
	var lift := clampf(rarity_mult, 1.0, Constants.LOOT_KEEP_RARITY_MAX)
	while tier > 0:
		var keep := Constants.LOOT_TIER_KEEP[tier] * lift
		if (rng.randf() if rng else randf()) < keep:
			break
		tier -= 1
	return tier

## What one unit breaks down into at most: material id -> units.
static func yields(k) -> Dictionary:
	var result := {}
	var tier := tier_of(k)
	for y in def_of(k).get("yields", []):
		if y[0] is Array:
			var open: Array = (y[0] as Array).filter(func(m: StringName) -> bool: return MaterialCatalog.tier_of(m) <= tier)
			for i in open.size():
				result[open[i]] = int(result.get(open[i], 0)) + int(y[1]) + open.size() - 1 - i
			continue
		var id := _material_for(StringName(y[0]), tier, String(k))
		if id != &"":
			result[id] = int(result.get(id, 0)) + int(y[1])
	return result

## A category picks the material of that category whose tier is closest at or
## under the loot's, else its lowest tier (stable per loot key, so the screen
## can promise it).
static func _material_for(want: StringName, tier: int, salt: String) -> StringName:
	if MaterialCatalog.IDS.has(want):
		return want
	var lowest := Constants.CraftedRarity.DIVINE
	for def in MaterialCatalog.all():
		if not def.is_trophy() and def.holding_only == &"" and def.category_key() == want:
			lowest = mini(lowest, MaterialCatalog.tier_of(def.id))
	tier = maxi(tier, lowest)
	var best: Array[StringName] = []
	var best_tier := -1
	for def in MaterialCatalog.all():
		if def.is_trophy() or def.holding_only != &"" or def.category_key() != want:
			continue
		var t := MaterialCatalog.tier_of(def.id)
		if t > tier or t < best_tier:
			continue
		if t > best_tier:
			best = []
			best_tier = t
		best.append(def.id)
	if best.is_empty():
		return &""
	return best[absi(hash(salt + String(want))) % best.size()]

## Rolls a salvage of count units: material id -> units returned.
static func salvage(k, count: int, progress: CraftingProgress, rng: RandomNumberGenerator = null) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.seed = hash("%d|loot|%s" % [progress.nonce, k])
	progress.nonce += 1
	var per := yields(k)
	var returned := {}
	for id in per:
		var n := 0
		for i in int(per[id]) * count:
			if rng.randf() < Constants.LOOT_SALVAGE_CHANCE:
				n += 1
		if n > 0:
			returned[id] = n
	return returned
