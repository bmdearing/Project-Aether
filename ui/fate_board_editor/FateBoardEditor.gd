extends CanvasLayer
class_name FateBoardEditor
## Fate Board placement UI. Renders GameState.fate_board's live
## placements/Aether budget via FateBoardGrid, and recomputes
## ChainCalculator results after every placement/removal.
##
## Palette = Slates in the carried inventory. Placing one moves it out of the
## inventory onto the board; removing it puts it back (if there's room).

const SLATE_INSTANCES_DIR := "res://data/slates/instances/"
const ABILITY_INSTANCE_DIR := "res://data/abilities/instances/"

@onready var grid: FateBoardGrid = $HBox/GridScroll/FateBoardGrid
@onready var palette_list: VBoxContainer = $HBox/SidePanel/PaletteScroll/PaletteList
@onready var aether_label: Label = $HBox/SidePanel/AetherLabel
@onready var selected_label: Label = $HBox/SidePanel/SelectedLabel
@onready var chain_label: Label = $HBox/SidePanel/ChainLabel
@onready var status_label: Label = $HBox/SidePanel/StatusLabel
@onready var designate_option: OptionButton = $HBox/SidePanel/DesignateOption
@onready var close_button: Button = $HBox/SidePanel/CloseButton

var _is_open: bool = false
var _board: FateBoard
var _selected_slate: Slate
var _rotation_steps: int = 0
var _flipped: bool = false
## Ability the selected Spell Slate binds to on placement; "" blocks
## placement for a Slate that requires one.
var _pending_designated_ability_id: String = ""
var _designate_ability_ids: Array[String] = []
## A Lens picked from the palette, waiting to be clicked onto a placed Slate.
var _held_lens: Lens
var _cursor_icon: ItemIcon
const CURSOR_ICON_SIZE := 46.0
var _keys_hint: Control
## The view recentres on the anchor only if the board stayed closed this long.
const RECENTER_AFTER_SEC := 120
var _closed_msec: int = -1

