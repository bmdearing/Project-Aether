extends RefCounted
class_name ItemSerializer
## Full-data (not just resource_path) serialize/deserialize for rolled
## Items. A rolled item (ItemRoller.roll(), Resource.duplicate() under
## the hood) has no resource_path for the usual path-based persistence to
## reference. Hand-authored items still use resource_path as before (see
## EquipmentComponent.get_all_equipped_refs()) - this only kicks in for
## an item whose resource_path is empty.
##
## Centralized here rather than spread across Item/Weapon/Armor/Shield -
## GDScript static funcs aren't polymorphic, so a single loader needs to
## branch on type to know which subclass to instantiate.

## v4.8 stat rename (Prowess/Finesse/Resolve -> Strength/Agility/Intellect)
## for saves written before it. Used by from_dict() here and by
## SlateSerializer. Keys are exact matches; text replaces whole capitalized
## words only, so verbs like "resolved" are untouched.
const STAT_KEY_RENAMES := {
	"flat_prowess": "flat_strength",
	"flat_finesse": "flat_agility",
	"flat_resolve": "flat_intellect",
	"generic_of_prowess": "generic_of_strength",
	"generic_of_finesse": "generic_of_agility",
	"generic_of_resolve": "generic_of_intellect",
}
const STAT_WORD_RENAMES := {"Prowess": "Strength", "Finesse": "Agility", "Resolve": "Intellect"}

## Base defence revisions: 2 = v4.94 multiplied every Armour base (and flat
## Armour rolls) by ARMOUR_RESCALE and rebalanced hybrids; 3 = v4.95 halved
## Ward; 4 = v5.5 put Armour, Evasion and Ward bases on one small curve
## (tools/rescale_defence_bases.pl) with levelled flat-defence tables; 5 = v5.5.2
## showed Armour x5 and Evasion x7.5 (Evasion > Armour > Ward). Items
## saved before the current one take their base's defences on load.
const ARMOUR_SCALE_VERSION := 5
## v5.5 flat defence modifiers, re-fitted on load (_migrate_v55_modifiers()).
const FLAT_DEFENCE_KEYS := ["flat_armor", "flat_evasion", "flat_ward"]
const ARMOUR_RESCALE := 3124.0 / 417.0

static func migrate_stat_key(key: String) -> String:
	return STAT_KEY_RENAMES.get(key, key)

static func migrate_stat_text(text: String) -> String:
	text = text.replace("more Damage over Time (rare)", "to Damage over Time Multiplier")
	for old_word in STAT_WORD_RENAMES:
		if text.contains(old_word):
			var regex := RegEx.create_from_string("\\b%s\\b" % old_word)
			text = regex.sub(text, STAT_WORD_RENAMES[old_word], true)
	return text

