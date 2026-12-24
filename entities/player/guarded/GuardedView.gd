extends Node3D
## The default greatsword's continuous actor. WeaponStance owns RMB, and
## PlayerMeleeAttack owns the input buffer, hit detection and swing clock.
const MODEL = preload("res://entities/player/guarded/GuardedArms.scn")
const LAYER_MASK := 1 << (ViewmodelMaterials.LAYER - 1)
var model: Node3D
var animation: AnimationPlayer
var tip: BoneAttachment3D
var skeleton: Skeleton3D
var neutral: Transform3D
var _pivot: int
var blade_length: float
var _grips := {}
var _weight := 0.0
var _base := {}
var _sword_meshes: Array[MeshInstance3D] = []
var _casting := false
var light := preload("res://entities/player/guarded/GreatswordLight.gd").new()
var _light_pose := {}
var swings := preload("res://entities/player/guarded/GuardSwings.gd").new()
var _sleeve_rest := {}
## Finger rotations of the raised guard. The guard loop has no finger keys, so
## without these a fist closed by an attack stays shut on the blade.
var _guard_fingers := {}
var held := false
var strike: StringName = &""
var _commit := 0.0
var _contact := 0.0
var _hit_end := 0.0
var _length := 0.0
const REST_BLEND := 0.15
## Where the sword rests out of guard: low on the right with the blade upright,
## clear of the crosshair. The baked neutral clip holds it mid-screen, so this
## moves it; the guard and the strikes keep their own poses.
const REST_GRIP := Vector3(0.285, -0.135, -0.425)
const REST_BLADE := Vector3(0.22, 0.92, -0.32)
## Seconds to move between the resting spot and the guard.
const REST_TIME := 0.22
var _rest_shift := Transform3D.IDENTITY
var _rest := 1.0
var _light_idle_set := false

func _init() -> void:
	name = "GuardedGreatsword"
	model = MODEL.instantiate()
	add_child(model)
	animation = model.get_node("AnimationPlayer")
	animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = LAYER_MASK
		if mesh.name != &"Gauntlets":
			_sword_meshes.append(mesh)
	tip = BoneAttachment3D.new()
	tip.name = "TipAnchor"
	skeleton = model.get_node("AetherArms/Skeleton3D")
	skeleton.add_child(tip)
	tip.bone_name = "blade_tip"
	_pivot = skeleton.find_bone("sword_pivot")

func _ready() -> void:
	# AnimationPlayer can resolve its tracks only after the actor enters the tree.
	_play(&"neutral", 0.0)
	neutral = skeleton.get_bone_global_pose(_pivot)
	var baked := neutral
	blade_length = neutral.origin.distance_to(skeleton.get_bone_global_pose(skeleton.find_bone("blade_tip")).origin)
	for side in ["r", "l"]:
		_grips[side] = neutral.affine_inverse() * skeleton.get_bone_global_pose(skeleton.find_bone("hand_" + side))
	for side in ["r", "l"]:
		_sleeve_rest[side] = skeleton.get_bone_global_pose(skeleton.find_bone("FP_Sleeve_" + side)).basis.orthonormalized()
	light.prepare(skeleton, animation)
	# Ordinary swings are placed around the resting sword.
	neutral = Transform3D(_aim(baked.basis, REST_BLADE), REST_GRIP)
	_rest_shift = neutral * baked.affine_inverse()
	var saved := {}
	for i in skeleton.get_bone_count():
		saved[i] = skeleton.get_bone_pose(i)
	animation.play(&"guard_enter", 0.0)
	animation.seek(animation.current_animation_length - 0.0001, true)
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		for finger in ["thumb", "index", "middle", "ring", "pinky"]:
			if bone.begins_with(finger):
				_guard_fingers[i] = skeleton.get_bone_pose_rotation(i)
	for i in saved:
		skeleton.set_bone_pose(i, saved[i])
	_play(&"neutral", 0.0)

## Swaps the sword baked into the rig for a WeaponModelLibrary model, which
## must share its grips (0 and -0.12 m) and its point (blade_length).
func mount(sword: Node3D) -> void:
	for mesh in _sword_meshes:
		mesh.hide()
	var hold := skeleton.get_node_or_null("SwordMount") as BoneAttachment3D
	if hold == null:
		hold = BoneAttachment3D.new()
		hold.name = "SwordMount"
		skeleton.add_child(hold)
		hold.bone_name = "sword_pivot"
	for old in hold.get_children():
		old.queue_free()
	# The library's face is opposite the baked sword's.
	sword.basis = Basis(Vector3.UP, PI)
	hold.add_child(sword)
	_sword_meshes.assign(sword.find_children("*", "MeshInstance3D", true, false))
	for mesh in _sword_meshes:
		mesh.layers = LAYER_MASK
		mesh.visible = not _casting

