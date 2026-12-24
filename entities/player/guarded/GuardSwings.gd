extends RefCounted
## The guard chain (pommel, diagonal, sweep), keyed in camera space and solved
## onto the guarded rig each frame. A key places the right fist, the blade and
## its edge; elbows, wrists and sleeves follow from those.
##
## Phase 0..1 winds up, 1..2 strikes (contact at 1.6), 2..3 recovers. A
## buffered follow-up takes over at 2.4 from whatever pose is on screen.
##
## At contact the fists sit low with the point near the horizon, so the blade is
## seen and not end-on. Past contact nothing holds the sword in view: a cut
## carries on past the edge of the screen and the next one comes back from there.
const PIVOT := &"sword_pivot"
const SHOULDER := Vector3(0.205, -0.19, -0.02)
const LEFT_GRIP := -0.12
const POLE := Vector3(0.7, -1.0, 0.0)
const POLE_LIFTED := Vector3(1.0, -0.05, 0.1)
const REAR := Vector3(0.32, -0.30, 0.145)
## Share of the fist's sideways travel the shoulders follow, so a reach across
## the view doesn't drag the upper arms into it.
const SWAY := 0.85
const SWAY_LEFT := 0.12
const SLEEVE := 0.48
## How far a palm may turn round the handle from its rest hold.
const ROLL_MAX := deg_to_rad(80.0)
const CANCEL_TIME := 0.2
## Spacing of the five samples averaged for the palms' turn, in phase: the grip changes
## over during a cut, and spreading it out keeps the elbow from snapping.
const PALM_EASE := 0.07
## From here a free left hand (out of view by now) is shaped to take the handle,
## so it comes back as a closing fist and not an open palm.
const REGRIP := 1.3

class SwingKey:
	var t: float
	var grip: Vector3
	var turn: Quaternion
	## Chest turn in degrees, positive to the left.
	var yaw: float
	## 1 = left hand on the handle, 0 = free at `palm`.
	var hold: float
	var palm: Vector3
	## 0-1: right elbow raised out to the side.
	var lift := 0.0
	## How far each palm (right, left) is turned round the handle. Worked out per
	## key and eased between them, so a hand never flips round mid-strike.
	var palms := Vector2.ZERO

var move: MeleeMove
var phase := 0.0
var _keys: Array[SwingKey] = []
var _exit := 2.45
var _cancel := -1.0
var _from := {}
var _left_from_grip := true
var _pose := {}

static func _key(t: float, grip: Vector3, blade: Vector3, edge: Vector3, yaw: float, hold := 1.0, palm := Vector3.ZERO, lift := 0.0) -> SwingKey:
	var k := SwingKey.new()
	k.t = t
	k.grip = grip
	var y := blade.normalized()
	var x := edge.slide(y).normalized()
	k.turn = Basis(x, y, x.cross(y)).get_rotation_quaternion()
	k.yaw = yaw
	k.hold = hold
	k.palm = palm
	k.lift = lift
	return k