func _ready() -> void:
	layer = AetherStyle.SCREEN_LAYER  # above the HUD
	TerminalStyle.style_screen(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group("fate_board_editor")
	add_to_group("blocking_menu")
	grid.cell_clicked.connect(_on_cell_clicked)
	grid.drop_requested.connect(_on_drop_requested)
	TerminalStyle.wrap($HBox/SidePanel, 18)
	close_button.pressed.connect(close)
	designate_option.item_selected.connect(_on_designate_option_selected)
	chain_label.mouse_filter = Control.MOUSE_FILTER_STOP
	aether_label.mouse_filter = Control.MOUSE_FILTER_STOP
	var outlines := CheckButton.new()
	outlines.text = "Show Slate outlines"
	outlines.button_pressed = FateBoardGrid.show_outlines
	outlines.toggled.connect(func(on: bool):
		FateBoardGrid.show_outlines = on
		grid.queue_redraw())
	aether_label.add_sibling(outlines)
	var recenter := Button.new()
	recenter.text = "Centre view"
	recenter.tooltip_text = "Scroll back to the Centre Star."
	recenter.pressed.connect(grid.center_on_anchor)
	outlines.add_sibling(recenter)
	_keys_hint = VBoxContainer.new()
	status_label.add_sibling(_keys_hint)
	_compact_side_panel()
	_cursor_icon = ItemIcon.new()
	_cursor_icon.size = Vector2.ONE * CURSOR_ICON_SIZE
	_cursor_icon.visible = false
	add_child(_cursor_icon)

func is_open() -> bool:
	return _is_open

func open() -> void:
	_is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_board = GameState.fate_board
	if _board and not _board.placement_failed.is_connected(_on_placement_failed):
		_board.placement_failed.connect(_on_placement_failed)
	grid.set_board(_board)
	# Reopening soon after (Tab cycling, a quick check) keeps the view where it was.
	if _closed_msec < 0 or Time.get_ticks_msec() - _closed_msec > RECENTER_AFTER_SEC * 1000:
		grid.center_on_anchor()
	_build_key_hints()
	_populate_palette()
	_refresh_aether()
	_refresh_chains()

func close() -> void:
	_is_open = false
	_held_lens = null
	_closed_msec = Time.get_ticks_msec()
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## Keys the Tab menu leaves alone here: rotate / flip while a Slate is selected.
func claims_key(event: InputEvent) -> bool:
	return _selected_slate != null and (event.is_action_pressed("fate_board_flip") or event.is_action_pressed("fate_board_rotate"))

func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		if _held_lens:
			_on_drop_requested()
		else:
			close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("fate_board_rotate"):
		_rotation_steps = (_rotation_steps + 1) % 4
		grid.set_pending(_selected_slate, _rotation_steps, _flipped)
	elif event.is_action_pressed("fate_board_flip"):
		_flipped = not _flipped
		grid.set_pending(_selected_slate, _rotation_steps, _flipped)

func _populate_palette() -> void:
	for child in palette_list.get_children():
		child.queue_free()
	for content in GameState.get_inventory_items():
		if content is Slate:
			_add_palette_entry(content)
	var lenses := GameState.get_inventory_items().filter(func(c): return c is Lens)
	if lenses.is_empty():
		return
	var header := Label.new()
	header.text = "Lenses - pick one up, then click a placed Slate's free socket or a reached Star"
	header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_theme_font_size_override("font_size", SIDE_FONT)
	palette_list.add_child(header)
	for lens in lenses:
		_add_lens_entry(lens)

func _add_palette_entry(slate: Slate) -> void:
	var tag_name: String = slate.category_tag_override if slate.category_tag_override != "" else Constants.DAMAGE_TYPE_NAME.get(slate.tag, "?")
	var button := ItemSlotButton.new()
	button.text = "%s (%d tiles, %d Aether, %s)" % [slate.display_name, slate.get_size(), slate.lensed_aether_cost(), tag_name]
	button.tooltip_text = slate.display_name  # non-empty just to trigger Godot's tooltip system - ItemCard replaces the actual content
	button.slate = slate
	_fit_palette_text(button)
	button.pressed.connect(_on_palette_selected.bind(slate))
	palette_list.add_child(button)

func _add_lens_entry(lens: Lens) -> void:
	var button := ItemSlotButton.new()
	button.text = "%s (%s)" % [lens.display_name, lens.radius_text()]
	button.tooltip_text = lens.display_name
	button.item = lens
	_fit_palette_text(button)
	button.pressed.connect(_on_lens_selected.bind(lens))
	button.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			_on_lens_selected(lens)
			button.accept_event())
	palette_list.add_child(button)

func _on_lens_selected(lens: Lens) -> void:
	var again := _held_lens == lens
	_on_drop_requested()
	if again:
		return  # clicking the held Lens puts it back
	_held_lens = lens
	status_label.text = "Click a placed Slate with a free socket, or a reached Star, to set %s. It stays in while the Slate is placed. Right-click or Esc to put it back." % lens.display_name

func _on_palette_selected(slate: Slate) -> void:
	_held_lens = null
	_selected_slate = slate
	_rotation_steps = 0
	_flipped = false
	grid.set_pending(slate, 0, false)
	status_label.text = ""
	var lines := PackedStringArray()
	lines.append(slate.display_name)
	for m in slate.modifiers:
		lines.append("- " + m.description)
	selected_label.text = "\n".join(lines)
	_refresh_designate_options(slate)

## Any owned Ability can be designated, not just those on the bar.
func _refresh_designate_options(slate: Slate) -> void:
	designate_option.clear()
	_designate_ability_ids = []
	_pending_designated_ability_id = ""
	if slate == null or not slate.requires_spell_designation:
		designate_option.visible = false
		return
	designate_option.visible = true
	designate_option.add_item("- Choose a spell to designate -")
	_designate_ability_ids.append("")
	var dir := DirAccess.open(ABILITY_INSTANCE_DIR)
	if dir:
		dir.list_dir_begin()
		var file_name := dir.get_next().trim_suffix(".remap")
		while file_name != "":
			if file_name.ends_with(".tres"):
				var ability: Ability = load(ABILITY_INSTANCE_DIR + file_name) as Ability
				if ability and GameState.owned_ability_ids.has(ability.ability_id):
					designate_option.add_item(ability.display_name)
					_designate_ability_ids.append(ability.ability_id)
			file_name = dir.get_next().trim_suffix(".remap")
		dir.list_dir_end()
	designate_option.select(0)

