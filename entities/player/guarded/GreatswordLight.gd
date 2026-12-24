extends RefCounted
## Two-handed cuts, keyed in camera space. V16 provides the shoulder turn,
## elbow planes and grip roll. Each attack has its own reach and follow-through.
const SIDES := ["r", "l"]
const PIVOT := &"sword_pivot"
var bones := {}
var poses := {}
var keys := []
var phase := 0.0
var durations := Vector3.ONE
var move: MeleeMove
var elapsed := 0.0
var exiting := false
var grip_weight := 0.0
var _start_weight := 0.0

func capture(sk: Skeleton3D) -> Dictionary:
	var pose := {}
	for name in bones:
		pose[name] = sk.get_bone_global_pose(bones[name])
	# Roll around the grip with the palms, keeping their spacing along the hilt.
	for side in SIDES:
		var hand: String = "hand_" + side
		pose[hand] = pose[PIVOT].affine_inverse() * pose[hand]
	return pose

func prepare(sk: Skeleton3D, player: AnimationPlayer) -> void:
	bones[PIVOT] = sk.find_bone(PIVOT)
	for side in SIDES:
		for part in ["upperarm_", "lowerarm_", "hand_", "FP_Sleeve_"]:
			bones[part + side] = sk.find_bone(part + side)
	poses.idle = capture(sk)
	var saved: Array[Transform3D] = []
	for i in sk.get_bone_count():
		saved.append(sk.get_bone_pose(i))
	for clip in ["diagonal", "sweep"]:
		for i in saved.size():
			sk.set_bone_pose(i, saved[i])
		player.play(clip, 0.0)
		player.advance(0.0)
		for frame in ([10, 17, 21, 23, 26, 32] if clip == "diagonal" else [4, 11, 15, 18, 21, 41]):
			player.seek(frame / 60.0, true)
			poses[clip + str(frame)] = capture(sk)
	player.play(&"neutral", 0.0)
	player.advance(0.0)
	for i in saved.size():
		sk.set_bone_pose(i, saved[i])

# Time 0..1 winds up, 1..2 strikes, 2..3 recovers. A buffered follow-up
# takes over at 2.4, starting from the live pose instead of passing through idle.
func key(t: float, source: String, grip: Vector3, blade: Vector3) -> void:
	var pose: Dictionary = poses[source].duplicate()
	var sword: Transform3D = pose[PIVOT]
	sword.basis = Basis(Quaternion(sword.basis.y.normalized(), blade.normalized())) * sword.basis.orthonormalized()
	sword.origin = grip
	pose[PIVOT] = sword
	keys.append([t, pose])

func start(sk: Skeleton3D, attack: MeleeMove, times: Vector3) -> void:
	_start_weight = grip_weight
	move = attack
	phase = 0.0
	elapsed = 0.0
	exiting = false
	durations = times
	keys = [[0.0, capture(sk)]]
	match move.light_clip:
		&"right_cut":
			key(0.72, "diagonal17", Vector3(0.30, 0.035, -0.33), Vector3(0.72, 0.68, -0.08))
			key(1.0, "diagonal17", Vector3(0.34, 0.065, -0.35), Vector3(0.85, 0.52, -0.14))
			key(1.36, "diagonal21", Vector3(0.25, -0.01, -0.485), Vector3(0.72, 0.28, -0.65))
			key(1.60, "diagonal23", Vector3(0.01, -0.10, -0.565), Vector3(0.0, -0.03, -1.0))
			key(2.0, "diagonal26", Vector3(-0.23, -0.21, -0.415), Vector3(-0.86, -0.30, -0.44))
			key(2.24, "diagonal32", Vector3(-0.265, -0.235, -0.34), Vector3(-0.92, -0.25, -0.26))
			key(2.46, "sweep4", Vector3(-0.225, -0.135, -0.35), Vector3(-0.74, 0.55, -0.37))
		&"return_cut":
			key(0.69, "sweep4", Vector3(-0.235, -0.005, -0.345), Vector3(-0.48, 0.84, -0.21))
			key(1.0, "sweep11", Vector3(-0.255, 0.018, -0.375), Vector3(-0.85, 0.45, -0.25))
			key(1.35, "sweep11", Vector3(-0.17, -0.025, -0.475), Vector3(-0.80, 0.18, -0.61))
			key(1.60, "sweep15", Vector3(0.035, -0.09, -0.56), Vector3(0.0, 0.065, -1.0))
			key(2.0, "sweep18", Vector3(0.30, -0.115, -0.415), Vector3(0.91, 0.035, -0.41))
			key(2.26, "sweep21", Vector3(0.355, -0.14, -0.34), Vector3(1.0, 0.08, -0.07))
			key(2.48, "sweep41", Vector3(0.285, -0.105, -0.35), Vector3(0.86, 0.40, -0.32))
		&"down_cut":
			key(0.62, "diagonal17", Vector3(0.225, 0.135, -0.325), Vector3(0.53, 0.86, -0.025))
			key(1.0, "diagonal10", Vector3(0.07, 0.26, -0.315), Vector3(0.11, 0.97, 0.22))
			key(1.20, "diagonal17", Vector3(0.055, 0.205, -0.405), Vector3(0.09, 0.96, -0.25))
			key(1.40, "diagonal21", Vector3(0.025, 0.095, -0.525), Vector3(0.045, 0.57, -0.83))
			key(1.60, "diagonal23", Vector3(0.0, -0.068, -0.575), Vector3(-0.035, 0.01, -1.0))
			key(2.0, "diagonal26", Vector3(-0.055, -0.235, -0.50), Vector3(-0.15, -0.58, -0.80))
			key(2.28, "diagonal26", Vector3(-0.075, -0.268, -0.465), Vector3(-0.18, -0.65, -0.74))
			key(2.65, "idle", Vector3(0.07, -0.22, -0.475), Vector3(0.20, 0.26, -0.96))
	keys.append([3.0, poses.idle])