static func to_dict(item: Item) -> Dictionary:
	if item == null:
		return {}
	var affixes := []
	for affix in item.affixes:
		affixes.append(affix_to_dict(affix))
	var d := {
		"class": _class_tag(item),
		"item_id": item.item_id,
		"display_name": item.display_name,
		"rarity": item.rarity,
		"equip_slot": item.equip_slot,
		"max_sockets": item.max_sockets,
		"flavor_text": item.flavor_text,
		"unique_id": item.unique_id,
		"perks": item.perks.duplicate(),
		"affixes": affixes,
		"is_corrupted": item.is_corrupted,
		"mark": item.mark,
		"is_craftable": item.is_craftable,
		"sockets": item.sockets,
		"sockets_rolled": item.sockets_rolled,
		"quality": item.quality,
		"quality_cap_bonus": item.quality_cap_bonus,
		"craft_count": item.craft_count,
		"base_line_id": item.base_line_id,
		"item_level": item.item_level,
		"base_level": item.base_level,
		"tier_ladder": ItemRoller.TIER_LADDER_VERSION,
		"mod_range": 1,
		"armour_scale": ARMOUR_SCALE_VERSION,
	}
	if not item.socketed.is_empty():
		d["socketed"] = item.socketed.map(func(j: Item): return to_dict(j))
	if item is Gem:
		d["gem_kind"] = item.kind
		d["gem_grade"] = item.grade
	if item is PerkOrb:
		d["source_slot"] = item.source_slot
	if item is Lens:
		d["radius"] = item.radius
		d["radius_mod"] = item.radius_mod
		d["radius_value"] = item.radius_value
		d["radius_tag"] = item.radius_tag
		d["granted_ability"] = item.granted_ability
	if item is SkillTome:
		d["ability_id"] = item.ability_id
		d["ability_path"] = item.ability_path
	elif item is AmmoPack:
		d["ammo_type"] = item.ammo_type
		d["amount"] = item.amount
	elif item is FigmentItem:
		d["tier"] = item.tier
		d["depth"] = item.depth
		d["enemy_damage_multiplier"] = item.enemy_damage_multiplier
		d["enemy_health_multiplier"] = item.enemy_health_multiplier
		d["loot_quantity_multiplier"] = item.loot_quantity_multiplier
		d["loot_rarity_multiplier"] = item.loot_rarity_multiplier
		d["pack_size_multiplier"] = item.pack_size_multiplier
		d["tileset_id"] = item.tileset_id
	elif item is Weapon:
		d["weapon_type"] = item.weapon_type
		d["base_damage_min"] = item.base_damage_min
		d["base_damage_max"] = item.base_damage_max
		d["rolled_base_damage"] = item.rolled_base_damage
		d["honed"] = item.honed
		d["native_damage_type"] = item.native_damage_type
		d["infused_damage_type"] = item.infused_damage_type
		d["is_two_handed"] = item.is_two_handed
		d["is_ranged"] = item.is_ranged
		d["ammo_type"] = item.ammo_type
		d["magazine_size"] = item.magazine_size
		d["fire_mode"] = item.fire_mode
		d["pellet_count"] = item.pellet_count
		d["pellet_spread_degrees"] = item.pellet_spread_degrees
		d["fire_rate"] = item.fire_rate
		d["cycle_time"] = item.cycle_time
		d["reload_time"] = item.reload_time
		d["reload_per_shell"] = item.reload_per_shell
		d["skill_ids"] = item.skill_ids
	elif item is Armor:
		d["armor_value"] = item.armor_value
		d["evasion_value"] = item.evasion_value
		d["ward_value"] = item.ward_value
	elif item is Shield:
		d["block_chance"] = item.block_chance
		d["armor_value"] = item.armor_value
		d["evasion_value"] = item.evasion_value
		d["ward_value"] = item.ward_value
	return d

## A rolled item's id is "<base id>_rolled_<n>" (ItemRoller.roll()). Its
## base supplies every field this file doesn't save - requirements, and on
## saves older than v4.23 the base line (which sets a shield's inventory
## size), item level and shield evasion/ward.
static func _base_for(item_id: String) -> Item:
	var cut := item_id.find("_rolled_")
	var base_id := item_id.substr(0, cut) if cut != -1 else item_id
	if base_id == "":
		return null
	for dir_path in ItemRoller.BASE_ITEM_DIRS:
		var path: String = dir_path + base_id + ".tres"
		if ResourceLoader.exists(path):
			return load(path) as Item
	return null