func _on_designate_option_selected(index: int) -> void:
	_pending_designated_ability_id = _designate_ability_ids[index] if index >= 0 and index < _designate_ability_ids.size() else ""

func _on_drop_requested() -> void:
	_held_lens = null
	_selected_slate = null
	grid.set_pending(null, 0, false)
	selected_label.text = ""
	status_label.text = ""
	designate_option.visible = false

func _on_cell_clicked(cell: Vector2i, button_index: int) -> void:
	if _held_lens:
		if button_index == MOUSE_BUTTON_LEFT:
			if FateStars.star_at(cell) >= 0:
				_set_held_lens_in_star(FateStars.star_at(cell))
			else:
				_socket_held_lens(cell)
		else:
			_on_drop_requested()
		return
	if button_index == MOUSE_BUTTON_RIGHT or _selected_slate == null:
		if FateStars.star_at(cell) >= 0:
			if button_index == MOUSE_BUTTON_RIGHT:
				_take_star_lens(FateStars.star_at(cell))
			return
		var occupied := _board.get_occupied_cells()
		if occupied.has(cell) and button_index == MOUSE_BUTTON_RIGHT and not (_board.placements[occupied[cell]].slate as Slate).lenses.is_empty():
			_take_slate_lens(occupied[cell])
			return
		if occupied.has(cell):
			if _board.removal_breaks_chain(occupied[cell]):
				status_label.text = "Can't remove that Slate: other Slates connect to the center through it. Remove the outer ones first."
				return
			var removed: Slate = _board.placements[occupied[cell]].slate
			if removed.resource_path != "":
				removed = removed.duplicate(true)
			if not GameState.add_to_inventory(removed):
				status_label.text = "No room in your inventory for that Slate."
				return
			_board.remove_slate(occupied[cell])
			grid.mark_cells_dirty()
			grid.queue_redraw()
			_refresh_aether()
			_refresh_chains()
			_populate_palette()
		return

	if button_index == MOUSE_BUTTON_LEFT:
		if not _is_slate_available(_selected_slate):
			status_label.text = "You don't have another one of those to place."
			return
		var designated_ability_id := ""
		if _selected_slate.requires_spell_designation:
			designated_ability_id = _pending_designated_ability_id
			if designated_ability_id == "":
				status_label.text = "Pick a spell to designate first (side panel)."
				return
		var id := _board.place_slate(_selected_slate, cell, _rotation_steps, _flipped, designated_ability_id)
		if id != "":
			GameState.remove_from_inventory(_selected_slate)
			_on_drop_requested()
			status_label.text = ""
			grid.mark_cells_dirty()
			grid.queue_redraw()
			_refresh_aether()
			_refresh_chains()
			_populate_palette()

const _LENS_FAILURES := {
	"no_slate": "Click a placed Slate to set the Lens into.",
	"no_free_socket": "That Slate has no free socket.",
	"no_sockets": "That Slate has no sockets.",
	"star_only": "This Lens only fits a Star, not a Slate.",
}

const _STAR_FAILURES := {
	"star_full": "That Star already holds a Lens. Right-click it to take that one out first.",
	"star_unreached": "Reach that Star with a chain of Slates first.",
	"wrong_star": "This Lens only fits the North Star.",
}

