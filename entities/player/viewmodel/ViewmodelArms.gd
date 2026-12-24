extends Node3D
class_name ViewmodelArms
## The first-person arms (assets/models/viewmodel/fp_arms.glb, built by
## tools/blender/viewmodel_arms.py). Each frame PlayerArmRig gives every hand a
## target frame in grip space (WeaponModelLibrary's: +Y along the handle toward
## the thumb, +Z toward the wrist), a shoulder point and a finger pose; this
## solves the arm with two-bone IK and blends the fingers between pose clips.
##
## Bones are set in skeleton space. Only the arm chains are driven: the clavicle
## follows the upper arm rigidly, so the few shoulder vertices weighted to it stay
## attached.

const SCENE := preload("res://assets/models/viewmodel/fp_arms.glb")
const Appearance := preload("res://entities/player/viewmodel/CharacterArms.gd")
const Gear := preload("res://entities/player/viewmodel/ArmGear.gd")
const Profile := preload("res://ui/character_screen/CharacterPortrait.gd")
const CUFF := Appearance.CUFF
const FRAMES_JSON := "res://assets/models/viewmodel/fp_arms.json"
const FINGER_BLEND := 14.0
## Share of the hand's roll the forearm turns with.
const FOREARM_TWIST := 0.55
## How far the elbow turns toward the hand's wrist direction (0 = pole only).
const ELBOW_FOLLOW := 0.5
## How close to straight down (under the arm line) the elbow must stay (cosine).
const ELBOW_DOWN := 0.85
## How far (radians) the hand may roll around a round handle to line its wrist
## up with the forearm.
const HAND_ROLL_MAX := 1.3
## Furthest the hand may bend off the forearm line (radians); past it
## limit_wrist turns the hand and its item back toward the forearm.
const WRIST_MAX := 0.96
## Swings sit the handle this far (radians) diagonally across the palm, index
## knuckle to heel, like a real sword grip, so a thrust can follow the forearm.
## At rest it runs straight across, which reads better as a held grip.
const GRIP_DIAGONAL := 0.7
const SIDES := ["r", "l"]

## How the hand sits in a held item's grip space, per hold. "grip": the handle
## runs along +Y (melee, wands, shields, bows). "gun": a pistol grip below and
## behind the barrel (+Y barrel, +Z top). "fore": the left hand under a long
## gun's fore-end, palm up, the barrel across the palm toward the thumb and the
## forearm coming in from the left and below. "fist": the punch goes along +Y.
static var _HOLDS := {
	&"grip": Basis.IDENTITY,
	&"gun": _basis_from(Vector3(0, 0.3, 1), Vector3(0, -1, -0.15)),
	&"fore": _basis_from(Vector3(-0.6, 1, 0), Vector3(-1, -0.6, -0.5)),
	&"fist": _basis_from(Vector3(0, 0, 1), Vector3(0, -1, 0)),
}

class Arm:
	var side: String
	var clavicle: int
	var upper: int
	var lower: int
	var hand: int
	var fingers: Array[int] = []
	var len_upper: float
	var len_lower: float
	## Hand bone relative to its grip / palm frame (skeleton space at rest).
	var hand_in_grip: Transform3D
	## Palm frame relative to the hand bone: +Z out of the palm.
	var palm_in_hand: Transform3D
	var clav_in_upper: Transform3D
	var rest_upper: Basis
	var rest_lower: Basis
	var rest_hand: Basis
	var rest_dir: Vector3
	var finger_now: Dictionary = {}

