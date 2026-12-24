extends Node3D
class_name PlayerArmRig
## First-person viewmodel: the held weapon, the hands holding it, and every
## procedural motion layered on top of them.
##
## Layers, outermost first:
##   _sway  - camera-relative feel: mouse lag, walk bob, breathing, sprint
##            tuck, landing dip, equip raise, recoil/hit springs.
##   _main  - the weapon hand. Its pose is a hand position plus the direction
##            the weapon's tip points and the direction its face points (see
##            WeaponModelLibrary's grip-space convention), so clips read as
##            "hand here, blade pointing there" instead of Euler angles.
##   _off   - the left hand: on the weapon's second grip for two-handers, holding
##            a shield/focus, a second gauntlet, or tucked away until a cast.
##
## Attack clips are keyframed per weapon family (WeaponModelLibrary.FAMILY) and
## timed by the caller's windup/strike/recovery durations, so the strike pose
## lands exactly when PlayerMeleeAttack turns hits on. Clips advance on scaled
## process time, so melee hitstop freezes the swing at the impact frame.

enum Attack { LIGHT, HEAVY, CHARGED, FIRE }

## Sway pivots around a point near the hands, not the camera, so tilting the
## viewmodel doesn't swing it across the screen.
const PIVOT := Vector3(0.12, -0.3, -0.45)
## Upper-arm roots for the IK arms (camera space), and where the elbows point.
const RIGHT_SHOULDER := Vector3(0.2, -0.27, 0.0)
const LEFT_SHOULDER := Vector3(-0.2, -0.27, 0.0)
const RIGHT_POLE := Vector3(0.7, -1.0, 0.25)
## A hand with nothing to show drops out of view this far (camera space).
const HAND_DROP := Vector3(0.0, -0.45, 0.2)
## Second hand on a pole weapon: on the shaft toward the butt, where it reaches
## without stretching the arm into view (the spear's right hand joins only
## for attacks; the halberd's left hand holds below the right).
const POLE_SECOND_GRIP := {&"spear": Vector3(0.0, -0.3, 0.0), &"halberd": Vector3(0.0, -0.28, 0.0)}
const OFF_HIDDEN := Vector3(-0.3, -0.75, -0.3)

## Hand pose: position (camera space), tip direction, face direction.
class Pose:
	var pos: Vector3
	var tip: Vector3
	var face: Vector3
	func _init(p: Vector3 = Vector3.ZERO, t: Vector3 = Vector3.UP, f: Vector3 = Vector3.BACK) -> void:
		pos = p
		tip = t.normalized()
		face = f.normalized()
	func lerp_to(o: Pose, w: float) -> Pose:
		return Pose.new(pos.lerp(o.pos, w), tip.slerp(o.tip, w) if tip.angle_to(o.tip) < 3.1 else tip.lerp(o.tip, w), face.slerp(o.face, w) if face.angle_to(o.face) < 3.1 else face.lerp(o.face, w))
	func basis() -> Basis:
		var y := tip.normalized()
		var z := face - y * face.dot(y)
		if z.length() < 0.001:
			z = Vector3.BACK - y * Vector3.BACK.dot(y)
			if z.length() < 0.001:
				z = Vector3.UP
		z = z.normalized()
		return Basis(y.cross(z), y, z)

## One keyframe of a clip track. `pos` is an offset from the live rest pose;
## a null tip/face holds the rest orientation.
class ClipKey:
	var t: float
	var pos: Vector3
	var tip: Variant
	var face: Variant
	var curve: float
	func _init(time: float, p: Vector3, tp: Variant, fc: Variant, c: float) -> void:
		t = time
		pos = p
		tip = (tp as Vector3).normalized() if tp != null else null
		face = (fc as Vector3).normalized() if fc != null else null
		curve = c

class Track:
	var keys: Array[ClipKey] = []
	var time: float = 0.0
	func active() -> bool:
		return not keys.is_empty() and time < keys[-1].t
	## Offset + orientation at the current time, relative to `rest`.
	func sample(rest: Pose) -> Pose:
		if keys.is_empty():
			return Pose.new(rest.pos, rest.tip, rest.face)
		var i := 0
		while i < keys.size() - 2 and time >= keys[i + 1].t:
			i += 1
		var k1 := keys[i]
		var k2 := keys[mini(i + 1, keys.size() - 1)]
		var k0 := keys[maxi(i - 1, 0)]
		var k3 := keys[mini(i + 2, keys.size() - 1)]
		var span := k2.t - k1.t
		var w := 1.0 if span <= 0.0 else clampf((time - k1.t) / span, 0.0, 1.0)
		w = ease(w, k2.curve)
		var p := k1.pos.cubic_interpolate(k2.pos, k0.pos, k3.pos, w)
		var tip := _dir(k1.tip, rest.tip).cubic_interpolate(_dir(k2.tip, rest.tip), _dir(k0.tip, rest.tip), _dir(k3.tip, rest.tip), w)
		if tip.length() < 0.01:
			tip = rest.tip
		# The blade's roll comes from blending whole key orientations, so the face
		# can never pass through the tip line and flip; the tip keeps its
		# authored path and the orientation is turned onto it.
		var q1 := _quat(k1, rest)
		var q2 := _near(_quat(k2, rest), q1)
		var q0 := _near(_quat(k0, rest), q1)
		var q3 := _near(_quat(k3, rest), q2)
		var b := Basis(q1.spherical_cubic_interpolate(q2, q0, q3, w))
		var y := b.y.normalized()
		var t := tip.normalized()
		var axis := y.cross(t)
		if axis.length() > 0.0001:
			b = Basis(axis.normalized(), y.angle_to(t)) * b
		return Pose.new(rest.pos + p, tip, b.z)
	static func _quat(k: ClipKey, rest: Pose) -> Quaternion:
		return Pose.new(Vector3.ZERO, _dir(k.tip, rest.tip), _dir(k.face, rest.face)).basis().get_rotation_quaternion()
	static func _near(q: Quaternion, to: Quaternion) -> Quaternion:
		return q if q.dot(to) >= 0.0 else -q
	static func _dir(v: Variant, fallback: Vector3) -> Vector3:
		return v if v != null else fallback

## Per-family rest, guard (melee stance held) and aim (ranged stance held)
## poses: [hand pos, tip, face]. "off" is the left hand when it holds its own
## item or gauntlet.
const RESTS := {
	&"blade": {"rest": [Vector3(0.27, -0.29, -0.46), Vector3(-0.3, 0.8, -0.5), Vector3(0.15, -0.6, 0.8)],
		"guard": [Vector3(0.17, -0.2, -0.44), Vector3(-1, 0.4, -0.35), Vector3(0, 0.3, 1)]},
	&"heavy": {"rest": [Vector3(0.42, -0.45, -0.42), Vector3(0.5, 0.85, 0.0), Vector3(0.3, 0.2, 1)],
		"guard": [Vector3(0.16, -0.22, -0.4), Vector3(-1, 0.5, -0.3), Vector3(0, 0.3, 1)]},
	&"thrust": {"rest": [Vector3(0.24, -0.26, -0.42), Vector3(-0.15, 0.4, -1), Vector3(0, 1, 0.3)],
		"guard": [Vector3(0.16, -0.17, -0.5), Vector3(-0.1, 0.15, -1), Vector3(1, 0.2, 0)]},
	&"blunt": {"rest": [Vector3(0.27, -0.32, -0.44), Vector3(-0.2, 0.85, -0.4), Vector3(0.3, 0.1, 1)],
		"guard": [Vector3(0.18, -0.2, -0.44), Vector3(-0.9, 0.55, -0.3), Vector3(0, 0.3, 1)]},
	&"spear": {"rest": [Vector3(0.1, -0.25, -0.4), Vector3(-0.3, 0.1, -1), Vector3(-0.8, -0.6, 0)],
		"guard": [Vector3(0.08, -0.2, -0.36), Vector3(-0.22, 0.05, -1), Vector3(-0.8, -0.6, 0)]},
	&"halberd": {"rest": [Vector3(0.26, -0.3, -0.36), Vector3(-0.2, 0.55, -0.8), Vector3(0.15, -0.6, 0.8)],
		"guard": [Vector3(0.18, -0.22, -0.26), Vector3(-0.1, 0.25, -1), Vector3(1, 0, 0)]},
	&"staff": {"rest": [Vector3(0.25, -0.34, -0.4), Vector3(-0.2, 0.95, -0.3), Vector3(0, 0, 1)],
		"guard": [Vector3(0.16, -0.24, -0.4), Vector3(-1, 0.6, -0.2), Vector3(0, 0.2, 1)]},
	&"whip": {"rest": [Vector3(0.26, -0.29, -0.42), Vector3(-0.1, 0.6, -0.8), Vector3(0, 0, 1)],
		"guard": [Vector3(0.2, -0.22, -0.44), Vector3(-0.3, 0.8, -0.4), Vector3(0, 0, 1)]},
	&"fist": {"rest": [Vector3(0.2, -0.22, -0.42), Vector3(-0.1, 0.5, -0.9), Vector3(0, 1, 0.5)],
		"guard": [Vector3(0.14, -0.15, -0.34), Vector3(-0.1, 0.5, -0.9), Vector3(0, 1, 0.3)],
		"off": [Vector3(-0.2, -0.22, -0.42), Vector3(0.1, 0.5, -0.9), Vector3(0, 1, 0.5)],
		"off_guard": [Vector3(-0.13, -0.14, -0.33), Vector3(0.1, 0.5, -0.9), Vector3(0, 1, 0.3)]},
	&"wand": {"rest": [Vector3(0.25, -0.26, -0.42), Vector3(-0.15, 0.5, -0.85), Vector3(0, 0, 1)],
		"guard": [Vector3(0.18, -0.2, -0.45), Vector3(-0.1, 0.3, -1), Vector3(0, 1, 0)]},
	&"pistol": {"rest": [Vector3(0.19, -0.18, -0.36), Vector3(-0.2, 0.05, -1), Vector3(0.15, 1, 0)],
		"aim": [Vector3(0.0, -0.105, -0.36), Vector3(0, 0, -1), Vector3(0, 1, 0)]},
	&"rifle": {"rest": [Vector3(0.18, -0.21, -0.3), Vector3(-0.12, 0.03, -1), Vector3(0.12, 1, 0)],
		"aim": [Vector3(0.0, -0.12, -0.24), Vector3(0, 0, -1), Vector3(0, 1, 0)]},
	&"thrown": {"rest": [Vector3(0.25, -0.27, -0.44), Vector3(-0.2, 0.8, -0.5), Vector3(0.15, -0.6, 0.8)]},
	&"bow": {"rest": [Vector3(-0.12, -0.3, -0.45), Vector3(0.6, 1, -0.1), Vector3(-0.2, -0.35, 1)],
		"aim": [Vector3(-0.03, -0.11, -0.5), Vector3(0.55, 1, 0), Vector3(-0.1, -0.25, 1)]},
}
## Resting poses for weapons whose family rest would leave the head out of view
## or edge-on. Swings still follow the family's path (_family_path);
## a fourth entry is the face their keys use when they name none.
const WEAPON_RESTS := {
	"Greataxe": [Vector3(0.36, -0.42, -0.42), Vector3(0.22, 0.8, -0.5), Vector3(0.0, 0.1, 1)],
	"Maul": [Vector3(0.36, -0.42, -0.42), Vector3(0.25, 0.72, -0.6), Vector3(0.3, 0.1, 1)],
	"Halberd": [Vector3(0.36, -0.42, -0.4), Vector3(0.2, 0.75, -0.65), Vector3(0.0, 0.1, 1), Vector3(0.8, -0.6, 0.3)],
}
## Left hand holding a shield or focus, and raised for a block. The raised
## shield stays left of and below the crosshair so it never hides the target.
const OFF_ITEM_REST := [Vector3(-0.27, -0.3, -0.44), Vector3(0.1, 1, -0.2), Vector3(0, 0, 1)]
const OFF_ITEM_GUARD := [Vector3(-0.17, -0.25, -0.42), Vector3(0.15, 1, -0.05), Vector3(-0.2, 0, 1)]
## A lowered shield sits further down and out to the left, mostly below the
## view; it rises to OFF_ITEM_GUARD when raised.
const SHIELD_REST := [Vector3(-0.36, -0.5, -0.42), Vector3(0.12, 1, -0.3), Vector3(0.1, 0, 1)]
## Taller shields sit further down and left (rest and raised) so their top
## edge stays clear of the crosshair; keyed by base (base_line_id prefix).
const SHIELD_SIZE_SHIFT := {
	"tower": Vector3(-0.07, -0.14, 0.0), "pavise": Vector3(-0.07, -0.14, 0.0),
	"great": Vector3(-0.06, -0.1, 0.0), "kite": Vector3(-0.04, -0.07, 0.0),
	"spiked": Vector3(-0.03, -0.04, 0.0), "rune": Vector3(-0.03, -0.04, 0.0),
	"warded": Vector3(-0.03, -0.04, 0.0), "buckler": Vector3(-0.01, -0.02, 0.0),
}