static func _chart(clip: StringName) -> Array[SwingKey]:
	match clip:
		# Kingdom Come's pommel strike: the blade is laid back over the right
		# shoulder so the pommel leads, held, then the fist drives it straight at
		# the target and stays planted. The left hand drops out of sight and only
		# returns to take the grip.
		&"pommel":
			return [
				_key(0.34, Vector3(0.32, -0.05, -0.37), Vector3(0.50, 0.80, 0.33), Vector3(-0.85, 0.53, -0.00), -14, 0.0, Vector3(-0.32, -0.54, -0.30), 0.2),
				_key(0.62, Vector3(0.35, 0.0, -0.32), Vector3(0.42, 0.55, 0.72), Vector3(-0.78, 0.62, -0.02), -26, 0.0, Vector3(-0.30, -0.52, -0.30), 0.4),
				_key(1.0, Vector3(0.36, 0.01, -0.285), Vector3(0.36, 0.42, 0.83), Vector3(-0.72, 0.69, -0.04), -34, 0.0, Vector3(-0.30, -0.52, -0.30), 0.5),
				_key(1.2, Vector3(0.365, 0.005, -0.27), Vector3(0.34, 0.38, 0.86), Vector3(-0.71, 0.70, -0.03), -36, 0.0, Vector3(-0.30, -0.52, -0.30), 0.5),
				_key(1.42, Vector3(0.315, 0.05, -0.37), Vector3(0.24, 0.31, 0.92), Vector3(-0.67, 0.74, -0.07), -28, 0.0, Vector3(-0.30, -0.52, -0.30), 0.7),
				_key(1.6, Vector3(0.26, 0.09, -0.47), Vector3(0.17, 0.27, 0.95), Vector3(-0.67, 0.74, -0.09), -20, 0.0, Vector3(-0.30, -0.52, -0.30), 0.7),
				_key(1.74, Vector3(0.245, 0.095, -0.505), Vector3(0.17, 0.28, 0.945), Vector3(-0.67, 0.74, -0.10), -18, 0.0, Vector3(-0.24, -0.54, -0.32), 0.7),
				_key(1.92, Vector3(0.255, 0.10, -0.48), Vector3(0.21, 0.32, 0.92), Vector3(-0.68, 0.73, -0.10), -18, 0.0, Vector3(-0.02, -0.50, -0.36), 0.7),
				_key(2.4, Vector3(0.275, 0.12, -0.40), Vector3(0.56, 0.58, 0.59), Vector3(-0.60, 0.78, -0.19), -14, 1.0, Vector3(0.0, -0.26, -0.40), 0.5),
				_key(3.0, Vector3(0.16, -0.10, -0.45), Vector3(0.2, 0.95, 0.0), Vector3(-0.79, 0.17, -0.59), 0),
			]
		# Falls from where the pommel left the sword, top right, to bottom left.
		&"diagonal":
			return [
				_key(0.5, Vector3(0.285, 0.135, -0.38), Vector3(0.60, 0.62, 0.50), Vector3(0.01, 0.62, -0.79), -14, 1.0, Vector3.ZERO, 0.5),
				_key(1.0, Vector3(0.285, 0.155, -0.36), Vector3(0.58, 0.55, 0.60), Vector3(0.09, 0.69, -0.72), -16, 1.0, Vector3.ZERO, 0.5),
				_key(1.16, Vector3(0.285, 0.16, -0.355), Vector3(0.58, 0.53, 0.62), Vector3(0.11, 0.70, -0.70), -16, 1.0, Vector3.ZERO, 0.5),
				# The fists go first and the blade trails them.
				_key(1.40, Vector3(0.18, 0.06, -0.45), Vector3(0.52, 0.80, -0.30), Vector3(-0.65, 0.14, -0.75), -6, 1.0, Vector3.ZERO, 0.25),
				_key(1.60, Vector3(0.05, -0.08, -0.49), Vector3(0.04, 0.28, -0.96), Vector3(0.29, 0.92, 0.28), 4),
				_key(1.76, Vector3(-0.15, -0.23, -0.47), Vector3(-0.62, -0.40, -0.68), Vector3(-0.21, 0.91, -0.35), 16),
				_key(1.94, Vector3(-0.32, -0.33, -0.36), Vector3(-0.84, -0.52, 0.02), Vector3(-0.45, 0.71, -0.54), 28),
				_key(2.16, Vector3(-0.40, -0.32, -0.29), Vector3(-0.82, -0.33, 0.44), Vector3(-0.54, 0.70, -0.48), 34),
				_key(2.4, Vector3(-0.41, -0.25, -0.28), Vector3(-0.84, -0.08, 0.52), Vector3(-0.40, 0.74, -0.54), 36),
				_key(3.0, Vector3(0.10, -0.12, -0.43), Vector3(-0.75, 0.64, -0.15), Vector3(0.50, 0.70, 0.45), 6),
			]
		# Picks up from the bottom left and slashes across to the right.
		&"sweep":
			return [
				_key(0.5, Vector3(-0.39, -0.17, -0.29), Vector3(-0.86, 0.12, 0.45), Vector3(-0.03, 0.95, -0.32), 38),
				_key(1.0, Vector3(-0.36, -0.115, -0.32), Vector3(-0.90, 0.32, 0.28), Vector3(0.17, 0.88, -0.45), 40),
				_key(1.16, Vector3(-0.355, -0.11, -0.325), Vector3(-0.90, 0.34, 0.26), Vector3(0.19, 0.87, -0.46), 40),
				_key(1.40, Vector3(-0.24, -0.13, -0.42), Vector3(-0.93, 0.32, -0.18), Vector3(0.37, 0.75, -0.55), 24),
				_key(1.60, Vector3(0.02, -0.155, -0.50), Vector3(0.0, 0.38, -0.92), Vector3(0.72, 0.64, 0.27), 0),
				_key(1.76, Vector3(0.23, -0.15, -0.47), Vector3(0.82, 0.22, -0.52), Vector3(-0.35, 0.92, -0.16), -20),
				_key(1.94, Vector3(0.41, -0.12, -0.36), Vector3(0.96, 0.12, 0.25), Vector3(0.09, 0.72, -0.68), -34),
				_key(2.16, Vector3(0.47, -0.08, -0.29), Vector3(0.76, 0.18, 0.62), Vector3(0.35, 0.69, -0.63), -40),
				_key(2.36, Vector3(0.40, -0.06, -0.33), Vector3(0.70, 0.55, 0.42), Vector3(-0.60, 0.75, 0.10), -36),
				_key(2.62, Vector3(0.27, -0.10, -0.41), Vector3(0.22, 0.97, 0.0), Vector3(-0.90, 0.42, 0.0), -14),
				_key(3.0, Vector3(0.2, -0.125, -0.445), Vector3(-0.75, 0.62, -0.1), Vector3(-0.57, -0.74, -0.35), 0),
			]
	return []