func sword_transform() -> Transform3D:
	return skeleton.global_transform * skeleton.get_bone_global_pose(_pivot)

func set_casting(on: bool) -> void:
	if on == _casting:
		return
	_casting = on
	for mesh in _sword_meshes:
		mesh.visible = not on

func set_appearance(source: MeshInstance3D, profile: Dictionary, body: Armor, gloves: Armor) -> void:
	var target := model.get_node("AetherArms/Skeleton3D/Gauntlets") as MeshInstance3D
	target.mesh = source.mesh
	target.custom_aabb = source.custom_aabb
	# V16 stretches the sleeve from elbow to behind the camera. Map the
	# avatar's upper arm to that 48 cm segment, preserving wrist/finger binds.
	if not target.has_meta(&"avatar_bound"):
		var skin := source.skin.duplicate() as Skin
		for i in skin.get_bind_count():
			var bone := skin.get_bind_name(i)
			if bone not in [&"upperarm_r", &"upperarm_l"]:
				continue
			var side := String(bone).right(1)
			var direction := 1.0 if side == "r" else -1.0
			var elbow := Vector3(-direction * 0.463012, 1.4555, -0.073)
			var axes := Basis(Vector3.BACK * direction, Vector3.RIGHT * direction * 0.42, Vector3.UP)
			skin.set_bind_name(i, "FP_Sleeve_" + side)
			skin.set_bind_pose(i, Transform3D(axes, elbow).affine_inverse())
		target.skin = skin
		target.set_meta(&"avatar_bound", true)
	ViewmodelArms.Appearance.dress(target, profile, body, gloves)
	ViewmodelArms.Gear.dress(target, source.skin, profile, body, gloves, false)

func _play(clip: StringName, fade: float) -> void:
	_restore_base()
	if clip == &"guard_idle":
		for bone in _guard_fingers:
			skeleton.set_bone_pose_rotation(bone, _guard_fingers[bone])
	animation.play(clip, fade)
	animation.advance(0.0)

func set_held(on: bool) -> void:
	if held == on:
		return
	held = on
	if strike != &"":
		return
	if on:
		_play(&"guard_enter", 0.05)
	else:
		_play(&"guard_exit", 0.08)

func block_hit() -> void:
	if visible and held and strike == &"":
		_play(&"guard_hit", 0.035)

func attack(move: MeleeMove, arms: ViewmodelArms) -> void:
	var clip := move.stance_clip
	swings.start(skeleton, move, arms, _grips)
	light.stop(skeleton)
	var anim := animation.get_animation(clip)
	_commit = anim.get_marker_time(clip + "_commit")
	_contact = anim.get_marker_time(clip + "_contact")
	_hit_end = anim.get_marker_time(clip + "_hit_off")
	_length = anim.length
	var continuous := (strike == &"pommel" and clip == &"diagonal") or (strike == &"diagonal" and clip == &"sweep")
	strike = clip
	_play(clip, 0.015 if continuous else 0.08)

func cancel() -> void:
	swings.cancel()
	light.stop(skeleton)
	if strike == &"":
		return
	strike = &""
	_play(&"guard_idle" if held else &"neutral", REST_BLEND)

func reset() -> void:
	_rest = 1.0
	swings.clear()
	light.keys.clear()
	light.grip_weight = 0.0
	_light_pose.clear()
	_weight = 0.0
	strike = &""
	held = false
	_play(&"neutral", 0.0)

func tick(delta: float, melee: PlayerMeleeAttack) -> void:
	_restore_base()
	var was_light := not _light_pose.is_empty()
	swings.advance(delta, melee)
	_light_pose = light.sample(delta, melee)
	if was_light and _light_pose.is_empty():
		_weight = 0.0
	# The last blow's baked clip ends at neutral. Hand over to the guard first,
	# so the recovery has one pose to settle into.
	if strike == &"sweep" and swings.active() and swings.phase >= 2.45:
		strike = &""
		_play(&"guard_idle" if held else &"neutral", 0.0)
	if strike != &"":
		var fraction := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
		var t := melee.stance_clip_time(strike, _commit, _contact, _hit_end, _length, fraction)
		if t >= 0.0:
			# Keep the last sample available for the following crossfade.
			var to := minf(t, _length - 0.00001)
			animation.advance(maxf(0.0, to - animation.current_animation_position))
			if t < _length:
				return
		cancel()
	animation.advance(delta)
	# A fade out of an attack clip leaves its fist behind; the guard loop has no
	# finger keys to open it again.
	if animation.current_animation == &"guard_idle":
		for bone in _guard_fingers:
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(_guard_fingers[bone], 1.0 - exp(-delta * 18.0)))
	if animation.is_playing():
		return
	if held:
		_play(&"guard_idle", 0.06)
	else:
		_play(&"neutral", 0.06)

