extends Node
## GraphicsOptions and GraphicsQuality: presets, saving, and that a map's own
## environment and sun come back unchanged at High. Never saves settings.cfg.

var _checks := 0
var _failures := 0

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL ", what)

func _ready() -> void:
	_run.call_deferred()

func _use(preset: int) -> void:
	GraphicsOptions.use_preset(preset)
	EventBus.settings_changed.emit()
	await get_tree().process_frame
	await get_tree().process_frame

func _run() -> void:
	GameState.graphics = {}
	_check(GraphicsOptions.current_preset() == 2, "defaults are High")
	for i in GraphicsOptions.PRESETS.size():
		GraphicsOptions.use_preset(i)
		_check(GraphicsOptions.current_preset() == i, "preset %d recognised" % i)
	GameState.graphics["grass"] = GraphicsOptions.Level.OFF
	_check(GraphicsOptions.current_preset() == -1, "a mix is Custom")

	GameState.graphics["window_size"] = Vector2i(1600, 900)
	var cfg := ConfigFile.new()
	GraphicsOptions.save_to(cfg, "graphics")
	var read := ConfigFile.new()
	read.parse(cfg.encode_to_text())
	var before := GameState.graphics.duplicate()
	GameState.graphics = {}
	GraphicsOptions.load_from(read, "graphics")
	_check(before.keys().all(func(k: String) -> bool: return GameState.graphics[k] == before[k]), "options survive saving")
	GraphicsOptions.reset()
	_check(GameState.graphics["window_size"] == Vector2i(1600, 900) and GraphicsOptions.current_preset() == 2, "reset leaves the window alone")

	var env := (load("res://data/tilesets/MapTileset.gd").load_style("forest_plains") as MapTileset).make_environment()
	env.ssr_enabled = true
	env.ssr_max_steps = 96
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.directional_shadow_max_distance = 220.0
	await _use(0)
	_check(not env.ssao_enabled and not env.ssr_enabled and not env.volumetric_fog_enabled, "Low turns effects off")
	_check(is_equal_approx(sun.directional_shadow_max_distance, 99.0), "Low draws shadows in")
	sun.directional_shadow_max_distance = 100.0
	await _use(0)
	_check(is_equal_approx(sun.directional_shadow_max_distance, 45.0), "a distance the map sets later is scaled too")
	await _use(2)
	_check(env.ssao_enabled and env.ssr_enabled and env.ssr_max_steps == 96 and env.volumetric_fog_enabled, "High is as authored")
	_check(is_equal_approx(sun.directional_shadow_max_distance, 100.0), "High keeps the sun's distance")
	GameState.graphics["brightness"] = 1.2
	await _use(0)
	holder.environment = Environment.new()
	await get_tree().process_frame
	await get_tree().process_frame
	_check(env.ssao_enabled and is_equal_approx(env.adjustment_brightness, 1.0), "an environment left behind gets its values back")

	var panel := SettingsPanel.new()
	add_child(panel)
	await get_tree().process_frame
	var picks := panel.find_children("*", "OptionButton", true, false)
	_check(picks.size() >= 11, "Graphics tab has its rows")
	print("graphics options: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)
