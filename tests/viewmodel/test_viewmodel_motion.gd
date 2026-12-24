extends Node
## Regression guard for first-person melee motion: plays every moveset move
## chain (light, heavy, stance) on each melee type, attacks back to back, and fails if a wrist bends past what a wrist can, or the
## weapon or forearm pops (jumps much further in one frame than the clip moves).
## Run: Godot --headless --path . res://tests/viewmodel/test_viewmodel_motion.tscn --quit-after 120000 [-- part:0/4]

## [weapon type, moveset id, two-handed]
const CASES := [
	["Shortsword", &"", false], ["Greatsword", &"", true], ["Mace", &"", false],
	["Rapier", &"", false], ["Katana", &"", false], ["Halberd", &"", true],
	["Spear", &"", true], ["Greataxe", &"", true], ["Maul", &"", true], ["Greatsword", &"twirl", true],
	["Greatsword", &"montante", true], ["Greatsword", &"cleave", true], ["Greatsword", &"halfsword", true],
]
## Most wrist bend allowed (degrees); ViewmodelArms.WRIST_MAX is 55.
const BEND_MAX := 63.0
## A frame's turn counts as a pop past the clip's own turn times this plus slack.
const POP_FACTOR := 2.0
const POP_SLACK := 25.0
const FOREARM_SLACK := 45.0
## Seconds into a 0.3 + 0.2 + 0.35 s move when the next one is queued (early
## recovery, as a chained attack starts).
const CHAIN_AT := 0.64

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
	if "--custom-arms" in OS.get_cmdline_user_args():
		GameState.player_portrait = {"Outfit": "Knight", "Skin": "Umber", "Mantle": "Wine"}
	var player: Player = load("res://entities/player/Player.tscn").instantiate()
	add_child(player)
	for i in 5:
		await get_tree().process_frame
	var rig: PlayerArmRig = player.find_children("*", "PlayerArmRig", true, false)[0]
	var arms: ViewmodelArms = rig.find_children("*", "ViewmodelArms", true, false)[0]
	if "--custom-arms" in OS.get_cmdline_user_args():
		var mesh := arms.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var material := mesh.get_active_material(0) as ShaderMaterial
		_check(material != null and material.get_shader_parameter("skin") == Color("854832"), "Saved hand color")
		_check(material != null and material.get_shader_parameter("sleeve") == Color("8d3543"), "Saved sleeve color")
	var skel: Skeleton3D = arms.find_children("*", "Skeleton3D", true, false)[0]
	# "part:<i>/<n>" plays every n-th case from i, so parts can run side by side.
	var part := [0, 1]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("part:"):
			part = [arg.trim_prefix("part:").get_slice("/", 0).to_int(), arg.get_slice("/", 1).to_int()]
	for case_index in range(part[0], CASES.size(), part[1]):
		var c: Array = CASES[case_index]
		var w := Weapon.new()
		w.weapon_type = c[0]
		if c[1] == &"halfsword":
			w.recipe = &"flamberge"
		w.is_two_handed = c[2]
		w.base_damage_min = 1.0
		w.base_damage_max = 1.0
		w.equip_slot = Constants.EquipmentSlot.PRIMARY_WEAPON
		player.equipment.primary_weapon = w
		player.equipment.equipment_changed.emit()
		for i in 30:
			await get_tree().process_frame
		if c[1] == &"halfsword":
			_check(rig._offhand_grip.y > 0.30, "Flamberge hands span the guard")
			var lead := rig._off.position + PlayerArmRig.PIVOT
			var rear := rig._main.position + PlayerArmRig.PIVOT
			_check(lead.x < -0.02 and rear.x > 0.1 and lead.z < rear.z, "Flamberge ready with left hand forward and left of centre")
			var marker: Vector3 = rig._weapon_model.get_meta("halfsword_grip")
			_check(rig._off.global_position.distance_to(rig._weapon_model.to_global(marker)) < 0.001, "Lead palm on the wrapped ricasso")
		var side := "l" if c[0] == "Spear" else "r"
		var lower: int = arms._arms[side].lower
		var label := "%s%s" % [c[0], "@" + String(c[1]) if c[1] != &"" else ""]
		var set := MovesetCatalog.get_moveset(c[0], {}, c[1])
		var chains := {"light": set.light, "heavy": set.heavy}
		if set.stance:
			chains["stance"] = set.stance.chain
		for chain_name in chains:
			# Twice round the chain, each attack queued into the last one's
			# recovery as the game does, so the transitions are checked too.
			var seq: Array = (chains[chain_name] as Array) + (chains[chain_name] as Array)
			for i in seq.size():
				var move: MeleeMove = seq[i]
				if move.clip == &"":
					continue
				rig.play_move(move, 0, 0.3, 0.2, 0.35)
				var prev_w: Quaternion = rig._main.basis.orthonormalized().get_rotation_quaternion()
				var prev_c: Quaternion = rig._main_pose.basis().get_rotation_quaternion()
				var prev_f: Quaternion = skel.get_bone_global_pose(lower).basis.orthonormalized().get_rotation_quaternion()
				var bend := 0.0
				var pop := ""
				var hold := CHAIN_AT if i < seq.size() - 1 else 1.2
				var t := 0.0
				while t < hold:
					await get_tree().process_frame
					t += get_process_delta_time()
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
					if c[1] == &"halfsword":
						bend = maxf(bend, rad_to_deg(arms.wrist_bend["l"]))
					prev_w = qw
					prev_c = qc
					prev_f = qf
				var what := "%s %s #%d %s" % [label, chain_name, i + 1, move.move_name]
				_check(bend <= BEND_MAX, "%s: wrist bent %.0f\u00b0 (max %.0f)" % [what, bend, BEND_MAX])
				_check(pop == "", "%s: %s" % [what, pop])
	player.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	print("viewmodel motion tests: %d checks, %d failures" % [_checks, _failures])
	print("VIEWMODEL_MOTION_DONE")
	get_tree().quit(1 if _failures > 0 else 0)