func stop(sk: Skeleton3D) -> void:
	if keys.is_empty() or exiting:
		return
	exiting = true
	_start_weight = grip_weight
	phase = 0.0
	keys = [[0.0, capture(sk)], [3.0, poses.idle]]

func sample(delta: float, melee: PlayerMeleeAttack) -> Dictionary:
	if keys.is_empty():
		return {}
	elapsed += delta
	if exiting:
		phase += delta * 18.0
	elif melee and melee.current_move() == move:
		phase = maxf(phase, melee.light_phase())
	else:
		var t := elapsed - durations.x
		phase = elapsed / durations.x if t < 0 else (1.0 + t / durations.y if t < durations.y else 2.0 + (t - durations.y) / durations.z)
	if phase >= 3.0:
		keys.clear()
		move = null
		grip_weight = 0.0
		return {}
	grip_weight = lerpf(_start_weight, 1.0, smoothstep(0.0, 0.42, phase)) * (1.0 - smoothstep(2.58, 3.0, phase))
	if exiting:
		grip_weight = _start_weight * (1.0 - smoothstep(0.0, 3.0, phase))
	var i := 0
	while phase > keys[i+1][0]:
		i += 1
	var a: Array = keys[maxi(i-1, 0)]
	var b: Array = keys[i]
	var c: Array = keys[i+1]
	var d: Array = keys[mini(i+2, keys.size()-1)]
	var span: float = c[0] - b[0]
	var t: float = (phase - b[0]) / span
	var pose := {}
	for name in bones:
		var prev: Transform3D = a[1][name]
		var from: Transform3D = b[1][name]
		var to: Transform3D = c[1][name]
		var after: Transform3D = d[1][name]
		if name.begins_with("hand_"):
			# Interpolate on the handle, never through its center.
			var y := Vector3.UP
			var angle := from.origin.slide(y).signed_angle_to(to.origin.slide(y), y)
			var before := from.origin.slide(y).signed_angle_to(prev.origin.slide(y), y)
			var next := angle + to.origin.slide(y).signed_angle_to(after.origin.slide(y), y)
			var roll := cubic_interpolate_in_time(0.0, angle, before, next, t, span, a[0]-b[0], d[0]-b[0])
			pose[name] = Transform3D(Basis(y, roll), Vector3.ZERO) * from
			continue
		var xf := Transform3D.IDENTITY
		var q := from.basis.get_rotation_quaternion()
		xf.basis = Basis(q.spherical_cubic_interpolate_in_time(to.basis.get_rotation_quaternion(), prev.basis.get_rotation_quaternion(), after.basis.get_rotation_quaternion(), t, span, a[0]-b[0], d[0]-b[0]))
		xf.origin = from.origin.cubic_interpolate_in_time(to.origin, prev.origin, after.origin, t, span, a[0]-b[0], d[0]-b[0])
		pose[name] = xf
	return pose
