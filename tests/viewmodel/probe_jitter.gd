extends Node
## Plays each moveset swing on a weapon and prints the largest frame-to-frame
## jump (degrees) of the weapon and of the elbow, to find pops in the arm
## solver. Headless: ... probe_jitter.tscn --quit-after 60000 -- <Type> [nolimit]

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.reset_to_defaults()
	var player: Player = load("res://entities/player/Player.tscn").instantiate()
	add_child(player)
	var w := Weapon.new()
	w.weapon_type = args[0] if args.size() > 0 else "Greatsword"
	w.is_two_handed = ["Greatsword", "Greataxe", "Halberd", "Staff"].has(w.weapon_type)
	w.base_damage_min = 1.0
	w.base_damage_max = 1.0
	w.equip_slot = Constants.EquipmentSlot.PRIMARY_WEAPON
	player.equipment.primary_weapon = w
	player.equipment.equipment_changed.emit()
	for i in 20:
		await get_tree().physics_frame
	var rig: PlayerArmRig = player.find_children("*", "PlayerArmRig", true, false)[0]
	rig.wrist_limit = not args.has("nolimit")
	var skel: Skeleton3D = rig.find_children("*", "Skeleton3D", true, false)[0]
	var lower := skel.find_bone(_lower_name(skel))
	var moveset := MovesetCatalog.get_moveset(w.weapon_type, {})
	for move in moveset.all_moves():
		for i in 150:
			await get_tree().process_frame
		rig.play_move(move, 0, 0.3, 0.2, 0.35)
		var prev_b: Basis = rig._main.basis
		var prev_e := skel.get_bone_global_pose(lower).basis
		var worst := 0.0
		var worst_e := 0.0
		var worst_c := 0.0
		var at := 0
		var prev_c: Basis = rig._main_pose.basis()
		for f in 70:
			await get_tree().process_frame
			var b: Basis = rig._main.basis
			var e := skel.get_bone_global_pose(lower).basis
			var jump := rad_to_deg(prev_b.get_rotation_quaternion().angle_to(b.get_rotation_quaternion()))
			if jump > worst:
				worst = jump
				at = f
			if jump > float(args[1] if args.size() > 1 and args[1].is_valid_float() else "60"):
				var arms: ViewmodelArms = rig.find_children("*", "ViewmodelArms", true, false)[0]
				print("  pop %.0f at frame %d (t %.2f): raw bend %.0f, bend %.0f, tip %s face %s" % [jump, f, rig._main_track.time, rad_to_deg(arms.raw_bend["r"]), rad_to_deg(arms.wrist_bend["r"]), str(rig._main_pose.tip.snapped(Vector3.ONE * 0.01)), str(rig._main_pose.face.snapped(Vector3.ONE * 0.01))])
			var c: Basis = rig._main_pose.basis()
			worst_c = maxf(worst_c, rad_to_deg(prev_c.orthonormalized().get_rotation_quaternion().angle_to(c.orthonormalized().get_rotation_quaternion())))
			prev_c = c
			worst_e = maxf(worst_e, rad_to_deg(prev_e.get_rotation_quaternion().angle_to(e.get_rotation_quaternion())))
			prev_b = b
			prev_e = e
		print("%-18s clip %5.1f  weapon %5.1f (frame %d, t %.2f)  forearm %5.1f  dt %.3f" % [move.move_name, worst_c, worst, at, rig._main_track.time, worst_e, get_process_delta_time()])
	print("JITTER_DONE")
	get_tree().quit()

func _lower_name(skel: Skeleton3D) -> String:
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i).to_lower()
		if (n.contains("lowerarm") or n.contains("forearm")) and (n.ends_with("r") or n.contains("right") or n.contains(".r")):
			return skel.get_bone_name(i)
	return skel.get_bone_name(0)