func active() -> bool:
	return not _keys.is_empty()

func clear() -> void:
	_keys.clear()
	move = null

func start(sk: Skeleton3D, attack: MeleeMove, arms: ViewmodelArms, rest_grips: Dictionary) -> void:
	_from = _capture(sk, arms)
	# Until the first solve, a cancelled swing eases out of the pose it began in.
	_pose = _from.duplicate()
	var sword: Transform3D = _from[PIVOT]
	_left_from_grip = (sword.affine_inverse() * (_from.hand_l as Transform3D)).origin.distance_to(Vector3.UP * LEFT_GRIP) < 0.15
	move = attack
	phase = 0.0
	_cancel = -1.0
	_exit = 2.5 if attack.stance_clip == &"sweep" else 2.42
	_keys = _chart(attack.stance_clip)
	for k in _keys:
		var at := Transform3D(Basis(k.turn), k.grip)
		k.palms = Vector2(hold("r", at, k.yaw, rest_grips.r, arms._arms.r, INF, k.lift)[2], hold("l", at, k.yaw, rest_grips.l, arms._arms.l)[2])
	var first := SwingKey.new()
	first.grip = sword.origin
	first.turn = sword.basis.get_rotation_quaternion()
	first.yaw = _from.get("yaw", 0.0)
	first.hold = 1.0 if _left_from_grip else 0.0
	first.palm = (_from.hand_l as Transform3D).origin
	first.palms = _from.palms
	_keys.push_front(first)

## Swing broken off: ease from the pose on screen back to the guard.
func cancel() -> void:
	if active() and _cancel < 0.0 and phase < _exit:
		_cancel = 0.0

func advance(delta: float, melee: PlayerMeleeAttack) -> void:
	if not active():
		return
	if _cancel >= 0.0:
		_cancel += delta / CANCEL_TIME
		if _cancel >= 1.0:
			clear()
	elif melee and melee.current_move() == move:
		phase = clampf(melee.light_phase(), phase, 3.0)
	elif phase >= 2.8:
		clear()
	else:
		_cancel = 0.0

func _capture(sk: Skeleton3D, arms: ViewmodelArms) -> Dictionary:
	var out := {PIVOT: sk.get_bone_global_pose(sk.find_bone(PIVOT)), "yaw": _pose.get("yaw", 0.0) if active() else 0.0, "palms": _pose.get("palms", Vector2.ZERO) if active() else Vector2.ZERO, "sway": _pose.get("sway", 0.0) if active() else 0.0}
	for side in ["r", "l"]:
		for part in ["hand_", "lowerarm_", "FP_Sleeve_"]:
			out[part + side] = sk.get_bone_global_pose(sk.find_bone(part + side))
		var arm: ViewmodelArms.Arm = arms._arms[side]
		for finger in arm.fingers:
			var bone := sk.find_bone(arms._skeleton.get_bone_name(finger))
			if bone >= 0:
				out[bone] = sk.get_bone_pose_rotation(bone)
	return out

