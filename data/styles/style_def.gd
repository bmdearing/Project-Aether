extends Resource
class_name StyleDef
## A crafting recipe (overhaul Phase D): which base it makes and the material
## slots it takes. Slots are {role, allowed_categories, share, count_rule,
## optional?, as?}; role "fuel" is the fuel slot, whose share is the bonus it
## adds. "as" lists the material parts a slot reads benefits from, first that
## fits (jewellery's band, setting and chain); without it the slot's own role.

enum CountRule { ONE, INGOTS }

## Optional extra slots a style can offer (additions). They stay out of the
## rarity score and take no fuel bonus.
const ADDITIONS := {
	&"plating": {"role": &"plating", "allowed_categories": [&"metal", &"alloy"], "share": Constants.STYLE_ADDITION_SHARE, "optional": true, "as": [&"main"]},
	&"padding": {"role": &"padding", "allowed_categories": [&"fabric"], "share": Constants.STYLE_ADDITION_SHARE, "optional": true, "as": [&"liner"]},
	&"engraving": {"role": &"engraving", "allowed_categories": [&"stone", &"mineral", &"trophy"], "share": Constants.STYLE_ADDITION_SHARE, "optional": true, "as": [&"trim"]},
}

@export var id: StringName
@export var equipment_slot: Constants.EquipmentSlot = Constants.EquipmentSlot.BODY_ARMOUR
## The base line (Item.base_line_id) the style makes, at the craft level.
@export var item_kind: String = ""
## Armour families: EquipmentSlot -> base line, for every piece the style can
## make (CraftPlan.piece picks one). Empty for styles that make one item.
@export var pieces: Dictionary = {}
@export var slots: Array[Dictionary] = []
## The ADDITIONS on offer; the style's grade limits how many a craft takes.
@export var additions: Array[StringName] = []
## Gem enhancement sockets; -1 follows the base's socket rules.
@export var socket_count: int = -1
@export var min_level: int = 1
## Groups the style in the crafting screen's list (StyleText.categories).
@export var category: StringName = &""
@export var station: StringName = &"forge"
@export var profession: StringName = &"armorsmith"
## Master style: needs its station's Master's workbench.
@export var master: bool = false
## Weight in StyleRecipe drops (StyleCatalog.roll_recipe); gun styles share
## about one style's worth between them.
@export var recipe_weight: float = 1.0
## Melee weapons: the moveset (a MovesetCatalog id) the weapon swings with;
## empty keeps the weapon type's own.
@export var moveset: StringName = &""
## Weapon recipes: the type whose recipes this is one of (StyleCatalog.roll_weapon).
## A group's recipe_weights add up to about 1, one style's worth.
@export var weapon_group: StringName = &""
## The model it is held as (weapons_manifest weapon_type); its numbers are in
## WeaponRecipe.SHAPES.
@export var shape: StringName = &""
## The implicit the recipe gives in place of the base's own; empty keeps it.
@export var trait_stat: String = ""
@export var trait_value: float = 0.0

## The base line for a piece; item_kind for -1 or a piece it does not make.
func line_for(piece: int) -> String:
	return pieces.get(piece, item_kind)

func material_slots() -> Array[Dictionary]:
	return slots.filter(func(s: Dictionary) -> bool: return s["role"] != &"fuel")

func addition_slots() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for role in additions:
		result.append(ADDITIONS[role])
	return result

## The top grade: 0 (Field) for a style without additions.
func max_grade() -> int:
	return mini(additions.size(), Constants.STYLE_GRADE_LEVELS.size() - 1)

func fuel_slot() -> Dictionary:
	for s in slots:
		if s["role"] == &"fuel":
			return s
	return {}

func get_slot(role: StringName) -> Dictionary:
	for s in slots:
		if s["role"] == role:
			return s
	return ADDITIONS[role] if additions.has(role) else {}

static func count_for(slot: Dictionary, level: int) -> int:
	if int(slot.get("count_rule", CountRule.ONE)) == CountRule.INGOTS:
		return 1 + ceili(level / Constants.STYLE_INGOT_LEVEL_STEP)
	return 1

func allows(role: StringName, def: MaterialDef) -> bool:
	var slot := get_slot(role)
	if additions.has(role) and def != null and def.id == Damascus.ID:
		return false
	return not slot.is_empty() and def != null and (slot["allowed_categories"] as Array).has(def.category_key()) and (role == &"fuel" or benefit_role(role, def) != &"")

func is_optional(role: StringName) -> bool:
	return bool(get_slot(role).get("optional", false))

## The material part whose benefits a slot takes from def, or &"" if none fits.
func benefit_role(role: StringName, def: MaterialDef) -> StringName:
	var reads: Array = get_slot(role).get("as", [role])
	for r in reads:
		if def.fits_part(r):
			return r
	return &""

func is_weapon() -> bool:
	return equipment_slot == Constants.EquipmentSlot.PRIMARY_WEAPON

func is_jewellery() -> bool:
	return equipment_slot == Constants.EquipmentSlot.RING or equipment_slot == Constants.EquipmentSlot.AMULET