## Clip keys: [phase, fraction of that phase, hand offset, tip, face, ease curve].
## Phases "w" windup, "s" strike, "r" recovery; every clip ends back at rest.
## Ease curves follow Godot's ease(): <1 decelerates, >1 accelerates.
const DIAGONAL := [
	["w", 1.0, Vector3(0.1, 0.17, 0.1), Vector3(0.45, 0.8, 0.35), Vector3(-0.6, 0, 1), 0.45],
	["s", 0.45, Vector3(-0.1, 0.06, -0.16), Vector3(-0.35, 0.45, -0.85), Vector3(-0.8, -0.3, 0.3), 2.2],
	["s", 1.0, Vector3(-0.26, -0.08, -0.12), Vector3(-0.75, -0.25, -0.6), Vector3(-0.3, -0.9, 0.3), 0.55],
	["r", 0.25, Vector3(-0.28, -0.1, -0.1), Vector3(-0.72, -0.32, -0.6), Vector3(-0.3, -0.9, 0.3), 0.5],
]
const HORIZONTAL := [
	["w", 1.0, Vector3(0.1, 0.07, 0.06), Vector3(0.95, 0.3, 0.1), Vector3(0, 1, 0), 0.45],
	["s", 0.5, Vector3(-0.06, 0.03, -0.2), Vector3(-0.05, 0.12, -1), Vector3(0, 1, 0), 2.2],
	["s", 1.0, Vector3(-0.36, -0.06, -0.08), Vector3(-0.9, -0.05, -0.4), Vector3(0, 1, 0), 0.55],
	["r", 0.25, Vector3(-0.38, -0.08, -0.06), Vector3(-0.85, -0.1, -0.35), Vector3(0, 1, 0), 0.5],
]
const OVERHEAD := [
	["w", 1.0, Vector3(0.02, 0.24, 0.05), Vector3(-0.15, 0.85, 0.45), Vector3(1, 0, 0), 0.45],
	["s", 0.5, Vector3(-0.07, 0.14, -0.22), Vector3(-0.1, 0.65, -0.8), Vector3(1, 0, 0), 2.4],
	["s", 1.0, Vector3(-0.1, -0.06, -0.2), Vector3(-0.1, -0.4, -0.92), Vector3(1, 0, 0), 0.5],
	["r", 0.3, Vector3(-0.1, -0.08, -0.18), Vector3(-0.1, -0.45, -0.9), Vector3(1, 0, 0), 0.5],
]
const BACKHAND := [
	["w", 1.0, Vector3(-0.24, 0.1, 0.06), Vector3(-0.85, 0.45, 0.1), Vector3(0, 1, 0.3), 0.45],
	["s", 0.5, Vector3(-0.05, 0.05, -0.2), Vector3(-0.1, 0.1, -1), Vector3(0, 1, 0), 2.2],
	["s", 1.0, Vector3(0.12, -0.12, -0.05), Vector3(0.9, -0.25, -0.25), Vector3(0, 1, 0), 0.55],
]
const STAB := [
	["w", 1.0, Vector3(0.03, 0.03, 0.12), Vector3(-0.05, 0.35, -1), null, 0.45],
	["s", 1.0, Vector3(-0.12, 0.08, -0.32), Vector3(-0.15, 0.08, -1), null, 0.4],
	["r", 0.2, Vector3(-0.12, 0.08, -0.3), Vector3(-0.15, 0.08, -1), null, 0.5],
]
const LUNGE := [
	["w", 1.0, Vector3(0.05, 0.05, 0.08), Vector3(0.1, 0.45, -0.9), Vector3(1, 0, 0), 0.45],
	["s", 0.6, Vector3(-0.15, 0.1, -0.4), Vector3(-0.12, 0.1, -1), Vector3(0.3, 1, 0), 2.0],
	["s", 1.0, Vector3(-0.15, 0.09, -0.42), Vector3(-0.12, 0.08, -1), Vector3(1, 0.2, 0), 0.5],
	["r", 0.25, Vector3(-0.15, 0.08, -0.4), Vector3(-0.12, 0.08, -1), Vector3(1, 0.2, 0), 0.5],
]
const POLE_JAB := [
	["w", 1.0, Vector3(0.0, 0.0, 0.1), null, null, 0.45],
	["s", 1.0, Vector3(-0.04, 0.03, -0.36), Vector3(-0.06, 0.08, -1), null, 0.4],
	["r", 0.25, Vector3(-0.04, 0.03, -0.34), Vector3(-0.06, 0.08, -1), null, 0.5],
]
## Spear thrusts reach less far than the polearm ones: both arms are on it.
const SPEAR_JAB := [
	["w", 1.0, Vector3(0.0, 0.0, 0.08), null, null, 0.45],
	["s", 1.0, Vector3(-0.04, 0.03, -0.24), Vector3(-0.2, 0.06, -1), null, 0.4],
	["r", 0.25, Vector3(-0.04, 0.03, -0.22), Vector3(-0.2, 0.06, -1), null, 0.5],
]
const SPEAR_DRIVE := [
	["w", 1.0, Vector3(0.02, 0.1, 0.12), Vector3(-0.05, 0.35, -0.9), null, 0.45],
	["s", 1.0, Vector3(-0.04, -0.04, -0.3), Vector3(-0.04, -0.15, -1), null, 0.4],
	["r", 0.25, Vector3(-0.04, -0.05, -0.28), Vector3(-0.04, -0.16, -1), null, 0.5],
]
const POLE_DRIVE := [
	["w", 1.0, Vector3(0.02, 0.14, 0.16), Vector3(-0.1, 0.4, -0.9), null, 0.45],
	["s", 1.0, Vector3(-0.08, -0.06, -0.46), Vector3(-0.08, -0.25, -1), null, 0.4],
	["r", 0.25, Vector3(-0.08, -0.07, -0.44), Vector3(-0.08, -0.28, -1), null, 0.5],
]
const WHIP_CRACK := [
	["w", 1.0, Vector3(0.08, 0.18, 0.06), Vector3(0.15, 0.95, 0.15), Vector3(0, 0, 1), 0.45],
	["s", 0.55, Vector3(-0.05, 0.02, -0.25), Vector3(-0.1, 0.3, -1), Vector3(0, 1, 0), 2.2],
	["s", 1.0, Vector3(-0.08, -0.12, -0.2), Vector3(-0.1, -0.45, -1), Vector3(0, 1, 0), 0.5],
]
const WAND_FLICK := [
	["w", 1.0, Vector3(0.04, 0.1, 0.08), Vector3(0.0, 0.9, 0.3), null, 0.45],
	["s", 1.0, Vector3(-0.06, 0.02, -0.2), Vector3(-0.15, 0.2, -1), null, 0.4],
	["r", 0.2, Vector3(-0.06, 0.02, -0.19), Vector3(-0.15, 0.2, -1), null, 0.5],
]
## Wand shots: whip the wand across the body and back, alternating sides
## (the mirrored clip plays on every other shot).
const WAND_SLING := [
	["w", 1.0, Vector3(-0.16, 0.08, 0.04), Vector3(-0.95, 0.45, 0.05), null, 0.45],
	["s", 0.55, Vector3(0.0, 0.07, -0.16), Vector3(0.0, 0.4, -0.9), null, 2.0],
	["s", 1.0, Vector3(0.18, 0.0, -0.1), Vector3(0.95, 0.15, -0.35), null, 0.5],
	["r", 0.35, Vector3(0.17, 0.0, -0.1), Vector3(0.9, 0.18, -0.4), null, 0.5],
]
const PUNCH := [
	["w", 1.0, Vector3(0.03, -0.02, 0.08), null, null, 0.45],
	["s", 1.0, Vector3(-0.1, 0.07, -0.24), Vector3(-0.15, 0.3, -1), null, 0.35],
	["r", 0.2, Vector3(-0.1, 0.07, -0.22), Vector3(-0.15, 0.3, -1), null, 0.5],
]
## Moveset side cuts, coiled over the shoulder. The flat turns so the edge
## leads the whole way: a forehand from the right (palm up), and a true
## backhand from the left (palm rolled down), not a mirrored forehand.
const SIDE_CUT := [
	["w", 1.0, Vector3(0.18, 0.1, 0.06), Vector3(1, 0.2, 0.15), Vector3(-0.2, 1, 0), 0.45],
	["s", 0.5, Vector3(0.0, 0.05, -0.22), Vector3(-0.55, 0.1, -0.85), Vector3(0.05, 1, 0.08), 2.2],
	["s", 1.0, Vector3(-0.32, -0.02, -0.1), Vector3(-1, -0.05, 0.1), Vector3(0, 1, 0), 0.55],
	["r", 0.25, Vector3(-0.33, -0.04, -0.08), Vector3(-0.95, -0.1, 0.05), Vector3(0, 1, 0), 0.5],
]
## Roll the high left finish over the shoulder, then extend through centre.
const MONTANTE_BACK := [
	["w", 0.48, Vector3(-0.22, 0.17, -0.05), Vector3(-0.78, 0.62, -0.12), Vector3(-0.5, -0.7, 0.5), 0.8],
	["w", 1.0, Vector3(-0.19, 0.19, 0.04), Vector3(-1, 0.24, 0.12), Vector3(-0.2, -0.9, 0.35), 0.75],
	["s", 0.46, Vector3(-0.03, 0.08, -0.21), Vector3(0.14, -0.02, -1), Vector3(-0.3, -1, 0), 2.1],
	["s", 1.0, Vector3(0.23, -0.05, -0.1), Vector3(1, -0.28, -0.08), Vector3(-0.25, -1, 0), 0.7],
	["r", 0.38, Vector3(0.24, -0.03, -0.04), Vector3(1, -0.13, 0.15), Vector3(-0.1, -0.9, 0.4), 0.55],
]
const SIDE_CUT_BACK := [
	["w", 1.0, Vector3(-0.22, 0.1, 0.04), Vector3(-0.97, 0.0, -0.26), Vector3(-0.22, -0.5, 0.84), 0.45],
	["s", 0.5, Vector3(0.02, 0.05, -0.22), Vector3(0.55, 0.1, -0.85), Vector3(0.05, -1, -0.08), 2.2],
	["s", 1.0, Vector3(0.22, -0.04, -0.12), Vector3(1, -0.05, 0.05), Vector3(0, -1, 0), 0.55],
	["r", 0.25, Vector3(0.23, -0.06, -0.1), Vector3(0.95, -0.1, 0.05), Vector3(0, -1, 0), 0.5],
]
## Pirouette seen from inside: a flat cut across, out past the left edge,
## dipping down under the view and back in from the right for a second pass
## (the blade drops rather than pointing back, which no wrist can follow). The view never turns. _BACK is the backhand, palm down.
const PIROUETTE := [
	["w", 1.0, Vector3(0.18, 0.1, 0.06), Vector3(1, 0.2, 0.15), Vector3(-0.2, 1, 0), 0.45],
	["s", 0.25, Vector3(0.0, 0.05, -0.22), Vector3(-0.55, 0.1, -0.85), Vector3(0.05, 1, 0.08), 2.0],
	["s", 0.45, Vector3(-0.4, -0.05, -0.05), Vector3(-1, 0, 0.35), Vector3(0, 1, 0), 1.0],
	["s", 0.6, Vector3(0.0, -0.4, 0.0), Vector3(0, -0.98, -0.17), Vector3(-0.5, 0.15, -0.85), 1.0],
	["s", 0.75, Vector3(0.4, -0.05, -0.05), Vector3(1, 0, 0.35), Vector3(-0.1, 1, 0), 1.0],
	["s", 0.88, Vector3(0.0, 0.05, -0.22), Vector3(-0.55, 0.1, -0.85), Vector3(0.05, 1, 0.08), 1.0],
	["s", 1.0, Vector3(-0.32, -0.02, -0.1), Vector3(-1, -0.05, 0.1), Vector3(0, 1, 0), 0.55],
	["r", 0.25, Vector3(-0.33, -0.04, -0.08), Vector3(-0.95, -0.1, 0.05), Vector3(0, 1, 0), 0.5],
]
const PIROUETTE_BACK := [
	["w", 1.0, Vector3(-0.22, 0.1, 0.04), Vector3(-0.97, 0.0, -0.26), Vector3(-0.22, -0.5, 0.84), 0.45],
	["s", 0.25, Vector3(0.02, 0.05, -0.22), Vector3(0.55, 0.1, -0.85), Vector3(0.05, -1, -0.08), 2.0],
	["s", 0.45, Vector3(0.4, -0.05, -0.05), Vector3(1, 0, 0.35), Vector3(0, -1, 0), 1.0],
	["s", 0.6, Vector3(0.0, -0.4, 0.0), Vector3(0, -0.98, -0.17), Vector3(0.5, 0.15, -0.85), 1.0],
	["s", 0.75, Vector3(-0.4, -0.05, -0.05), Vector3(-1, 0, 0.35), Vector3(0.1, -1, 0), 1.0],
	["s", 0.88, Vector3(0.02, 0.05, -0.22), Vector3(0.55, 0.1, -0.85), Vector3(0.05, -1, -0.08), 1.0],
	["s", 1.0, Vector3(0.22, -0.04, -0.12), Vector3(1, -0.05, 0.05), Vector3(0, -1, 0), 0.55],
	["r", 0.25, Vector3(0.23, -0.06, -0.1), Vector3(0.95, -0.1, 0.05), Vector3(0, -1, 0), 0.5],
]
## Halo cut: the blade swings out left, over the top of the view and round
## to coil on the right (seen from inside, a blade circling the head), then
## comes down in a diagonal cut.
const HALO_CUT := [
	["w", 0.3, Vector3(-0.06, 0.14, 0.04), Vector3(-0.85, 0.5, 0.15), Vector3(0, 0.2, 1), 0.6],
	["w", 0.65, Vector3(0.0, 0.2, 0.06), Vector3(-0.1, 1, 0.25), Vector3(0, 0.3, 1), 1.0],
	["w", 1.0, Vector3(0.12, 0.18, 0.08), Vector3(0.75, 0.5, 0.4), Vector3(-0.6, 0, 1), 0.8],
	["s", 0.45, Vector3(-0.1, 0.06, -0.16), Vector3(-0.35, 0.45, -0.85), Vector3(-0.8, -0.3, 0.3), 2.2],
	["s", 1.0, Vector3(-0.26, -0.08, -0.12), Vector3(-0.75, -0.25, -0.6), Vector3(-0.3, -0.9, 0.3), 0.55],
	["r", 0.25, Vector3(-0.28, -0.1, -0.1), Vector3(-0.72, -0.32, -0.6), Vector3(-0.3, -0.9, 0.3), 0.5],
]
## Rising cut: low on the right, up and across to high on the left.
const RISING := [
	["w", 0.45, Vector3(0.14, 0.06, -0.12), Vector3(1, 0.1, -0.1), Vector3(0.1, 0.4, 0.9), 0.6],
	["w", 1.0, Vector3(0.16, 0.02, -0.2), Vector3(0.85, -0.5, -0.1), Vector3(0.45, 0.75, -0.45), 0.45],
	["s", 0.45, Vector3(-0.02, 0.08, -0.2), Vector3(-0.1, 0.15, -1), Vector3(0, 1, 0), 2.2],
	["s", 1.0, Vector3(-0.18, 0.15, -0.14), Vector3(-0.5, 0.75, -0.45), Vector3(0.3, 0.9, 0.3), 0.55],
	["r", 0.25, Vector3(-0.19, 0.16, -0.12), Vector3(-0.48, 0.8, -0.4), Vector3(0.3, 0.9, 0.3), 0.5],
]
## Pommel smack (two-handers): solved from SwingSpecs.POMMEL, a hammer from
## above (hands cock high by the left side, blade hidden behind the shoulder,
## then drop pommel first to just above eye level).
const POMMEL := SolvedClips.POMMEL
const HOOK := [
	["w", 1.0, Vector3(0.1, -0.02, 0.06), Vector3(0.3, 0.1, -1), Vector3(0, 1, 0), 0.45],
	["s", 0.6, Vector3(-0.08, 0.07, -0.26), Vector3(-0.6, 0.05, -1), Vector3(0, 1, 0), 2.0],
	["s", 1.0, Vector3(-0.24, 0.06, -0.2), Vector3(-1, 0, -0.4), Vector3(0, 1, 0), 0.5],
]
const UPPERCUT := [
	["w", 1.0, Vector3(0.05, -0.14, 0.08), Vector3(0, -0.3, -1), Vector3(0, 0, 1), 0.45],
	["s", 1.0, Vector3(-0.12, 0.16, -0.3), Vector3(-0.1, 0.8, -0.6), Vector3(0, 0, 1), 0.4],
	["r", 0.25, Vector3(-0.12, 0.17, -0.28), Vector3(-0.1, 0.85, -0.5), Vector3(0, 0, 1), 0.5],
]
const PISTOL_KICK := [
	["s", 1.0, Vector3(0.0, 0.025, 0.06), Vector3(0, 0.55, -1), null, 0.25],
]
const RIFLE_KICK := [
	["s", 1.0, Vector3(0.0, 0.012, 0.07), Vector3(0, 0.15, -1), null, 0.25],
]
## Throwing weapons, one clip per type. The held model hides from the
## release until the hand is back.
const THROWS := {
	# Axe: overhand, back past the ear then whipped forward.
	"Throwing Axe": [
		["w", 1.0, Vector3(0.06, 0.2, 0.16), Vector3(0.1, 0.9, 0.45), Vector3(1, 0, 0), 0.45],
		["s", 1.0, Vector3(-0.1, 0.02, -0.3), Vector3(-0.1, 0.25, -1), Vector3(1, 0, 0), 0.4],
		["r", 0.3, Vector3(-0.1, -0.04, -0.26), Vector3(-0.1, 0.1, -1), Vector3(1, 0, 0), 0.5],
	],
	# Knife: a short cocked wrist by the cheek, flicked straight out.
	"Throwing Knife": [
		["w", 1.0, Vector3(0.03, 0.1, 0.08), Vector3(0.35, 0.75, 0.55), Vector3(0.3, 0, 1), 0.45],
		["s", 1.0, Vector3(-0.08, 0.04, -0.3), Vector3(-0.15, 0.05, -1), Vector3(0, 1, 0.2), 0.3],
		["r", 0.3, Vector3(-0.08, -0.02, -0.26), Vector3(-0.15, 0.0, -1), Vector3(0, 1, 0.2), 0.5],
	],
	# Javelin: laid level over the shoulder, drawn back along the line, thrust.
	"Javelin": [
		["w", 1.0, Vector3(0.03, 0.15, 0.13), Vector3(-0.05, 0.2, -1), Vector3(0, 1, 0), 0.45],
		["s", 1.0, Vector3(-0.08, 0.12, -0.42), Vector3(-0.05, 0.12, -1), Vector3(0, 1, 0), 0.35],
		["r", 0.3, Vector3(-0.08, 0.04, -0.34), Vector3(-0.05, 0.05, -1), Vector3(0, 1, 0), 0.5],
	],
	# Grenade: dropped low and back, then lobbed up and forward underhand.
	"Grenade": [
		["w", 1.0, Vector3(0.05, -0.1, 0.12), Vector3(0.1, -0.3, 0.95), null, 0.45],
		["s", 1.0, Vector3(-0.06, 0.12, -0.3), Vector3(-0.1, 0.6, -0.8), null, 0.4],
		["r", 0.3, Vector3(-0.06, 0.08, -0.26), Vector3(-0.1, 0.4, -0.9), null, 0.5],
	],
}
## How far the string hand pulls back from the brace at full draw (aiming).
## Where a drawn bow's nock sits: low under the bow arm, so the string and
## the arrow shaft run back beneath the left forearm.
const BOW_ANCHOR := Vector3(-0.06, -0.28, -0.22)
const BOW_RELEASE := [
	["s", 1.0, Vector3(0.0, 0.0, -0.03), Vector3(0.12, 1, -0.15), null, 0.3],
]

