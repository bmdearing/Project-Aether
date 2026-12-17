extends Node
## 2026-12-06 batch: nameplate options, gems in
## the Currency tab, base unlock levels, settings and wiki pages build.
## Run: Godot --headless --path . res://tests/v1206/test_v1206.tscn --quit-after 600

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
	GameState.game_started = false
	# Nameplates: unhurt shows a name only, hurt shows the bar.
	var bar := EnemyHealthBar.new()
	add_child(bar)
	bar.set_enemy_name("Brigand")
	bar.set_health(100.0, 100.0)
	_check(not bar._show_bar and bar._name_label.visible, "unhurt plate is name only")
	bar.set_health(60.0, 100.0)
	_check(bar._show_bar and not bar._name_label.visible, "hurt plate shows the bar without the name")
	GameState.nameplates["name_when_hurt"] = true
	GameState.nameplates["scale"] = 1.3
	bar.set_health(60.0, 100.0)
	_check(bar._name_label.visible and is_equal_approx(bar.scale.x, 1.3), "options apply")
	NameplateOptions.reset()
	var panel := SettingsPanel.new()
	add_child(panel)
	panel.queue_free()

	# Base unlocks.
	_check(BaseUnlocks.line_level("machine_gun_line1") == 36 and BaseUnlocks.line_level("dagger_line3") == 13, "line levels")
	for i in 300:
		var item := ItemRoller.roll(3, 1.0)
		if item and item.base_line_id != "":
			_check(BaseUnlocks.line_level(item.base_line_id) <= 3, "AL3 drop %s is unlocked" % item.base_line_id)
	var wiki := BaseTypeWiki.new()
	add_child(wiki)

	print("v1206: %d checks, %d failures" % [_checks, _failures])
	print("V1206_DONE")
	get_tree().quit(1 if _failures > 0 else 0)
