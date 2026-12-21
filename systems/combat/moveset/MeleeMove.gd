extends Resource
class_name MeleeMove
## One row of a MeleeMoveset (moveset overhaul M1): what a swing in one
## direction and movement state looks like and does. Shape fields adjust the
## weapon's swing family shape (PlayerMeleeAttack.SWING_SHAPES); -1 keeps it.

@export var move_name: String = ""
@export var direction: AttackDirection.Dir = AttackDirection.Dir.NEUTRAL
## Movement state the row is for (S1): &"stand" for now; &"sprint", &"air",
## &"slide", &"backstep" rows come with the movement moves.
@export var state: StringName = &"stand"

@export_group("Clip")
## A PlayerArmRig clip constant name (OVERHEAD, HORIZONTAL, STAB...).
@export var clip: StringName = &""
@export var mirror: bool = false

## Windup length multiplier (a twirl or a pirouette takes a beat longer).
@export var windup_mult: float = 1.0
## Body turn through the windup and strike (degrees, 360 = a full pirouette
## that comes back round to the same facing). Turns the way the cut sweeps.
@export var spin_deg: float = 0.0
## A faint steel smear behind the blade through the strike.
@export var trail: bool = false

@export_group("Shape")
@export var reach_add: float = 0.0
@export var half_angle_max: float = -1.0
@export var half_angle_min: float = -1.0
@export var max_targets: int = -1
@export var extra_targets: int = 0

@export_group("Effect")
## On top of the jab/thrust multiplier.
@export var motion_mult: float = 1.0
@export var stance_damage_mult: float = 1.0
## Horizontal cuts glance off scenery on the side they come from.
@export var glances: bool = false
## Upward shove on rank-and-file enemies hit (m/s).
@export var lift: float = 0.0

func shaped(base: Dictionary) -> Dictionary:
	var shape := base.duplicate()
	shape["reach"] = float(shape["reach"]) + reach_add
	if half_angle_max >= 0.0:
		shape["half_angle"] = minf(float(shape["half_angle"]), half_angle_max)
	if half_angle_min >= 0.0:
		shape["half_angle"] = maxf(float(shape["half_angle"]), half_angle_min)
	if max_targets >= 0:
		shape["max_targets"] = mini(int(shape["max_targets"]), max_targets)
	shape["max_targets"] = int(shape["max_targets"]) + extra_targets
	return shape