# Preserve the authored local channels, including tracks that the importer
# reduced to a single key. Procedural overrides must never feed the next blend.
func _restore_base() -> void:
	for bone in _base:
		skeleton.set_bone_pose(bone, _base[bone])
	_base.clear()

func _put(bone: int, pose: Transform3D) -> void:
	if not _base.has(bone):
		_base[bone] = skeleton.get_bone_pose(bone)
	skeleton.set_bone_global_pose(bone, pose)

## Carries the baked pose over to the resting spot while the guard is down.
func _settle(arms: ViewmodelArms, delta: float) -> void:
	_rest = move_toward(_rest, 0.0 if held or strike != &"" else 1.0, delta / REST_TIME)
	if _rest <= 0.0:
		return
	var pose := swings.rested(skeleton, arms, _rest_shift, _sleeve_rest, smoothstep(0.0, 1.0, _rest))
	for side in ["r", "l"]:
		for part in ["lowerarm_", "hand_", "FP_Sleeve_"]:
			_put(skeleton.find_bone(part + side), pose[part + side])
	_put(_pivot, pose[&"sword_pivot"])
	if not _light_idle_set and _rest >= 1.0 and light.keys.is_empty():
		light.poses.idle = light.capture(skeleton)
		_light_idle_set = true

# Ordinary attacks supply a hilt path and elbow poles. Retain V16's neutral
# hand offsets in sword space so both palms travel with the same rigid handle.
func drive(arms: ViewmodelArms, hilt: Transform3D, active: bool, release: float, delta: float) -> void:
	_settle(arms, delta)
	if swings.active() and not _casting:
		_weight = 0.0
		var solved := swings.solve(skeleton, arms, _grips, _sleeve_rest)
		for side in ["r", "l"]:
			for part in ["lowerarm_", "hand_", "FP_Sleeve_"]:
				_put(skeleton.find_bone(part + side), solved[part + side])
		_put(_pivot, solved[&"sword_pivot"])
		for bone in solved:
			if bone is int:
				_base[bone] = skeleton.get_bone_pose(bone)
				skeleton.set_bone_pose_rotation(bone, solved[bone])
		return
	if not _light_pose.is_empty():
		_weight = 1.0
		_drive_light(arms)
		return
	var normal := active and not held and strike == &""
	_weight = move_toward(_weight, 1.0 if normal else 0.0, delta / 0.12)
	if _weight <= 0.0:
		return
	var w := smoothstep(0.0, 1.0, _weight)
	var original := skeleton.get_bone_global_pose(_pivot)
	# The procedural sword's face is opposite the baked sword's face.
	hilt.basis = hilt.basis * Basis(Vector3.UP, PI)
	var sword := original.interpolate_with(hilt, w)
	var to_rig := skeleton.global_transform.affine_inverse() * arms._skeleton.global_transform
	for side in ["r", "l"]:
		var arm: ViewmodelArms.Arm = arms._arms[side]
		var hand := skeleton.find_bone("hand_" + side)
		var lower := skeleton.find_bone("lowerarm_" + side)
		var sleeve := skeleton.find_bone("FP_Sleeve_" + side)
		var relative := original.affine_inverse() * skeleton.get_bone_global_pose(hand)
		var wrist := sword * relative.interpolate_with(_grips[side], w)
		var free := 1.0 if _casting else (release if side == "l" else 0.0)
		if free > 0.0:
			wrist = wrist.interpolate_with(to_rig * arms._skeleton.get_bone_global_pose(arm.hand), free * w)
			for finger in arm.fingers:
				var dest := skeleton.find_bone(arms._skeleton.get_bone_name(finger))
				if dest >= 0:
					_base[dest] = skeleton.get_bone_pose(dest)
					skeleton.set_bone_pose_rotation(dest, skeleton.get_bone_pose_rotation(dest).slerp(arms._skeleton.get_bone_pose_rotation(finger), free * w))
		var forearm := skeleton.get_bone_global_pose(lower)
		var elbow := to_rig * arms._skeleton.get_bone_global_pose(arm.lower)
		forearm = forearm.interpolate_with(elbow, w)
		var direction := wrist.origin - forearm.origin
		var turn := Basis(Quaternion(forearm.basis.y.normalized(), direction.normalized()))
		forearm.basis = turn * forearm.basis.orthonormalized()
		forearm.origin = wrist.origin - forearm.basis.y * arm.len_lower
		var cloth := skeleton.get_bone_global_pose(sleeve)
		cloth.origin = forearm.origin
		var rear := Vector3(0.32 if side == "r" else -0.32, -0.30, 0.145)
		var axis := rear - cloth.origin
		cloth.basis = Basis(Quaternion(cloth.basis.y.normalized(), axis.normalized())) * cloth.basis.orthonormalized()
		cloth.basis.y *= axis.length() / 0.48
		_put(lower, forearm)
		_put(hand, wrist)
		_put(sleeve, cloth)
	_put(_pivot, sword)