var _skeleton: Skeleton3D
var surface: MeshInstance3D
var _source_mesh: Mesh
## The creation preview can inspect an unsaved draft without modifying GameState.
var preview_profile: Dictionary = {}
var _arms: Dictionary = {}
## Last solved wrist bend per side (radians), for checks.
var wrist_bend := {"r": 0.0, "l": 0.0}
var wrist_twist := {"r": 0.0, "l": 0.0}
## How far solve() last rolled each hand around the handle (radians, signed
## about the handle) to point its wrist at the elbow; the swing solver tunes
## faces until this is near zero.
var hand_roll := {"r": 0.0, "l": 0.0}
## Per-side floor for how far below the arm line the elbow hangs (dot with
## down); the rig lowers it for hooks, where the elbow lifts out to the side.
var elbow_down := {"r": ELBOW_DOWN, "l": ELBOW_DOWN}
## Per-side ELBOW_FOLLOW; the rig lowers it when the pole alone places the
## elbow (a hook), since a pole and wrist pulling opposite ways cancel and flip.
var elbow_follow := {"r": ELBOW_FOLLOW, "l": ELBOW_FOLLOW}
var _side := "r"
## limit_wrist's uncorrected bend last frame (radians), for checks.
var raw_bend := {"r": 0.0, "l": 0.0}
## How far each hand has slid into the diagonal sword grip (0 = straight across
## the palm, as at rest; 1 = GRIP_DIAGONAL). PlayerArmRig sets it while swinging.
var grip_tilt := {"r": 0.0, "l": 0.0}
## pose name -> {bone index: Quaternion}
var _poses: Dictionary = {}
## Body forward at rest (glTF +Z): the way a straight arm's elbow bends.
const REST_BEND := Vector3(0, 0, 1)
## Palm normal at rest (palms down in the T-pose).
const REST_PALM := Vector3(0, -1, 0)

static func _basis_from(y: Vector3, z: Vector3) -> Basis:
	var yy := y.normalized()
	var zz := (z - yy * z.dot(yy)).normalized()
	return Basis(yy.cross(zz), yy, zz)

func _ready() -> void:
	var model := SCENE.instantiate()
	surface = model.find_child("Lo_FPArms", true, false)
	_source_mesh = surface.mesh
	set_appearance(GameState.player_portrait if preview_profile.is_empty() else preview_profile, null, null)
	add_child(model)
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var player := model.find_children("*", "AnimationPlayer", true, false)
	if not player.is_empty():
		_read_poses(player[0] as AnimationPlayer)
		player[0].queue_free()
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Rest bounds are a T-pose at body height; the posed arms are at the camera.
		m.custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	var frames: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FRAMES_JSON))
	for side in SIDES:
		_arms[side] = _make_arm(side, frames["hands"][side])

func set_appearance(raw: Dictionary, body: Armor, gloves: Armor) -> void:
	var profile := Profile.normalize(raw)
	surface.mesh = Appearance.new().build(_source_mesh, surface.skin, profile.Build, Appearance.family(gloves) & 1 != 0, Gear.Sets.of(gloves) != "", Gear.Sets.of(body) in Gear.Sets.FULL_SLEEVES)
	Appearance.dress(surface, profile, body, gloves)
	Gear.dress(surface, surface.skin, profile, body, gloves)

func _read_poses(player: AnimationPlayer) -> void:
	for anim_name in player.get_animation_list():
		if not String(anim_name).begins_with("pose_"):
			continue
		var anim := player.get_animation(anim_name)
		var pose := {}
		for t in anim.get_track_count():
			if anim.track_get_type(t) != Animation.TYPE_ROTATION_3D or anim.track_get_key_count(t) == 0:
				continue
			var bone := _skeleton.find_bone(String(anim.track_get_path(t).get_concatenated_subnames()))
			if bone >= 0:
				pose[bone] = anim.track_get_key_value(t, 0)
		_poses[StringName(String(anim_name).trim_prefix("pose_"))] = pose

func _frame(spec: Dictionary) -> Transform3D:
	var v := func(k: String) -> Vector3:
		var a: Array = spec[k]
		return Vector3(a[0], a[1], a[2])
	return Transform3D(Basis(v.call("x"), v.call("y"), v.call("z")), v.call("origin"))

