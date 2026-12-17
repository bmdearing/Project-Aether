extends Resource
class_name StyleDef
## A crafting recipe (overhaul Phase D): which base it makes and the material
## slots it takes. Slots are {role, allowed_categories, share, count_rule};
## role "fuel" is the fuel slot, whose share is the bonus it adds.

enum CountRule { ONE, INGOTS }

@export var id: StringName
@export var equipment_slot: Constants.EquipmentSlot = Constants.EquipmentSlot.BODY_ARMOUR
## The base line (Item.base_line_id) the style makes; the best tier at or
## under the craft level is used.
@export var item_kind: String = ""
@export var slots: Array[Dictionary] = []
## Gem enhancement sockets; -1 follows the base's socket rules.
@export var socket_count: int = -1
@export var min_level: int = 1
## Groups the style in the crafting screen's list (StyleText.categories).
@export var category: StringName = &""
@export var station: StringName = &"forge"
@export var profession: StringName = &"armorsmith"
## Master style: needs its station's Master's workbench.
@export var master: bool = false

func material_slots() -> Array[Dictionary]:
	return slots.filter(func(s: Dictionary) -> bool: return s["role"] != &"fuel")

func fuel_slot() -> Dictionary:
	for s in slots:
		if s["role"] == &"fuel":
			return s
	return {}

func get_slot(role: StringName) -> Dictionary:
	for s in slots:
		if s["role"] == role:
			return s
	return {}

static func count_for(slot: Dictionary, level: int) -> int:
	if int(slot.get("count_rule", CountRule.ONE)) == CountRule.INGOTS:
		return 1 + ceili(level / Constants.STYLE_INGOT_LEVEL_STEP)
	return 1

func allows(role: StringName, def: MaterialDef) -> bool:
	var slot := get_slot(role)
	return not slot.is_empty() and def != null and (slot["allowed_categories"] as Array).has(def.category_key()) and (role == &"fuel" or def.fits_part(role))

func is_weapon() -> bool:
	return equipment_slot == Constants.EquipmentSlot.PRIMARY_WEAPON
