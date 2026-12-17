extends RefCounted
class_name CraftingSystem
## The physical crafting items: Tempering and the Stone of Vharos (a thin
## wrapper around CorruptionSystem.gd), map-mod crafts on Figments, and
## Figment empowering.

## Figment "affixes" are FigmentMods mods, not player stats, so empowering
## is its own Gold-priced action. It can't pass the highest tier a Figment
## can drop at (FigmentProgress.max_drop_tier()).
const EMPOWER_FIGMENT_GOLD_COST := 25

static func empower_figment(figment: FigmentItem) -> Dictionary:
	if figment == null:
		return {"success": false, "message": "No Figment selected."}
	if figment.is_levelling():
		if figment.depth >= FigmentProgress.max_drop_depth():
			return {"success": false, "message": "Clear Depth %d to empower past it." % figment.depth}
		figment.depth += 1
		return {"success": true, "message": "The Figment sinks deeper - now Depth %d." % figment.depth}
	if figment.tier >= FigmentProgress.max_drop_tier():
		return {"success": false, "message": "Complete a Tier %d Figment to empower past it." % figment.tier if figment.tier < FigmentMods.MAX_TIER else "This Figment is already Tier %d." % FigmentMods.MAX_TIER}
	figment.tier += 1
	FigmentRoller.strengthen(figment)
	return {"success": true, "message": "The Figment grows harder - now Tier %d." % figment.tier}

## ---- Tempering ---------------------------------------------------

## Raises a weapon's or armour piece's quality (weapons: 1% more weapon
## damage per point; armour and shields: 1% more base defences). Works on
## corrupted, Unique and Mythic items too.
static func temper(item: Item) -> Dictionary:
	if not (item is Weapon or item is Armor or item is Shield):
		return {"success": false, "message": "Tempering only works on weapons and armour."}
	if item.quality >= item.get_quality_cap():
		return {"success": false, "message": CurrencyText.error_message("QUALITY_CAPPED")}
	var before := item.quality
	item.quality = mini(item.get_quality_cap(), item.quality + randi_range(Constants.TEMPERING_QUALITY_GAIN.x, Constants.TEMPERING_QUALITY_GAIN.y))
	EventBus.item_quality_changed.emit(item)
	EventBus.item_stats_changed.emit(item)
	return {"success": true, "message": "Quality +%d%% (now %d%%)." % [item.quality - before, item.quality]}

## ---- Stone of Vharos (Corruption) ---------------------------------

static func corrupt(item: Item, power_level: int = 1) -> Dictionary:
	var outcome := CorruptionSystem.corrupt(item, power_level)
	if not outcome.success:
		return {"success": false, "message": outcome.reason, "destroyed": false}
	var message := "Corrupted: %s." % outcome.outcome_name
	if not item.is_craftable:
		message += " Only Tempering works on it now."
	EventBus.item_stats_changed.emit(item)
	return {"success": true, "message": message, "destroyed": false}

## ---- Figment map-mod crafts ---------------------------------------

## Works on a Figment's map mods (FigmentMods): add (+1), recast (one mod
## replaced), bleed (one removed), absolve (all removed), settle (values
## rerolled). Mods never pass the band's maximum count.
static func figment_craft(figment: FigmentItem, craft_id: StringName) -> void:
	var count := figment.affixes.size()
	match craft_id:
		&"add":
			_add_figment_mods(figment, 1)
		&"recast":
			var removed: ItemAffix = figment.affixes[randi() % count]
			figment.affixes.erase(removed)
			_add_figment_mods(figment, 1)
		&"bleed":
			figment.affixes.remove_at(randi() % count)
		&"absolve":
			figment.affixes = [] as Array[ItemAffix]
		&"settle":
			for affix in figment.affixes:
				affix.value = FigmentMods.roll_value(affix.stat_key, figment.tier)
				affix.description = FigmentMods.describe(affix.stat_key, affix.value, affix.damage_type)
	FigmentRoller._finish(figment)
	if figment.affixes.is_empty():
		figment.rarity = Constants.ItemRarity.COMMON

## Most mods a Figment can hold: its band's top count (plus the Figment Tree's extra mod).
static func figment_mod_cap(figment: FigmentItem) -> int:
	var band: Vector2i = FigmentMods.MOD_COUNT[figment.band()]
	return mini(band.y + int(FigmentTree.effect("figment_extra_mod")), FigmentMods.ids_for_tier(figment.tier).size())

## Adds up to `amount` mods the Figment doesn't have yet, within its cap.
static func _add_figment_mods(figment: FigmentItem, amount: int) -> void:
	var open := FigmentMods.ids_for_tier(figment.tier).filter(func(id: String): return figment.get_mod(id) == null)
	open.shuffle()
	for i in mini(amount, mini(open.size(), figment_mod_cap(figment) - figment.affixes.size())):
		FigmentRoller._set_mod(figment, open[i])
