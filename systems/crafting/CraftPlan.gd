extends RefCounted
class_name CraftPlan
## One style craft's inputs: a material stack key per slot role, an optional
## second Damascus metal and fold count, a fuel, gems for the sockets, and an
## existing item when the craft consumes one.

var style: StyleDef
var level: int = 1
var picks: Dictionary = {}
var damascus: StringName = &""
var folds: int = 0
var fuel: StringName = &""
var gems: Array[StringName] = []
## Guns: the gunmaker (GunParts.MAKERS).
var maker: StringName = &""
var input_item: Item = null

static func make(p_style: StyleDef, p_level: int, p_picks: Dictionary = {}) -> CraftPlan:
	var plan := CraftPlan.new()
	plan.style = p_style
	plan.level = p_level
	plan.picks = p_picks.duplicate()
	return plan

func describe() -> String:
	return str([style.id if style else &"", level, picks, damascus, folds, fuel, gems, maker])
