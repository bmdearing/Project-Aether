extends Node
## Run with --fixed-fps 60 and 144. Sample after the visible rig has updated.
signal posed
var failed := false

func _ready() -> void:
	process_priority = 100
	run.call_deferred()

func _process(_delta: float) -> void:
	posed.emit()

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)

func run() -> void:
	GameState.reset_to_defaults()
	var arena := preload("res://tests/combat/GuardedPractice.tscn").instantiate()
	add_child(arena)
	var player: Player = arena.get_node("Player")
	var rig := player.arm_rig
	var view := rig._guarded
	var melee := player.melee_attack
	var sk := view.skeleton
	for i in 30:
		await get_tree().physics_frame
	var clips := []
	var previous := -1.0
	var repeats := 0
	var max_slip := 0.0
	var max_stretch := 0.0
	var max_jump := 0.0
	var last := {}
	var shoulder_motion := 0.0
	var travel := [0.0, 0.0, 0.0]
	var low := Vector3.ZERO
	var high := Vector3.ZERO
	melee.try_light()
	for i in 2000:
		await posed
		var move := melee.current_move()
		if not move:
			break
		var hilt := sk.get_bone_global_pose(sk.find_bone("sword_pivot"))
		if move.light_clip not in clips:
			clips.append(move.light_clip)
			previous = -1.0
			low = hilt.origin
			high = low
			if clips.size() < 3:
				melee.try_light()
		var phase := view.light.phase
		if phase <= previous and phase > 0.0:
			repeats += 1
		previous = phase
		low = low.min(hilt.origin)
		high = high.max(hilt.origin)
		var idx := clips.size()-1
		travel[idx] = (high - low).y if idx == 2 else (high - low).x
		for side in ["r", "l"]:
			var arm: ViewmodelArms.Arm = rig._arms._arms[side]
			var shoulder := sk.get_bone_global_pose(sk.find_bone("upperarm_" + side))
			var rest: Transform3D = view.light.poses.idle["upperarm_" + side]
			shoulder_motion = maxf(shoulder_motion, shoulder.origin.distance_to(rest.origin))
			var forearm := sk.get_bone_global_pose(sk.find_bone("lowerarm_" + side))
			var hand := sk.get_bone_global_pose(sk.find_bone("hand_" + side))
			if phase > 0.5 and phase < 2.55:
				var grip := hilt.affine_inverse() * hand * arm.hand_in_grip.affine_inverse()
				max_slip = maxf(max_slip, grip.origin.distance_to(Vector3.UP * (0.0 if side == "r" else -0.12)))
				max_stretch = maxf(max_stretch, absf(hand.origin.distance_to(forearm.origin) - arm.len_lower))
			if last.has(side) and (phase < 1.0 or phase > 2.0):
				max_jump = maxf(max_jump, (last[side] as Vector3).distance_to(forearm.origin))
			last[side] = forearm.origin
	print("Chain ", clips, " travel ", travel, " shoulder ", shoulder_motion, " repeated ", repeats)
	print("Peak grip error ", max_slip, " length error ", max_stretch, " non-strike elbow step ", max_jump)
	check(clips == [&"right_cut", &"return_cut", &"down_cut"], "normal chain")
	check(travel[0] > 0.48 and travel[1] > 0.48 and travel[2] > 0.44, "stroke travel")
	check(shoulder_motion > 0.12, "shoulders turn")
	check(max_slip < 0.001 and max_stretch < 0.001, "rigid grip and forearm")
	check(repeats == 0 and max_jump < 0.10, "continuous pose")
	for i in 25:
		await get_tree().physics_frame
	check(view.light.keys.is_empty() and view.animation.current_animation == "neutral", "finish returns to idle")
	melee.try_light()
	for i in 10:
		await get_tree().physics_frame
	melee.cancel_attack()
	for i in 28:
		await get_tree().physics_frame
	check(view.light.keys.is_empty() and melee.is_idle(), "cancel clears light pose")
	arena.queue_free()
	await get_tree().process_frame
	get_tree().quit(int(failed))