func _sample(p: float) -> SwingKey:
	var i := 0
	while i < _keys.size() - 2 and p > _keys[i + 1].t:
		i += 1
	var a := _keys[maxi(i - 1, 0)]
	var b := _keys[i]
	var c := _keys[i + 1]
	var d := _keys[mini(i + 2, _keys.size() - 1)]
	var span := c.t - b.t
	var w := clampf((p - b.t) / span, 0.0, 1.0)
	var out := SwingKey.new()
	out.grip = b.grip.cubic_interpolate_in_time(c.grip, a.grip, d.grip, w, span, a.t - b.t, d.t - b.t)
	out.turn = b.turn.spherical_cubic_interpolate_in_time(c.turn, a.turn, d.turn, w, span, a.t - b.t, d.t - b.t).normalized()
	# The point follows its own curve, so rolling the edge can't bend the cut.
	var point := (b.turn * Vector3.UP).cubic_interpolate_in_time(c.turn * Vector3.UP, a.turn * Vector3.UP, d.turn * Vector3.UP, w, span, a.t - b.t, d.t - b.t)
	out.turn = _aim(Basis(out.turn), point).get_rotation_quaternion()
	out.lift = lerpf(b.lift, c.lift, smoothstep(0.0, 1.0, w))
	out.yaw = cubic_interpolate_in_time(b.yaw, c.yaw, a.yaw, d.yaw, w, span, a.t - b.t, d.t - b.t)
	out.palm = b.palm.lerp(c.palm, smoothstep(0.0, 1.0, w))
	out.hold = lerpf(b.hold, c.hold, smoothstep(0.0, 1.0, w))
	for tap in 5:
		out.palms += _palms_at(p + (tap - 2) * PALM_EASE) / 5.0
	return out

func _palms_at(p: float) -> Vector2:
	var i := 0
	while i < _keys.size() - 2 and p > _keys[i + 1].t:
		i += 1
	return _keys[i].palms.lerp(_keys[i + 1].palms, smoothstep(_keys[i].t, _keys[i + 1].t, p))

## Global poses for the rig's bones, plus finger rotations by bone index.
## Call with the skeleton showing its baked pose: recovery blends into it.
func solve(sk: Skeleton3D, arms: ViewmodelArms, rest_grips: Dictionary, neutral_sleeve: Dictionary) -> Dictionary:
	if _cancel < 0.0:
		_pose = _solve_key(sk, arms, rest_grips, neutral_sleeve)
	var out_w := smoothstep(0.0, 1.0, _cancel) if _cancel >= 0.0 else smoothstep(_exit, 3.0, phase)
	if out_w <= 0.0:
		return _pose
	var base := _capture(sk, arms)
	base.sway = 0.0
	return _mix(_pose, base, out_w, _sword_side(base), arms)

func _sword_side(pose: Dictionary) -> bool:
	return ((pose[PIVOT] as Transform3D).affine_inverse() * (pose.hand_l as Transform3D)).origin.distance_to(Vector3.UP * LEFT_GRIP) < 0.15

