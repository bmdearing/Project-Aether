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
		"crafted_rarity": item.crafted_rarity,
		"rarity_score": item.rarity_score,
		"crafted_style": String(item.crafted_style),
		"pairing": String(item.pairing),
		"craft_materials": item.craft_materials.duplicate(),
		"craft_parts": _parts_to_data(item.craft_parts),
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
		"quality": item.quality,
		"quality_cap_bonus": item.quality_cap_bonus,
		"base_line_id": item.base_line_id,
		"item_level": item.item_level,
		"base_level": item.base_level,
	}
	if item is StyleRecipe:
		d["style_id"] = String(item.style_id)
	if item is MasterPlans:
		d["station"] = String(item.station)
	if item is InventoryBag:
		d["bag_grade"] = item.grade
	if item is Lens:
		d["radius"] = item.radius
		d["radius_mod"] = item.radius_mod
		d["radius_value"] = item.radius_value
		d["radius_tag"] = item.radius_tag
		d["granted_ability"] = item.granted_ability
	if item is SkillTome:
		d["ability_id"] = item.ability_id
		d["ability_path"] = item.ability_path
	elif item is FigmentItem:
		d["tier"] = item.tier
		d["depth"] = item.depth
		d["enemy_damage_multiplier"] = item.enemy_damage_multiplier
		d["enemy_health_multiplier"] = item.enemy_health_multiplier
		d["loot_rarity_multiplier"] = item.loot_rarity_multiplier
		d["pack_size_multiplier"] = item.pack_size_multiplier
		d["tileset_id"] = item.tileset_id
		d["is_hellscape"] = item.is_hellscape
	elif item is Weapon:
		d["weapon_type"] = item.weapon_type
		d["recipe"] = String(item.recipe)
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
		d["gun_maker"] = String(item.gun_maker)
		d["gun_perks"] = item.gun_perks.map(func(p: StringName) -> String: return String(p))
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
## base supplies every field this file doesn't save. Gear made when each line
## had a file per tier finds its base by line.
static func _base_for(item_id: String, line_id: String) -> Item:
	var cut := item_id.find("_rolled_")
	var base_id := item_id.substr(0, cut) if cut != -1 else item_id
	for id: String in [base_id, line_id]:
		if id == "" or id.contains("/"):
			continue
		for dir_path in ItemRoller.BASE_ITEM_DIRS + [ItemRoller.CRAFTED_BASE_DIR]:
			var path: String = dir_path + id + ".tres"
			if ResourceLoader.exists(path):
				return load(path) as Item
	return null

static func from_dict(d: Dictionary) -> Item:
	if d.is_empty():
		return null
	var item: Item
	var base := _base_for(d.get("item_id", ""), d.get("base_line_id", ""))
	if base != null and _class_tag(base) == d.get("class", "Item"):
		item = base.duplicate(true)
		item.level_curve = {}
		item.late_affixes = []
	else:
		item = _new_of_class(d.get("class", "Item"))

	item.item_id = d.get("item_id", "")
	item.display_name = d.get("display_name", "")
	item.base_line_id = d.get("base_line_id", item.base_line_id)
	item.item_level = d.get("item_level", item.item_level)
	item.base_level = int(d.get("base_level", 0))
	item.rarity = d.get("rarity", 0)
	item.crafted_rarity = int(d.get("crafted_rarity", 0)) as Constants.CraftedRarity
	item.rarity_score = float(d.get("rarity_score", 0.0))
	item.crafted_style = StringName(d.get("crafted_style", ""))
	item.pairing = StringName(d.get("pairing", ""))
	var used := {}
	var raw_used: Variant = d.get("craft_materials", {})
	if raw_used is Dictionary:
		for key in raw_used:
			used[StringName(key)] = int(raw_used[key])
	item.craft_materials = used
	item.craft_parts = _parts_from_data(d.get("craft_parts", []))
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
		affixes.append(affix_from_dict(a))
	item.affixes = affixes
	item.sockets = d.get("sockets", 0)
	item.quality = d.get("quality", 0)
	item.quality_cap_bonus = d.get("quality_cap_bonus", 0)

	if item is StyleRecipe:
		item.style_id = StringName(d.get("style_id", ""))
	if item is MasterPlans:
		item.station = StringName(d.get("station", ""))
	if item is InventoryBag:
		item.grade = int(d.get("bag_grade", 0))
	if item is Lens:
		item.radius = int(d.get("radius", 2))
		item.radius_mod = d.get("radius_mod", "")
		item.radius_value = float(d.get("radius_value", 0.0))
		item.radius_tag = int(d.get("radius_tag", -1))
		item.granted_ability = str(d.get("granted_ability", ""))
	if item is SkillTome:
		item.ability_id = d.get("ability_id", "")
		item.ability_path = d.get("ability_path", "")
	elif item is FigmentItem:
		item.tier = d.get("tier", 1)
		item.depth = int(d.get("depth", 0))
		item.enemy_damage_multiplier = d.get("enemy_damage_multiplier", 1.0)
		item.enemy_health_multiplier = d.get("enemy_health_multiplier", 1.0)
		item.loot_rarity_multiplier = d.get("loot_rarity_multiplier", 1.0)
		item.pack_size_multiplier = d.get("pack_size_multiplier", 1.0)
		item.tileset_id = d.get("tileset_id", "")
		item.is_hellscape = bool(d.get("is_hellscape", false))
	elif item is Weapon:
		item.weapon_type = d.get("weapon_type", "")
		item.recipe = StringName(d.get("recipe", ""))
		item.base_damage_min = d.get("base_damage_min", 0.0)
		item.base_damage_max = d.get("base_damage_max", 0.0)
		item.rolled_base_damage = d.get("rolled_base_damage", 0.0)
		item.honed = d.get("honed", false)
		item.native_damage_type = d.get("native_damage_type", 0)
		item.infused_damage_type = d.get("infused_damage_type", -1)
		item.is_two_handed = d.get("is_two_handed", false)
		item.is_ranged = d.get("is_ranged", false)
		item.ammo_type = d.get("ammo_type", 0)
		item.magazine_size = d.get("magazine_size", 12)
		item.fire_mode = d.get("fire_mode", 0)
		item.pellet_count = d.get("pellet_count", 1)
		item.pellet_spread_degrees = d.get("pellet_spread_degrees", 0.0)
		item.fire_rate = d.get("fire_rate", 0.0)
		item.cycle_time = d.get("cycle_time", 0.0)
		item.reload_time = d.get("reload_time", 1.4)
		item.reload_per_shell = d.get("reload_per_shell", false)
		item.gun_maker = StringName(d.get("gun_maker", ""))
		var gun_perks: Array[StringName] = []
		for p in d.get("gun_perks", []):
			gun_perks.append(StringName(str(p)))
		item.gun_perks = gun_perks
		var ids: Array[String] = []
		for s in d.get("skill_ids", []):
			ids.append(str(s))
		item.skill_ids = ids
		_merge_claymore(item)
	elif item is Armor:
		item.armor_value = d.get("armor_value", 0.0)
		item.evasion_value = d.get("evasion_value", 0.0)
		item.ward_value = d.get("ward_value", 0.0)
	elif item is Shield:
		item.block_chance = d.get("block_chance", 0.0)
		item.armor_value = d.get("armor_value", 0.0)
		item.evasion_value = d.get("evasion_value", item.evasion_value)
		item.ward_value = d.get("ward_value", item.ward_value)

	return item