func _make_arm(side: String, frames: Dictionary) -> Arm:
	var a := Arm.new()
	a.side = side
	a.clavicle = _skeleton.find_bone("clavicle_" + side)
	a.upper = _skeleton.find_bone("upperarm_" + side)
	a.lower = _skeleton.find_bone("lowerarm_" + side)
	a.hand = _skeleton.find_bone("hand_" + side)
	for b in _skeleton.get_bone_count():
		var n := _skeleton.get_bone_name(b)
		if n.ends_with("_" + side) and (n.begins_with("thumb") or n.begins_with("index") or n.begins_with("middle") or n.begins_with("ring") or n.begins_with("pinky")):
			a.fingers.append(b)
			a.finger_now[b] = _skeleton.get_bone_rest(b).basis.get_rotation_quaternion()
	var up := _skeleton.get_bone_global_rest(a.upper)
	var lo := _skeleton.get_bone_global_rest(a.lower)
	var ha := _skeleton.get_bone_global_rest(a.hand)
	a.len_upper = up.origin.distance_to(lo.origin)
	a.len_lower = lo.origin.distance_to(ha.origin)
	a.rest_dir = (lo.origin - up.origin).normalized()
	a.rest_upper = up.basis
	a.rest_lower = lo.basis
	a.rest_hand = ha.basis
	a.hand_in_grip = _frame(frames["grip"]).affine_inverse() * ha
	a.palm_in_hand = ha.affine_inverse() * _frame(frames["palm"])
	a.clav_in_upper = up.affine_inverse() * _skeleton.get_bone_global_rest(a.clavicle)
	return a

## A node that rides on a palm (+Z out of the palm), for cast glows.
func palm_anchor(side: String) -> Node3D:
	var a: Arm = _arms[side]
	var attach := BoneAttachment3D.new()
	attach.bone_name = _skeleton.get_bone_name(a.hand)
	_skeleton.add_child(attach)
	var palm := Node3D.new()
	palm.name = "Palm_" + side
	palm.transform = a.palm_in_hand
	attach.add_child(palm)
	return palm

## Poses one arm. `target` is the held item's grip frame and `shoulder` the
## upper arm's root, both in this node's space; `pole` is where the elbow
## points; `hold` picks the hand's placement in the grip (_HOLDS).
## `hide_hand` shrinks the hand to the wrist, for held models that include
## their own hand (gauntlets).
func solve(side: String, target: Transform3D, shoulder: Vector3, pole: Vector3, hold: StringName, finger_pose: StringName, delta: float, hide_hand := false) -> void:
	var a: Arm = _arms[side]
	var to_skel := _skeleton.global_transform.affine_inverse() * global_transform
	var grip := to_skel * Transform3D(target.basis.orthonormalized() * _hold_basis(side, hold), target.origin)
	_side = side
	var s := to_skel * shoulder
	var pole_dir := to_skel.basis * pole
	var ik := _reach(a, grip, s, pole_dir, hold, to_skel)
	var elbow: Vector3 = ik[0]
	var asked := grip.basis.z.normalized()
	grip = ik[1]
	hand_roll[side] = asked.signed_angle_to(grip.basis.z.normalized(), grip.basis.y.normalized())
	var stretch: float = ik[2]
	var bend: Vector3 = ik[3]
	var hand := grip * a.hand_in_grip
	var w := hand.origin
	wrist_bend[side] = _wrist_angle(a, hand.basis, (w - elbow).normalized())

	# Upper arm: aim at the elbow, its bend axis toward the wrist.
	var d_up := (elbow - s).normalized()
	var n_up := w - elbow
	n_up = (n_up - d_up * n_up.dot(d_up))
	n_up = n_up.normalized() if n_up.length() > 0.0001 else bend
	var upper_basis := _remap(a.rest_upper, a.rest_dir, REST_BEND, d_up, n_up)
	if stretch > 1.001:
		# scale along the arm only: I + (k - 1) d d^T
		var k := stretch - 1.0
		var st := Basis(Vector3(1, 0, 0) + d_up * d_up.x * k, Vector3(0, 1, 0) + d_up * d_up.y * k, Vector3(0, 0, 1) + d_up * d_up.z * k)
		upper_basis = st * upper_basis
	# Forearm: aim at the wrist and take part of the hand's twist; the wrist
	# takes the rest (no twist bones, so one joint taking all of it folds).
	var d_lo := (w - elbow).normalized()
	var flat := _flatten(upper_basis * (a.rest_upper.inverse() * REST_PALM), d_lo, n_up)
	var palm := _flatten(hand.basis * (a.rest_hand.inverse() * REST_PALM), d_lo, flat)
	var twist := flat.signed_angle_to(palm, d_lo)
	wrist_twist[side] = absf(twist)
	# The forearm's share: FOREARM_TWIST near straight, all of it at half a turn
	# (where +180° and -180° are the same turn), so it never flips sides.
	var share := 2.0 * atan(FOREARM_TWIST * tan(twist * 0.5))
	var lower_basis := _remap(a.rest_lower, a.rest_dir, REST_PALM, d_lo, flat.rotated(d_lo, share))

	var upper_t := Transform3D(upper_basis, s)
	_skeleton.set_bone_global_pose(a.clavicle, upper_t * a.clav_in_upper)
	_skeleton.set_bone_global_pose(a.upper, upper_t)
	_skeleton.set_bone_global_pose(a.lower, Transform3D(lower_basis, elbow))
	if hide_hand:
		hand.basis = hand.basis.scaled_local(Vector3.ONE * 0.05)
	_skeleton.set_bone_global_pose(a.hand, hand)

	var pose: Dictionary = _poses.get(finger_pose, {})
	var k := 1.0 - pow(1.0 - FINGER_BLEND / 60.0, 60.0 * delta) if delta > 0.0 else 1.0
	for b in a.fingers:
		var want: Quaternion = pose.get(b, _skeleton.get_bone_rest(b).basis.get_rotation_quaternion())
		a.finger_now[b] = (a.finger_now[b] as Quaternion).slerp(want, k)
		_skeleton.set_bone_pose_rotation(b, a.finger_now[b])

