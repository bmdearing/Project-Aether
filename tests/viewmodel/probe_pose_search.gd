extends Node
## Searches strike poses (tip, face) at a fixed hand offset for ones a wrist can
## make (limit off). Prints the best per tip direction.

var POS := Vector3(-0.12, 0.08, -0.32)

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	GameState.reset_to_defaults()
	var player: Player = load("res://entities/player/Player.tscn").instantiate()
	add_child(player)
	var w := Weapon.new()
	w.weapon_type = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "Shortsword"
	w.base_damage_min = 1.0
	w.base_damage_max = 1.0
	w.equip_slot = Constants.EquipmentSlot.PRIMARY_WEAPON
	player.equipment.primary_weapon = w
	player.equipment.equipment_changed.emit()
	for i in 10:
		await get_tree().process_frame
	var rig: PlayerArmRig = player.find_children("*", "PlayerArmRig", true, false)[0]
	var arms: ViewmodelArms = rig.find_children("*", "ViewmodelArms", true, false)[0]
	rig.wrist_limit = false
	var args := OS.get_cmdline_user_args()
	if args.size() > 3:
		POS = Vector3(float(args[1]), float(args[2]), float(args[3]))
	var els := [0, 10, 20, 30, 40, 50] if args.size() < 5 else [-80, -60, -40, -20]
	var yaws := [-60, -30, 0, 30]
	if args.size() > 4 and args[4] == "left":
		els = [-15, 0, 15, 30]
		yaws = [60, 75, 90, 105]
	if args.size() > 4 and args[4] == "behind":
		els = [0, 10, 20]
		yaws = [135, 150, 165]
	if args.size() > 4 and args[4] == "backright":
		els = [25, 40, 55]
		yaws = [195, 210, 225, 240]
	if args.size() > 4 and args[4] == "back":
		els = [20, 35, 50, 65]
		yaws = [150, 165, 180, 195, 210]
	# Optional preferred face (args 5-7): poses near it score better, so two
	# keys found separately share a palm facing.
	var prefer := Vector3(float(args[5]), float(args[6]), float(args[7])).normalized() if args.size() > 7 else Vector3.ZERO
	for el in els:
		for yaw in yaws:
			var tip := Vector3(0, 0, -1).rotated(Vector3.RIGHT, deg_to_rad(el)).rotated(Vector3.UP, deg_to_rad(yaw))
			var u := tip.cross(Vector3.UP).normalized()
			var v := u.cross(tip).normalized()
			var best := ""
			var best_score := 1e9
			for r in range(0, 360, 30):
				var face := u * cos(deg_to_rad(r)) + v * sin(deg_to_rad(r))
				rig._start(rig._main_track, [["s", 1.0, POS, tip, face, 1.0]], 0.01, 0.05, 30.0, rig._main_rest())
				for f in 6:
					await get_tree().process_frame
				var b := rad_to_deg(arms.wrist_bend["r"])
				var t := rad_to_deg(arms.wrist_twist["r"])
				var score := maxf(b - 50.0, 0.0) * 2.0 + maxf(t - 60.0, 0.0)
				if prefer != Vector3.ZERO:
					score += rad_to_deg(face.angle_to(prefer)) * 0.5
				if score < best_score:
					best_score = score
					best = "face %s bend %d twist %d" % [str(face.snapped(Vector3.ONE * 0.01)), b, t]
			print("el %2d yaw %2d tip %s -> %s" % [el, yaw, str(tip.snapped(Vector3.ONE * 0.01)), best])
	print("SEARCH_DONE")
	get_tree().quit()
