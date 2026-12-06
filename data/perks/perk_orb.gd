extends Item
class_name PerkOrb
## A Monster Infrequent perk taken off its item by an Orb of Extraction
## (`extraction`). Holds the perk, with its rolled value, in `perks`, and the
## slot it came from. Right-click it, then click another item for that slot
## to give the item the perk. Like gems it is currency: nothing crafts it.

@export var source_slot: int = -1

static func make(id: StringName, value: float, slot: int) -> PerkOrb:
	var orb := PerkOrb.new()
	orb.perks = {String(id): value}
	orb.source_slot = slot
	orb.rarity = Constants.ItemRarity.UNCOMMON
	orb.is_craftable = false
	orb.item_id = "perk_orb_%s_%d" % [id, randi()]
	orb.display_name = "Infrequent Orb of %s" % PerkCatalog.name_of(id)
	return orb

func get_item_type() -> StringName:
	return &"perk_orb"

func perk_id() -> StringName:
	return StringName(perks.keys()[0]) if not perks.is_empty() else &""

func perk_value() -> float:
	return float(perks.values()[0]) if not perks.is_empty() else 0.0

func slot_name() -> String:
	return String(MonsterInfrequentWiki.SLOT_NAMES.get(source_slot, "gear"))

## Takes the first perk off an MI into a new orb. Returns {"success",
## "message", "orb"}; the item is only changed on success.
static func extract(item: Item) -> Dictionary:
	if item == null or item is PerkOrb or not MonsterInfrequent.is_mi(item):
		return {"success": false, "message": "Only Monster Infrequents have a perk to take out."}
	var id := StringName(item.perks.keys()[0])
	var orb := make(id, float(item.perks[String(id)]), int(item.equip_slot))
	if not GameState.add_to_inventory(orb):
		return {"success": false, "message": "No room for the Infrequent Orb."}
	item.perks.erase(String(id))
	MonsterInfrequent.rename(item)
	return {"success": true, "message": "Took %s out of %s." % [PerkCatalog.name_of(id), item.display_name], "orb": orb}

## Why the orb can't go on item, or "" when it can.
func refusal(item: Item) -> String:
	var id := perk_id()
	if item == null or item is PerkOrb or not item.is_equipment():
		return "Infrequent Orbs go on gear."
	if item.rarity >= Constants.ItemRarity.UNIQUE:
		return "Uniques and Mythics can't take a perk."
	if item.is_corrupted:
		return "Corrupted items can't take a perk."
	if int(item.equip_slot) != source_slot or not PerkCatalog.fits(id, item):
		return "This perk only goes on a %s it can roll on." % slot_name()
	if item.perks.has(String(id)):
		return "%s already has %s." % [item.display_name, PerkCatalog.name_of(id)]
	if item.perks.size() >= MonsterInfrequent.MAX_PERKS:
		return "%s already has %d perks." % [item.display_name, MonsterInfrequent.MAX_PERKS]
	if PerkCatalog.is_boss(id) and item.perks.keys().any(func(p: String) -> bool: return PerkCatalog.is_boss(StringName(p))):
		return "An item takes one boss perk at most."
	return ""

## Gives item this orb's perk and renames it. The caller removes the orb.
func apply_to(item: Item) -> Dictionary:
	var why := refusal(item)
	if why != "":
		return {"success": false, "message": why}
	MonsterInfrequent.add_perk(item, perk_id(), perk_value())
	MonsterInfrequent.rename(item)
	return {"success": true, "message": "%s now has %s." % [item.display_name, PerkCatalog.name_of(perk_id())]}