## Visceral attack: draw back, plunge deep, twist, then tear out down and away.
const MANTLE := [
	["w", 1.0, Vector3(0.1, -0.3, 0.08), Vector3(0.45, -0.6, -0.65), null, 0.5],
	["s", 1.0, Vector3(0.08, -0.34, 0.04), Vector3(0.4, -0.65, -0.65), null, 0.8],
]
const VISCERAL := [
	["w", 1.0, Vector3(0.05, 0.03, 0.18), Vector3(-0.05, 0.25, -1), null, 0.45],
	["s", 0.3, Vector3(-0.12, 0.0, -0.42), Vector3(-0.1, 0.05, -1), null, 2.4],
	["s", 1.0, Vector3(-0.13, -0.02, -0.4), Vector3(-0.3, 0.05, -1), Vector3(0.6, 0.8, 0), 0.6],
	["r", 0.35, Vector3(0.12, -0.18, -0.12), Vector3(0.7, -0.4, -0.6), null, 2.2],
]

## Parry brace per family, [hand pos, tip, face] like RESTS: the weapon laid
## across the body in front of the face. Melee only (see ParryRiposteHandler).
const PARRY_POSES := {
	&"blade": [Vector3(0.1, -0.13, -0.42), Vector3(-1, 0.3, -0.25), Vector3(0, 0.35, 1)],
	&"heavy": [Vector3(0.16, -0.16, -0.4), Vector3(-1, 0.45, -0.2), Vector3(0, 0.35, 1)],
	&"thrust": [Vector3(0.12, -0.16, -0.46), Vector3(-0.6, 0.7, -0.4), Vector3(0.3, 0.2, 1)],
	&"blunt": [Vector3(0.1, -0.14, -0.42), Vector3(-1, 0.4, -0.25), Vector3(0, 0.35, 1)],
	&"spear": [Vector3(0.16, -0.16, -0.32), Vector3(-1, 0.18, -0.35), Vector3(0, 1, 0.3)],
	&"halberd": [Vector3(0.16, -0.16, -0.32), Vector3(-1, 0.2, -0.35), Vector3(0, 0.3, 1)],
	&"staff": [Vector3(0.16, -0.16, -0.34), Vector3(-1, 0.2, -0.3), Vector3(0, 0.3, 1)],
	&"whip": [Vector3(0.1, -0.13, -0.42), Vector3(-1, 0.4, -0.2), Vector3(0, 0.3, 1)],
	&"fist": [Vector3(0.1, -0.1, -0.34), Vector3(-0.5, 0.85, -0.3), Vector3(0, 0.6, 1)],
}
## Dual wield crosses the blades: both tips tilt up so they meet in an X.
const PARRY_DUAL_TILT := Vector3(0.25, 0.35, 0.0)
## Shield parry, as offsets from OFF_ITEM_REST: cocked in edge-first during
## startup, then swung out and forward, turned outward to bat the blow aside.
## Stays low and left of centre so the shield never covers the crosshair.
const SHIELD_PARRY := [
	["w", 1.0, Vector3(0.04, 0.03, 0.04), Vector3(0.35, 1, 0.1), Vector3(0.8, 0, 0.6), 0.5],
	["s", 0.35, Vector3(0.06, 0.05, -0.1), Vector3(0.1, 1, -0.25), Vector3(-0.55, 0, 1), 0.5],
	["s", 1.0, Vector3(0.05, 0.05, -0.11), Vector3(0.1, 1, -0.25), Vector3(-0.55, 0, 1), 1.0],
	["r", 0.3, Vector3(0.03, 0.02, -0.07), Vector3(0.1, 1, -0.2), Vector3(-0.45, 0, 1), 0.6],
]
## How far the window pushes the brace into the blow, and the whiff sag.
const PARRY_PRESS := Vector3(0.0, 0.0, -0.025)
const PARRY_SAG := Vector3(0.02, -0.03, 0.02)

## [light, heavy, charged] clip per melee family.
const MELEE_CLIPS := {
	&"blade": [DIAGONAL, HORIZONTAL, OVERHEAD],
	&"heavy": [DIAGONAL, HORIZONTAL, OVERHEAD],
	&"thrust": [STAB, LUNGE, BACKHAND],
	&"blunt": [DIAGONAL, OVERHEAD, OVERHEAD],
	&"spear": [SPEAR_JAB, SPEAR_JAB, SPEAR_DRIVE],
	&"halberd": [POLE_JAB, OVERHEAD, HORIZONTAL],
	&"staff": [POLE_JAB, HORIZONTAL, OVERHEAD],
	&"whip": [WHIP_CRACK, WHIP_CRACK, WHIP_CRACK],
	&"fist": [PUNCH, HOOK, UPPERCUT],
	&"wand": [WAND_FLICK, WAND_FLICK, WAND_FLICK],
}

## Reload: tilt the weapon in, hold while the off hand works, bring it back.
const RELOAD := [
	["w", 1.0, Vector3(0.0, -0.07, 0.05), Vector3(-0.4, 0.35, -0.85), Vector3(-0.6, 1, 0), 0.5],
	["s", 0.5, Vector3(0.01, -0.09, 0.05), Vector3(-0.42, 0.3, -0.85), Vector3(-0.6, 1, 0), -1.8],
	["s", 1.0, Vector3(0.0, -0.06, 0.04), Vector3(-0.38, 0.38, -0.85), Vector3(-0.6, 1, 0), -1.8],
]
const RELOAD_OFF := [
	["w", 1.0, Vector3(-0.02, -0.25, 0.08), null, null, 0.6],
	["s", 0.6, Vector3(0.0, -0.22, 0.06), null, null, -1.8],
	["s", 1.0, Vector3(0.0, 0.0, 0.0), null, null, 0.5],
]
## Off hand casting: up into view, push forward, drop away.
## One-handed gun reload: the free hand comes up under the grip with a fresh mag.
const RELOAD_OFF_FREE := [
	["w", 1.0, Vector3(0.3, 0.3, -0.05), Vector3(0.3, 1, -0.3), Vector3(0, 0, 1), 0.5],
	["s", 0.45, Vector3(0.44, 0.47, -0.07), Vector3(0.4, 1, -0.4), Vector3(0, 0, 1), -1.8],
	["s", 1.0, Vector3(0.44, 0.49, -0.07), Vector3(0.4, 1, -0.4), Vector3(0, 0, 1), -1.8],
]
const CAST_OFF := [
	["w", 1.0, Vector3(0.12, 0.5, -0.12), Vector3(0.1, 1, -0.3), Vector3(0, 0, 1), 0.45],
	["s", 1.0, Vector3(0.16, 0.54, -0.26), Vector3(0.05, 1, -0.6), Vector3(0, 0, 1), 0.35],
	["r", 0.3, Vector3(0.16, 0.53, -0.24), Vector3(0.05, 1, -0.6), Vector3(0, 0, 1), 0.5],
]
const CAST_MAIN := [
	["w", 1.0, Vector3(0.0, 0.05, 0.06), null, null, 0.45],
	["s", 1.0, Vector3(-0.03, 0.08, -0.14), null, null, 0.35],
]

## DUAL: a second one-handed weapon in the left hand (dual wielding), posed
## as a mirror of its own family's rest.
enum OffMode { HIDDEN, TWO_HAND, ITEM, GAUNTLET, DUAL }
## Dual pistols aim a little apart instead of both on the centre line.
const DUAL_AIM_SPREAD := 0.08

var _player: Player
var _sway: Node3D
var _main: Node3D
var _grip: Node3D
var _off: Node3D
var _off_holder: Node3D
## Markers at each hand's grip (glows hang off them); visible = the hand shows.
var _right_hand: Node3D
var _left_hand: Node3D
var _arms: ViewmodelArms
var _main_drop: float = 0.0
## Keep wrists within ViewmodelArms.WRIST_MAX (off only for checks).
var wrist_limit := true
## How fast (per second) a hand slides into or out of the diagonal swing grip.
const GRIP_TILT_SPEED := 6.0
const SWING_GRIP_FAMILIES: Array[StringName] = [&"blade", &"heavy", &"thrust", &"blunt", &"halberd", &"staff", &"spear", &"whip"]
var _off_drop: float = 1.0
## A one-handed move: 0-1 how far the left hand has let go / the right elbow
## lifted (see MeleeMove.one_hand, elbow_out). Overrides (>= 0) let the swing
## solver hold them at a value.
var _release_w := 0.0
var _release := {"on": false, "elbow": 0.0, "t": 0.0, "w": 0.0, "s": 0.0, "r": 0.0}
var release_override := -1.0
var _hook_w := 0.0
var _hook_k := 0.0
var _hook_dt := 0.0
var elbow_override := -1.0
## Elbow pole and floor at full hook (right arm; mirrored for the left).
const HOOK_POLE := Vector3(0.9, -0.55, 0.25)
const HOOK_ELBOW_DOWN := -0.7
## How fast (per second) the release and hook weights may change.
const RELEASE_SPEED := 12.0
## ELBOW_FOLLOW at full hook: the pole places the elbow.
const HOOK_FOLLOW := 0.25
## How fast (per second) the hook's applied weight may change.
const HOOK_K_SPEED := 6.0
var _weapon_model: Node3D
var _off_model: Node3D
var _muzzle_flash: Node3D

var _weapon: Weapon
var _offhand_item: Item
var _family: StringName = &"blade"
var _weapon_type: String = ""
## Aiming lowers these guns further so their sight post, not the receiver,
## sits on the crosshair (their sights stand taller than the family pose expects).
const AIM_SIGHT_DROP := {"Machine Gun": 0.08}
var _wand_alt: bool = false
var _off_mode: OffMode = OffMode.HIDDEN
var _halfsword := false
var _offhand_grip: Vector3 = Vector3.ZERO
var _off_family: StringName = &"blade"

var _main_track := Track.new()
var _off_track := Track.new()
var _main_pose := Pose.new()
var _off_pose := Pose.new()
var _guard: bool = false
const GuardedView = preload("res://entities/player/guarded/GuardedView.gd")
var _guarded: GuardedView
var _aiming: bool = false
var _guard_w: float = 0.0
var _shield_w: float = 0.0
var _aim_w: float = 0.0
var _fist_alt: bool = false
var _parry_shield: bool = false

