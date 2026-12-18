extends CanvasLayer
class_name MenuShellPage
## A Tab-menu page with nothing in it yet (Story, Achievements): the terminal
## frame, a title and a line saying what will go here. PauseMenu adds one per
## page when the level has none.

const STORY_TEXT := "The story journal will collect your chapters, the people you meet and the choices you make."
const ACHIEVEMENTS_TEXT := "Achievements will list your feats, how close you are to the next ones and the rewards they unlock."

var _is_open := false

static func make(group: String, title: String, line: String) -> MenuShellPage:
	var page := MenuShellPage.new()
	page.name = title.replace(" ", "") + "Page"
	page.add_to_group(group)
	page._build(title, line)
	return page

func _ready() -> void:
	layer = AetherStyle.SCREEN_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group("blocking_menu")

func _build(title: String, line: String) -> void:
	var veil := ColorRect.new()
	veil.color = TerminalStyle.VEIL
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	var margin := MarginContainer.new()
	AetherStyle.menu_margins(margin)
	margin.theme = TerminalStyle.theme()
	add_child(margin)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	margin.add_child(body)
	body.add_child(TerminalStyle.header(title, 22))
	var text := Label.new()
	text.text = line
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_theme_color_override("font_color", TerminalStyle.TEXT_DIM)
	body.add_child(text)
	var nothing := Label.new()
	nothing.text = "NO ENTRIES YET"
	nothing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nothing.size_flags_vertical = Control.SIZE_EXPAND_FILL
	nothing.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nothing.add_theme_font_size_override("font_size", 28)
	nothing.add_theme_color_override("font_color", TerminalStyle.AMBER_DIM)
	body.add_child(nothing)
	TerminalStyle.wrap(body, 28)

func is_open() -> bool:
	return _is_open

func open() -> void:
	_is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close() -> void:
	_is_open = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if _is_open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