## The Claymore was a type of its own, a little faster and harder hitting than
## the Greatsword it is now part of. The damage makes up the difference.
const CLAYMORE_DAMAGE := 1.16

static func _merge_claymore(weapon: Weapon) -> void:
	if weapon.weapon_type != "Claymore":
		return
	weapon.weapon_type = "Greatsword"
	weapon.base_damage_min = roundf(weapon.base_damage_min * CLAYMORE_DAMAGE)
	weapon.base_damage_max = roundf(weapon.base_damage_max * CLAYMORE_DAMAGE)

static func _new_of_class(tag: String) -> Item:
	match tag:
		"Weapon": return Weapon.new()
		"Armor": return Armor.new()
		"Shield": return Shield.new()
		"FigmentItem": return FigmentItem.new()
		"SkillTome": return SkillTome.new()
		"StyleRecipe": return StyleRecipe.new()
		"MasterPlans": return MasterPlans.new()
		"InventoryBag": return InventoryBag.new()
		"Lens": return Lens.new()
	return Item.new()

static func _class_tag(item: Item) -> String:
	if item is StyleRecipe:
		return "StyleRecipe"
	if item is MasterPlans:
		return "MasterPlans"
	if item is InventoryBag:
		return "InventoryBag"
	if item is Lens:
		return "Lens"
	if item is SkillTome:
		return "SkillTome"
	if item is Weapon:
		return "Weapon"
	if item is Armor:
		return "Armor"
	if item is Shield:
		return "Shield"
	if item is FigmentItem:
		return "FigmentItem"
	return "Item"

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
	affix.description = a.get("description", "")
	affix.stat_key = a.get("stat_key", "")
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
	return affix

## craft_parts as plain strings and numbers, so they survive JSON.
static func _parts_to_data(parts: Array) -> Array:
	var out := []
	for p: Dictionary in parts:
		var factors := []
		for f in p["factors"]:
			factors.append([String(f[0]), float(f[1])])
		var benefits := []
		for b: Dictionary in p["benefits"]:
			benefits.append({"stat_key": String(b["stat_key"]), "base": float(b["base"]), "level": float(b.get("level", 1.0)), "value": float(b["value"])})
		out.append({"role": String(p["role"]), "key": String(p["key"]), "factors": factors, "benefits": benefits})
	return out

static func _parts_from_data(raw: Variant) -> Array:
	var out := []
	if not raw is Array:
		return out
	for p in raw:
		if not p is Dictionary:
			continue
		var factors := []
		for f in p.get("factors", []):
			factors.append([String(f[0]), float(f[1])])
		var benefits: Array[Dictionary] = []
		for b in p.get("benefits", []):
			benefits.append({"stat_key": String(b.get("stat_key", "")), "base": float(b.get("base", 0.0)), "level": float(b.get("level", 1.0)), "value": float(b.get("value", 0.0))})
		out.append({"role": StringName(p.get("role", "")), "key": StringName(p.get("key", "")), "factors": factors, "benefits": benefits})
	return out