var _mouse_delta := Vector2.ZERO
var _sway_offset := Vector3.ZERO
var _sway_tilt := Vector3.ZERO
var _bob_phase: float = 0.0
var _bob_w: float = 0.0
var _sprint_w: float = 0.0
var _time: float = 0.0
var _equip_t: float = 1.0
var _was_on_floor: bool = true
var _fall_speed: float = 0.0
var _kick_pos := Vector3.ZERO
var _kick_pos_v := Vector3.ZERO
var _kick_rot := Vector3.ZERO
var _kick_rot_v := Vector3.ZERO
var _flash_t: float = 0.0
var _reactions := ArmReactions.new()
## Fixed viewmodel FOV + drawn in front of the world (ViewmodelMaterials).
var _vm_materials := ViewmodelMaterials.new()
## Wall pull-back: starts WALL_PROBE m from a wall, full at WALL_FULL m.
const WALL_PROBE := 0.85
const WALL_FULL := 0.35
const WALL_POS := Vector3(0.03, -0.11, 0.09)
const WALL_ROT := Vector3(-0.5, 0.35, 0.12)
var _wall_w: float = 0.0
var _cast_glow: MeshInstance3D
var _cast_glow_t: float = 0.0
## Spell casting with a non-conduit weapon: the weapon is put away, both hands
## glow in the spell's colour and weave until the release (_begin_hand_cast()).
const HAND_CAST_RELEASE := 0.35
const HAND_WEAVE := Vector3(0.016, 0.012, 0.0)
var _hand_cast_t: float = 0.0
var _hand_cast_len: float = 1.0
const HAND_CHARGE_SHADER := preload("res://shaders/spell_hand_charge.gdshader")
var _hand_glows: Array[Node3D] = []
var _bow_strings: Array[MeshInstance3D] = []
var _arrow: Node3D
var _bow_release_t: float = 0.0
var _bow_release_len: float = 0.0

func _ready() -> void:
	# Work in camera space: cancel the WeaponSocket offset we sit under.
	position = -(get_parent() as Node3D).position
	_sway = _node("Sway", self)
	_main = _node("Main", _sway)
	_grip = _node("Grip", _main)
	_off = _node("Off", _sway)
	_off_holder = _node("OffHolder", _off)
	_right_hand = _node("Hand", _grip)
	_left_hand = _node("Hand", _off)
	_arms = ViewmodelArms.new()
	_arms.name = "Arms"
	_sway.add_child(_arms)
	_muzzle_flash = _make_muzzle_flash()
	_cast_glow = _make_cast_glow()
	var weapon_mesh := get_node_or_null("WeaponMesh") as MeshInstance3D
	if weapon_mesh:
		# Only the headshot check uses WeaponMesh now (its AttackHitbox child).
		weapon_mesh.reparent(_grip, false)
		weapon_mesh.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.35, 0))
		weapon_mesh.mesh = null
	_snap_to_rest()
	EventBus.hit_landed.connect(_on_hit_landed)
	EventBus.hit_blocked.connect(_on_guarded_block)
	EventBus.reload_started.connect(_on_reload_started)
	EventBus.reload_interrupted.connect(_on_reload_stopped)
	EventBus.reload_finished.connect(_on_reload_stopped)  # Active Reload can end it early
	EventBus.ability_cast.connect(_on_ability_cast)
	EventBus.cast_started.connect(_on_cast_started)
	EventBus.cast_interrupted.connect(_on_cast_interrupted)
	for side in ["r", "l"]:
		_hand_glows.append(_make_hand_glow(_arms.palm_anchor(side)))
	_vm_materials.apply(self)
	get_tree().node_added.connect(_on_node_added)

## Anything added under the rig later (weapon models, FX on the hands or the
## tip) gets the viewmodel projection too; again next frame for materials
## set after add_child.
func _on_node_added(node: Node) -> void:
	# The baked rig shares the world camera projection.
	if _guarded and _guarded.is_ancestor_of(node):
		return
	if node is GeometryInstance3D and is_ancestor_of(node):
		_vm_materials.apply_node(node as GeometryInstance3D)
		_reapply.call_deferred(node)

func _reapply(node: Node) -> void:
	if is_instance_valid(node) and node.is_inside_tree() and is_ancestor_of(node):
		_vm_materials.apply_node(node as GeometryInstance3D)

func _node(n: String, parent: Node3D) -> Node3D:
	var node := Node3D.new()
	node.name = n
	parent.add_child(node)
	return node

# --- public API ---

func set_arm_appearance(raw: Dictionary, body: Armor, gloves: Armor) -> void:
	_arms.set_appearance(raw, body, gloves)
	if _guarded:
		_guarded.set_appearance(_arms.surface, ViewmodelArms.Profile.normalize(raw), body, gloves)

## Rebuilds the held models. Safe to call every equipment change; only
## replays the raise animation when the weapon itself changed.
func set_loadout(weapon: Weapon, offhand: Item) -> void:
	var weapon_changed := weapon != _weapon
	if not weapon_changed and offhand == _offhand_item and (_weapon_model != null or weapon == null):
		return
	_weapon = weapon
	_offhand_item = offhand
	if _weapon_model:
		_weapon_model.queue_free()
		_weapon_model = null
	if _off_model:
		_off_model.queue_free()
		_off_model = null
	_family = WeaponModelLibrary.get_family(weapon.weapon_type) if weapon else &"blade"
	_weapon_type = weapon.weapon_type if weapon else ""
	if _guarded:
		_guarded.reset()
	if _weapon_type == "Greatsword" and WeaponStance.moveset_id_for(weapon) == &"":
		if not _guarded:
			_guarded = GuardedView.new()
			add_child(_guarded)
		_guarded.set_held(_guard)
	elif _guarded:
		_guarded.hide()
		_guarded.queue_free()
		_guarded = null
	_arms.surface.visible = _guarded == null
	_offhand_grip = Vector3.ZERO
	_right_hand.visible = weapon != null
	if weapon:
		_weapon_model = WeaponModelLibrary.build(weapon)
		if _guarded:
			_weapon_model.hide()
			_guarded.mount(WeaponModelLibrary.build(weapon))
		_grip.add_child(_weapon_model)
		_right_hand.visible = not _weapon_model.get_meta("hide_hand", false)
	_halfsword = weapon != null and _weapon_model.has_meta("halfsword_grip") and WeaponStance.moveset_id_for(weapon) == &"halfsword"
	if _halfsword:
		_off_mode = OffMode.TWO_HAND
		# Anchor the rear fist at the lower wrap, leaving the guard between hands.
		var rear: Vector3 = _weapon_model.get_meta("offhand_grip", Vector3.ZERO)
		_weapon_model.position = -rear
		_offhand_grip = _weapon_model.get_meta("halfsword_grip") - rear
	elif weapon and _weapon_model.has_meta("offhand_grip"):
		_off_mode = OffMode.TWO_HAND
		_offhand_grip = _weapon_model.get_meta("offhand_grip")
	elif weapon and weapon.can_dual_wield() and offhand is Weapon and (offhand as Weapon).can_dual_wield():
		_off_mode = OffMode.DUAL
		_off_family = WeaponModelLibrary.get_family(offhand.weapon_type)
		_off_model = WeaponModelLibrary.build(offhand as Weapon)
		_off_holder.add_child(_off_model)
	elif _family == &"fist":
		_off_mode = OffMode.GAUNTLET
		_off_model = WeaponModelLibrary.build_left_gauntlet(weapon)
		_off_holder.add_child(_off_model)
	elif offhand and not offhand.is_ranged_offhand():
		_off_mode = OffMode.ITEM
		_off_model = WeaponModelLibrary.build_offhand(offhand)
		_off_holder.add_child(_off_model)
	else:
		_off_mode = OffMode.HIDDEN
	_left_hand.visible = _off_mode != OffMode.GAUNTLET
	_build_bow_parts()
	_main_track.keys.clear()
	_off_track.keys.clear()
	if weapon_changed:
		_equip_t = 0.0
	_snap_to_rest()

func get_family() -> StringName:
	return _family

## Melee swing or ranged shot, timed to the caller's phases. `backswing`
## mirrors the clip (a combo's second hit sweeps back the other way).
## hands: PlayerMeleeAttack.Strike (0 main, 1 offhand, 2 both) when dual wielding.
func play_attack(kind: Attack, windup: float, strike: float, recovery: float, backswing: bool = false, hands: int = 0) -> void:
	if kind == Attack.FIRE:
		if hands == 1 and _off_mode == OffMode.DUAL:
			_start(_off_track, _mirror(PISTOL_KICK if _off_family == &"pistol" else RIFLE_KICK), 0.0, strike * 0.5, recovery + windup, _off_rest())
			_kick(Vector3(0, 0, 0.02), Vector3(0.05, 0, randf_range(-0.03, 0.03)))
			return
		_play_fire(windup, strike, recovery)
		return
	if _off_mode == OffMode.DUAL and hands != 0:
		var off_clips: Array = MELEE_CLIPS.get(_off_family, MELEE_CLIPS[&"blade"])
		var off_clip: Array = off_clips[kind]
		_start(_off_track, _mirror(off_clip), windup, strike, recovery, _off_rest())
		if hands == 1:
			return
	var clips: Array = MELEE_CLIPS.get(_family, MELEE_CLIPS[&"blade"])
	var clip: Array = clips[kind]
	if _family == &"fist" and kind == Attack.LIGHT:
		# Alternate jabs between the two fists.
		_fist_alt = not _fist_alt
		if _fist_alt:
			_start(_off_track, _mirror(clip), windup, strike, recovery, _off_rest())
			return
	_start(_main_track, _family_path(_mirror(clip) if backswing else clip), windup, strike, recovery, _main_rest())

## Clips a MeleeMove can name (MeleeMove.clip).
## Seconds a cancelled swing takes to ease back to rest.
const CANCEL_RETURN := 0.18

const MOVE_CLIPS := {
	&"HALF_HILT": [
		["w", 1.0, Vector3(0.09, 0.01, 0.03), Vector3(-1, 0.44, -0.36), Vector3.UP, 0.5],
		["s", 1.0, Vector3(-0.04, 0.11, -0.24), Vector3(-1, 0.22, -0.12), Vector3.UP, 0.65],
		["r", 0.48, Vector3(0.01, 0.04, -0.06), Vector3(-1, 0.31, -0.39), Vector3.UP, 0.55],
	],
	&"HALF_HOOK": [
		["w", 1.0, Vector3(0.07, 0.02, 0.0), Vector3(-0.28, 0.48, -1), Vector3(0.45, 1, 0), 0.5],
		["s", 0.6, Vector3(-0.04, 0.07, -0.19), Vector3(-0.52, 0.33, -1), Vector3.UP, 0.6],
		["s", 1.0, Vector3(-0.18, 0.03, -0.1), Vector3(-0.64, 0.24, -1), Vector3.UP, 0.6],
		["r", 0.42, Vector3(-0.08, 0.02, 0.02), Vector3(-0.32, 0.19, -1), Vector3.UP, 0.55],
	],
	# Offsets from the half-sword guard. Set the point before extending,
	# then pull back along the blade before returning to guard.
	&"HALF_JAB": [
		["w", 1.0, Vector3(0.02, 0.04, 0.06), Vector3(-0.20, 0.15, -1), Vector3.UP, 0.5],
		["s", 0.78, Vector3(-0.11, 0.09, -0.26), Vector3(-0.08, 0.13, -1), Vector3.UP, 0.65],
		["s", 1.0, Vector3(-0.11, 0.09, -0.28), Vector3(-0.08, 0.13, -1), Vector3.UP, 0.5],
		["r", 0.48, Vector3(-0.07, 0.06, -0.05), Vector3(-0.13, 0.16, -1), Vector3.UP, 0.7],
	],
	&"HALF_RISE": [
		["w", 1.0, Vector3(-0.09, -0.07, 0.06), Vector3(-0.09, 0.32, -1), Vector3(0.35, 1, 0), 0.5],
		["s", 1.0, Vector3(-0.13, 0.05, -0.31), Vector3(-0.06, 0.18, -1), Vector3(0.18, 1, 0), 0.6],
		["r", 0.45, Vector3(-0.09, 0.01, -0.13), Vector3(-0.09, 0.22, -1), Vector3.UP, 0.6],
	],
	&"HALF_DRIVE": [
		["w", 0.65, Vector3(0.025, 0.05, 0.08), Vector3(-0.27, 0.15, -1), Vector3(0.32, 1, 0), 0.5],
		["w", 1.0, Vector3(-0.02, 0.09, 0.09), Vector3(-0.16, 0.12, -1), Vector3(0.5, 1, 0), 0.6],
		["s", 1.0, Vector3(-0.15, 0.13, -0.39), Vector3(-0.04, 0.10, -1), Vector3.UP, 0.7],
		["r", 0.19, Vector3(-0.15, 0.13, -0.37), Vector3(-0.04, 0.10, -1), Vector3(-0.32, 1, 0), 0.5],
		["r", 0.65, Vector3(-0.08, 0.07, 0.02), Vector3(-0.12, 0.14, -1), Vector3.UP, 0.55],
	],
	&"DIAGONAL": DIAGONAL, &"RISING": RISING, &"SIDE_CUT": SIDE_CUT, &"SIDE_CUT_BACK": SIDE_CUT_BACK, &"MONTANTE_BACK": MONTANTE_BACK, &"HALO_CUT": HALO_CUT, &"PIROUETTE": PIROUETTE, &"PIROUETTE_BACK": PIROUETTE_BACK, &"HORIZONTAL": HORIZONTAL, &"OVERHEAD": OVERHEAD, &"BACKHAND": BACKHAND,
	&"STAB": STAB, &"LUNGE": LUNGE, &"POLE_JAB": POLE_JAB, &"SPEAR_JAB": SPEAR_JAB, &"SPEAR_DRIVE": SPEAR_DRIVE, &"POLE_DRIVE": POLE_DRIVE,
	&"WHIP_CRACK": WHIP_CRACK, &"PUNCH": PUNCH, &"HOOK": HOOK, &"UPPERCUT": UPPERCUT, &"POMMEL": POMMEL,
}

## Families whose rest sits away from the blade rest get their move clips
## shifted onto the blade's line, so a swing crosses the same part of the view.
const MOVE_RECENTRE := {&"heavy": Vector3(-0.15, 0.16, 0.0), &"halberd": Vector3(0.0, 0.0, -0.1), &"staff": Vector3(0.0, 0.0, -0.06)}

## Camera jolt (pitch, yaw, roll) as each guard attack lands, hit or miss: the
## view drops and leans the way the weapon goes.
const GUARD_JOLTS := {
	&"pommel": Vector3(-0.030, 0.008, 0.012),
	&"diagonal": Vector3(-0.030, 0.014, 0.032),
	&"sweep": Vector3(-0.014, -0.022, -0.036),
}
var _swing_jolt := Vector3.ZERO