static func from_dict(d: Dictionary) -> Item:
	if d.is_empty():
		return null
	var item: Item
	var base := _base_for(d.get("item_id", ""))
	if base != null and _class_tag(base) == d.get("class", "Item"):
		item = base.duplicate(true)
	else:
		item = _new_of_class(d.get("class", "Item"))

	item.item_id = d.get("item_id", "")
	item.display_name = d.get("display_name", "")
	item.base_line_id = d.get("base_line_id", item.base_line_id)
	item.item_level = d.get("item_level", item.item_level)
	item.base_level = int(d.get("base_level", 0))
	item.rarity = d.get("rarity", 0)
	item.equip_slot = d.get("equip_slot", 0)
	item.max_sockets = d.get("max_sockets", 0)
	item.flavor_text = d.get("flavor_text", "")
	item.unique_id = d.get("unique_id", "")
	var perks := {}
	for id in d.get("perks", {}):
		if PerkCatalog.has(StringName(id)):
			perks[String(id)] = PerkCatalog.migrate_value(StringName(id), float(d["perks"][id]))
	item.perks = perks
	item.is_corrupted = d.get("is_corrupted", false)
	item.mark = clampi(int(d.get("mark", 0)), 0, Item.Mark.size() - 1) as Item.Mark
	item.is_craftable = d.get("is_craftable", true)

	var affixes: Array[ItemAffix] = []
	for a in d.get("affixes", []):
		# Sands of Time's old text-only Time Stop line: the stance is real now.
		if a.get("stat_key", "") == "unique_time_stop":
			continue
		if ItemRoller.REMOVED_WEAPON_AFFIXES.has(a.get("affix_id", "")):
			continue
		affixes.append(affix_from_dict(a))
	item.affixes = affixes
	if int(d.get("tier_ladder", 1)) < ItemRoller.TIER_LADDER_VERSION:
		_shift_to_new_tier_ladder(item)
	var defence_version := int(d.get("armour_scale", 1))
	var old_armour := defence_version < ARMOUR_SCALE_VERSION
	if defence_version < 2:
		for a in item.affixes:
			if a.stat_key == "flat_armor":
				a.value = roundf(a.value * ARMOUR_RESCALE)
				a.value_min *= ARMOUR_RESCALE
				a.value_max *= ARMOUR_RESCALE
				a.description = "%s (Tier %d)" % [ItemRoller.describe_value(CraftingResolver._template_for(a), a.stat_key, a.value), a.tier]
	if defence_version < 5:
		_migrate_v55_modifiers(item, base)
	# Tierless ranges (ModRange): older rolls move onto their band's stretch.
	if int(d.get("mod_range", 0)) < 1 and not item is Jewel and item.rarity < Constants.ItemRarity.UNIQUE:
		for a in item.affixes:
			if not a.is_implicit and a.tier > 0:
				ModRange.spread(a, item.item_level, item.equip_slot)
	item.sockets = d.get("sockets", 0)
	item.sockets_rolled = d.get("sockets_rolled", false)
	var jewels: Array[Item] = []
	for j in d.get("socketed", []):
		var jewel := from_dict(j)
		if jewel:
			jewels.append(jewel)
	item.socketed = jewels
	item.quality = d.get("quality", 0)
	item.quality_cap_bonus = d.get("quality_cap_bonus", 0)
	read_craft_state(item, d)

	if item is Gem:
		item.kind = int(d.get("gem_kind", 0))
		item.grade = int(d.get("gem_grade", 1))
	if item is PerkOrb:
		item.source_slot = int(d.get("source_slot", -1))
	if item is Lens:
		item.radius = int(d.get("radius", 2))
		item.radius_mod = d.get("radius_mod", "")
		item.radius_value = float(d.get("radius_value", 0.0))
		item.radius_tag = int(d.get("radius_tag", -1))
		item.granted_ability = str(d.get("granted_ability", ""))
	if item is SkillTome:
		item.ability_id = d.get("ability_id", "")
		item.ability_path = d.get("ability_path", "")
		# Merged spells: a tome of the old one teaches the one it joined.
		if SkillTome.MERGED.has(item.ability_id):
			var into: String = SkillTome.MERGED[item.ability_id]
			item.ability_id = into
			item.ability_path = "res://data/abilities/instances/%s.tres" % into
	elif item is AmmoPack:
		item.ammo_type = int(d.get("ammo_type", 0))
		item.amount = int(d.get("amount", 0))
	elif item is FigmentItem:
		item.tier = d.get("tier", 1)
		item.depth = int(d.get("depth", 0))
		item.enemy_damage_multiplier = d.get("enemy_damage_multiplier", 1.0)
		item.enemy_health_multiplier = d.get("enemy_health_multiplier", 1.0)
		item.loot_quantity_multiplier = d.get("loot_quantity_multiplier", 1.0)
		item.loot_rarity_multiplier = d.get("loot_rarity_multiplier", 1.0)
		item.pack_size_multiplier = d.get("pack_size_multiplier", 1.0)
		item.tileset_id = d.get("tileset_id", "")
	elif item is Weapon:
		item.weapon_type = d.get("weapon_type", "")
		item.base_damage_min = d.get("base_damage_min", 0.0)
		item.base_damage_max = d.get("base_damage_max", 0.0)
		item.rolled_base_damage = d.get("rolled_base_damage", 0.0)
		item.honed = d.get("honed", false)
		item.native_damage_type = d.get("native_damage_type", 0)
		item.infused_damage_type = d.get("infused_damage_type", -1)
		item.is_two_handed = d.get("is_two_handed", false)
		item.is_ranged = d.get("is_ranged", false)
		if d.has("magazine_size"):
			item.ammo_type = d.get("ammo_type", 0)
			item.magazine_size = d.get("magazine_size", 12)
			item.fire_mode = d.get("fire_mode", 0)
			item.pellet_count = d.get("pellet_count", 1)
			item.pellet_spread_degrees = d.get("pellet_spread_degrees", 0.0)
			item.fire_rate = d.get("fire_rate", 0.0)
			item.cycle_time = d.get("cycle_time", 0.0)
			item.reload_time = d.get("reload_time", 1.4)
			item.reload_per_shell = d.get("reload_per_shell", false)
		elif item.is_ranged:
			item.apply_ranged_profile()  # save from before the ammo fields existed
		var ids: Array[String] = []
		for s in d.get("skill_ids", []):
			ids.append(str(s))
		item.skill_ids = ids
	elif item is Armor:
		item.armor_value = d.get("armor_value", 0.0)
		item.evasion_value = d.get("evasion_value", 0.0)
		item.ward_value = d.get("ward_value", 0.0)
		if old_armour:
			_migrate_defences(item, base, defence_version < 2)
	elif item is Shield:
		item.block_chance = d.get("block_chance", 0.0)
		item.armor_value = d.get("armor_value", 0.0)
		item.evasion_value = d.get("evasion_value", item.evasion_value)
		item.ward_value = d.get("ward_value", item.ward_value)
		if old_armour:
			_migrate_defences(item, base, defence_version < 2)

	return item

