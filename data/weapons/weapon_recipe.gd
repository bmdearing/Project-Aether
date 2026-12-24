extends RefCounted
class_name WeaponRecipe
## What a weapon's recipe (a StyleDef with a weapon_group) decides: its shape,
## the shape's damage, speed and reach, its moveset and its trait.
##
## Styles load by path and stay untyped: pickups and enemies load the model
## library, which reads this, so naming StyleDef or StyleCatalog here closes a
## script load cycle.

## Shape (a weapons_manifest model) -> damage and swing time multipliers and
## extra reach (m), against its type's own numbers. No row: no change.
const SHAPES := {
	&"Zweihander": {"damage": 1.12, "swing": 1.12, "reach": 0.4},
	&"Flamberge": {"damage": 0.93, "swing": 0.92, "reach": 0.0},
}

static var _styles: Dictionary = {}

## The recipe a weapon was made from: a looted one's, else its crafting style.
static func id_of(weapon: Weapon) -> StringName:
	if weapon == null:
		return &""
	return weapon.recipe if weapon.recipe != &"" else weapon.crafted_style

static func style_of(weapon: Weapon) -> Resource:
	var id := id_of(weapon)
	if id == &"":
		return null
	if not _styles.has(id):
		var path := "res://data/styles/%s.tres" % id
		_styles[id] = load(path) if ResourceLoader.exists(path) else null
	return _styles[id]

## The model it is held as, or &"" for its type's own.
static func shape_of(weapon: Weapon) -> StringName:
	var style := style_of(weapon)
	return style.get(&"shape") if style else &""

static func moveset_of(weapon: Weapon) -> StringName:
	var style := style_of(weapon)
	return style.get(&"moveset") if style else &""

static func swing_mult(weapon: Weapon) -> float:
	return float(SHAPES.get(shape_of(weapon), {}).get("swing", 1.0))

static func reach_add(weapon: Weapon) -> float:
	return float(SHAPES.get(shape_of(weapon), {}).get("reach", 0.0))

## Puts a recipe's shape damage and trait on a fresh base. The trait takes the
## place of the base's own implicit.
static func apply(weapon: Weapon, style: Resource) -> void:
	var damage := float(SHAPES.get(style.get(&"shape"), {}).get("damage", 1.0))
	weapon.base_damage_min = roundf(weapon.base_damage_min * damage)
	weapon.base_damage_max = roundf(weapon.base_damage_max * damage)
	var stat := String(style.get(&"trait_stat"))
	if stat == "":
		return
	var line := ItemAffix.new()
	line.stat_key = stat
	line.value = float(style.get(&"trait_value"))
	line.is_implicit = true
	line.description = StatKeys.implicit_text(line)
	var affixes: Array[ItemAffix] = weapon.affixes.filter(func(a: ItemAffix) -> bool: return not a.is_implicit)
	affixes.push_front(line)
	weapon.affixes = affixes