## Sets the held Lens into a Star.
func _set_held_lens_in_star(star: int) -> void:
	var reason := _board.set_star_lens(star, _held_lens)
	if reason != "":
		status_label.text = _STAR_FAILURES.get(reason, reason)
		return
	GameState.remove_from_inventory(_held_lens)
	var lens_name := _held_lens.display_name
	_on_drop_requested()
	status_label.text = "%s set in the %s." % [lens_name, FateStars.NAMES[star]]
	_refresh_board_view()

## Puts a Star's Lens back in the inventory.
func _take_star_lens(star: int) -> void:
	var lens: Lens = _board.star_lenses.get(star)
	if lens == null:
		return
	if not GameState.add_to_inventory(lens):
		status_label.text = "No room in your inventory for that Lens."
		return
	_board.take_star_lens(star)
	status_label.text = "%s taken out of the %s." % [lens.display_name, FateStars.NAMES[star]]
	_refresh_board_view()

## Right-click on a placed Slate with Lenses: its last Lens goes back to the inventory.
func _take_slate_lens(placement_id: String) -> void:
	var slate: Slate = _board.placements[placement_id].slate
	var lens: Lens = slate.lenses.back()
	var reason := _board.unsocket_lens(placement_id)
	if reason != "":
		status_label.text = "Not enough Aether to take that Lens out: the Slates it made cheaper would cost more." if reason == "insufficient_aether" else reason
		return
	if not GameState.add_to_inventory(lens):
		_board.socket_lens(placement_id, lens)
		status_label.text = "No room in your inventory for that Lens."
		_refresh_board_view()
		return
	status_label.text = "%s taken out of %s." % [lens.display_name, slate.display_name]
	_refresh_board_view()

func _refresh_board_view() -> void:
	grid.mark_cells_dirty()
	grid.queue_redraw()
	_refresh_aether()
	_refresh_chains()
	_populate_palette()

## Sets the held Lens into the placed Slate at cell. Permanent while it's on the board.
func _socket_held_lens(cell: Vector2i) -> void:
	var occupied := _board.get_occupied_cells()
	var reason := _board.socket_lens(occupied.get(cell, ""), _held_lens) if occupied.has(cell) else "no_slate"
	if reason != "":
		status_label.text = _LENS_FAILURES.get(reason, reason)
		return
	GameState.remove_from_inventory(_held_lens)
	var lens_name := _held_lens.display_name
	_on_drop_requested()
	status_label.text = "%s set." % lens_name
	grid.mark_cells_dirty()
	grid.queue_redraw()
	_refresh_aether()
	_refresh_chains()
	_populate_palette()

## The held Lens follows the pointer, just above-left so its tip stays on the target.
func _process(_delta: float) -> void:
	_cursor_icon.visible = _is_open and _held_lens != null
	if not _cursor_icon.visible:
		return
	if not is_same(_cursor_icon.content, _held_lens):
		_cursor_icon.content = _held_lens
	_cursor_icon.position = get_viewport().get_mouse_position() - Vector2(CURSOR_ICON_SIZE * 0.75, CURSOR_ICON_SIZE * 0.75)
	_cursor_icon.move_to_front()

func _is_slate_available(slate: Slate) -> bool:
	return GameState.inventory.has_content(slate)

const _FAILURE_MESSAGES := {
	"insufficient_aether": "Can't place: not enough Aether.",
	"cell_occupied": "Can't place: that cell is already occupied.",
	"anchor_cell": "Can't place: Stars are solid. Build out from beside them.",
	"off_board": "Can't place: that's off the edge of the Fate Board.",
	"not_connected": "Can't place: Slates must connect to a reached Star or an already-placed Slate.",
	"tag_not_connected": "Can't place: a Slate must touch a reached Star or a placed Slate it shares a tag with (Hybrid Slates and Lenses can bridge).",
	"unique_duplicate": "Can't place: only one copy of a Unique Slate can be on the Fate Board.",
}

func _on_placement_failed(reason: String) -> void:
	status_label.text = _FAILURE_MESSAGES.get(reason, "Can't place: %s" % reason)

