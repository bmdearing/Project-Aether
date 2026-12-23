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
## Part rules. Role (main, secondary, liner, trim, enhancement) -> Array of
## {stat_key, value, on?}; "on" is "weapon" or "armour" to limit a line to
## that kind of item. An "all" list applies to every part without its own.
## A material only goes in the parts listed here (or any, with "all"); one
## with no benefits set yet goes anywhere its category is allowed.
@export var role_benefits: Dictionary = {}
## Constants.DamageType for damage-line materials, -1 otherwise.
@export var damage_type: int = -1
## Fuels: the material categories (or &"magical") they boost.
@export var fuel_compatible: Array[StringName] = []
@export var is_catalyst: bool = false
## Only a Holding of this kind (WorldNodes.HOLDING_KINDS) produces it: no
## enemy, loot or gear ever gives it. &"" for materials that also drop.
@export var holding_only: StringName = &""
## Only a processing recipe makes it: no enemy, loot or gear ever gives it.
@export var processed_only: bool = false
## The world holds only so much of it (LastOf): it never drops, failed crafts
## and salvage give it back, and its one source runs dry.
@export var limited: bool = false
@export var icon_color: Color = Color(0.7, 0.7, 0.7)

func category_key() -> StringName:
	return CATEGORY_KEYS[category]

func benefits_for(role: StringName) -> Array:
	return role_benefits.get(role, role_benefits.get(&"all", []))

func fits_part(role: StringName) -> bool:
	return role_benefits.is_empty() or role_benefits.has(role) or role_benefits.has(&"all")

## The parts it goes in, for cards: [] when any part.
func parts() -> Array[StringName]:
	var result: Array[StringName] = []
	if role_benefits.is_empty() or role_benefits.has(&"all"):
		return result
	for role in role_benefits:
		result.append(StringName(role))
	return result

## Whether enemies can give it (gear or monster loot).
func drops() -> bool:
	return holding_only == &"" and not processed_only and not limited

func is_trophy() -> bool:
	return category == Category.TROPHY
