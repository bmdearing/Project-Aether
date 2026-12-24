extends "res://tests/world/capture_grass_runner.gd"
## The open world at each graphics preset, switched live: a picture and the GPU
## and CPU time of the main view. Windowed; saves to the folder after "--".

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	GameState.game_started = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	GameState.vsync = false
	_w = get_parent() as CampaignWorld
	_w.atmosphere.time_of_day = 0.4
	_w.atmosphere.weather = 0
	for layer: CanvasLayer in _w.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	await _settle(20)
	await _look(_places()["bank"][0], 0.0, -0.12, 0.6)
	await get_tree().create_timer(4.0).timeout
	for i: int in [2, 0, 1, 3, 2]:
		GraphicsOptions.use_preset(i)
		await _show("%d_%s" % [i, GraphicsOptions.PRESETS[i][0]])
	GameState.graphics["render_scale"] = 0.6
	await _show("scale_60")
	GameState.graphics["render_scale"] = 1.0
	for aa in [["fxaa", 1], ["smaa", 2], ["msaa4", 4]]:
		GameState.graphics["anti_aliasing"] = aa[1]
		await _show(aa[0])
	get_tree().quit()

func _show(label: String) -> void:
	EventBus.settings_changed.emit()
	await get_tree().create_timer(2.0).timeout
	var cost := await _cost()
	print("%s: GPU %.2f ms, CPU %.2f ms, %.2f M tris" % [label, cost.x, cost.y,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	await _shot("gfx_%s.png" % label)