## A moveset chain's swing. A move without a clip plays
## the family's own clip for `kind`.
func play_move(move: MeleeMove, kind: Attack, windup: float, strike: float, recovery: float) -> void:
	if _guarded and move.stance_clip != &"":
		_guarded.attack(move, _arms)
		_swing_jolt = GUARD_JOLTS.get(move.stance_clip, Vector3.ZERO)
		if move.trail:
			_start_smear(windup, strike)
		return
	if _guarded:
		_guarded.cancel()
		if move.light_clip != &"":
			_guarded.light.start(_guarded.skeleton, move, Vector3(windup, strike, recovery))
	var clip: Array = MOVE_CLIPS.get(move.clip, [])
	if clip.is_empty():
		play_attack(kind, windup, strike, recovery)
		return
	var shift: Vector3 = MOVE_RECENTRE.get(_family, Vector3.ZERO)
	if _halfsword:
		shift = Vector3.ZERO if move.clip.begins_with("HALF_") else shift + _main_rest(true).pos - _main_rest().pos
	if _guarded:
		shift += _pose_from(RESTS[_family].rest).pos - _main_rest().pos
	if shift != Vector3.ZERO:
		clip = clip.map(func(k: Array) -> Array: return [k[0], k[1], (k[2] as Vector3) + shift, k[3], k[4], k[5]])
	if move.mirror:
		clip = _mirror(clip)
	# After the mirror: the rest itself isn't mirrored.
	_start(_main_track, _family_path(clip), windup, strike, recovery, _main_rest())
	_release = {"on": move.one_hand or move.elbow_out > 0.0, "one_hand": move.one_hand, "elbow": move.elbow_out, "t": 0.0, "w": windup, "s": strike, "r": recovery}
	if move.trail:
		_start_smear(windup, strike)

func _start_smear(windup: float, strike: float) -> void:
	_trail_delay = windup
	_trail_left = windup + strike * TRAIL_STRIKE_SHARE
	_trail_color = SMEAR_COLOR
	_trail_inner = SMEAR_INNER
	_trail_reach = SMEAR_REACH
	_trail_points.clear()
	_trail_length = _weapon_length()

## A dodge drops the swing: the weapon eases straight back to rest.
func cancel_swing() -> void:
	if _guarded:
		_guarded.cancel()
	_release["on"] = false
	var rest := _main_rest()
	_start(_main_track, [["r", 1.0, Vector3.ZERO, rest.tip, rest.face, 0.5]], 0.0, 0.0, CANCEL_RETURN, rest)
	_trail_left = 0.0

## Public glance: the swing bounced off scenery.
func play_glance() -> void:
	if _guarded:
		_guarded.light.stop(_guarded.skeleton)
	_reactions.play(&"glance", 1.0, 1.0)
	_camera_kick(Vector3(0.03, 0.0, -0.025))

## Manasaber: a wide slash with whatever is in the main hand, guns included,
## left to right (backswing: right to left). A ribbon of energy trails the
## weapon through the strike when trail_color is set.
func play_slash(windup: float, strike: float, recovery: float, backswing: bool = false, trail_color: Color = Color(0, 0, 0, 0)) -> void:
	_start(_main_track, HORIZONTAL if backswing else _mirror(HORIZONTAL), windup, strike, recovery, _main_rest())
	if trail_color.a > 0.0:
		_trail_delay = windup
		_trail_inner = TRAIL_INNER
		_trail_reach = TRAIL_REACH
		_trail_left = windup + strike * TRAIL_STRIKE_SHARE
		_trail_color = trail_color
		_trail_points.clear()
		_trail_length = _weapon_length()

## Puncture: a straight thrust along the view with whatever is in the main hand.
func play_thrust(windup: float, strike: float, recovery: float) -> void:
	_start(_main_track, STAB, windup, strike, recovery, _main_rest())

## A node riding at the held weapon's point, its +Y along the blade, for
## effects that should leave from the weapon itself (Puncture's spike). Null
## when nothing is held.
func weapon_tip_node() -> Node3D:
	if _guarded and _guarded.visible:
		return _guarded.tip
	if not is_instance_valid(_weapon_model):
		return null
	var tip := _weapon_model.get_node_or_null("TipAnchor") as Node3D
	if tip == null:
		tip = Node3D.new()
		tip.name = "TipAnchor"
		_weapon_model.add_child(tip)
	tip.position = Vector3(0, _weapon_length(), 0)
	return tip

## The held weapon's point in world space (the grip when nothing is held).
func weapon_tip_position() -> Vector3:
	if _guarded and _guarded.visible:
		return _guarded.tip.global_position
	if not is_instance_valid(_weapon_model):
		return global_position
	return ViewmodelMaterials.to_world(get_viewport().get_camera_3d(), _weapon_model.global_transform * Vector3(0, _weapon_length(), 0))

## ---- Weapon trail ------------------------------------------------------------
## A ribbon swept by the weapon: each frame of the strike adds a pair of
## points along the weapon (rig-local, so it rides with the view), from
## TRAIL_INNER to TRAIL_REACH weapon lengths out from the grip - an energy
## blade longer than the weapon itself. Points fade over TRAIL_LIFE.
const TRAIL_LIFE := 0.16
const TRAIL_INNER := 0.8
const TRAIL_REACH := 2.0
const TRAIL_STRIKE_SHARE := 0.95
var _trail: MeshInstance3D
var _trail_mesh: ImmediateMesh
var _trail_points: Array = []  # [inner, outer, born]
var _trail_delay := 0.0
var _trail_left := 0.0
var _trail_color := Color.WHITE
var _trail_length := 0.6
var _trail_inner := TRAIL_INNER
var _trail_reach := TRAIL_REACH
## Steel smear (moveset rows with MeleeMove.trail): a faint blade-length
## motion streak, not an energy blade.
const SMEAR_COLOR := Color(0.42, 0.44, 0.5)
const SMEAR_INNER := 0.35
const SMEAR_REACH := 1.05

## The held model's reach along its tip axis (+Y), from its meshes.
func _weapon_length() -> float:
	if _guarded:
		return _guarded.blade_length
	if _weapon_model == null:
		return 0.6
	var top := 0.0
	var to_model := _weapon_model.global_transform.affine_inverse()
	for node in _weapon_model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh:
			top = maxf(top, ((to_model * mi.global_transform) * mi.get_aabb()).end.y)
	return clampf(top, 0.25, 1.4)

## The trail's samples with curved steps between them: a fast cut covers a third
## of the view per frame, which straight steps draw as a bent line.
func _curved_trail() -> Array:
	var out := []
	var last := _trail_points.size() - 1
	for i in last:
		var a: Array = _trail_points[maxi(i - 1, 0)]
		var b: Array = _trail_points[i]
		var c: Array = _trail_points[i + 1]
		var d: Array = _trail_points[mini(i + 2, last)]
		for step in 5:
			var w := step / 5.0
			out.append([(b[0] as Vector3).cubic_interpolate(c[0], a[0], d[0], w), (b[1] as Vector3).cubic_interpolate(c[1], a[1], d[1], w), lerpf(b[2], c[2], w)])
	out.append(_trail_points[last])
	return out

func _update_trail(delta: float) -> void:
	var now := _time
	if _trail_left > 0.0:
		_trail_left -= delta
		_trail_delay -= delta
		if _trail_delay <= 0.0 and _weapon_model:
			var weapon_xf := _guarded.sword_transform() if _guarded else _weapon_model.global_transform
			var xf := global_transform.affine_inverse() * weapon_xf
			_trail_points.append([xf * Vector3(0, _trail_length * _trail_inner, 0), xf * Vector3(0, _trail_length * _trail_reach, 0), now])
	while not _trail_points.is_empty() and now - float(_trail_points[0][2]) > TRAIL_LIFE:
		_trail_points.pop_front()
	if _trail == null:
		if _trail_points.is_empty():
			return
		_trail_mesh = ImmediateMesh.new()
		_trail = MeshInstance3D.new()
		_trail.mesh = _trail_mesh
		_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo = true
		_trail.material_override = mat
		add_child(_trail)
	_trail_mesh.clear_surfaces()
	_trail.visible = _trail_points.size() >= 2
	if not _trail.visible:
		return
	# Two bands per step: clear at the inner edge, the spell's colour across
	# the blade, white-hot at the outer edge; everything fades with age.
	var edge_color := _trail_color.lerp(Color(1.6, 1.7, 1.7), 0.35)
	var rows: Array = []
	for p in (_curved_trail() if _guarded else _trail_points):
		var fade := pow(1.0 - (now - float(p[2])) / TRAIL_LIFE, 2.0)
		var inner: Vector3 = p[0]
		var outer: Vector3 = p[1]
		rows.append([[inner, Color(_trail_color, 0.0)], [inner.lerp(outer, 0.75), Color(_trail_color, 0.3 * fade)], [outer, Color(edge_color, 0.8 * fade)]])
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows.size() - 1:
		for band in 2:
			var a: Array = rows[i][band]
			var b: Array = rows[i][band + 1]
			var c: Array = rows[i + 1][band]
			var d: Array = rows[i + 1][band + 1]
			for v in [a, b, c, b, d, c]:
				_trail_mesh.surface_set_color(v[1])
				_trail_mesh.surface_add_vertex(v[0])
	_trail_mesh.surface_end()

## Gun bash: a short forward shove of the held weapon.
func play_bash(windup: float, strike: float, recovery: float) -> void:
	_start(_main_track, STAB, windup, strike, recovery, _main_rest())

## Mantling: the weapon drops low and out of the way while the hands haul the
## body up, then comes back up over the last part of `duration`.
func play_mantle(duration: float) -> void:
	_start(_main_track, MANTLE, duration * 0.3, duration * 0.4, duration * 0.3, _main_rest())
	if _off_mode != OffMode.HIDDEN:
		_start(_off_track, _mirror(MANTLE), duration * 0.3, duration * 0.4, duration * 0.3, _off_rest())

## The visceral clip: plunged in by `plunge`, torn out over `rip`.
func play_visceral(plunge: float, rip: float) -> void:
	_start(_main_track, VISCERAL, 0.12, plunge - 0.12, rip, _main_rest())

## Parry: up into the brace over `startup`, held through the `active` window,
## then sagging back to rest over `recovery` (the whiff). A shield swings out
## instead; dual wielders cross both blades; fists raise both forearms.
func play_parry(startup: float, active: float, recovery: float) -> void:
	_parry_shield = _off_mode == OffMode.ITEM and _offhand_item is Shield
	if _parry_shield:
		_start(_off_track, SHIELD_PARRY, startup, active, recovery, _off_rest())
		return
	var brace := _pose_from(PARRY_POSES.get(_family, PARRY_POSES[&"blade"]))
	if _off_mode == OffMode.DUAL:
		brace.tip = (brace.tip + PARRY_DUAL_TILT).normalized()
		var off_brace := _mirror_pose(_pose_from(PARRY_POSES.get(_off_family, PARRY_POSES[&"blade"])))
		off_brace.tip = (off_brace.tip + Vector3(-PARRY_DUAL_TILT.x, PARRY_DUAL_TILT.y, PARRY_DUAL_TILT.z)).normalized()
		_start(_off_track, _brace_clip(off_brace, _off_rest()), startup, active, recovery, _off_rest())
	elif _off_mode == OffMode.GAUNTLET:
		_start(_off_track, _brace_clip(_mirror_pose(brace), _off_rest()), startup, active, recovery, _off_rest())
	_start(_main_track, _brace_clip(brace, _main_rest()), startup, active, recovery, _main_rest())

## A landed parry: the blow knocks the brace up and out, then it settles.
func play_parry_deflect() -> void:
	_kick(Vector3(0, 0, 0.03), Vector3(0.07, randf_range(-0.03, 0.03), randf_range(-0.05, 0.05)))
	if _parry_shield:
		_deflect(_off_track, _off_rest(), Vector3(-0.03, 0.03, 0.05))
		return
	_deflect(_main_track, _main_rest(), Vector3(0.04, 0.05, 0.02))
	if _off_mode == OffMode.DUAL or _off_mode == OffMode.GAUNTLET:
		_deflect(_off_track, _off_rest(), Vector3(-0.04, 0.05, 0.02))

func _brace_clip(brace: Pose, rest: Pose) -> Array:
	var at := brace.pos - rest.pos
	return [
		["w", 1.0, at, brace.tip, brace.face, 0.4],
		["s", 1.0, at + PARRY_PRESS, brace.tip, brace.face, 1.0],
		["r", 0.3, at + PARRY_SAG, brace.tip, brace.face, 0.6],
	]

func _deflect(track: Track, rest: Pose, push: Vector3) -> void:
	var now := track.sample(rest)
	var knocked := (now.tip + Vector3(push.x, 0.6, 0.0) * 0.6).normalized()
	_start(track, [["s", 1.0, now.pos - rest.pos + push, knocked, now.face, 0.4]], 0.0, 0.06, 0.24, rest)

## Right-click hold: melee raises a weapon guard, ranged aims down sights. The
## shield only comes up while ShieldBlock is actually raised.
func set_guard(on: bool) -> void:
	_guard = on
	if _guarded:
		_guarded.set_held(on)

func _on_guarded_block(defender: Node) -> void:
	if _guarded and defender == _player:
		_guarded.block_hit()

func set_aiming(on: bool) -> void:
	_aiming = on

func is_animating() -> bool:
	return _main_track.active() or _off_track.active() or (_guarded != null and _guarded.strike != &"")

# --- clip playback ---

func _start(track: Track, clip: Array, windup: float, strike: float, recovery: float, rest: Pose) -> void:
	var current := track.sample(rest) if track.active() else Pose.new(rest.pos, rest.tip, rest.face)
	track.keys.clear()
	track.time = 0.0
	var starts := {"w": 0.0, "s": windup, "r": windup + strike}
	var lens := {"w": windup, "s": strike, "r": recovery}
	track.keys.append(ClipKey.new(0.0, current.pos - rest.pos, current.tip, current.face, 1.0))
	for k in clip:
		var t: float = starts[k[0]] + lens[k[0]] * float(k[1])
		if t <= track.keys[-1].t:
			t = track.keys[-1].t + 0.001
		track.keys.append(ClipKey.new(t, k[2], k[3], k[4], k[5]))
	track.keys.append(ClipKey.new(maxf(windup + strike + recovery, track.keys[-1].t + 0.05), Vector3.ZERO, null, null, -1.8))

func _mirror(clip: Array) -> Array:
	var out: Array = []
	for k in clip:
		var p: Vector3 = k[2]
		var tp: Variant = Vector3(-k[3].x, k[3].y, k[3].z) if k[3] != null else null
		var fc: Variant = Vector3(-k[4].x, k[4].y, k[4].z) if k[4] != null else null
		out.append([k[0], k[1], Vector3(-p.x, p.y, p.z), tp, fc, k[5]])
	return out

