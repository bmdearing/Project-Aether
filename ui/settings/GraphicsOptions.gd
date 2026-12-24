extends RefCounted
class_name GraphicsOptions
## Graphics options, stored in GameState.graphics and saved in settings.cfg's
## "graphics" section. GraphicsQuality applies them (GameSettings the window);
## the Settings Graphics tab lists them. Level.HIGH everywhere is the look the
## game is tuned for.

enum Level { OFF, LOW, MEDIUM, HIGH, ULTRA }
enum AntiAliasing { OFF, FXAA, SMAA, MSAA_2X, MSAA_4X }
enum Display { WINDOWED, BORDERLESS, EXCLUSIVE }

const LEVEL_NAMES := {Level.OFF: "Off", Level.LOW: "Low", Level.MEDIUM: "Medium", Level.HIGH: "High", Level.ULTRA: "Ultra"}

const DEFAULTS := {
	"display": Display.WINDOWED,
	## Monitor index, -1 = wherever the window opens.
	"monitor": -1,
	## Window size when windowed, zero = left alone.
	"window_size": Vector2i.ZERO,
	## Frames a second, 0 = no limit.
	"max_fps": 0,
	"brightness": 1.0,
	"render_scale": 1.0,
	"anti_aliasing": AntiAliasing.OFF,
	"shadows": Level.HIGH,
	"grass": Level.HIGH,
	"view_distance": Level.HIGH,
	"ambient_occlusion": Level.HIGH,
	"reflections": Level.HIGH,
	"volumetric_fog": Level.HIGH,
	"bloom": true,
}

## About the window and monitor, not the picture: "Reset to Defaults" leaves these.
const WINDOW_KEYS := ["display", "monitor", "window_size"]

## Options a preset sets: [name, values].
const PRESETS := [
	["Low", {"shadows": Level.LOW, "grass": Level.LOW, "view_distance": Level.LOW, "ambient_occlusion": Level.OFF,
		"reflections": Level.OFF, "volumetric_fog": Level.OFF, "bloom": true}],
	["Medium", {"shadows": Level.MEDIUM, "grass": Level.MEDIUM, "view_distance": Level.MEDIUM, "ambient_occlusion": Level.LOW,
		"reflections": Level.LOW, "volumetric_fog": Level.LOW, "bloom": true}],
	["High", {"shadows": Level.HIGH, "grass": Level.HIGH, "view_distance": Level.HIGH, "ambient_occlusion": Level.HIGH,
		"reflections": Level.HIGH, "volumetric_fog": Level.HIGH, "bloom": true}],
	["Ultra", {"shadows": Level.ULTRA, "grass": Level.HIGH, "view_distance": Level.HIGH, "ambient_occlusion": Level.ULTRA,
		"reflections": Level.ULTRA, "volumetric_fog": Level.ULTRA, "bloom": true}],
]

static func get_value(key: String) -> Variant:
	return GameState.graphics.get(key, DEFAULTS[key])

static func level(key: String) -> int:
	return int(get_value(key))

## The preset the options match, or -1 for a mix of their own.
static func current_preset() -> int:
	for i in PRESETS.size():
		var values: Dictionary = PRESETS[i][1]
		if values.keys().all(func(key: String) -> bool: return get_value(key) == values[key]):
			return i
	return -1

static func use_preset(i: int) -> void:
	GameState.graphics.merge(PRESETS[i][1], true)

static func load_from(cfg: ConfigFile, section: String) -> void:
	for key: String in DEFAULTS:
		GameState.graphics[key] = cfg.get_value(section, key, DEFAULTS[key])

static func save_to(cfg: ConfigFile, section: String) -> void:
	for key: String in DEFAULTS:
		cfg.set_value(section, key, get_value(key))

static func reset() -> void:
	for key: String in DEFAULTS:
		if key not in WINDOW_KEYS:
			GameState.graphics[key] = DEFAULTS[key]
