extends Node
## Run with --headless --fixed-fps 60 res://tests/combat/test_guarded.tscn
var failures := 0
var checks := 0
var player: Player
var rig: PlayerArmRig
var melee: PlayerMeleeAttack

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok:
		print("FAIL: ", why)
		failures += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func tap() -> void:
	Input.action_press("attack")
	await frames(2)
	Input.action_release("attack")
	await frames(2)

func wait_idle() -> void:
	for i in 300:
		if melee.is_idle():
			break
		await frames(1)
	check(melee.is_idle(), "swing completed")
	await frames(24)

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	GameState.reset_to_defaults()
	var arena := preload("res://tests/combat/GuardedPractice.tscn").instantiate()
	add_child(arena)
	player = arena.get_node("Player")
	rig = player.arm_rig
	melee = player.melee_attack
	await frames(32)
	var view := rig._guarded
	check(view != null, "default greatsword selects the baked rig")
	if view == null:
		get_tree().quit(1)
		return
	check(view.visible and not rig._arms.surface.visible and not rig._weapon_model.visible, "one visible greatsword at rest")
	check(view.animation.current_animation == "neutral", "V16 neutral before guard")
	check(view.neutral.origin.z < -0.3 and view._grips.r.origin.length() < 0.13, "grip calibration uses animated neutral")
	Input.action_press("stance")
	await frames(20)
	check(view.visible and not rig._arms.surface.visible and not rig._weapon_model.visible, "one visible greatsword during guard")
	check(view.animation.current_animation == "guard_idle", "held guard loops")
	var guarded := view.model.find_child("Gauntlets", true, false) as MeshInstance3D
	var ordinary := rig._arms.surface
	check(guarded.mesh == ordinary.mesh and guarded.skin != ordinary.skin, "shared character geometry with independent sleeve binds")
	var dye := guarded.material_override as ShaderMaterial
	var base := ordinary.material_override as ShaderMaterial
	check(dye != base and base.get_shader_parameter("viewmodel_fov") == ViewmodelMaterials.FOV, "independent projection")
	var bare: Color = dye.get_shader_parameter("skin")
	var seen := {}
	for family in range(1, 7):
		var gloves := load("res://data/armor/instances/gloves_line%d.tres" % family) as Armor
		player.equipment.equip(gloves.duplicate(), true)
		var style: int = dye.get_shader_parameter("glove")
		check(style != 0 and not seen.has(style) and dye.get_shader_parameter("skin") == base.get_shader_parameter("skin"), "distinct gloves update both rigs %d" % family)
		seen[style] = true
	var sleeves := {}
	for line in range(1, 9):
		var armor := load("res://data/armor/instances/body_armour_line%d.tres" % line) as Armor
		player.equipment.equip(armor.duplicate(), true)
		var sleeve: Color = dye.get_shader_parameter("sleeve")
		check(not sleeves.has(sleeve) and sleeve == base.get_shader_parameter("sleeve"), "body armor updates both rigs %d" % line)
		sleeves[sleeve] = true
	player.equipment.unequip(Constants.EquipmentSlot.BODY_ARMOUR)
	player.equipment.unequip(Constants.EquipmentSlot.GLOVES)
	check(dye.get_shader_parameter("skin") == bare and base.get_shader_parameter("skin") == bare, "unequip restores skin")
	check(view.tip.get_bone_idx() >= 0 and rig.weapon_tip_node() == view.tip, "tip socket")
	EventBus.hit_blocked.emit(player)
	await frames(2)
	check(view.animation.current_animation == "guard_hit", "guard reacts to a block")
	await frames(24)
	check(view.animation.current_animation == "guard_idle", "impact returns to guard")
	await tap()
	for clip in [&"pommel", &"diagonal", &"sweep"]:
		if clip == &"diagonal":
			var time := view.animation.current_animation_position
			player.equipment.equip(load("res://data/armor/instances/body_armour_line1.tres").duplicate(), true)
			check(dye.get_shader_parameter("coat") == 1 and base.get_shader_parameter("coat") == 1, "warplate sleeves")
			check(view.animation.current_animation_position == time, "gear change preserves swing position")
		check(view.strike == clip, "expected " + clip + ", got " + view.strike)
		check(view.animation.current_animation == clip, "animation playing " + clip)
		var length := view.animation.get_animation(clip).length
		var marker := view.animation.get_animation(clip).get_marker_time(clip + "_contact")
		check(marker > 0 and marker < length, "valid marker " + clip)
		if clip != &"sweep":
			await tap()
		var contact_checked := false
		for i in 240:
			if melee._state == PlayerMeleeAttack.State.STRIKE and not contact_checked and melee._timer <= melee._strike_total * 0.4:
				contact_checked = true
				check(absf(view.animation.current_animation_position-marker) < 0.065, "contact aligned " + clip)
			if melee.current_move() == null or melee.current_move().stance_clip != clip:
				break
			await frames(1)
		check(contact_checked, "reached contact " + clip)
	await wait_idle()
	check(view.held and view.animation.current_animation == "guard_idle", "chain returns to held guard")
	await tap()
	var normal_windup := melee._windup_total
	await wait_idle()
	check(view.animation.current_animation == "guard_idle", "single strike returns to guard")
	await tap()
	check(view.strike == &"diagonal", "held stance continues after a single strike")
	await wait_idle()
	check(view.animation.current_animation == "guard_idle", "diagonal returns to guard")
	Input.action_release("stance")
	await frames(20)
	player.stat_sheet.set_misc_bonus({"attack_speed": 50.0})
	Input.action_press("stance")
	await frames(18)
	await tap()
	check(melee._windup_total < normal_windup and view.strike == &"pommel", "speed scales the next pommel")
	# The physics frame nearest contact: a fast strike lasts only a few.
	for i in 130:
		if melee._state == PlayerMeleeAttack.State.STRIKE and melee._timer <= melee._strike_total * 0.4 + 0.5 / Engine.physics_ticks_per_second:
			break
		await frames(1)
	check(absf(view.animation.current_animation_position - 17.0/60.0) < 0.065, "faster pommel still lands on contact")
	await wait_idle()
	player.stat_sheet.set_misc_bonus({})
	await tap()
	melee.cancel_attack()
	await frames(15)
	check(view.strike == &"" and view.held, "cancel leaves a held guard")
	Input.action_release("stance")
	await frames(22)
	check(view.visible and view.animation.current_animation == "neutral", "release stays on the same rig")
	await tap()
	check(melee.current_move() != null and melee.current_move().stance_clip == &"", "regular LMB untouched")
	await frames(10)
	check(view._weight > 0.9 and rig.weapon_tip_node() == view.tip, "ordinary swing drives the V16 sword")
	var pivot := view.skeleton.get_bone_global_pose(view.skeleton.find_bone("sword_pivot"))
	for side in ["r", "l"]:
		var hand := view.skeleton.get_bone_global_pose(view.skeleton.find_bone("hand_" + side))
		var local := pivot.affine_inverse() * hand
		var arm: ViewmodelArms.Arm = rig._arms._arms[side]
		var grip := local * arm.hand_in_grip.affine_inverse()
		check(grip.origin.distance_to(Vector3.UP * (0.0 if side == "r" else -0.12)) < 0.001, "ordinary grip rolls without sliding " + side)
	await wait_idle()
	Input.action_press("stance")
	await frames(18)
	await tap()
	await tap()
	Input.action_release("stance")
	await wait_idle()
	check(view.visible and not view.held and view.animation.current_animation == "neutral", "release during swing returns to V16 neutral")
	var alt := MovesetCatalog.get_moveset("Greatsword", {}, MovesetCatalog.TWIRL)
	check(alt.stance.chain[0].stance_clip == &"", "alternate style unchanged")
	var other := Weapon.new()
	other.weapon_type = "Claymore"
	other.equip_slot = Constants.EquipmentSlot.PRIMARY_WEAPON
	other.is_two_handed = true
	player.equipment.equip(other, true)
	await frames(3)
	check(rig._guarded == null and rig._arms.surface.visible and rig._weapon_model.visible, "unequip restores other weapon models")
	print("Guarded: %d checks, %d failures" % [checks, failures])
	arena.queue_free()
	await frames(3)
	get_tree().quit(1 if failures else 0)

