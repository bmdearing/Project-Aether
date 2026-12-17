extends Resource
class_name MaterialDef
## One crafting material (overhaul Phase C). Materials stack by id in the
## inventory; Trophies also carry a grade and a source (MaterialCatalog).

enum Category { METAL, ALLOY, MINERAL, FUEL, STONE, GEM, HERB, CROP, WOOD, LEATHER, FABRIC, TROPHY }
enum Group { LINE, MIX_IN, LUXURY, NONE }
enum Line { ARMOUR, DAMAGE, EVASION, WARD, NONE }
enum BroadLean { PHYSICAL, ELEMENTAL, ESOTERIC, DEFENCE, UTILITY, NONE }

const CATEGORY_KEYS: Array[StringName] = [&"metal", &"alloy", &"mineral", &"fuel", &"stone", &"gem", &"herb", &"crop", &"wood", &"leather", &"fabric", &"trophy"]
const ROLES: Array[StringName] = [&"main", &"secondary", &"liner", &"trim"]

@export var id: StringName
@export var category: Category = Category.METAL
@export var group: Group = Group.NONE
@export var line: Line = Line.NONE
@export var rarity_value: float = 0.0
## Master material: only a station with its Master's workbench can use it.
@export var master: bool = false
@export var broad_lean: BroadLean = BroadLean.NONE
## Mod family this material steers (MaterialAffinity); &"" for none.
@export var affinity: StringName = &""
## Role (main, secondary, liner, trim) -> Array of {stat_key, value}. An
## "all" list applies to every role without its own.
@export var role_benefits: Dictionary = {}
## Constants.DamageType for damage-line materials, -1 otherwise.
@export var damage_type: int = -1
## Fuels: the material categories (or &"magical") they boost.
@export var fuel_compatible: Array[StringName] = []
@export var is_catalyst: bool = false
@export var icon_color: Color = Color(0.7, 0.7, 0.7)

func category_key() -> StringName:
	return CATEGORY_KEYS[category]

func benefits_for(role: StringName) -> Array:
	return role_benefits.get(role, role_benefits.get(&"all", []))

func is_trophy() -> bool:
	return category == Category.TROPHY
