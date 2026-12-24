extends Resource
class_name MeleeMove
## One attack in a MeleeMoveset chain (light, heavy or stance): what the
## swing looks like and does. Shape fields adjust the
## weapon's swing family shape (PlayerMeleeAttack.SWING_SHAPES); -1 keeps it.

@export var move_name: String = ""
## Which side a horizontal cut comes from: -1 from the left, 1 from the right,
## 0 for anything else (it decides glances and which way the blow shoves).
@export var side: int = 0
@export_group("Clip")
## A PlayerArmRig clip constant name (OVERHEAD, HORIZONTAL, STAB...).
@export var clip: StringName = &""
## Optional skeletal stance clip. The procedural clip remains the fallback.
@export var stance_clip: StringName = &""
@export var light_clip: StringName = &""
@export var mirror: bool = false

## Windup length multiplier (a twirl or a pirouette takes a beat longer).
@export var windup_mult: float = 1.0
## Strike length multiplier (a pirouette's blade goes round twice).
@export var strike_mult: float = 1.0
## Recovery length multiplier; the next hit of the chain can start 40% in.
@export var recovery_mult: float = 1.0
## A faint steel smear behind the blade through the strike.
@export var trail: bool = false
## Hit pause and camera jolt on contact, times the swing's own.
@export var impact: float = 1.0
## Two-handers: the left hand lets go for this move (from mid-windup until
## late in the recovery), so the right arm strikes alone.
@export var one_hand: bool = false
## 0-1: how far the right elbow lifts out to the side (a hook) over the same span.
@export var elbow_out: float = 0.0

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
## Goes through Armour (half-sword thrusts).
@export var ignore_armor: bool = false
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