func _solve_key(sk: Skeleton3D, arms: ViewmodelArms, rest_grips: Dictionary, neutral_sleeve: Dictionary) -> Dictionary:
	var k := _sample(phase)
	var sword := Transform3D(Basis(k.turn), k.grip)
	var enter := smoothstep(0.0, 0.45, phase)
	var sway := lerpf(_from.sway, _sway(k.grip.x), enter)
	var out := {PIVOT: sword, "yaw": k.yaw, "palms": k.palms, "sway": sway}
	for side in ["r", "l"]:
		var sign_x := 1.0 if side == "r" else -1.0
		var arm: ViewmodelArms.Arm = arms._arms[side]
		var mirror := Vector3(sign_x, 1, 1)
		var held := hold(side, sword, k.yaw, rest_grips[side], arm, k.palms.x if side == "r" else k.palms.y, k.lift, sway)
		var hand: Transform3D = held[0]
		var elbow: Vector3 = held[1]
		if side == "l" and k.hold < 1.0:
			var free: Transform3D = hand if phase >= REGRIP else _from.hand_l
			free.origin = k.palm
			hand = free.interpolate_with(hand, k.hold)
			elbow = _elbow(_shoulder(side, k.yaw) + Vector3.RIGHT * sway, hand.origin, arm, POLE * mirror)
		var from_hand: Transform3D = _from["hand_" + side]
		if side == "r" or _left_from_grip:
			from_hand = sword * (_from[PIVOT] as Transform3D).affine_inverse() * from_hand
			hand = from_hand.interpolate_with(hand, enter)
		var from_elbow: Vector3 = (_from["lowerarm_" + side] as Transform3D).origin
		elbow = from_elbow.lerp(elbow, enter)
		_limb(out, side, hand, elbow, arm, neutral_sleeve[side], sway)
		var closed: Dictionary = arms._poses[&"grip"]
		for finger in arm.fingers:
			var bone := sk.find_bone(arms._skeleton.get_bone_name(finger))
			if bone >= 0 and closed.has(finger):
				var grip := enter if side == "r" or _left_from_grip else smoothstep(0.35, 1.0, k.hold)
				if side == "l" and k.hold < 1.0 and phase >= REGRIP:
					grip = lerpf(0.55, 1.0, smoothstep(0.6, 1.0, k.hold))
				out[bone] = (_from[bone] as Quaternion).slerp(closed[finger], grip)
	return out

## Less to the left: there the left elbow has to stay inside the fist, or the
## wrist folds over as a cut wraps round the hip.
static func _sway(x: float) -> float:
	return maxf(x * SWAY, SWAY_LEFT)

static func _shoulder(side: String, yaw: float) -> Vector3:
	var at := SHOULDER * Vector3(1.0 if side == "r" else -1.0, 1, 1) - Vector3(0, 0, 0.05)
	return at.rotated(Vector3.UP, deg_to_rad(yaw)) + Vector3(0, 0, 0.05)

## A fist on the handle: [hand, elbow, palm turn]. Without a given turn the palm
## goes round the handle until the wrist sits between the grip and the elbow.
static func hold(side: String, sword: Transform3D, yaw: float, rest_grip: Transform3D, arm: ViewmodelArms.Arm, turn := INF, lift := 0.0, sway := INF) -> Array:
	var pole := POLE.lerp(POLE_LIFTED, lift if side == "r" else 0.0) * Vector3(1.0 if side == "r" else -1.0, 1, 1)
	var shoulder := _shoulder(side, yaw) + Vector3.RIGHT * (_sway(sword.origin.x) if sway == INF else sway)
	var at := Vector3.UP * (0.0 if side == "r" else LEFT_GRIP)
	var rest := rest_grip.origin.slide(Vector3.UP).normalized()
	var hand := Transform3D.IDENTITY
	var elbow := _elbow(shoulder, sword * at, arm, pole)
	var roll := 0.0
	for i in 3:
		var want := (sword.basis.inverse() * (elbow - sword * at)).slide(Vector3.UP) + rest * 0.06
		roll = clampf(rest.signed_angle_to(want.normalized(), Vector3.UP), -ROLL_MAX, ROLL_MAX)
		if turn != INF:
			roll = turn
		var radial := rest.rotated(Vector3.UP, roll)
		hand = sword * Transform3D(Basis(Vector3.UP.cross(radial), Vector3.UP, radial), at) * arm.hand_in_grip
		elbow = _elbow(shoulder, hand.origin, arm, pole)
	return [hand, elbow, roll]

static func _elbow(shoulder: Vector3, wrist: Vector3, arm: ViewmodelArms.Arm, pole: Vector3) -> Vector3:
	var axis := (wrist - shoulder).normalized()
	var reach := clampf(shoulder.distance_to(wrist), 0.12, arm.len_upper + arm.len_lower - 0.01)
	# The shoulder follows a hand that is out of reach; it is off screen.
	var root := wrist - axis * reach
	var along := (reach * reach + arm.len_upper ** 2 - arm.len_lower ** 2) / (2.0 * reach)
	return root + axis * along + pole.slide(axis).normalized() * sqrt(maxf(0.0, arm.len_upper ** 2 - along ** 2))

