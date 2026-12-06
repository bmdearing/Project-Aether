extends RefCounted
class_name NameplateOptions
## Enemy nameplate options, stored in GameState.nameplates and saved in
## settings.cfg's "nameplates" section. Read by PlayerHUD and EnemyHealthBar.

const DEFAULTS := {
	## Unhurt enemies show the full plate, not just their name.
	"bar_when_unhurt": false,
	## Hurt enemies keep their name (and Rare affixes) under the bar.
	"name_when_hurt": false,
	"show_level": true,
	"show_life_text": true,
	"show_affixes": true,
	"show_status_icons": true,
	"show_allies": true,
	## Every enemy in range gets a plate, not just ones fighting you or near the crosshair.
	"show_all_nearby": false,
	## Plate scale.
	"scale": 1.0,
}

static func get_value(key: String) -> Variant:
	return GameState.nameplates.get(key, DEFAULTS[key])

static func flag(key: String) -> bool:
	return bool(get_value(key))

static func load_from(cfg: ConfigFile, section: String) -> void:
	for key: String in DEFAULTS:
		GameState.nameplates[key] = cfg.get_value(section, key, DEFAULTS[key])

static func save_to(cfg: ConfigFile, section: String) -> void:
	for key: String in DEFAULTS:
		cfg.set_value(section, key, get_value(key))

static func reset() -> void:
	GameState.nameplates = {}
