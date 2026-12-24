extends Node
## Applies the picture side of GraphicsOptions. What the renderer keeps
## globally is set once per change. What lives on an Environment or a sun is
## watched each frame instead: maps build their own at any time, so the values a
## map authored are kept in `_env_base` / the sun's meta and scaled from there.
## WorldGrass and WorldFlora read their own options from EventBus.settings_changed.

const Level := GraphicsOptions.Level
const AntiAliasing := GraphicsOptions.AntiAliasing

## level -> [sun shadow map size, lamp shadow map size, sun filter, lamp filter, share of the sun's shadow distance]
const SHADOWS := {
	Level.LOW: [2048, 2048, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_HARD, 0.45],
	Level.MEDIUM: [4096, 4096, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, 0.7],
	Level.HIGH: [4096, 4096, RenderingServer.SHADOW_QUALITY_SOFT_HIGH, RenderingServer.SHADOW_QUALITY_SOFT_LOW, 1.0],
	Level.ULTRA: [8192, 8192, RenderingServer.SHADOW_QUALITY_SOFT_ULTRA, RenderingServer.SHADOW_QUALITY_SOFT_HIGH, 1.0],
}
## level -> [quality, half size]
const OCCLUSION := {
	Level.LOW: [RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, true],
	Level.HIGH: [RenderingServer.ENV_SSAO_QUALITY_MEDIUM, true],
	Level.ULTRA: [RenderingServer.ENV_SSAO_QUALITY_HIGH, false],
}
## level -> [share of the authored steps, half size]
const REFLECTIONS := {Level.LOW: [0.35, true], Level.HIGH: [1.0, true], Level.ULTRA: [1.5, false]}
## level -> [width, depth] of the fog volume
const FOG_VOLUME := {Level.LOW: [40, 40], Level.HIGH: [64, 64], Level.ULTRA: [112, 96]}
const SUN_BASE := &"_gfx_sun_base"
const SUN_SET := &"_gfx_sun_set"

var _env: Environment
var _env_base := {}
var _suns: Array[DirectionalLight3D] = []
## The options as last applied; nothing matches this until the first time.
var _applied := {"": true}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	get_tree().node_added.connect(_on_node_added)
	EventBus.settings_changed.connect(_sync)
	_sync()

func _sync() -> void:
	if GameState.graphics == _applied:
		return
	_applied = GameState.graphics.duplicate()
	Engine.max_fps = int(GraphicsOptions.get_value("max_fps"))
	_apply_viewport()
	var s: Array = SHADOWS[GraphicsOptions.level("shadows")]
	RenderingServer.directional_shadow_atlas_set_size(s[0], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(s[2])
	RenderingServer.positional_soft_shadow_filter_set_quality(s[3])
	get_viewport().positional_shadow_atlas_size = s[1]
	var occlusion := GraphicsOptions.level("ambient_occlusion")
	if OCCLUSION.has(occlusion):
		RenderingServer.environment_set_ssao_quality(OCCLUSION[occlusion][0], OCCLUSION[occlusion][1], 0.5, 2, 50.0, 300.0)
	var reflections := GraphicsOptions.level("reflections")
	if REFLECTIONS.has(reflections):
		RenderingServer.environment_set_ssr_half_size(REFLECTIONS[reflections][1])
	var fog := GraphicsOptions.level("volumetric_fog")
	if FOG_VOLUME.has(fog):
		RenderingServer.environment_set_volumetric_fog_volume_size(FOG_VOLUME[fog][0], FOG_VOLUME[fog][1])
	_apply_environment()

func _apply_viewport() -> void:
	var view := get_viewport()
	var scale := float(GraphicsOptions.get_value("render_scale"))
	var forward := RenderingServer.get_current_rendering_method() == "forward_plus"
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if forward and scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	view.scaling_3d_scale = scale
	var aa := int(GraphicsOptions.get_value("anti_aliasing"))
	view.msaa_3d = {AntiAliasing.MSAA_2X: Viewport.MSAA_2X, AntiAliasing.MSAA_4X: Viewport.MSAA_4X}.get(aa, Viewport.MSAA_DISABLED)
	view.screen_space_aa = {AntiAliasing.FXAA: Viewport.SCREEN_SPACE_AA_FXAA, AntiAliasing.SMAA: Viewport.SCREEN_SPACE_AA_SMAA}.get(aa, Viewport.SCREEN_SPACE_AA_DISABLED)

func _process(_delta: float) -> void:
	var env := get_viewport().find_world_3d().environment
	if env != _env:
		_restore_environment()
		_env = env
		if env:
			_env_base = {"ssao": env.ssao_enabled, "ssr": env.ssr_enabled, "steps": env.ssr_max_steps,
				"fog": env.volumetric_fog_enabled, "glow": env.glow_enabled,
				"adjust": env.adjustment_enabled, "brightness": env.adjustment_brightness}
			_apply_environment()
	var share: float = SHADOWS[GraphicsOptions.level("shadows")][4]
	for i in range(_suns.size() - 1, -1, -1):
		if is_instance_valid(_suns[i]):
			_reach_sun(_suns[i], share)
		else:
			_suns.remove_at(i)

func _apply_environment() -> void:
	if _env == null:
		return
	var reflections := GraphicsOptions.level("reflections")
	_env.ssao_enabled = _env_base.ssao and GraphicsOptions.level("ambient_occlusion") != Level.OFF
	_env.ssr_enabled = _env_base.ssr and reflections != Level.OFF
	_env.ssr_max_steps = roundi(_env_base.steps * float(REFLECTIONS.get(reflections, [1.0])[0]))
	_env.volumetric_fog_enabled = _env_base.fog and GraphicsOptions.level("volumetric_fog") != Level.OFF
	_env.glow_enabled = _env_base.glow and bool(GraphicsOptions.get_value("bloom"))
	var brightness := float(GraphicsOptions.get_value("brightness"))
	_env.adjustment_enabled = _env_base.adjust or not is_equal_approx(brightness, 1.0)
	_env.adjustment_brightness = _env_base.brightness * brightness

## An Environment can be a shared resource, so it gets its own values back.
func _restore_environment() -> void:
	if _env == null:
		return
	_env.ssao_enabled = _env_base.ssao
	_env.ssr_enabled = _env_base.ssr
	_env.ssr_max_steps = _env_base.steps
	_env.volumetric_fog_enabled = _env_base.fog
	_env.glow_enabled = _env_base.glow
	_env.adjustment_enabled = _env_base.adjust
	_env.adjustment_brightness = _env_base.brightness

func _on_node_added(node: Node) -> void:
	# Suns of the main view only, not the world map's or a portrait's.
	if node is DirectionalLight3D and node.get_viewport() == get_viewport() and node not in _suns:
		_suns.append(node)

func _reach_sun(sun: DirectionalLight3D, share: float) -> void:
	# A distance this didn't set is one the map just authored.
	if not sun.has_meta(SUN_SET) or not is_equal_approx(sun.directional_shadow_max_distance, sun.get_meta(SUN_SET)):
		sun.set_meta(SUN_BASE, sun.directional_shadow_max_distance)
	var reach: float = sun.get_meta(SUN_BASE) * share
	if not is_equal_approx(sun.directional_shadow_max_distance, reach):
		sun.directional_shadow_max_distance = reach
	sun.set_meta(SUN_SET, reach)