static func _limb(out: Dictionary, side: String, hand: Transform3D, elbow: Vector3, arm: ViewmodelArms.Arm, sleeve_rest: Basis, sway: float) -> void:
	var axis := (hand.origin - elbow).normalized()
	elbow = hand.origin - axis * arm.len_lower
	var fore := _aim(hand.basis, axis)
	var rear := REAR * Vector3(1.0 if side == "r" else -1.0, 1, 1) + Vector3.RIGHT * sway
	var sleeve := _aim(sleeve_rest, rear - elbow)
	sleeve.y *= elbow.distance_to(rear) / SLEEVE
	out["hand_" + side] = hand
	out["lowerarm_" + side] = Transform3D(fore, elbow)
	out["FP_Sleeve_" + side] = Transform3D(sleeve, elbow)

## Eases a solved pose into the baked one. Hands ride the sword unless the
## baked pose has the left palm off the handle.
func _mix(a: Dictionary, b: Dictionary, w: float, left_on: bool, arms: ViewmodelArms) -> Dictionary:
	var out := {}
	for name in b:
		if b[name] is Quaternion:
			out[name] = (a.get(name, b[name]) as Quaternion).slerp(b[name], w)
	var sa: Transform3D = a[PIVOT]
	var sb: Transform3D = b[PIVOT]
	var sword := sa.interpolate_with(sb, w)
	out[PIVOT] = sword
	out["yaw"] = lerpf(a.yaw, 0.0, w)
	out["palms"] = (a.palms as Vector2) * (1.0 - w)
	out["sway"] = lerpf(a.sway, b.sway, w)
	for side in ["r", "l"]:
		var ha: Transform3D = a["hand_" + side]
		var hb: Transform3D = b["hand_" + side]
		var hand := ha.interpolate_with(hb, w)
		if side == "r" or left_on:
			hand = sword * (sa.affine_inverse() * ha).interpolate_with(sb.affine_inverse() * hb, w)
		var ea: Transform3D = a["lowerarm_" + side]
		var eb: Transform3D = b["lowerarm_" + side]
		var arm: ViewmodelArms.Arm = arms._arms[side]
		var ca: Transform3D = a["FP_Sleeve_" + side]
		var cb: Transform3D = b["FP_Sleeve_" + side]
		_limb(out, side, hand, ea.origin.lerp(eb.origin, w), arm, Basis(ca.basis.get_rotation_quaternion().slerp(cb.basis.get_rotation_quaternion(), w)), out.sway)
		var fore: Transform3D = out["lowerarm_" + side]
		fore.basis = Basis(fore.basis.get_rotation_quaternion().slerp(_aim(eb.basis, fore.basis.y).get_rotation_quaternion(), w))
		out["lowerarm_" + side] = fore
	return out

## The skeleton's own pose with the sword and both hands carried by `shift`, and
## the elbows bent to suit.
func rested(sk: Skeleton3D, arms: ViewmodelArms, shift: Transform3D, neutral_sleeve: Dictionary, w: float) -> Dictionary:
	var base := _capture(sk, arms)
	base.sway = 0.0
	var moved := base.duplicate()
	moved[PIVOT] = shift * (base[PIVOT] as Transform3D)
	moved.sway = _sway((moved[PIVOT] as Transform3D).origin.x)
	for side in ["r", "l"]:
		var arm: ViewmodelArms.Arm = arms._arms[side]
		var pole := POLE * Vector3(1.0 if side == "r" else -1.0, 1, 1)
		var hand: Transform3D = shift * (base["hand_" + side] as Transform3D)
		_limb(moved, side, hand, _elbow(_shoulder(side, 0.0) + Vector3.RIGHT * moved.sway, hand.origin, arm, pole), arm, neutral_sleeve[side], moved.sway)
	return _mix(base, moved, w, true, arms)

static func _aim(basis: Basis, axis: Vector3) -> Basis:
	var b := basis.orthonormalized()
	return Basis(Quaternion(b.y, axis.normalized())) * b
