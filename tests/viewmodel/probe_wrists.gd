extends Node
## Plays every moveset clip on each melee type and prints the worst wrist bend
## (degrees) with the wrist limit off and on. Headless:
## Godot --headless --path . res://tests/viewmodel/probe_wrists.tscn --quit-after 20000

const TYPES := ["Shortsword", "Greatsword", "Mace", "Rapier", "Dagger", "Katana", "Halberd", "Spear", "Greataxe"]
const TWO := ["Greatsword", "Halberd", "Spear", "Greataxe", "Staff"]

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	GameState.reset_to_defaults()
	var player: Player = load("res://entities/player/Player.tscn").instantiate()
	add_child(player)
	await _frames(5)
	var rig: PlayerArmRig = player.find_children("*", "PlayerArmRig", true, false)[0]
	var arms: ViewmodelArms = rig.find_children("*", "ViewmodelArms", true, false)[0]
	for t in TYPES:
		var w := Weapon.new()
		w.weapon_type = t
		w.is_two_handed = TWO.has(t)
		w.base_damage_min = 1.0
		w.base_damage_max = 1.0
		w.equip_slot = Constants.EquipmentSlot.PRIMARY_WEAPON
		player.equipment.primary_weapon = w
		player.equipment.equipment_changed.emit()
		await _frames(30)
		var side := "l" if t == "Spear" else "r"
		var line := "%-11s rest %3d t%d |" % [t, rad_to_deg(arms.wrist_bend[side]), rad_to_deg(arms.wrist_twist[side])]
		for clip in PlayerArmRig.MOVE_CLIPS:
			var worst := [0.0, 0.0]
			var tw := 0.0
			for limit in 2:
				rig.wrist_limit = limit == 1
				var m := MeleeMove.new()
				m.clip = clip
				rig.play_move(m, 0, 0.3, 0.25, 0.3)
				for i in 60:
					await get_tree().process_frame
					worst[limit] = maxf(worst[limit], arms.wrist_bend[side])
					if limit == 1:
						tw = maxf(tw, arms.wrist_twist[side])
			line += " %s %d>%d t%d" % [clip, rad_to_deg(worst[0]), rad_to_deg(worst[1]), rad_to_deg(tw)]
		print(line)
	print("PROBE_DONE")
	get_tree().quit()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
