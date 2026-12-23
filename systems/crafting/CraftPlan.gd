extends RefCounted
class_name CraftPlan
## One style craft's inputs: a material stack key per slot role (a Damascus
## billet in the main), a fuel, gems for the sockets, and an existing item
## when the craft consumes one.

var style: StyleDef
var level: int = 1
## Armour families: the EquipmentSlot to make (StyleDef.pieces), -1 for the
## style's own item.
var piece: int = -1
var picks: Dictionary = {}
var fuel: StringName = &""
var gems: Array[StringName] = []
## Guns: the gunmaker (GunParts.MAKERS).
var maker: StringName = &""
## The pairing the player picked when the materials make several.
var pairing: StringName = &""
var input_item: Item = null

static func make(p_style: StyleDef, p_level: int, p_picks: Dictionary = {}) -> CraftPlan:
	var plan := CraftPlan.new()
	plan.style = p_style
	plan.level = p_level
	plan.picks = p_picks.duplicate()
	return plan

## The base line this plan makes.
func line() -> String:
	return style.line_for(piece)

func describe() -> String:
	var parts := [style.id if style else &"", level, picks, fuel, gems, maker]
	if piece >= 0:
		parts.append(piece)
	return str(parts)