func _play_fire(windup: float, strike: float, recovery: float) -> void:
	match _family:
		&"wand":
			_wand_alt = not _wand_alt
			_start(_main_track, WAND_SLING if _wand_alt else _mirror(WAND_SLING), windup, strike, recovery, _main_rest())
			_cast_glow_t = 0.3
		&"bow":
			_start(_main_track, BOW_RELEASE, 0.0, strike, recovery, _main_rest())
			# String hand snaps back on release, then returns to nock.
			_start(_off_track, [["s", 1.0, Vector3(0.03, 0.015, 0.04), null, null, 0.3]], 0.0, strike, recovery * 1.6, _off_rest())
			_bow_release_t = 0.0
			_bow_release_len = strike + recovery * 0.9
		&"thrown":
			_start(_main_track, THROWS.get(_weapon_type, THROWS["Throwing Axe"]), windup, strike, recovery * 2.0, _main_rest())
			if _weapon_model:
				var model := _weapon_model
				get_tree().create_timer(windup, false).timeout.connect(func():
					if is_instance_valid(model):
						model.visible = false)
				get_tree().create_timer(windup + strike + recovery * 2.0, false).timeout.connect(func():
					if is_instance_valid(model):
						model.visible = true)
		&"pistol":
			_start(_main_track, PISTOL_KICK, 0.0, strike * 0.5, recovery + windup, _main_rest())
			_kick(Vector3(0, 0, 0.02), Vector3(0.05, 0, randf_range(-0.03, 0.03)))
			_flash()
		_:
			_start(_main_track, RIFLE_KICK, 0.0, strike * 0.5, recovery + windup, _main_rest())
			_kick(Vector3(0, 0, 0.03), Vector3(0.025, 0, randf_range(-0.02, 0.02)))
			_flash()

func _on_reload_started(weapon: Weapon) -> void:
	if weapon != _weapon:
		return
	var total := _player.ranged_attack.reload_duration(weapon) if _player else weapon.reload_time
	_start(_main_track, RELOAD, total * 0.2, total * 0.6, total * 0.2, _main_rest())
	if _off_mode == OffMode.HIDDEN:
		_start(_off_track, RELOAD_OFF_FREE, total * 0.2, total * 0.6, total * 0.2, _off_rest())
	elif _off_mode == OffMode.TWO_HAND:
		_start(_off_track, RELOAD_OFF, total * 0.2, total * 0.6, total * 0.2, _off_rest())
	elif _off_mode == OffMode.DUAL:
		_start(_off_track, _mirror(RELOAD), total * 0.2, total * 0.6, total * 0.2, _off_rest())

func _on_reload_stopped(weapon: Weapon) -> void:
	if weapon != _weapon:
		return
	# Return from wherever the reload got to.
	_start(_main_track, [], 0.0, 0.0, 0.18, _main_rest())
	_start(_off_track, [], 0.0, 0.0, 0.18, _off_rest())

func _on_ability_cast(caster: Node, ability: Ability) -> void:
	if caster != _player or _player == null:
		return
	# Manasaber swings the weapon itself (play_slash()).
	if ability and ability.ability_id == "manasaber":
		return
	if ability and ability.is_skill:
		return  # Skills swing the weapon (PlayerAbilityCast._begin_skill_swing())
	if _is_hand_cast(ability):
		if _hand_cast_t <= 0.0:
			_begin_hand_cast(ability, 0.12)
		return
	if _family == &"wand":
		_play_fire(0.08, 0.08, 0.22)
		return
	if _off_mode == OffMode.HIDDEN:
		_start(_off_track, CAST_OFF, 0.12, 0.1, 0.35, _off_rest())
		_cast_glow_t = 0.5
	elif _off_mode == OffMode.ITEM:
		_start(_off_track, CAST_MAIN, 0.12, 0.1, 0.3, _off_rest())
	else:
		_start(_main_track, CAST_MAIN, 0.12, 0.1, 0.3, _main_rest())

func _on_hit_landed(is_critical: bool, _spot: bool, is_kill: bool) -> void:
	if _weapon == null or _weapon.is_ranged:
		return
	var s := 1.6 if is_critical or is_kill else 1.0
	_kick(Vector3(0, 0, 0.015) * s, Vector3(randf_range(-0.02, 0.02), randf_range(-0.03, 0.03), randf_range(-0.04, 0.04)) * s)

## A hit of this share of max Life or more plays the heavy flinch.
const HEAVY_HIT_SHARE := 0.15

func _on_hit_taken(source: Node, share: float) -> void:
	if share >= HEAVY_HIT_SHARE:
		_react(&"hit_heavy", source, 1.0, Vector3(0.07, 0.0, 0.06))
	else:
		_react(&"hit", source, clampf(0.6 + share * 4.0, 0.6, 1.2), Vector3(0.035, 0.0, 0.03))

func _on_dashed(direction: Vector3) -> void:
	if _player == null or direction.length() < 0.01:
		return
	var local := _player.camera.global_basis.inverse() * direction
	_reactions.play(&"dash", local.x if absf(local.x) > 0.3 else 0.0, 1.0)

## Our melee blow landed on a raised guard: the weapon bounces back.
func _on_hit_guarded(_enemy: Node) -> void:
	if _weapon == null or _weapon.is_ranged or not _main_track.active():
		return
	_reactions.play(&"glance", 1.0, 1.0)
	_camera_kick(Vector3(0.025, 0.0, -0.02))

## Plays a reaction mirrored toward the side `source` stands on, and kicks the
## camera (pitch, yaw, roll; the yaw and roll mirror too).
func _react(kind: StringName, source: Node, scale: float, camera_kick: Vector3) -> void:
	var side := 0.0
	if _player and source is Node3D and is_instance_valid(source):
		var to := (source as Node3D).global_position - _player.camera.global_position
		var local := _player.camera.global_basis.inverse() * to
		side = clampf(local.x / maxf(Vector2(local.x, local.z).length(), 0.01), -1.0, 1.0)
	else:
		side = 1.0 if randf() < 0.5 else -1.0
	var aim_damp := lerpf(1.0, 0.5, _aim_w)
	_reactions.play(kind, side, scale * aim_damp)
	var s := signf(side) if side != 0.0 else 1.0
	_camera_kick(Vector3(camera_kick.x, camera_kick.y * s, camera_kick.z * s) * scale * aim_damp)

func _camera_kick(amount: Vector3) -> void:
	var sway: CameraSway = _player.camera.get_node_or_null("CameraSway") if _player else null
	if sway:
		sway.kick(amount)

func _kick(pos: Vector3, rot: Vector3) -> void:
	_kick_pos_v += pos * 40.0
	_kick_rot_v += rot * 40.0

# --- per-frame ---

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse_delta += GameState.look_delta((event as InputEventMouseMotion).relative)

func _process(delta: float) -> void:
	if _player == null:
		_player = owner as Player
		if _player:
			_player.hit_taken.connect(_on_hit_taken)
			_player.evaded.connect(func(source: Node) -> void: _react(&"dodge", source, 1.0, Vector3(0.0, 0.0, 0.05)))
			_player.dashed.connect(_on_dashed)
			EventBus.enemy_hit_guarded.connect(_on_hit_guarded)
	_time += delta
	_main_track.time += delta
	_off_track.time += delta
	var attacking := _main_track.active() or (_guarded != null and _guarded.strike != &"")
	_guard_w = move_toward(_guard_w, 1.0 if _guard and not attacking else 0.0, delta * 6.0)
	var shield_up := _player != null and _player.shield_block != null and _player.shield_block.is_raised
	_shield_w = move_toward(_shield_w, 1.0 if shield_up else 0.0, delta * 8.0)
	_aim_w = move_toward(_aim_w, 1.0 if _aiming else 0.0, delta * 7.0)
	_update_sway(delta, attacking)
	if _guarded and _player:
		_guarded.tick(delta, _player.melee_attack)
		if _swing_jolt != Vector3.ZERO:
			if _guarded.strike == &"":
				_swing_jolt = Vector3.ZERO
			elif _guarded.swings.phase >= 1.5:
				_camera_kick(_swing_jolt)
				_swing_jolt = Vector3.ZERO
		_guarded.transform = _sway.transform.translated_local(-PIVOT)

	_main_pose = _main_track.sample(_main_rest())
	_apply(_main, _main_pose)
	var left_main := _family == &"bow" or _family == &"spear"
	var main_side := "l" if left_main else "r"
	var off_side := "r" if left_main else "l"
	_arms.grip_tilt[main_side] = move_toward(_arms.grip_tilt[main_side], 1.0 if _main_track.active() and SWING_GRIP_FAMILIES.has(_family) else 0.0, delta * GRIP_TILT_SPEED)
	_arms.grip_tilt[off_side] = _arms.grip_tilt[main_side] if _off_mode == OffMode.TWO_HAND else move_toward(_arms.grip_tilt[off_side], 1.0 if _off_track.active() and SWING_GRIP_FAMILIES.has(_off_family) else 0.0, delta * GRIP_TILT_SPEED)
	if wrist_limit and not _halfsword and _main_drop < 1.0:
		_limit_wrist("l" if left_main else "r", _main, _main_drop, _hold(_family))

	match _off_mode:
		OffMode.TWO_HAND:
			var off_rest := _off_rest()
			_off_pose = _off_track.sample(off_rest)
			_off.position = _off_pose.pos - PIVOT
			_off.basis = _main.basis
		_:
			_off_pose = _off_track.sample(_off_rest())
			_apply(_off, _off_pose)
			if wrist_limit and _off_mode == OffMode.DUAL and _off_drop < 1.0:
				_limit_wrist("r" if left_main else "l", _off, _off_drop, _hold(_off_family))
	_left_hand.visible = _off_mode != OffMode.GAUNTLET and (_off_mode != OffMode.HIDDEN or _off_track.active())
	_off.visible = _off_mode != OffMode.HIDDEN or _off_track.active()

	_update_bow(delta)
	_update_hand_cast(delta)
	_update_arms(delta)
	if _guarded:
		var hilt := _main.transform
		hilt.origin += PIVOT
		_guarded.drive(_arms, hilt, _main_track.active() or _hand_cast_t > 0.0, _off_drop, delta)
	_update_trail(delta)
	_cast_glow_t = maxf(_cast_glow_t - delta, 0.0)
	_cast_glow.visible = _cast_glow_t > 0.0
	if _cast_glow.visible:
		_cast_glow.scale = Vector3.ONE * (0.5 + _cast_glow_t * 1.6)

	if _flash_t > 0.0:
		_flash_t -= delta
		_muzzle_flash.visible = _flash_t > 0.0

func _apply(node: Node3D, pose: Pose) -> void:
	node.position = pose.pos - PIVOT
	node.basis = pose.basis()

func _main_rest(family_only: bool = false) -> Pose:
	if _halfsword and not family_only:
		var ready := Pose.new(Vector3(0.16, -0.20, -0.36), Vector3(-0.86, 0.27, -1), Vector3(0.32, 1, 0))
		var parry := Pose.new(Vector3(0.14, -0.16, -0.41), Vector3(-1, 0.48, -0.52), Vector3(0.7, 1, 0))
		return ready.lerp_to(parry, _smooth(_guard_w))
	if _guarded:
		var idle := _guarded.neutral
		return Pose.new(idle.origin, idle.basis.y, -idle.basis.z)
	var spec: Dictionary = RESTS.get(_family, RESTS[&"blade"])
	var pose := _pose_from(spec["rest"] if family_only else WEAPON_RESTS.get(_weapon_type, spec["rest"]))
	if spec.has("guard") and _guard_w > 0.0:
		pose = pose.lerp_to(_pose_from(spec["guard"]), _smooth(_guard_w))
	if spec.has("aim") and _aim_w > 0.0:
		var aim := _pose_from(spec["aim"])
		aim.pos.y -= AIM_SIGHT_DROP.get(_weapon_type, 0.0)
		if _off_mode == OffMode.DUAL:
			aim.pos.x += DUAL_AIM_SPREAD
		pose = pose.lerp_to(aim, _smooth(_aim_w))
	return pose

## Clips are authored against the family rest: offsets from its hand position,
## and its tip and face where a key names none. Rewrites a clip to play the same
## from a WEAPON_RESTS pose.
func _family_path(clip: Array) -> Array:
	if _guarded or not WEAPON_RESTS.has(_weapon_type):
		return clip
	var from := _main_rest(true)
	var by := from.pos - _main_rest().pos
	var spec: Array = WEAPON_RESTS[_weapon_type]
	var face: Vector3 = spec[3] if spec.size() > 3 else from.face
	return clip.map(func(k: Array) -> Array:
		return [k[0], k[1], (k[2] as Vector3) + by, k[3] if k[3] != null else from.tip, k[4] if k[4] != null else face, k[5]])

## The same pose on the left side.
static func _mirror_pose(p: Pose) -> Pose:
	return Pose.new(Vector3(-p.pos.x, p.pos.y, p.pos.z), Vector3(-p.tip.x, p.tip.y, p.tip.z), Vector3(-p.face.x, p.face.y, p.face.z))

func _off_rest() -> Pose:
	match _off_mode:
		OffMode.TWO_HAND:
			# Follows the weapon's second grip; pos only, orientation copies the main hand.
			# A bow's string hand draws back to the cheek while aiming.
			var grip: Vector3 = POLE_SECOND_GRIP.get(_family, _offhand_grip)
			var p := _main_pose.pos + _main_pose.basis() * grip
			if _family == &"bow":
				p = p.lerp(BOW_ANCHOR, _smooth(_aim_w))
			if _family == &"spear":
				# the right forearm comes in from the right, not the left
				return Pose.new(p, _main_pose.tip, Vector3(-_main_pose.face.x, _main_pose.face.y, _main_pose.face.z))
			return Pose.new(p, _main_pose.tip, _main_pose.face)
		OffMode.GAUNTLET:
			var spec: Dictionary = RESTS[&"fist"]
			return _pose_from(spec["off"]).lerp_to(_pose_from(spec["off_guard"]), _smooth(_guard_w))
		OffMode.ITEM:
			var guard := _shield_w if _offhand_item is Shield else 0.0
			var item_pose := _pose_from(SHIELD_REST if _offhand_item is Shield else OFF_ITEM_REST).lerp_to(_pose_from(OFF_ITEM_GUARD), _smooth(guard))
			if _offhand_item is Shield:
				item_pose.pos += SHIELD_SIZE_SHIFT.get(String(_offhand_item.base_line_id).get_slice("_", 0), Vector3.ZERO)
			return item_pose
		OffMode.DUAL:
			var spec: Dictionary = RESTS.get(_off_family, RESTS[&"blade"])
			var pose := _mirror_pose(_pose_from(spec["rest"]))
			if spec.has("guard") and _guard_w > 0.0:
				pose = pose.lerp_to(_mirror_pose(_pose_from(spec["guard"])), _smooth(_guard_w))
			if spec.has("aim") and _aim_w > 0.0:
				var aim := _mirror_pose(_pose_from(spec["aim"]))
				aim.pos.x -= DUAL_AIM_SPREAD
				pose = pose.lerp_to(aim, _smooth(_aim_w))
			return pose
	return Pose.new(OFF_HIDDEN, Vector3(0.1, 1, -0.3), Vector3(0, 0, 1))