func _drive_light(arms: ViewmodelArms) -> void:
	var blend := smoothstep(2.58, 3.0, light.phase) if not light.exiting else smoothstep(0.0, 3.0, light.phase)
	var original := skeleton.get_bone_global_pose(_pivot)
	var sword: Transform3D = _light_pose.sword_pivot.interpolate_with(original, blend)
	for side in ["r", "l"]:
		var upper: Transform3D = _light_pose["upperarm_" + side]
		var forearm: Transform3D = _light_pose["lowerarm_" + side]
		var sleeve: Transform3D = _light_pose["FP_Sleeve_" + side]
		var offset: Transform3D = _grips[side]
		var target: Transform3D = _light_pose["hand_" + side]
		var roll := offset.origin.slide(Vector3.UP).signed_angle_to(target.origin.slide(Vector3.UP), Vector3.UP)
		offset = Transform3D(Basis(Vector3.UP, roll), Vector3.ZERO) * offset
		var arm: ViewmodelArms.Arm = arms._arms[side]
		# V16 was authored with different fingers. Align the actual palm's
		# grip axis with the handle and use the matching closed finger pose.
		var radial := target.origin.slide(Vector3.UP).normalized()
		var grip := Transform3D(Basis(Vector3.UP.cross(radial), Vector3.UP, radial), Vector3.UP * (0.0 if side == "r" else -0.12))
		offset = offset.interpolate_with(grip * arm.hand_in_grip, light.grip_weight)
		var closed: Dictionary = arms._poses[&"grip"]
		for finger in arm.fingers:
			var dest := skeleton.find_bone(arms._skeleton.get_bone_name(finger))
			if dest >= 0 and closed.has(finger):
				_base[dest] = skeleton.get_bone_pose(dest)
				skeleton.set_bone_pose_rotation(dest, skeleton.get_bone_pose_rotation(dest).slerp(closed[finger], light.grip_weight))
		var hand := skeleton.get_bone_global_pose(light.bones["hand_" + side])
		var wrist := sword * offset.interpolate_with(original.affine_inverse() * hand, blend)
		# Keep the keyed shoulder and bend plane. Fit the elbow to the new
		# stroke without stretching the forearm or releasing either grip.
		var axis := (wrist.origin - upper.origin).normalized()
		var reach := upper.origin.distance_to(wrist.origin)
		var length := minf(reach, arm.len_upper + arm.len_lower - 0.003)
		upper.origin = wrist.origin - axis * length
		var along := (length * length + arm.len_upper ** 2 - arm.len_lower ** 2) / (2.0 * length)
		var pole := (forearm.origin - upper.origin).slide(axis)
		var outward := Vector3(0.7 if side == "r" else -0.7, -1, 0).slide(axis)
		var bend := (pole + outward * 0.045).normalized()
		var elbow := upper.origin + axis * along + bend * sqrt(maxf(0.0, arm.len_upper ** 2 - along ** 2))
		upper.basis = _aim(upper.basis, elbow - upper.origin)
		forearm.origin = elbow
		forearm.basis = _aim(forearm.basis, wrist.origin - elbow)
		sleeve.origin = elbow
		var rear := Vector3(0.32 if side == "r" else -0.32, -0.30, 0.145)
		sleeve.basis = _aim(sleeve.basis, rear - elbow)
		sleeve.basis.y *= elbow.distance_to(rear) / 0.48
		upper = upper.interpolate_with(skeleton.get_bone_global_pose(light.bones["upperarm_" + side]), blend)
		forearm = forearm.interpolate_with(skeleton.get_bone_global_pose(light.bones["lowerarm_" + side]), blend)
		sleeve = sleeve.interpolate_with(skeleton.get_bone_global_pose(light.bones["FP_Sleeve_" + side]), blend)
		_put(light.bones["upperarm_" + side], upper)
		_put(light.bones["lowerarm_" + side], forearm)
		_put(light.bones["hand_" + side], wrist)
		_put(light.bones["FP_Sleeve_" + side], sleeve)
	_put(_pivot, sword)

func _aim(basis: Basis, axis: Vector3) -> Basis:
	return Basis(Quaternion(basis.y.normalized(), axis.normalized())) * basis.orthonormalized()

