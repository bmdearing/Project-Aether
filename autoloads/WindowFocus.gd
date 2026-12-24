extends Node
## What happens when the player switches to another window: the pause menu opens
## (GameState.pause_unfocused) and the sound goes quiet (GameState.mute_unfocused).
## Test and capture scenes run in the background, so they are left alone.

var _muted := false
var _away := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_set_away(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_set_away(false)

## Windows can minimise the game without telling it that it lost focus.
func _process(_delta: float) -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED:
		_set_away(true)
	elif _away and DisplayServer.window_is_focused():
		_set_away(false)

func _set_away(away: bool) -> void:
	if away == _away or SaveManager._launched_from_tests():
		return
	_away = away
	if away:
		focus_lost()
	else:
		focus_gained()

func focus_lost() -> void:
	if GameState.mute_unfocused:
		_muted = true
		AudioServer.set_bus_mute(0, true)
	# A menu that is open has paused the game already.
	if not GameState.pause_unfocused or get_tree().paused or LoadingScreen.is_busy() or AetherStyle.menu_open(get_tree()):
		return
	var menu := get_tree().get_first_node_in_group("pause_menu") as PauseMenu
	if menu:
		menu.open()

func focus_gained() -> void:
	if _muted:
		_muted = false
		AudioManager.set_bus_volume(&"Master", GameState.master_volume)
