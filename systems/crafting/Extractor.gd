extends RefCounted
class_name Extractor
## The Extractor (overhaul Phase E): rips every perk out of a Monster
## Infrequent and moves them, as one package, onto another item. The source
## item is destroyed. Refused before anything is consumed when the target
## can't hold the package (MonsterInfrequent.MAX_PERKS) or a perk doesn't fit it.

static func error(source: Item, target: Item) -> String:
	if source == null or target == null:
		return "Pick an infrequent and a target."
	if source == target:
		return "Needs two different items."
	if source is PerkOrb or target is PerkOrb:
		return "Infrequent Orbs can't be used here."
	if source.perks.is_empty():
		return "%s has no perk to extract." % source.display_name
	if not target.is_equipment():
		return "The target must be gear."
	if target.unique_id != "":
		return "Uniques and Mythics never take perks."
	if target.is_corrupted:
		return "Corrupted items can't take perks."
	var merged := target.perks.duplicate()
	for id in source.perks:
		merged[id] = true
	if merged.size() > MonsterInfrequent.MAX_PERKS:
		return "%s can't hold %d more perk%s (at most %d)." % [target.display_name, source.perks.size(), "" if source.perks.size() == 1 else "s", MonsterInfrequent.MAX_PERKS]
	for id in source.perks:
		if not PerkCatalog.fits(StringName(id), target):
			return "%s can't go on %s." % [PerkCatalog.name_of(StringName(id)), target.display_name]
	return ""

## Moves the perks (a perk both carry keeps the better roll). The caller
## destroys the source. False (nothing changed) on an error.
static func extract(source: Item, target: Item) -> bool:
	if error(source, target) != "":
		return false
	for id in source.perks:
		target.perks[id] = maxf(float(target.perks.get(id, 0.0)), float(source.perks[id]))
	source.perks = {}
	MonsterInfrequent.rename(target)
	return true
