extends VBoxContainer
class_name NewGamePanel
## Draft the character locally until the player confirms the review page.

signal confirmed(player_name: String, weapon_path: String, mode: GameState.GameMode)
signal back_pressed

const NAME_MAX := 20
const NAME_MIN := 2
## [label, weapon resource, one-line pitch].
const STARTER_WEAPONS := [
	["Sword", "res://data/weapons/instances/shortsword_line1.tres", "Quick one-handed blade. Leaves a hand free for a shield or focus."],
	["Claymore", "res://data/weapons/instances/crude_greatsword.tres", "Slow, heavy two-handed swings, and a guard that blocks hits."],
	["Short Bow", "res://data/weapons/instances/shortbow_line1.tres", "Fire arrows from range and keep moving."],
	["Staff", "res://data/weapons/instances/worn_staff.tres", "A caster's weapon that strengthens your spells."],
]

const Portrait := preload("res://ui/character_screen/CharacterPortrait.gd")
var _preview := preload("res://ui/character_screen/AvatarPreview.gd").new()
var _portrait := Portrait.new()
var _review_portrait := Portrait.new()
var _review := Label.new()
var _selectors := {}
var _rng := RandomNumberGenerator.new()
var _step := 0
var _name_edit: LineEdit
var _name_hint: Label
var _title: Label
var _pages: Array[Control] = []
var _next: Button
var _weapon_index := -1
var _weapon_buttons: Array[Button] = []
var _mode := GameState.GameMode.FRAGMENTED_REALITY
var _fragmented_button: Button

## Letters and single spaces only: no digits, symbols or punctuation.
static func sanitize_name(text: String) -> String:
	var out := ""
	for ch in text:
		var is_letter := ch.to_upper() != ch.to_lower()
		if is_letter:
			out += ch
		elif ch == " " and out != "" and not out.ends_with(" "):
			out += ch
	return out.substr(0, NAME_MAX)

static func is_valid_name(text: String) -> bool:
	return text.strip_edges().length() >= NAME_MIN

func _ready() -> void:
	custom_minimum_size = Vector2(560, 0)
	add_theme_constant_override("separation", 14)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 26)
	_title.add_theme_color_override("font_color", MainMenu.GOLD)
	add_child(_title)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 26)
	add_child(layout)
	layout.add_child(_preview)
	var editor := VBoxContainer.new()
	editor.custom_minimum_size.x = 560
	editor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	layout.add_child(editor)
	_pages = [_build_name_page(), _build_weapon_page(), _build_mode_page(), _build_review_page()]
	for page in _pages:
		editor.add_child(page)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 12)
	add_child(nav)
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(_on_back)
	nav.add_child(back)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(spacer)
	_next = Button.new()
	_next.pressed.connect(_on_next)
	nav.add_child(_next)
	reset()

func reset() -> void:
	_step = 0
	_weapon_index = -1
	_preview.reset_view()
	_preview.show_weapon("")
	_mode = GameState.GameMode.FRAGMENTED_REALITY
	if _fragmented_button:
		_fragmented_button.button_pressed = true
	_name_edit.text = ""
	_set_portrait({})
	for b in _weapon_buttons:
		b.button_pressed = false
	_show_step()

func _show_step() -> void:
	if _step == 1:
		_preview.reset_view()
	for i in _pages.size():
		_pages[i].visible = i == _step
	_title.text = ["Create Your Character", "Choose a Starter Weapon", "Choose a Mode", "Review Character"][_step]
	if _step == 3 and _weapon_index >= 0:
		_review_portrait.display(_portrait.profile)
		var mode_name := "Campaign" if _mode == GameState.GameMode.CAMPAIGN else "Fragmented Reality"
		_review.text = "%s\nLevel 1   /   %s\n%s" % [_name_edit.text.strip_edges(), STARTER_WEAPONS[_weapon_index][0], mode_name]
	_next.text = "Begin" if _step == _pages.size() - 1 else "Next"
	_refresh_next()
	if _step == 0:
		_name_edit.grab_focus.call_deferred()

func _refresh_next() -> void:
	match _step:
		0: _next.disabled = not is_valid_name(_name_edit.text)
		1: _next.disabled = _weapon_index < 0
		_: _next.disabled = false

func _on_next() -> void:
	if _next.disabled:
		return
	if _step < _pages.size() - 1:
		_step += 1
		_show_step()
		return
	confirmed.emit(_name_edit.text.strip_edges(), STARTER_WEAPONS[_weapon_index][1], _mode)

func _on_back() -> void:
	if _step == 0:
		back_pressed.emit()
		return
	_step -= 1
	_show_step()

