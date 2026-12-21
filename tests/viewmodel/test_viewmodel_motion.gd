extends Node
## Regression guard for first-person melee motion: plays every moveset swing
## on each melee type and fails if a wrist bends past what a wrist can, or the
## weapon or forearm pops (jumps much further in one frame than the clip moves).
## Run: Godot --headless --path . res://tests/viewmodel/test_viewmodel_motion.tscn --quit-after 120000

## [weapon type, moveset id, two-handed]
const CASES := [
	["Shortsword", &"", false], ["Greatsword", &"", true], ["Mace", &"", false],
	["Rapier", &"", false], ["Katana", &"", false], ["Halberd", &"", true],
	["Spear", &"", true], ["Greataxe", &"", true], ["Greatsword", &"twirl", true],
]
## Most wrist bend allowed (degrees); ViewmodelArms.WRIST_MAX is 55.
const BEND_MAX := 63.0
## A frame's turn counts as a pop past the clip's own turn times this plus slack.
const POP_FACTOR := 2.0
const POP_SLACK := 25.0
const FOREARM_SLACK := 45.0

var _checks := 0
var _failures := 0

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _run() -> void:
	GameState.reset_to_defaults()
	var player: Player = load("res://entities/player/Player.tscn").instantiate()
	add_child(player)
	for i in 5:
		await get_tree().process_frame
	var rig: PlayerArmRig = player.find_children("*", "PlayerArmRig", true, false)[0]
	var arms: ViewmodelArms = rig.find_children("*", "ViewmodelArms", true, false)[0]
	var skel: Skeleton3D = arms.find_children("*", "Skeleton3D", true, false)[0]
	for c in CASES:
		var w := Weapon.new()
		w.weapon_type = c[0]
		w.is_two_handed = c[2]
		w.base_damage_min = 1.0
		w.base_damage_max = 1.0
		w.equip_slot = Constants.EquipmentSlot.PRIMARY_WEAPON
		player.equipment.primary_weapon = w
		player.equipment.equipment_changed.emit()
		for i in 30:
			await get_tree().process_frame
		var side := "l" if c[0] == "Spear" else "r"
		var lower: int = arms._arms[side].lower
		var label := "%s%s" % [c[0], "@" + String(c[1]) if c[1] != &"" else ""]
		for move in MovesetCatalog.get_moveset(c[0], {}, c[1]).moves:
			if move.clip == &"":
				continue
			rig.play_move(move, 0, 0.3, 0.2, 0.35)
			var prev_w: Quaternion = rig._main.basis.orthonormalized().get_rotation_quaternion()
			var prev_c: Quaternion = rig._main_pose.basis().get_rotation_quaternion()
			var prev_f: Quaternion = skel.get_bone_global_pose(lower).basis.orthonormalized().get_rotation_quaternion()
			var bend := 0.0
			var pop := ""
			for f in 80:
				await get_tree().process_frame
				var qw: Quaternion = rig._main.basis.orthonormalized().get_rotation_quaternion()
				var qc: Quaternion = rig._main_pose.basis().get_rotation_quaternion()
				var qf: Quaternion = skel.get_bone_global_pose(lower).basis.orthonormalized().get_rotation_quaternion()
				var jc := rad_to_deg(prev_c.angle_to(qc))
				var jw := rad_to_deg(prev_w.angle_to(qw))
				var jf := rad_to_deg(prev_f.angle_to(qf))
				if pop == "" and jw > jc * POP_FACTOR + POP_SLACK:
					pop = "weapon turned %.0f\u00b0 in a frame (clip %.0f\u00b0)" % [jw, jc]
				if pop == "" and jf > maxf(jc, jw) * POP_FACTOR + FOREARM_SLACK:
					pop = "forearm turned %.0f\u00b0 in a frame (weapon %.0f\u00b0)" % [jf, jw]
				bend = maxf(bend, rad_to_deg(arms.wrist_bend[side]))
				prev_w = qw
				prev_c = qc
				prev_f = qf
			_check(bend <= BEND_MAX, "%s %s: wrist bent %.0f\u00b0 (max %.0f)" % [label, move.move_name, bend, BEND_MAX])
			_check(pop == "", "%s %s: %s" % [label, move.move_name, pop])
	print("viewmodel motion tests: %d checks, %d failures" % [_checks, _failures])
	print("VIEWMODEL_MOTION_DONE")
	get_tree().quit(1 if _failures > 0 else 0)
