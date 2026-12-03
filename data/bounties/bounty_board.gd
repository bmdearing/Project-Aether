extends RefCounted
class_name BountyBoard
## Groundwork for bounties: offer up an item and receive a bounty for it, a
## hunt against one creature type whose size and reward scale with what was
## given. Kept in GameState.bounties; nothing posts or pays them out yet.
## A bounty: {"type", "kills", "progress", "level", "reward_rarity"}.

const MAX_ACTIVE := 3
## Kills asked for, by the offered item's rarity (Normal .. Mythic).
const KILLS_BY_RARITY: Array[int] = [15, 20, 30, 45, 60, 80]
## Item Rarity on the reward roll, by the offered item's rarity.
const REWARD_RARITY: Array[float] = [0.2, 0.4, 0.8, 1.5, 2.5, 3.5]

static func can_offer(item: Item) -> bool:
	return item != null and GameState.bounties.size() < MAX_ACTIVE

## Takes the item and posts a bounty for it, or returns {} if it can't.
static func offer(item: Item, rng: RandomNumberGenerator = null) -> Dictionary:
	if not can_offer(item):
		return {}
	var types := CreatureType.ALL
	var type: String = types[(rng.randi() if rng else randi()) % types.size()]
	var r := clampi(int(item.rarity), 0, KILLS_BY_RARITY.size() - 1)
	var bounty := {
		"type": type,
		"kills": KILLS_BY_RARITY[r],
		"progress": 0,
		"level": item.item_level,
		"reward_rarity": REWARD_RARITY[r],
	}
	GameState.bounties.append(bounty)
	return bounty

## Counts a kill toward every bounty on its creature type; returns the
## bounties it finished (removed from the board).
static func record_kill(definition: EnemyDefinition) -> Array[Dictionary]:
	var done: Array[Dictionary] = []
	var type := CreatureType.of(definition)
	if type == "":
		return done
	for b: Dictionary in GameState.bounties:
		if b["type"] == type:
			b["progress"] = int(b["progress"]) + 1
			if int(b["progress"]) >= int(b["kills"]):
				done.append(b)
	for b in done:
		GameState.bounties.erase(b)
	return done
