extends RefCounted
class_name JewelRoller
## The 4-modifier, uncraftable jewel's name.
const GRAND_NAME := "Grand Jewel"
## Chance an Uncommon jewel rolls a second modifier, times Item Rarity.
const SECOND_MOD_CHANCE := 0.5
## Rolls a Jewel drop. Jewels are always Uncommon (1-2 modifiers, one prefix
## and one suffix): a mod-less Common jewel did nothing, so none drop.
## JEWEL_GRAND_CHANCE of drops is a Rare with two prefixes and two suffixes
## that can't be crafted. Item Rarity raises that chance, the odds of a
## second modifier and the modifiers' tiers.

static func roll(item_level: int = 1, loot_rarity_multiplier: float = 1.0, rng: RandomNumberGenerator = null) -> Jewel:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var jewel := Jewel.new()
	jewel.item_id = "jewel_rolled_%d" % rng.randi()
	jewel.display_name = Jewel.DISPLAY_NAME
	jewel.item_level = maxi(item_level, 1)
	var count := 0
	if rng.randf() < Constants.JEWEL_GRAND_CHANCE * loot_rarity_multiplier:
		jewel.rarity = Constants.ItemRarity.RARE
		jewel.is_craftable = false
		jewel.display_name = GRAND_NAME
		count = 4
	else:
		jewel.rarity = Constants.ItemRarity.UNCOMMON
		count = 2 if rng.randf() < minf(SECOND_MOD_CHANCE * loot_rarity_multiplier, 0.9) else 1
	add_random_modifiers(jewel, count, rng, loot_rarity_multiplier)
	return jewel

## Adds up to `count` modifiers, skipping groups already on the jewel and
## affix types that are full.
## rarity: Item Rarity, tilting each modifier toward its better tiers.
static func add_random_modifiers(jewel: Jewel, count: int, rng: RandomNumberGenerator, rarity: float = 1.0) -> void:
	var resolver := CraftingResolver.new(rng)
	var limits := jewel.get_affix_limits()
	for i in count:
		if jewel.affixes.size() >= jewel.get_total_limit():
			return
		var groups := jewel.affixes.map(func(a: ItemAffix): return a.get_group())
		var prefixes := jewel.affixes.filter(func(a: ItemAffix): return a.is_prefix).size()
		var suffixes := jewel.affixes.size() - prefixes
		var cands: Array[Dictionary] = []
		for def in JewelModifierPool.defs_for(jewel):
			if groups.has(def.group):
				continue
			var is_prefix := def.affix_type == ModifierDef.AffixType.PREFIX
			if (is_prefix and prefixes >= limits.x) or (not is_prefix and suffixes >= limits.y):
				continue
			var best := 1 << 30
			var worst := 0
			for tier in def.tiers:
				best = mini(best, tier.tier)
				worst = maxi(worst, tier.tier)
			for tier in def.tiers:
				var closeness := float(worst - tier.tier) / float(maxi(worst - best, 1))
				cands.append({"def": def, "tier": tier, "weight": maxi(roundi(tier.weight * Loot.tier_weight_scale(rarity, closeness)), 1)})
		if cands.is_empty():
			return
		jewel.affixes.append(resolver._roll_affix(resolver._pick(cands)))