func _pose_from(spec: Array) -> Pose:
	return Pose.new(spec[0], spec[1], spec[2])

func _snap_to_rest() -> void:
	_main_pose = _main_rest()
	_apply(_main, _main_pose)

static func _smooth(w: float) -> float:
	return w * w * (3.0 - 2.0 * w)

func _update_sway(delta: float, attacking: bool) -> void:
	var speed := 0.0
	var on_floor := true
	var vertical := 0.0
	if _player:
		speed = Vector2(_player.velocity.x, _player.velocity.z).length()
		on_floor = _player.is_on_floor()
		vertical = _player.velocity.y

	# Mouse lag: the weapon trails the view a little, then catches up.
	# The input accumulator contains pixels per rendered frame. Express
	# that as pixels per 60 Hz frame at real mouse speed, even in hitstop.
	var md := _mouse_delta * (Engine.time_scale / maxf(60.0 * delta, 0.000001))
	_mouse_delta = Vector2.ZERO
	var aim_damp := lerpf(1.0, 0.3, _aim_w)
	var sway_target := Vector3(-md.x, md.y, 0.0) * 0.00045 * aim_damp
	sway_target = sway_target.limit_length(0.05)
	_sway_offset = _sway_offset.lerp(sway_target, 1.0 - pow(0.85, delta * 60.0))
	var tilt_target := Vector3(md.y * 0.0018, md.x * 0.0018, md.x * 0.0025) * aim_damp
	tilt_target = tilt_target.limit_length(0.14)
	_sway_tilt = _sway_tilt.lerp(tilt_target, 1.0 - pow(1.0 - 8.0 / 60.0, delta * 60.0))

	# Walk bob: figure-eight, bigger when sprinting, faded out while aiming.
	var moving := on_floor and speed > 0.5
	_bob_w = move_toward(_bob_w, clampf(speed / 6.0, 0.0, 1.6) if moving else 0.0, delta * 4.0)
	_bob_phase += delta * (5.5 + speed * 0.9) if moving else delta * 2.0
	var bob_amp := _bob_w * lerpf(1.0, 0.25, _aim_w)
	var bob := Vector3(sin(_bob_phase) * 0.012, -absf(cos(_bob_phase)) * 0.014, 0.0) * bob_amp
	var bob_rot := Vector3(0.0, 0.0, sin(_bob_phase) * 0.02) * bob_amp

	var breathe := Vector3(0.0, sin(_time * 1.6) * 0.0035, cos(_time * 0.8) * 0.002) * lerpf(1.0, 0.3, _aim_w)

	var sprinting := _player != null and moving and speed > _player.move_speed * 1.2 and not attacking and not _aiming
	_sprint_w = move_toward(_sprint_w, 1.0 if sprinting else 0.0, delta * 5.0)
	var sprint_pos := Vector3(-0.04, -0.06, 0.05) * _smooth(_sprint_w)
	var sprint_rot := Vector3(-0.25, 0.55, 0.2) * _smooth(_sprint_w)

	# Landing dip proportional to fall speed; a small lift on take-off.
	if not on_floor:
		_fall_speed = minf(vertical, _fall_speed)
	if on_floor and not _was_on_floor:
		var impact := clampf(-_fall_speed / 12.0, 0.15, 1.0)
		_kick(Vector3(0, -0.05, 0.01) * impact, Vector3(-0.08, 0, 0) * impact)
		_fall_speed = 0.0
	elif not on_floor and _was_on_floor and vertical > 1.0:
		_kick(Vector3(0, -0.02, 0), Vector3(0.04, 0, 0))
	_was_on_floor = on_floor
	var air := Vector3(0, clampf(-vertical * 0.002, -0.015, 0.02), 0) if not on_floor else Vector3.ZERO

	# Equip: rise in from below.
	_equip_t = minf(_equip_t + delta / 0.35, 1.0)
	var e := 1.0 - ease(_equip_t, 0.4)
	var equip_pos := Vector3(0.02, -0.3, 0.05) * e
	var equip_rot := Vector3(-0.6, 0.2, 0.0) * e

	var stunned := _player != null and _player.status_effects != null and _player.status_effects.is_stunned()
	var react := _reactions.update(delta, stunned, _player != null and _player.is_knocked_up())

	# Up against a wall: lower and tuck the weapon (not mid-swing or aiming).
	var wall_target := 0.0 if attacking or _aiming else _wall_closeness()
	_wall_w = move_toward(_wall_w, wall_target, delta * 5.0)
	var wall_s := _smooth(_wall_w)

	_spring(delta)
	_sway.position = PIVOT + _sway_offset + bob + breathe + sprint_pos + air + equip_pos + _kick_pos + react[0] + WALL_POS * wall_s
	_sway.rotation = _sway_tilt + bob_rot + sprint_rot + equip_rot + _kick_rot + react[1] + WALL_ROT * wall_s

## 0 with room in front, 1 when the view is pressed to a wall.
func _wall_closeness() -> float:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _player == null:
		return 0.0
	var from := cam.global_position
	# Enemies share layer 1: see past characters, only scenery counts.
	var exclude: Array[RID] = [_player.get_rid()]
	for attempt in 3:
		var query := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * WALL_PROBE, 1, exclude)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return 0.0
		if hit["collider"] is CharacterBody3D or hit["collider"] is RigidBody3D:
			exclude.append(hit["rid"] as RID)
			continue
		var d := from.distance_to(hit["position"] as Vector3)
		return clampf((WALL_PROBE - d) / (WALL_PROBE - WALL_FULL), 0.0, 1.0)
	return 0.0

func _spring(delta: float) -> void:
	# Exact damped spring for x'' + 18 x' + 180 x = 0. A long render
	# frame now advances the same motion as several shorter frames.
	var omega := sqrt(99.0)
	var decay := exp(-9.0 * delta)
	var c := decay * cos(omega * delta)
	var s := decay * sin(omega * delta) / omega
	var pos := _kick_pos
	var rot := _kick_rot
	_kick_pos = pos * (c + 9.0 * s) + _kick_pos_v * s
	_kick_rot = rot * (c + 9.0 * s) + _kick_rot_v * s
	_kick_pos_v = _kick_pos_v * (c - 9.0 * s) - pos * (180.0 * s)
	_kick_rot_v = _kick_rot_v * (c - 9.0 * s) - rot * (180.0 * s)

# --- hands, arms, effects ---

## Poses the IK arms on the hand nodes. Bows and spears: the left arm holds the
## weapon (main); the right draws the string or comes up behind on the spear.
## 0 until `from`, rising to 1 at `to` (seconds into the move), held, falling
## back over the last 60% of the recovery. The left hand lets go over the
## first quarter of the windup; the elbow swings out over the first half of the
## strike (the cocked arm keeps it low and back).
func _release_curve(from: float, to: float) -> float:
	var t: float = _release["t"]
	var w: float = _release["w"]
	var s: float = _release["s"]
	var r: float = _release["r"]
	if t < from:
		return 0.0
	if t < to:
		return _smooth((t - from) / maxf(to - from, 0.001))
	if t < w + s + r * 0.4:
		return 1.0
	return 1.0 - _smooth(clampf((t - w - s - r * 0.4) / maxf(r * 0.6, 0.001), 0.0, 1.0))

func _update_arms(delta: float) -> void:
	var let_go := 0.0
	var hook := 0.0
	if _release["on"]:
		_release["t"] = float(_release["t"]) + delta
		var w: float = _release["w"]
		var s: float = _release["s"]
		let_go = _release_curve(0.0, w * 0.25) if _release.get("one_hand", false) else 0.0
		hook = _release_curve(w, w + s * 0.5) * float(_release["elbow"])
		if float(_release["t"]) > float(_release["w"]) + float(_release["s"]) + float(_release["r"]):
			_release["on"] = false
	if release_override >= 0.0:
		let_go = release_override
	if elbow_override >= 0.0:
		hook = elbow_override
	# eased, so a move that starts mid-release (a queued chain attack) or a
	# cancel never snaps the elbow or the left hand
	_release_w = move_toward(_release_w, let_go, delta * RELEASE_SPEED) if release_override < 0.0 else let_go
	_hook_dt = delta if elbow_override < 0.0 else 1.0
	_hook_w = move_toward(_hook_w, hook, delta * RELEASE_SPEED) if elbow_override < 0.0 else hook
	var casting := _hand_cast_t > 0.0
	var bow := _family == &"bow"
	var left_main := bow or _family == &"spear"
	_main_drop = move_toward(_main_drop, 0.0 if _right_hand.visible or _family == &"fist" else 1.0, delta * 5.0)
	# The string hand stays out of view (drawn back to the cheek), as in Skyrim.
	# A spear is held in the left hand at rest; the right comes up behind it for attacks.
	var spear_rest := _family == &"spear" and not _main_track.active()
	_off_drop = move_toward(_off_drop, 0.0 if _off.visible and not bow and not spear_rest else 1.0, delta * 8.0)
	if _off_mode == OffMode.TWO_HAND:
		_off_drop = maxf(_off_drop, _release_w)
	var main_side := "l" if left_main else "r"
	var main_fingers := &"grip"
	if casting:
		main_fingers = &"cast"
	elif _weapon == null:
		main_fingers = &"relaxed"
	else:
		main_fingers = _hand_shape(_family)
	_solve_arm("l" if left_main else "r", _main, _main_drop, _hold(_family), main_fingers, delta, _family == &"fist")
	var off_hold := &"grip"
	var off_fingers := &"relaxed"
	match _off_mode:
		OffMode.TWO_HAND:
			var gun := _family == &"pistol" or _family == &"rifle"
			off_hold = &"fore" if gun else &"grip"
			off_fingers = &"hook" if bow else (&"cradle" if gun else &"grip")
		OffMode.GAUNTLET:
			off_hold = &"fist"
			off_fingers = &"fist"
		OffMode.DUAL:
			off_hold = _hold(_off_family)
			off_fingers = _hand_shape(_off_family)
		OffMode.ITEM:
			off_fingers = &"grip"
	if casting and (_off_mode == OffMode.HIDDEN or _off_mode == OffMode.TWO_HAND):
		off_fingers = &"cast"
	if _release_w > 0.3 and _off_mode == OffMode.TWO_HAND:
		off_fingers = &"relaxed"
	_solve_arm("r" if left_main else "l", _off, _off_drop, off_hold, off_fingers, delta, _off_mode == OffMode.GAUNTLET)

func _hold(family: StringName) -> StringName:
	match family:
		&"pistol", &"rifle":
			return &"gun"
		&"fist":
			return &"fist"
	return &"grip"

func _hand_shape(family: StringName) -> StringName:
	match family:
		&"pistol", &"rifle":
			return &"trigger"
		&"fist":
			return &"fist"
	return &"grip"

## Turns a hand node (and what it holds) so its wrist stays within
## ViewmodelArms.WRIST_MAX of the forearm.
func _limit_wrist(side: String, hand: Node3D, drop: float, hold: StringName) -> void:
	if hold != &"grip":
		return
	var target := hand.transform
	target.origin += HAND_DROP * _smooth(drop)
	var right := side == "r"
	var shoulder := (RIGHT_SHOULDER if right else LEFT_SHOULDER) - PIVOT
	var pole := RIGHT_POLE if right else Vector3(-RIGHT_POLE.x, RIGHT_POLE.y, RIGHT_POLE.z)
	hand.basis = _arms.limit_wrist(side, target, shoulder, pole, hold)

func _solve_arm(side: String, hand: Node3D, drop: float, hold: StringName, fingers: StringName, delta: float, hide_hand := false) -> void:
	var target := hand.transform
	target.origin += HAND_DROP * _smooth(drop)
	var right := side == "r"
	var shoulder := (RIGHT_SHOULDER if right else LEFT_SHOULDER) - PIVOT
	var pole := RIGHT_POLE if right else Vector3(-RIGHT_POLE.x, RIGHT_POLE.y, RIGHT_POLE.z)
	if _hook_w > 0.0 and hand == _main:
		var hp := HOOK_POLE if right else Vector3(-HOOK_POLE.x, HOOK_POLE.y, HOOK_POLE.z)
		# fade the hook where its pole runs along the arm (hand drawn back
		# beside the head): there it gives the elbow no side to go to
		var along := absf((target.origin - shoulder).normalized().dot(hp.normalized()))
		_hook_k = move_toward(_hook_k, _hook_w * clampf((0.9 - along) / 0.3, 0.0, 1.0), _hook_dt * HOOK_K_SPEED)
		var k := _hook_k
		pole = pole.lerp(hp, k)
		_arms.elbow_down[side] = lerpf(ViewmodelArms.ELBOW_DOWN, HOOK_ELBOW_DOWN, k)
		_arms.elbow_follow[side] = lerpf(ViewmodelArms.ELBOW_FOLLOW, HOOK_FOLLOW, k)
	elif hand == _main:
		_hook_k = 0.0
		_arms.elbow_down[side] = ViewmodelArms.ELBOW_DOWN
		_arms.elbow_follow[side] = ViewmodelArms.ELBOW_FOLLOW
	if _halfsword and hold == &"grip":
		# Roll each palm toward its own elbow. Correct the wrist locally so
		# the hilt and point always follow the authored attack line.
		var axis := target.basis.y.normalized()
		var back := Vector3(0.65 if right else -0.65, -1, 0.45)
		var across := axis.cross(back)
		if across.length_squared() > 0.001:
			across = across.normalized()
			target.basis = Basis(across, axis, across.cross(axis))
		_arms.grip_tilt[side] = smoothstep(0.72, 1.0, -axis.z) * 0.85
		if wrist_limit:
			target.basis = _arms.limit_wrist(side, target, shoulder, pole, hold)
	_arms.solve(side, target, shoulder, pole, hold, fingers, delta, hide_hand)