## The held item's frame (`target`, this node's space) turned about the fist
## so the hand meets the forearm at no more than WRIST_MAX. Clips aim the
## weapon freely; this keeps the wrist one a person has.
func limit_wrist(side: String, target: Transform3D, shoulder: Vector3, pole: Vector3, hold: StringName) -> Basis:
	var a: Arm = _arms[side]
	var to_skel := _skeleton.global_transform.affine_inverse() * global_transform
	var hold_b: Basis = _hold_basis(side, hold)
	var g0 := to_skel.basis * target.basis.orthonormalized() * hold_b
	var origin := to_skel * target.origin
	var s := to_skel * shoulder
	var pole_dir := to_skel.basis * pole
	# Only the bend turns the item; the hand's roll round the handle is the
	# hand's own (solve redoes it) and never turns the weapon.
	var turn := Basis.IDENTITY
	for i in 6:
		var ik := _reach(a, Transform3D(turn * g0, origin), s, pole_dir, hold, to_skel)
		var hand := (ik[1] as Transform3D) * a.hand_in_grip
		var d_lo := (hand.origin - (ik[0] as Vector3)).normalized()
		var angle := _wrist_angle(a, hand.basis, d_lo)
		if i == 0:
			raw_bend[side] = angle
		if angle <= WRIST_MAX + 0.01:
			break
		var axis := (hand.basis * (a.rest_hand.inverse() * a.rest_dir)).cross(d_lo)
		if axis.length() < 0.0001:
			break
		turn = Basis(axis.normalized(), angle - WRIST_MAX) * turn
	return to_skel.basis.inverse() * turn * g0 * hold_b.inverse()

## The hand's placement in a grip frame for `hold` (_HOLDS, plus the swing
## diagonal on round handles).
func _hold_basis(side: String, hold: StringName) -> Basis:
	if hold == &"grip":
		return Basis(Vector3.RIGHT, GRIP_DIAGONAL * float(grip_tilt[side]))
	return _HOLDS.get(hold, Basis.IDENTITY)

