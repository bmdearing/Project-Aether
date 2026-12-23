extends RefCounted
class_name Pairings
## Named material pairings: two materials in one crafted item (any slots,
## sockets and fuel included) give it one extra effect, run by PairingEffects.
## An item has one pairing; its strength grows with item level only, so common
## materials stay useful. Players learn them from clues: a material's card
## hints at its partner until both have been owned (CraftingProgress).

## kind: "weapon", "shield" or "armour" (helmet, body, gloves, boots).
## clues: how the other material's card describes each one.
## min..max: the effect's number from item level 1 to TOP_LEVEL.
const PAIRS := {
	&"moonwound": {"name": "Moonwound", "materials": [&"silver", &"bloodstone"], "clues": ["a pale metal", "a dark green gem"], "kind": "weapon",
		"text": "Hits on Bleeding enemies restore Life equal to %s%% of the damage dealt", "min": 2.0, "max": 4.0},
	&"thunderhead": {"name": "Thunderhead", "materials": [&"copper", &"topaz"], "clues": ["a reddish metal", "a golden gem"], "kind": "weapon",
		"text": "Shocking an enemy arcs to another within 6 metres, dealing %s%% of your strongest recent hit as Lightning damage and Shocking it, at most once a second", "min": 40.0, "max": 80.0},
	&"brimstone": {"name": "Brimstone", "materials": [&"iron", &"sulfur"], "clues": ["a plain grey metal", "a yellow mineral"], "kind": "weapon",
		"text": "Enemies that die Ignited burst for %s%% of your strongest recent hit as Fire damage within 3.5 metres and Ignite those hit", "min": 40.0, "max": 80.0},
	&"cold_quench": {"name": "Cold Quench", "materials": [&"steel", &"frost_cordite"], "clues": ["a common alloy", "a freezing fuel"], "kind": "weapon",
		"text": "Critical hits build up Chill as if they dealt %s%% of their damage as Cold", "min": 60.0, "max": 120.0},
	&"rootbound": {"name": "Rootbound", "materials": [&"oak", &"moss_agate"], "clues": ["a sturdy wood", "a mossy gem"], "kind": "shield",
		"text": "Regenerate %s%% of maximum Life per second while your shield is raised", "min": 1.5, "max": 3.0},
	&"burial_shroud": {"name": "Burial Shroud", "materials": [&"salt", &"linen"], "clues": ["a white mineral", "a plain, light cloth"], "kind": "armour",
		"text": "Ailments on you last %s%% less time", "min": 25.0, "max": 45.0},
	&"stormsail": {"name": "Stormsail", "materials": [&"canvas", &"stormhide"], "clues": ["a heavy sailcloth", "a hide that crackles"], "kind": "armour",
		"text": "Move %s%% faster for 3 seconds after a dash", "min": 15.0, "max": 25.0},
	&"nightfall": {"name": "Nightfall", "materials": [&"darksteel", &"black_dragonhide"], "clues": ["a near-black alloy", "the darkest of hides"], "kind": "weapon",
		"text": "Hits on unhurt enemies deal %s%% more damage", "min": 30.0, "max": 50.0},
}
const TOP_LEVEL := 100.0
const COLOR := Color(0.45, 0.88, 0.78)
const KIND_TEXT := {"weapon": "in a weapon", "shield": "in a shield", "armour": "in a piece of armour"}

static func has(id: StringName) -> bool:
	return PAIRS.has(id)

static func name_of(id: StringName) -> String:
	return PAIRS[id]["name"] if has(id) else ""