func _build_bow_parts() -> void:
	for s in _bow_strings:
		s.queue_free()
	_bow_strings.clear()
	if _arrow:
		_arrow.queue_free()
		_arrow = null
	if _weapon_model == null or not _weapon_model.has_meta("bow_tip_top"):
		return
	var mat := _flat(Color(0.85, 0.82, 0.72), 0.9)
	for i in 2:
		var mi := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0018
		mesh.bottom_radius = 0.0018
		mesh.height = 1.0
		mesh.radial_segments = 4
		mesh.rings = 1
		mi.mesh = mesh
		mi.material_override = mat
		_grip.add_child(mi)
		_bow_strings.append(mi)
	_arrow = Node3D.new()
	var model: Node3D = (load(WeaponModelLibrary.PACK % "Broadhead_Arrow") as PackedScene).instantiate()
	# Pack arrows run head-first along -Z with the nock at z = +0.38.
	model.scale = Vector3.ONE * 0.85
	model.position = Vector3(0, 0, -0.38 * 0.85)
	_arrow.add_child(model)
	_grip.add_child(_arrow)

## String runs tip -> nock -> tip. The nock rides the string hand except just
## after a release, when the string snaps back to brace.
func _update_bow(delta: float) -> void:
	if _bow_strings.is_empty():
		return
	_bow_release_t += delta
	var released := _bow_release_t < _bow_release_len
	var top: Vector3 = _weapon_model.get_meta("bow_tip_top")
	var bottom: Vector3 = _weapon_model.get_meta("bow_tip_bottom")
	var brace := Vector3(0, 0, top.z)
	var nock := brace
	if not released:
		nock = brace.lerp(_main.basis.inverse() * (_off.position - _main.position), _smooth(_aim_w))
		nock.z = maxf(nock.z, brace.z)
	_stretch(_bow_strings[0], top, nock)
	_stretch(_bow_strings[1], bottom, nock)
	# No arrow nocked until the bow is drawn.
	_arrow.visible = not released and _aim_w > 0.25
	var aim := Vector3(0.012, 0.01, 0.0) - nock
	if aim.length() > 0.01:
		_arrow.transform = Transform3D(Basis.looking_at(aim, Vector3.UP), nock)

func _stretch(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.001:
		return
	var y := d / length
	var ref := Vector3.BACK if absf(y.dot(Vector3.BACK)) < 0.95 else Vector3.RIGHT
	var x := y.cross(ref).normalized()
	mi.transform = Transform3D(Basis(x, y * length, x.cross(y)), a + d * 0.5)

func _make_muzzle_flash() -> Node3D:
	var root := Node3D.new()
	root.name = "MuzzleFlash"
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.035
	mesh.height = 0.07
	mi.mesh = mesh
	mi.scale = Vector3(1, 1.8, 1)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.8, 0.4)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.7, 0.3)
	mat.emission_energy_multiplier = 4.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.75, 0.4)
	light.light_energy = 2.0
	light.omni_range = 3.0
	root.add_child(light)
	root.visible = false
	_grip.add_child(root)
	return root

## The barrel tip of the main (or off-hand) gun model in world space, or
## `fallback` when that model has no muzzle.
func get_muzzle_position(offhand: bool, fallback: Vector3) -> Vector3:
	var model := _off_model if offhand else _weapon_model
	if model == null or not model.is_inside_tree() or not model.has_meta("muzzle"):
		return fallback
	return ViewmodelMaterials.to_world(get_viewport().get_camera_3d(), model.to_global(model.get_meta("muzzle")))

func _flash() -> void:
	if _weapon_model == null or not _weapon_model.has_meta("muzzle"):
		return
	_muzzle_flash.position = _weapon_model.get_meta("muzzle")
	_muzzle_flash.rotation = Vector3(0, randf() * TAU, 0)
	_muzzle_flash.visible = true
	_flash_t = 0.05

func _flat(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _make_cast_glow() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.035
	mesh.height = 0.07
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.8, 1.0, 0.85)
	mat.emission_enabled = true
	mat.emission = Color(0.45, 0.75, 1.0)
	mat.emission_energy_multiplier = 3.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, 0.02, -0.08)
	mi.visible = false
	_off.add_child(mi)
	return mi

# --- spell casting hands ---

## Spells (not Skills or Manasaber) cast with anything but a Conduit in hand.
func _is_hand_cast(ability: Ability) -> bool:
	if ability == null or ability.is_skill or ability.ability_id == "manasaber" or _family == &"wand":
		return false
	return _weapon == null or not _weapon.is_conduit

func _on_cast_started(ability: Ability, cast_time: float) -> void:
	if _player and _player.cast_time_handler.is_casting() and _is_hand_cast(ability):
		_begin_hand_cast(ability, cast_time)

func _on_cast_interrupted() -> void:
	_hand_cast_t = minf(_hand_cast_t, 0.15)

func _begin_hand_cast(ability: Ability, windup: float) -> void:
	_hand_cast_t = windup + HAND_CAST_RELEASE
	_hand_cast_len = _hand_cast_t
	var element := PlayerAbilityCast.web_variant(ability).damage_type
	var c: Color = Constants.DAMAGE_TYPE_COLOR.get(element, Color(0.55, 0.8, 1.0))
	for glow in _hand_glows:
		var mat := (glow.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
		mat.set_shader_parameter("color", c.lightened(0.15))
		mat.set_shader_parameter("element", element)
		var sparks := glow.get_child(1) as CPUParticles3D
		sparks.color = Color(1.0, 0.62, 0.28) if element == Constants.DamageType.FIRE else c.lightened(0.4)
		_style_specks(glow.get_child(2) as CPUParticles3D, ability.damage_type, c)
	_start(_main_track, CAST_MAIN, windup, 0.1, 0.3, _main_rest())
	if _off_mode == OffMode.HIDDEN or _off_mode == OffMode.TWO_HAND:
		_start(_off_track, CAST_OFF, windup, 0.1, 0.35, _off_rest())

## Hides the weapon, weaves the hands and shows the glows while a cast runs.
func _update_hand_cast(delta: float) -> void:
	var casting := _hand_cast_t > 0.0
	_hand_cast_t = maxf(_hand_cast_t - delta, 0.0)
	if is_instance_valid(_weapon_model) and _family != &"thrown":
		_weapon_model.visible = not casting and _guarded == null
	if _guarded:
		_guarded.set_casting(casting)
	if is_instance_valid(_off_model) and _off_mode == OffMode.DUAL:
		_off_model.visible = not casting
	# Gathers over the windup, then flares on the release.
	var charge := clampf(1.0 - (_hand_cast_t - HAND_CAST_RELEASE) / maxf(_hand_cast_len - HAND_CAST_RELEASE, 0.01), 0.0, 1.0)
	var left_main := _family == &"bow" or _family == &"spear"
	for i in _hand_glows.size():
		var glow := _hand_glows[i]
		# glow 0 is on the right palm, 1 on the left; bows and spears are held in the left (main) hand
		var main_side := (i == 1) == left_main
		glow.visible = casting and (main_side or _off.visible)
		var mat := (glow.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
		mat.set_shader_parameter("charge", charge)
		glow.get_child(0).scale = Vector3.ONE * lerpf(0.7, 1.15, charge)
		(glow.get_child(1) as CPUParticles3D).emitting = glow.visible
		(glow.get_child(2) as CPUParticles3D).emitting = glow.visible
	if casting:
		_right_hand.visible = true
		var phase := _time * 9.0
		_main.position += Vector3(sin(phase) * HAND_WEAVE.x, cos(phase * 0.8) * HAND_WEAVE.y, 0.0)
		_off.position += Vector3(-sin(phase + 1.3) * HAND_WEAVE.x, cos(phase * 0.8 + 1.3) * HAND_WEAVE.y, 0.0)

## Gathering energy (spell_hand_charge) with drifting motes in a palm,
## hidden until a cast. `palm`: the palm anchor, +Z out of the palm.
func _make_hand_glow(palm: Node3D) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(0, 0, 0.035)
	var orb := MeshInstance3D.new()
	var disc := QuadMesh.new()
	disc.size = Vector2(0.16, 0.16)
	orb.mesh = disc
	var mat := ShaderMaterial.new()
	mat.shader = HAND_CHARGE_SHADER
	mat.set_shader_parameter("seed", randf() * 10.0)
	orb.material_override = mat
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(orb)
	var sparks := CPUParticles3D.new()
	sparks.amount = 14
	sparks.lifetime = 0.45
	sparks.local_coords = true
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.04
	sparks.direction = Vector3.UP
	sparks.spread = 60.0
	sparks.gravity = Vector3.ZERO
	sparks.initial_velocity_min = 0.05
	sparks.initial_velocity_max = 0.15
	sparks.scale_amount_min = 0.012
	sparks.scale_amount_max = 0.025
	var quad := SphereMesh.new()
	quad.radius = 0.5
	quad.height = 1.0
	quad.radial_segments = 6
	quad.rings = 3
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	quad.material = smat
	sparks.mesh = quad
	sparks.emitting = false
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sparks)
	# Element specks around the hand, styled per cast (_style_specks()).
	var specks := CPUParticles3D.new()
	specks.local_coords = true
	specks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	specks.mesh = quad
	specks.emitting = false
	specks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(specks)
	root.visible = false
	palm.add_child(root)
	return root

## Speck behaviour per element: Fire embers rise, Cold flakes drift down,
## Lightning crackles fast and short, Aetheric motes swirl in, Entropic
## motes sink, Pale wisps hang, Physical grit scatters.
func _style_specks(p: CPUParticles3D, type: int, c: Color) -> void:
	p.amount = 18
	p.lifetime = 0.6
	p.emission_sphere_radius = 0.07
	p.direction = Vector3.UP
	p.spread = 40.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.15
	p.orbit_velocity_min = 0.0
	p.orbit_velocity_max = 0.0
	p.radial_accel_min = 0.0
	p.radial_accel_max = 0.0
	p.tangential_accel_min = 0.0
	p.tangential_accel_max = 0.0
	p.damping_min = 0.0
	p.damping_max = 0.0
	p.scale_amount_min = 0.006
	p.scale_amount_max = 0.012
	var head := c.lightened(0.45)
	var tail := c
	match type:
		Constants.DamageType.FIRE:
			p.gravity = Vector3(0, 0.35, 0)
			p.initial_velocity_min = 0.08
			p.initial_velocity_max = 0.2
			head = Color(1.6, 1.1, 0.5)
			tail = Color(0.9, 0.2, 0.05)
		Constants.DamageType.COLD:
			p.direction = Vector3.DOWN
			p.spread = 70.0
			p.lifetime = 0.9
			p.initial_velocity_min = 0.02
			p.initial_velocity_max = 0.06
			p.gravity = Vector3(0, -0.06, 0)
			head = Color(1.4, 1.6, 1.8)
		Constants.DamageType.LIGHTNING:
			p.amount = 24
			p.lifetime = 0.12
			p.spread = 180.0
			p.initial_velocity_min = 0.6
			p.initial_velocity_max = 1.2
			p.damping_min = 4.0
			p.damping_max = 6.0
			head = Color(1.8, 1.8, 1.4)
		Constants.DamageType.AETHERIC:
			p.emission_sphere_radius = 0.1
			p.lifetime = 0.8
			p.spread = 180.0
			p.initial_velocity_min = 0.0
			p.initial_velocity_max = 0.02
			p.radial_accel_min = -0.4
			p.radial_accel_max = -0.25
			p.tangential_accel_min = 0.5
			p.tangential_accel_max = 0.8
		Constants.DamageType.ENTROPIC:
			p.direction = Vector3.DOWN
			p.gravity = Vector3(0, -0.15, 0)
			p.lifetime = 0.8
			p.scale_amount_max = 0.016
			head = c.darkened(0.2)
			tail = Color(0.08, 0.04, 0.1)
		Constants.DamageType.PALE:
			p.lifetime = 1.1
			p.spread = 180.0
			p.initial_velocity_min = 0.01
			p.initial_velocity_max = 0.04
			p.scale_amount_min = 0.01
			p.scale_amount_max = 0.018
			head = Color(1.3, 1.35, 1.3)
		_:
			p.spread = 180.0
			p.gravity = Vector3(0, -0.4, 0)
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.25
			head = c.lightened(0.2)
			tail = c.darkened(0.4)
	var g := Gradient.new()
	g.set_color(0, Color(head, 0.0))
	g.set_color(1, Color(tail, 0.0))
	g.add_point(0.15, Color(head, 0.95))
	p.color_ramp = g

## ---- Earth's Answer gather --------------------------------------------------
## Rock fragments gather in the right palm (or at the tip of a staff or wand)
## while Earth's Answer is held; more cling on as it grows through its stages.
const EARTH_GATHER_ROCKS := 16
const EARTH_GATHER_RADIUS := Vector2(0.03, 0.075)
var _earth_gather: Node3D
var _earth_ability: Ability
var _earth_rest := Vector3.ZERO

func begin_earth_gather(ability: Ability) -> void:
	end_earth_gather()
	_earth_ability = ability
	var anchor: Node3D = null
	if not _is_hand_cast(ability):
		anchor = weapon_tip_node()
	var at_tip := anchor != null
	if anchor == null:
		anchor = _hand_glows[0].get_parent() as Node3D if not _hand_glows.is_empty() else self
		_begin_hand_cast(ability, PlayerAbilityCast.EARTHS_ANSWER_STAGES * PlayerAbilityCast.EARTHS_ANSWER_STAGE_TIME)
	_earth_gather = EarthBall.rock_cluster(EARTH_GATHER_ROCKS, 1.0, randi())
	_earth_rest = Vector3(0, 0.04, 0) if at_tip else Vector3(0, 0, 0.06)
	anchor.add_child(_earth_gather)
	update_earth_gather(0.0)

## grow: 0 at the start of the hold, 1 at the last stage.
func update_earth_gather(grow: float) -> void:
	if not is_instance_valid(_earth_gather):
		return
	if _earth_ability and _is_hand_cast(_earth_ability):
		_hand_cast_t = maxf(_hand_cast_t, HAND_CAST_RELEASE + 0.05)
	var shown := 3 + roundi(grow * (EARTH_GATHER_ROCKS - 3))
	for i in _earth_gather.get_child_count():
		(_earth_gather.get_child(i) as Node3D).visible = i < shown
	_earth_gather.scale = Vector3.ONE * lerpf(EARTH_GATHER_RADIUS.x, EARTH_GATHER_RADIUS.y, grow)
	var t := Time.get_ticks_msec() / 1000.0
	_earth_gather.rotation = Vector3(t * 1.7, t * 2.3, t * 0.6)
	# A tremble that builds toward the last stage.
	_earth_gather.position = _earth_rest + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.002 * grow

func end_earth_gather() -> void:
	if is_instance_valid(_earth_gather):
		_earth_gather.queue_free()
	_earth_gather = null
	_earth_ability = null