func _build_name_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Name"
	_name_edit.max_length = NAME_MAX
	_name_edit.custom_minimum_size = Vector2(0, 40)
	_name_edit.add_theme_font_size_override("font_size", 20)
	_name_edit.text_changed.connect(_on_name_changed)
	_name_edit.text_submitted.connect(func(_t): _on_next())
	page.add_child(_name_edit)
	_name_hint = _small("Letters and spaces only, %d to %d characters." % [NAME_MIN, NAME_MAX])
	page.add_child(_name_hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	page.add_child(row)
	var left := VBoxContainer.new()
	row.add_child(left)
	_portrait.custom_minimum_size = Vector2(212, 212)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.add_child(_portrait)
	var roll := Button.new()
	roll.text = "Randomize appearance"
	roll.pressed.connect(func(): _set_portrait(Portrait.roll(_rng)))
	left.add_child(roll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 6)
	row.add_child(grid)
	for key in ["Outfit", "Build", "Skin", "Hair", "Eyes", "Mantle", "Face", "Style", "Detail"]:
		var label := Label.new()
		label.text = "Badge • " + key if key in ["Face", "Detail"] else key
		label.add_theme_color_override("font_color", MainMenu.GOLD)
		grid.add_child(label)
		var picker := OptionButton.new()
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picker.custom_minimum_size.y = 32
		for choice in Portrait.OPTIONS[key]:
			picker.add_item(choice)
			if Portrait.COLORS.has(choice):
				var swatch := GradientTexture2D.new()
				swatch.width = 16
				swatch.height = 16
				swatch.gradient = Gradient.new()
				var color := Color(Portrait.COLORS[choice])
				swatch.gradient.colors = PackedColorArray([color, color])
				picker.set_item_icon(picker.item_count - 1, swatch)
		picker.item_selected.connect(_choose.bind(key))
		_selectors[key] = picker
		grid.add_child(picker)
	page.add_child(_small("Drag to turn  /  Scroll to zoom     •     Outfit and build are cosmetic."))
	return page

func portrait_snapshot() -> Dictionary:
	return _portrait.profile.duplicate()

func _choose(index: int, key: String) -> void:
	var data := portrait_snapshot()
	data[key] = Portrait.OPTIONS[key][index]
	_set_portrait(data)

func _set_portrait(data: Dictionary) -> void:
	_portrait.display(data)
	_preview.display(_portrait.profile)
	for key in _selectors:
		_selectors[key].select(Portrait.OPTIONS[key].find(_portrait.profile[key]))

func _build_review_page() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	_review_portrait.custom_minimum_size = Vector2(212, 212)
	row.add_child(_review_portrait)
	_review.add_theme_font_size_override("font_size", 20)
	_review.add_theme_constant_override("line_spacing", 12)
	_review.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_review.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(_review)
	return row

func _on_name_changed(text: String) -> void:
	var clean := sanitize_name(text)
	if clean != text:
		var caret := _name_edit.caret_column - (text.length() - clean.length())
		_name_edit.text = clean
		_name_edit.caret_column = clampi(caret, 0, clean.length())
	_refresh_next()

func _build_weapon_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for i in STARTER_WEAPONS.size():
		var entry: Array = STARTER_WEAPONS[i]
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = group
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 54)
		b.text = "%s\n%s" % [entry[0], entry[2]]
		b.pressed.connect(func():
			_weapon_index = i
			_preview.show_weapon("res://assets/models/weapons/%s.glb" % ["shortsword", "greatsword", "shortbow", "staff"][i])
			_refresh_next())
		_weapon_buttons.append(b)
		page.add_child(b)
	return page

func _build_mode_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	var campaign := Button.new()
	campaign.toggle_mode = true
	campaign.button_group = group
	campaign.alignment = HORIZONTAL_ALIGNMENT_LEFT
	campaign.custom_minimum_size = Vector2(0, 54)
	campaign.text = "Campaign\nThe open world. Early days: land and water only, towns and foes come later."
	campaign.pressed.connect(func():
		_mode = GameState.GameMode.CAMPAIGN
		_refresh_next())
	page.add_child(campaign)
	var fragmented := Button.new()
	fragmented.toggle_mode = true
	fragmented.button_group = group
	fragmented.button_pressed = true
	fragmented.alignment = HORIZONTAL_ALIGNMENT_LEFT
	fragmented.custom_minimum_size = Vector2(0, 54)
	fragmented.text = "Fragmented Reality\nRun Figments from the Hub, the endless mapping game."
	fragmented.pressed.connect(func():
		_mode = GameState.GameMode.FRAGMENTED_REALITY
		_refresh_next())
	page.add_child(fragmented)
	_fragmented_button = fragmented
	return page

func _small(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color("b9b4a9"))
	return label