static func _new_of_class(tag: String) -> Item:
	match tag:
		"Weapon": return Weapon.new()
		"Armor": return Armor.new()
		"Shield": return Shield.new()
		"FigmentItem": return FigmentItem.new()
		"SkillTome": return SkillTome.new()
		"AmmoPack": return AmmoPack.new()
		"Gem": return Gem.new()
		"PerkOrb": return PerkOrb.new()
		"Lens": return Lens.new()
		"Jewel": return Jewel.new()
	return Item.new()

static func _class_tag(item: Item) -> String:
	if item is PerkOrb:
		return "PerkOrb"
	if item is Gem:
		return "Gem"
	if item is Lens:
		return "Lens"
	if item is Jewel:
		return "Jewel"
	if item is SkillTome:
		return "SkillTome"
	if item is AmmoPack:
		return "AmmoPack"
	if item is Weapon:
		return "Weapon"
	if item is Armor:
		return "Armor"
	if item is Shield:
		return "Shield"
	if item is FigmentItem:
		return "FigmentItem"
	return "Item"

## Crafting fields shared with SlateSerializer. Retired tolerance and Edicts
## in old saves are ignored.
static func read_craft_state(target: Resource, d: Dictionary) -> void:
	target.craft_count = int(d.get("craft_count", 0))

## An armour or shield from an older defence revision: its base's current
## defences, or (without a base) Armour x ARMOUR_RESCALE.
static func _migrate_defences(item: Item, base: Item, rescale_armour: bool) -> void:
	if base != null and _class_tag(base) == _class_tag(item):
		for key in ["armor_value", "evasion_value", "ward_value"]:
			item.set(key, base.get(key))
	elif rescale_armour:
		item.set("armor_value", roundf(float(item.get("armor_value")) * ARMOUR_RESCALE))

## v5.5: flat Armour, Evasion and Ward keep their tier and place in the range
## on the new tables (Jewels on their own scaled ranges), implicits take the
## base's, and the old on/off Retaliate on Block becomes a 100% chance.
static func _migrate_v55_modifiers(item: Item, base: Item) -> void:
	for a in item.affixes:
		if FLAT_DEFENCE_KEYS.has(a.stat_key):
			if a.is_implicit:
				var source := _implicit_of(base, a.stat_key)
				if source:
					a.value = source.value
					a.value_min = source.value_min
					a.value_max = source.value_max
					a.description = source.description
			elif item is Jewel and a.tier > 0:
				_refit_jewel_affix(a)
			elif a.tier > 0:
				ItemRoller.retier(a, a.tier, item.equip_slot)
		elif a.stat_key == "retaliate_on_block" and a.value <= 1.0:
			a.value = 100.0
			a.value_min = 100.0
			a.value_max = 100.0
			a.description = "100%% chance to Retaliate on Block (Tier %d)" % a.tier if a.tier > 0 else "100% chance to Retaliate on Block"

static func _implicit_of(base: Item, stat_key: String) -> ItemAffix:
	if base == null:
		return null
	for a in base.affixes:
		if a.is_implicit and a.stat_key == stat_key:
			return a
	return null

