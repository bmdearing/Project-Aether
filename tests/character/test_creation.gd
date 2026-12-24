extends Node

var confirmed := false
var failures := 0

func _check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)

func _ready() -> void:
	var panel := NewGamePanel.new()
	add_child(panel)
	if "--capture" in OS.get_cmdline_user_args():
		await _capture(panel)
		get_tree().quit()
		return
	for outfit in panel.Portrait.OPTIONS.Outfit:
		panel._set_portrait({"Outfit": outfit, "Build": "Broad"})
		var preview := panel._preview
		_check(preview.character.rig.scene_file_path == preview.CharacterModel.BASE_MODEL, "Shared rig")
		for part in preview.CharacterModel.OUTFITS.values():
			_check(preview.character.parts[part].visible == (part == preview.CharacterModel.OUTFITS[outfit]), "Outfit " + part)
		_check(preview.character.rig.scale.x > 1.0 and not preview.character.materials.is_empty(), "Build and dyes")
		var animator: AnimationPlayer = preview.character.animator
		_check(animator.current_animation.to_lower().ends_with("idle"), "Animated preview")
		preview._focus(1.0)
		preview._turn(1.0)
		_check(preview.camera.size < 1.0 and preview.pivot.rotation.y > 0, "Face and turn")
		preview._inspect_arms()
		var mesh := preview._arms.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var dye := mesh.get_active_material(0) as ShaderMaterial
		_check(dye != null and dye.get_shader_parameter("cuff") == ViewmodelArms.CUFF[outfit], "Matching cuffs")
		_check(dye != null and dye.get_shader_parameter("viewmodel_fov") == ViewmodelMaterials.FOV, "Arm projection")
		panel.reset()
		_check(preview.camera.size > 2.0, "Camera reset")
	var rig := panel._preview.character
	for style in panel.Portrait.OPTIONS.Style:
		panel._set_portrait({"Style": style, "Detail": "Beard", "Outfit": "Knight"})
		_check(panel._preview.character == rig, "Keep rig across changes")
		_check(panel._preview.character.parts.HairBeard.visible, "Beard")
		for part in panel._preview.CharacterModel.STYLES.values():
			_check(panel._preview.character.parts[part].visible == (part == panel._preview.CharacterModel.STYLES.get(style, "")), "Style " + part)
	panel.reset()
	_check(not panel._preview.character.parts.HairBeard.visible, "Reset beard")
	_check(panel._next.disabled, "Empty name")
	_check(NewGamePanel.sanitize_name("  Ar1ia   Vale!") == "Aria Vale", "Name sanitation")
	panel._name_edit.text = "Aria Vale"
	panel._on_name_changed(panel._name_edit.text)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 20:
		panel._set_portrait(panel.Portrait.roll(rng))
		await get_tree().process_frame
	panel._selectors.Style.item_selected.emit(4)
	_check(panel.portrait_snapshot().Style == "Hood", "Style picker")
	var snapshot := panel.portrait_snapshot()
	panel._on_next()
	_check(panel._next.disabled, "Missing weapon")
	for i in panel._weapon_buttons.size():
		panel._weapon_buttons[i].pressed.emit()
		_check(is_instance_valid(panel._preview.weapon), "Weapon model")
		_check(panel._weapon_index == i and not panel._next.disabled, "Starter weapon %d" % i)
	panel._weapon_buttons[2].pressed.emit()
	panel._on_next()
	panel._on_next()
	_check(panel._review.text.contains("Short Bow"), "Weapon review")
	panel._on_back()
	panel._pages[2].get_child(0).pressed.emit()
	panel._on_next()
	_check(panel._review.text.contains("Campaign"), "Campaign review")
	panel._on_back()
	panel._fragmented_button.pressed.emit()
	panel._on_next()
	_check(panel._review_portrait.profile == snapshot, "Back preserves portrait")
	panel.confirmed.connect(func(who, weapon, mode):
		_check(who == "Aria Vale" and weapon == NewGamePanel.STARTER_WEAPONS[2][1], "Confirmed loadout")
		_check(mode == GameState.GameMode.FRAGMENTED_REALITY, "Confirmed mode")
		confirmed = true)
	panel._on_next()
	_check(confirmed, "Confirmation signal")
	panel.reset()
	_check(panel._next.disabled and panel.portrait_snapshot().Style == "Sweep", "Reset draft")
	_check(panel.Portrait.normalize({"Skin": 42}).Skin == "Honey", "Invalid skin fallback")
	SaveManager.slot_prefix = "user://test_creation_%d_" % Time.get_ticks_usec()
	SaveManager.select_slot(1)
	GameState.reset_to_defaults()
	GameState.game_started = true
	GameState.player_portrait = snapshot
	SaveManager.save_game()
	GameState.reset_to_defaults()
	_check(GameState.player_portrait.is_empty(), "Reset state")
	SaveManager.load_game()
	_check(GameState.player_portrait == snapshot, "Round trip")
	var header := CharacterHeader.new()
	add_child(header)
	header.size = Vector2(500, 118)
	await get_tree().process_frame
	var legacy := SaveManager._slot_data(1)
	legacy.erase("player_portrait")
	SaveManager._write_atomic(JSON.stringify(legacy), SaveManager.slot_path(1))
	SaveManager.load_game()
	_check(GameState.player_portrait.is_empty(), "Legacy save")
	SaveManager.delete_save(1)
	DirAccess.remove_absolute(SaveManager.stash_path())
	GameState.reset_to_defaults()
	panel.queue_free()
	header.queue_free()
	await get_tree().process_frame
	# Allow pending resource cleanup to finish on fast headless runs.
	await get_tree().create_timer(1.0).timeout
	print("Character creation failures: ", failures)
	get_tree().quit(1 if failures else 0)

## Run with a rendering driver and -- --capture to inspect the actual menu.
func _capture(panel: NewGamePanel) -> void:
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", AetherStyle.panel_box(28))
	center.add_child(frame)
	panel.reparent(frame)
	for outfit in panel.Portrait.OPTIONS.Outfit:
		var colors := {
			"Ranger": {"Skin": "Honey", "Hair": "Copper", "Mantle": "Moss", "Eyes": "Jade"},
			"Knight": {"Skin": "Umber", "Hair": "Ink", "Mantle": "Wine", "Eyes": "Amber"},
			"Sorceress": {"Skin": "Porcelain", "Hair": "Silver", "Mantle": "Plum", "Eyes": "Violet"},
		}
		var draft: Dictionary = colors[outfit]
		draft.Outfit = outfit
		panel._set_portrait(draft)
		for zoom in [0.0, 1.0, 2.0]:
			panel._preview._focus(zoom)
			if zoom == 2.0:
				panel._preview._inspect_arms()
			for i in 5:
				await RenderingServer.frame_post_draw
			var shot := get_viewport().get_texture().get_image()
			shot.save_png("user://creator_%s_%d.png" % [outfit, int(zoom)])