func _refresh_aether() -> void:
	aether_label.text = "Aether: %d / %d\n+1 Aether per %d tiles from the Centre Star" % [_board.aether_used, _board.aether_capacity, FateBoard.AETHER_RING_SIZE]
	aether_label.tooltip_text = "A Slate costs its own Aether, +1 for every %d tiles between the Centre Star and its nearest tile (the rings on the board), -1 for each cheap Lens whose radius reaches it. At least 1. Prices update whenever the board changes." % FateBoard.AETHER_RING_SIZE

func _refresh_chains() -> void:
	var results := ChainCalculator.compute_chains(_board)
	var lines := PackedStringArray()
	for i in range(results.size()):
		var r: ChainCalculator.ChainResult = results[i]
		lines.append(ChainCalculator.chain_line(r))
		EventBus.chain_recalculated.emit(i, r.tile_count, r.bonus_percent)
	chain_label.text = ("\n".join(lines) if lines.size() > 0 else "No chains yet") + "\n(hover for how chains work)"
	chain_label.text += _star_summary()
	var summary := "\n\nYour chains:\n" + "\n".join(lines) if lines.size() > 0 else ""
	chain_label.tooltip_text = ChainCalculator.explanation() + summary

## Lit Stars and their claimed bonuses, for the side panel.
func _star_summary() -> String:
	var lines := PackedStringArray()
	var claimed := _board.claimed_sites()
	for star in _board.lit_stars():
		var lens: Lens = _board.star_lenses[star]
		var sites := _board.star_sites(star)
		var mine := claimed.filter(func(s: FateStars.Site) -> bool: return s.star == star)
		lines.append("%s: %d / %d bonuses claimed" % [FateStars.NAMES[star], mine.size(), sites.size()])
		for line in FateStars.grouped_lines(mine):
			lines.append("  " + line)
	return "\n\nStars:\n" + "\n".join(lines) if lines.size() > 0 else ""

## Rebuilt on open so rebound keys show.
func _build_key_hints() -> void:
	for child in _keys_hint.get_children():
		child.queue_free()
	_keys_hint.add_child(TerminalStyle.key_hints([
		["LMB", "Place / drag to pan"],
		["RMB", "Take a Lens out / a Slate back"],
		[GameSettings.key_name("fate_board_rotate"), "Rotate"],
		[GameSettings.key_name("fate_board_flip"), "Flip"],
		[GameSettings.key_name("toggle_tooltips"), "Hide tooltips"],
	]))
	for label in _keys_hint.find_children("*", "Label", true, false):
		label.add_theme_font_size_override("font_size", SIDE_FONT)

## Side panel text size; the theme's 18 crowded out the Slate/Lens list.
const SIDE_FONT := 14
const PALETTE_FONT := 15

## Smaller side-panel text, and the help/status/chain text in its own scroll
## area so a long chain or Star summary never squeezes the Slate/Lens list,
## which keeps the larger share of the height.
func _compact_side_panel() -> void:
	var side := palette_list.get_parent().get_parent() as VBoxContainer
	var palette_scroll := palette_list.get_parent() as ScrollContainer
	var info_scroll := ScrollContainer.new()
	info_scroll.name = "InfoScroll"
	info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	info_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_scroll.size_flags_stretch_ratio = 1.0
	info_scroll.custom_minimum_size.y = 120.0
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 8)
	info_scroll.add_child(info)
	side.add_child(info_scroll)
	side.move_child(info_scroll, palette_scroll.get_index())
	for node: Control in [status_label, _keys_hint, selected_label, designate_option, chain_label]:
		node.reparent(info, false)
	palette_scroll.size_flags_stretch_ratio = 1.6
	side.add_theme_constant_override("separation", 6)
	for label in side.find_children("*", "Label", true, false):
		if label.name != "TitleLabel":
			label.add_theme_font_size_override("font_size", SIDE_FONT)
	for button in side.find_children("*", "BaseButton", true, false):
		button.add_theme_font_size_override("font_size", SIDE_FONT)

func _fit_palette_text(button: Button) -> void:
	button.add_theme_font_size_override("font_size", PALETTE_FONT)
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