static func _refit_jewel_affix(a: ItemAffix) -> void:
	for entry in ItemRoller.AFFIX_POOL:
		if entry["stat_key"] == a.stat_key:
			var at := inverse_lerp(a.value_min, a.value_max, a.value) if a.value_max > a.value_min else 1.0
			var r := JewelModifierPool.tier_range(entry["tier1_min"], entry["tier1_max"], a.tier)
			if ItemRoller.has_levelled_tiers(a.stat_key):
				r = Vector2(roundf(r.x), maxf(roundf(r.y), roundf(r.x)))
			a.value_min = r.x
			a.value_max = r.y
			a.value = roundf(lerpf(r.x, r.y, clampf(at, 0.0, 1.0)))
			a.description = "%s (Tier %d)" % [ItemRoller.describe_value(entry["desc"], a.stat_key, a.value), a.tier]
			return

## v4.83 put a new Tier 1 above gear's old five: an older save's gear tiers
## each move down one number (values stay as rolled). Jewels, Slates and
## Figments have ladders of their own.
static func _shift_to_new_tier_ladder(item: Item) -> void:
	if item is Jewel or item is FigmentItem:
		return
	for affix in item.affixes:
		if ItemRoller.gained_new_top_tier(affix):
			affix.description = affix.description.replace("(Tier %d)" % affix.tier, "(Tier %d)" % (affix.tier + 1))
			affix.tier += 1

static func affix_to_dict(affix: ItemAffix) -> Dictionary:
	return {
		"description": affix.description,
		"stat_key": affix.stat_key,
		"value": affix.value,
		"value_min": affix.value_min,
		"value_max": affix.value_max,
		"tier": affix.tier,
		"is_prefix": affix.is_prefix,
		"modifier_id": String(affix.modifier_id),
		"group": String(affix.group),
		"anchored": affix.anchored,
		"affix_id": affix.affix_id,
		"damage_type": affix.damage_type,
		"is_generic": affix.is_generic,
		"is_local": affix.is_local,
		"is_implicit": affix.is_implicit,
		"value_high": affix.value_high,
		"value_high_min": affix.value_high_min,
		"value_high_max": affix.value_high_max,
	}

static func affix_from_dict(a: Dictionary) -> ItemAffix:
	var affix := ItemAffix.new()
	affix.description = migrate_stat_text(a.get("description", ""))
	affix.stat_key = migrate_stat_key(a.get("stat_key", ""))
	affix.value = a.get("value", 0.0)
	affix.value_min = a.get("value_min", 0.0)
	affix.value_max = a.get("value_max", 0.0)
	affix.tier = a.get("tier", 0)
	affix.is_prefix = a.get("is_prefix", true)
	affix.modifier_id = StringName(a.get("modifier_id", ""))
	affix.group = StringName(a.get("group", ""))
	affix.anchored = a.get("anchored", false)
	affix.affix_id = a.get("affix_id", "")
	affix.damage_type = int(a.get("damage_type", -1))
	affix.is_generic = a.get("is_generic", false)
	affix.is_local = a.get("is_local", false)
	affix.is_implicit = a.get("is_implicit", false)
	affix.value_high = float(a.get("value_high", 0.0))
	affix.value_high_min = float(a.get("value_high_min", 0.0))
	affix.value_high_max = float(a.get("value_high_max", 0.0))
	affix.def = CraftingResolver.find_def(affix.modifier_id)
	return affix

## Old Cube Brand (removed in Rev2) item_id -> the currency it becomes when
## a save holding one loads.
const LEGACY_BRAND_CURRENCY := {
	"impel": &"brand_kinetic", "lancet": &"brand_piercing", "deflagrate": &"brand_explosive",
	"calcine": &"brand_fire", "quench": &"brand_cold", "galvanic": &"brand_lightning",
	"invoke": &"brand_aetheric", "efface": &"brand_entropic", "hollow": &"brand_pale",
	"anneal": &"brand_armor", "attenuate": &"brand_evasion", "occlude": &"brand_ward",
	"temper": &"brand_resistance", "inure": &"brand_resilience",
	"distill": &"brand_mana", "inscribe": &"brand_spell", "hone": &"brand_attack", "quicken": &"brand_speed",
	"render": &"recasting", "refine": &"tempering", "cleave": &"anchoring", "excise": &"severance",
	"bore": &"opening", "rectify": &"reckoning", "sever": &"absolution", "binder": &"brand_preservation",
}

## True if this saved item is an old Cube Brand (see legacy_brand_currency()).
static func is_legacy_brand(d: Dictionary) -> bool:
	return d.get("class", "") == "Brand"

static func legacy_brand_currency(d: Dictionary) -> StringName:
	return LEGACY_BRAND_CURRENCY.get(d.get("item_id", ""), &"")
