extends RefCounted
class_name CorruptionSystem
## Stone of Vharos: No Change or Resocket, at equal odds (TIER_WEIGHTS).
##   No Change - nothing happens; the item is still corrupted.
##   Resocket  - the socket count is rerolled, past the usual limit: up to 6
##               on two-handed weapons, 4 on everything else; jewellery keeps
##               its own limit.
## Shuffle and Overflow (reroll or add explicit modifiers) were retired with
## gear modifiers. A result that can't change this item falls back to No
## Change. CraftingSystem.corrupt() wraps corrupt() below.

enum OutcomeTier { NOTHING = 1, RESOCKET = 4 }

const TIER_WEIGHTS := {
	OutcomeTier.NOTHING: 50,
	OutcomeTier.RESOCKET: 50,
}
const TIER_NAMES := {1: "No Change", 4: "Resocketed"}
const TIER_OUTCOMES := {4: "Resocket"}

## Socket ceilings a Resocket can reach.
const RESOCKET_TWO_HANDED := 6
const RESOCKET_OTHER := 4

static func corrupt(item: Item, power_level: int = 1) -> CorruptionOutcome:
	if item == null:
		return CorruptionOutcome.new(false, "Nothing to corrupt.")
	if item is PerkOrb:
		return CorruptionOutcome.new(false, "Infrequent Orbs can't be corrupted.")
	if item.is_corrupted:
		return CorruptionOutcome.new(false, "Item is already corrupted")
	if not item.is_craftable and item.rarity < Constants.ItemRarity.UNIQUE:
		return CorruptionOutcome.new(false, "This item was already corrupted beyond further chaos.")

	var tier := _roll_tier()
	var outcome := _apply_tier(tier, item, power_level)
	item.is_corrupted = true
	# A corrupted item can't be crafted further.
	item.is_craftable = false
	EventBus.corruption_applied.emit(item, outcome.outcome_name, outcome.tier)
	return outcome

static func _roll_tier() -> int:
	var total := 0
	for w in TIER_WEIGHTS.values():
		total += w
	var roll := randi() % total
	var cumulative := 0
	for tier in TIER_WEIGHTS:
		cumulative += TIER_WEIGHTS[tier]
		if roll < cumulative:
			return tier
	return OutcomeTier.NOTHING

static func _apply_tier(tier: int, item: Item, power_level: int) -> CorruptionOutcome:
	var result := CorruptionOutcome.new()
	result.tier = OutcomeTier.NOTHING
	result.outcome_name = "No Change"
	if TIER_OUTCOMES.has(tier):
		var before := ItemSerializer.to_dict(item)
		_instantiate(TIER_OUTCOMES[tier]).apply(item, power_level)
		if ItemSerializer.to_dict(item) != before:
			result.tier = tier
			result.outcome_name = TIER_NAMES[tier]
	return result

static func _instantiate(outcome_name: String) -> CorruptionOutcome:
	match outcome_name:
		"Resocket": return CorruptionOutcome.Resocket.new()
	return CorruptionOutcome.new()

## The highest socket count a Resocket can give this item.
static func resocket_cap(item: Item) -> int:
	if item.fixed_sockets() > 0 or ItemRoller.get_socket_cap(item) <= 0:
		return 0
	if item.is_jewellery():
		return ItemRoller.get_socket_cap(item)
	var two_handed := item is Weapon and (item as Weapon).is_two_handed
	return RESOCKET_TWO_HANDED if two_handed else RESOCKET_OTHER

## What each outcome does, for the Wiki.
const DESCRIPTIONS := {
	"NoChange": "Nothing happens; the item is still corrupted.",
	"Resocket": "Rerolls the socket count past the usual limit: up to 6 on two-handed weapons and 4 on everything else. Jewellery keeps its own limit.",
}

## Outcome names by tier (1-4), as the Wiki lists them.
static func outcomes_in_tier(tier: int) -> Array:
	match tier:
		OutcomeTier.NOTHING: return ["NoChange"]
		OutcomeTier.RESOCKET: return ["Resocket"]
	return []

## Chance a Stone of Vharos rolls this outcome, before outcomes that can't
## change the item fall back to No Change.
static func outcome_chance(outcome_name: String) -> float:
	var total := 0.0
	for w in TIER_WEIGHTS.values():
		total += w
	for tier in TIER_WEIGHTS:
		if outcomes_in_tier(tier).has(outcome_name):
			return TIER_WEIGHTS[tier] / total
	return 0.0

## Whether an outcome can change an item of this base.
static func can_change(outcome_name: String, base: Item) -> bool:
	match outcome_name:
		"Resocket":
			return resocket_cap(base) > 0
	return true