## How far (radians) the hand bends off the forearm line.
func _wrist_angle(a: Arm, hand_basis: Basis, d_lo: Vector3) -> float:
	return (hand_basis * (a.rest_hand.inverse() * a.rest_dir)).angle_to(d_lo)

## Two-bone IK for a grip frame (skeleton space): [elbow, grip (rolled about
## a round handle), upper-arm stretch, elbow bend direction].
func _reach(a: Arm, grip: Transform3D, s: Vector3, pole_dir: Vector3, hold: StringName, to_skel: Transform3D, roll_hand := true) -> Array:
	var hand := grip * a.hand_in_grip
	var w := hand.origin

	# Two-bone IK. An out-of-reach hand stretches the upper arm (mostly behind
	# the camera) rather than leaving the hand short of the grip.
	var elbow := Vector3.ZERO
	var dir := Vector3.ZERO
	var bend := Vector3.DOWN
	var stretch := 1.0
	for pass_i in 2:
		var sw := w - s
		var dist := sw.length()
		dir = sw / maxf(dist, 0.0001)
		var upper_len := maxf(a.len_upper, dist - a.len_lower * 0.97)
		stretch = upper_len / a.len_upper
		dist = maxf(dist, absf(upper_len - a.len_lower) + 0.01)
		var x := (upper_len * upper_len - a.len_lower * a.len_lower + dist * dist) / (2.0 * dist)
		var h := sqrt(maxf(upper_len * upper_len - x * x, 0.0))
		bend = _flatten(pole_dir, dir, Vector3.DOWN)
		# Lean the elbow toward where the hand's wrist points, so the forearm runs
		# into the wrist instead of meeting it at an angle.
		var reach := w + grip.basis.z.normalized() * a.len_lower - s
		var follow := _flatten(reach, dir, bend)
		var fw: float = elbow_follow[_side]
		bend = (bend * (1.0 - fw) + follow * fw)
		bend = bend.normalized() if bend.length() > 0.001 else Vector3.DOWN
		# The elbow always hangs below the arm line, never out to the side or up.
		var down := _flatten(to_skel.basis * Vector3.DOWN, dir, bend)
		for i in 6:
			if bend.dot(down) >= float(elbow_down[_side]):
				break
			bend = (bend + down * 0.5).normalized()
		elbow = s + dir * x + bend * h
		if pass_i == 1 or hold != &"grip" or not roll_hand:
			break
		# A round handle lets the hand roll around it: turn the hand until its
		# wrist points down the forearm instead of bending sideways off it.
		var axis := grip.basis.y.normalized()
		var want := _flatten(elbow - w, axis, grip.basis.z)
		var now := _flatten(grip.basis.z, axis, want)
		var roll := clampf(now.signed_angle_to(want, axis), -HAND_ROLL_MAX, HAND_ROLL_MAX)
		# With the forearm along the handle there is no side to roll toward: fade
		# the roll out instead of letting it flip.
		var to_elbow := elbow - w
		roll *= smoothstep(0.25, 0.6, (to_elbow - axis * to_elbow.dot(axis)).length() / maxf(to_elbow.length(), 0.0001))
		grip.basis = Basis(axis, roll) * grip.basis
		hand = grip * a.hand_in_grip
		w = hand.origin
	return [elbow, grip, stretch, bend]

## Rest bone basis carried by the rotation that takes the rest frame
## (rest_d, rest_n) onto the new frame (d, n).
static func _remap(rest: Basis, rest_d: Vector3, rest_n: Vector3, d: Vector3, n: Vector3) -> Basis:
	return _frame_of(d, n) * _frame_of(rest_d, rest_n).inverse() * rest

static func _flatten(v: Vector3, axis: Vector3, fallback: Vector3) -> Vector3:
	var p := v - axis * v.dot(axis)
	return p.normalized() if p.length() > 0.0001 else fallback.normalized()

static func _frame_of(d: Vector3, n: Vector3) -> Basis:
	var y := d.normalized()
	var z := (n - y * n.dot(y)).normalized()
	return Basis(y.cross(z), y, z)