## The pairings a material is part of.
static func with_material(material: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	for id: StringName in PAIRS:
		if (PAIRS[id]["materials"] as Array).has(material):
			result.append(id)
	return result

static func partner(id: StringName, material: StringName) -> StringName:
	var pair: Array = PAIRS[id]["materials"]
	return pair[1] if pair[0] == material else pair[0]

## "Pairs with a dark green gem, in a weapon."
static func clue(id: StringName, material: StringName) -> String:
	var pair: Dictionary = PAIRS[id]
	var other: String = pair["clues"][1 if pair["materials"][0] == material else 0]
	return "Pairs with %s, %s." % [other, KIND_TEXT[pair["kind"]]]

## The effect's number for an item level, before a smaller piece's share.
static func value_at(id: StringName, level: int) -> float:
	var pair: Dictionary = PAIRS[id]
	return lerpf(pair["min"], pair["max"], clampf(level / TOP_LEVEL, 0.0, 1.0))

## The number on an item: helmets, gloves and boots carry their PIECE_SHARE.
static func value_of(item: Item) -> float:
	if item == null or not has(item.pairing):
		return 0.0
	var share := 1.0
	if PAIRS[item.pairing]["kind"] == "armour":
		share = float(CraftResolver.PIECE_SHARE.get(item.equip_slot, 1.0))
	return value_at(item.pairing, item.item_level) * share

static func text_of(id: StringName, value: float) -> String:
	return String(PAIRS[id]["text"]) % String.num(value, 1).trim_suffix(".0")

## ---- Crafting ---------------------------------------------------------------

static func fits(id: StringName, style: StyleDef) -> bool:
	match PAIRS[id]["kind"]:
		"weapon":
			return style.is_weapon()
		"shield":
			return style.equipment_slot == Constants.EquipmentSlot.OFFHAND
	return style.equipment_slot in [Constants.EquipmentSlot.HELMET, Constants.EquipmentSlot.BODY_ARMOUR, Constants.EquipmentSlot.GLOVES, Constants.EquipmentSlot.BOOTS]

## Material id -> the plan's slots holding it: roles, "fuel", "gem0"... A
## Damascus billet counts as both its metals.
static func slots_by_material(plan: CraftPlan) -> Dictionary:
	var result := {}
	for role: StringName in plan.picks:
		var key: StringName = plan.picks[role]
		if key == &"":
			continue
		for k: StringName in (Damascus.metals_of(key) if Damascus.is_billet(key) else ([key] as Array[StringName])):
			(result.get_or_add(MaterialCatalog.id_of(k), []) as Array).append(role)
	if plan.fuel != &"":
		(result.get_or_add(MaterialCatalog.id_of(plan.fuel), []) as Array).append(&"fuel")
	for i in plan.gems.size():
		(result.get_or_add(MaterialCatalog.id_of(plan.gems[i]), []) as Array).append(StringName("gem%d" % i))
	return result

## Every pairing the plan's materials make, in PAIRS order.
static func matches(plan: CraftPlan) -> Array[StringName]:
	var result: Array[StringName] = []
	var held := slots_by_material(plan)
	for id: StringName in PAIRS:
		if fits(id, plan.style) and (PAIRS[id]["materials"] as Array).all(func(m: StringName) -> bool: return held.has(m)):
			result.append(id)
	return result

## The one pairing the craft gets: the player's choice, else the first.
static func active(plan: CraftPlan) -> StringName:
	var found := matches(plan)
	if found.has(plan.pairing):
		return plan.pairing
	return found[0] if not found.is_empty() else &""

## A found pairing that putting material in slot would complete, or &"": its
## partner sits in another slot and the material isn't in yet.
static func completes(plan: CraftPlan, slot: StringName, material: StringName, progress: CraftingProgress) -> StringName:
	var held := slots_by_material(plan)
	if (held.get(material, []) as Array).any(func(s: StringName) -> bool: return s != slot):
		return &""
	for id in with_material(material):
		if progress.pairing_found(id) and fits(id, plan.style) and (held.get(partner(id, material), []) as Array).any(func(s: StringName) -> bool: return s != slot):
			return id
	return &""

## Notes every pairing material the player holds now.
static func scan(progress: CraftingProgress, source: MaterialSource) -> void:
	for id: StringName in PAIRS:
		if progress.pairing_found(id):
			continue
		for m: StringName in PAIRS[id]["materials"]:
			if not progress.seen_materials.has(m) and source.count(m) > 0:
				progress.note_material(m)
