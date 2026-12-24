extends SkeletonModifier3D
## Additive pose after animation. Skeleton3D restores the clip each frame.
var _neck: Array[int] = []
var _tail: Array[int] = []
var _look := 0.0
var _lag := 0.0
var _clock := 0.0
var _weight := 0.0
var _wings: Array[int] = []
var _elbows: Array[int] = []
var _hands: Array[int] = []
var _legs: Array[int] = []
var _chest := -1
var _load := 0.0
var _lift := 0.0
var _pitch := 0.0
var _landing := -1.0
var _horn: StandardMaterial3D

func setup(tint: Color) -> void:
	var rig := get_skeleton()
	for i in range(1, 5):
		_neck.append(rig.find_bone("neck_0%d" % i))
	for i in range(1, 7):
		_tail.append(rig.find_bone("tail_0%d" % i))
	_chest = rig.find_bone("spine_02")
	for suffix in ["_l", "_r"]:
		_wings.append(rig.find_bone("wing_arm" + suffix))
		_elbows.append(rig.find_bone("wing_fore" + suffix))
		_hands.append(rig.find_bone("hand" + suffix))
		_legs.append(rig.find_bone("upperarm" + suffix))
		_legs.append(rig.find_bone("thigh" + suffix))
	_horn = StandardMaterial3D.new()
	_horn.vertex_color_use_as_albedo = true
	_horn.roughness = 0.42
	_horn.emission_enabled = true
	_horn.emission = tint
	_horn.emission_energy_multiplier = 0.0
	_horn.cull_mode = BaseMaterial3D.CULL_DISABLED
	var crown := _spire(0.32, 1.85, -1.65, tint)
	for side in [-1.0, 1.0]:
		_attach(rig.find_bone("Head"), crown, Vector3(side * 0.52, 0.12, 0.35), -side * 0.47, 1.0)
	var fin := _spire(0.29, 1.38, 0.93, tint)
	for i in _tail.size():
		var size := 1.0 - i * 0.13
		_attach(_tail[i], fin, Vector3(0, 0.46, 0.34 * size), 0.0, size)

func _attach(index: int, mesh: Mesh, origin: Vector3, tilt: float, size: float) -> void:
	if index < 0:
		return
	var socket := BoneAttachment3D.new()
	get_skeleton().add_child(socket)
	socket.bone_idx = index
	var blade := MeshInstance3D.new()
	blade.mesh = mesh
	blade.material_override = _horn
	blade.transform = Transform3D(Basis(Vector3.UP, tilt).scaled(Vector3.ONE * size), origin)
	socket.add_child(blade)

## Eight facets, broad dark root and a translucent-looking mineral tip.
## Bone Y follows the chain and local Z rises out of the hide.
func _spire(radius: float, height: float, sweep: float, tint: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for row in 5:
		for face in 8:
			for corner: int in [0, 2, 1, 2, 3, 1]:
				var t := (row + (corner >> 1)) / 5.0
				var angle := (face + (corner & 1)) * TAU / 8.0
				var r := radius * (1.0 - t * 0.99)
				st.set_color(Color("231f28").lerp(tint, t * t * 0.85))
				st.add_vertex(Vector3(cos(angle) * r, sweep * t * t + sin(angle) * r * 1.35, height * t))
	st.generate_normals()
	return st.commit()

func steer(aim: float, turn: float, delta: float, flare: float, free: bool) -> void:
	_clock += delta
	_weight = move_toward(_weight, 1.0 if free else 0.0, delta * 5.0)
	_look = lerpf(_look, clampf(aim, -0.52, 0.52), 1.0 - exp(-7.0 * delta))
	_lag = lerpf(_lag, clampf(-turn * 0.18, -0.7, 0.7), 1.0 - exp(-4.0 * delta))
	_horn.emission_energy_multiplier = 0.22 * flare

	if _landing >= 0.0:
		_landing += delta
		# Compress quickly, then settle over the rest of the recovery.
		_load = smoothstep(0.0, 0.09, _landing) * (1.0 - smoothstep(0.09, 0.46, _landing))
		if _landing >= 0.46:
			_landing = -1.0

func crouch(progress: float) -> void:
	_landing = -1.0
	_load = smoothstep(0.0, 0.9, progress)

func fly(progress: float) -> void:
	_load = 1.0 - smoothstep(0.0, 0.16, progress)
	_lift = smoothstep(0.0, 0.32, progress) * (1.0 - smoothstep(0.62, 0.96, progress))
	_pitch = -0.16 * sin(TAU * progress)

func land() -> void:
	_lift = 0.0
	_pitch = 0.0
	_landing = 0.0

func _process_modification() -> void:
	if _weight <= 0.0 and _load == 0.0 and _lift == 0.0 and is_zero_approx(_pitch):
		return
	var rig := get_skeleton()
	var up := (rig.global_basis.inverse() * Vector3.UP).normalized()
	# These rigs face +Z. Read the authored stride before adding chest motion.
	var stride := 0.0
	if _hands[0] >= 0 and _hands[1] >= 0:
		var height := rig.get_bone_global_pose(_hands[0]).origin.y - rig.get_bone_global_pose(_hands[1]).origin.y
		stride = clampf(height, -0.6, 0.6) * _weight
	var breath := sin(_clock * 1.85) * _weight
	_bend(rig, _chest, Vector3.RIGHT, _pitch + 0.09 * _load - 0.012 * breath)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var bank := _lag * _weight * 0.12 + stride * 0.07
		var spread := 0.035 * breath + 0.14 * _load + 0.17 * _lift
		_bend(rig, _wings[i], Vector3.BACK, side * spread + bank)
		_bend(rig, _elbows[i], Vector3.BACK, side * (0.035 * sin(_clock * 1.85 - 0.6) * _weight - 0.12 * _load))
		_bend(rig, _legs[i * 2], Vector3.RIGHT, 0.48 * _lift)
		_bend(rig, _legs[i * 2 + 1], Vector3.RIGHT, -0.38 * _lift)
	for bone in _neck:
		_bend(rig, bone, up, _look * _weight * 0.25)
		_bend(rig, bone, Vector3.RIGHT, 0.047 * _load - _pitch * 0.16)
	for i in _tail.size():
		_bend(rig, _tail[i], up, (_lag / 6.0 + 0.045 * sin(_clock * 2.1 - i * 0.65)) * _weight)
		_bend(rig, _tail[i], Vector3.RIGHT, 0.045 * _lift + 0.025 * _load)

func _bend(rig: Skeleton3D, bone: int, axis_global: Vector3, angle: float) -> void:
	if bone < 0 or is_zero_approx(angle):
		return
	var parent := rig.get_bone_parent(bone)
	var axis := (rig.get_bone_global_pose(parent).basis.inverse() * axis_global).normalized()
	rig.set_bone_pose_rotation(bone, Quaternion(axis, angle) * rig.get_bone_pose_rotation(bone))
