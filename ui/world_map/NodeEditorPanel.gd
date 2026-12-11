class_name NodeEditorPanel
extends PanelContainer
## The World Map's node editor side panel (Dev mode): the type the next
## Ctrl+click places, and every field of the selected node. Edits write
## straight into WorldNodes; WorldMapScreen saves to data/world/nodes.json
## on Ctrl+S, the Save button, or when the map or editor closes.

signal save_requested

var layer: WorldMapNodeLayer
var data: WorldNodes

var _box: VBoxContainer
var _status: Label
## The next text edit saves an undo point first (once per field focus).
var _armed := false

func _ready() -> void:
	add_theme_stylebox_override("panel", AetherStyle.panel_box(12.0))
	custom_minimum_size = Vector2(360, 0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_box)

func refresh() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_armed = false
	_box.add_child(AetherStyle.section_header("Node editor"))
	_status = Label.new()
	_status.add_theme_color_override("font_color", AetherStyle.TEXT_DIM)
	_status.add_theme_font_size_override("font_size", 14)
	_box.add_child(_status)
	_update_status()
	var save := Button.new()
	save.text = "Save  (Ctrl+S)"
	save.pressed.connect(func() -> void: save_requested.emit())
	_box.add_child(save)
	var place := _option(WorldNodes.TYPES, WorldNodes.TYPE_NAMES, layer.new_type, func(v: String) -> void: layer.new_type = v)
	_row("Ctrl+click places", place)
	_hint("Click a node to select it, drag to move it. Shift+click another node to link or unlink it. Delete removes, Ctrl+Z undoes.")
	var n := data.node_by_id(layer.selected)
	if n.is_empty():
		_hint("%d nodes, %d links." % [data.nodes.size(), data.links.size()])
		return
	_box.add_child(AetherStyle.section_divider())
	_node_fields(n)

func _update_status() -> void:
	if _status != null:
		_status.text = "Unsaved changes" if data.dirty else "Saved to %s" % WorldNodes.PATH.get_file()

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_update_status()

func _node_fields(n: Dictionary) -> void:
	_row("Type", _option(WorldNodes.TYPES, WorldNodes.TYPE_NAMES, n.type, func(v: String) -> void:
		data.checkpoint()
		n.type = v
		if v == "holding" and n.sites.is_empty():
			n.sites.append({"flag": "timber", "yields": []})
		_changed(true)))
	_row("Name", _text(n.name, func(v: String) -> void: n.name = v))
	var id_edit := LineEdit.new()
	id_edit.text = n.id
	id_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var commit_id := func() -> void:
		if id_edit.text == n.id:
			return
		var old_id: String = n.id
		if data.rename_id(old_id, id_edit.text):
			layer.selected = n.id
			_changed(false)
		else:
			id_edit.text = old_id
	id_edit.text_submitted.connect(func(_t: String) -> void: commit_id.call())
	id_edit.focus_exited.connect(commit_id)
	_row("ID", id_edit)
	var level := SpinBox.new()
	level.min_value = 1
	level.max_value = WorldNodes.MAX_LEVEL
	level.value = n.level
	level.value_changed.connect(func(v: float) -> void:
		data.checkpoint()
		n.level = int(v)
		_changed(false))
	_row("Level", level)
	_hint({"settlement": "Level: how many structures can be bought here.",
		"holding": "Level: how many sites can be worked at once.",
		"outpost": "Level: how far its raid coverage reaches.",
		"hunting_ground": "Level: structure slots (trapper's hut, beater's camp, lure pit)."}.get(n.type, ""))
	_row("Owner", _option(WorldNodes.OWNERS, WorldNodes.OWNER_NAMES, n.owner, func(v: String) -> void:
		data.checkpoint()
		n.owner = v
		_changed(false)))
	_row("Region", _text(n.region, func(v: String) -> void: n.region = v))
	match n.type:
		"settlement":
			var names := {}
			for s in WorldNodes.SIZES:
				names[s] = s.capitalize()
			_row("Size", _option(WorldNodes.SIZES, names, n.size, func(v: String) -> void:
				data.checkpoint()
				n.size = v
				_changed(false)))
		"holding":
			_sites(n)
		"hunting_ground":
			var fams: Array[String] = [""]
			var fam_names := {"": "(none)"}
			for f in CreatureType.BY_FACTION:
				fams.append(str(f))
				fam_names[str(f)] = str(f).capitalize()
			_row("Family", _option(fams, fam_names, n.family, func(v: String) -> void:
				data.checkpoint()
				n.family = v
				_changed(false)))
	var flags := GridContainer.new()
	flags.columns = 2
	for f in WorldNodes.FLAGS:
		var cb := Button.new()
		cb.toggle_mode = true
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.text = WorldNodes.FLAG_NAMES[f]
		cb.button_pressed = n.flags.has(f)
		cb.toggled.connect(func(on: bool) -> void:
			data.checkpoint()
			if on and not n.flags.has(f):
				n.flags.append(f)
			elif not on:
				n.flags.erase(f)
			_changed(false))
		flags.add_child(cb)
	_box.add_child(flags)
	_links(n)
	var notes := TextEdit.new()
	notes.text = n.notes
	notes.placeholder_text = "Notes"
	notes.custom_minimum_size = Vector2(0, 70)
	notes.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	notes.focus_entered.connect(func() -> void: _armed = true)
	notes.text_changed.connect(func() -> void:
		_arm_checkpoint()
		n.notes = notes.text)
	_box.add_child(notes)
	var del := Button.new()
	del.text = "Delete node  (Del)"
	del.pressed.connect(func() -> void: delete_selected())
	_box.add_child(del)

func _sites(n: Dictionary) -> void:
	_box.add_child(AetherStyle.section_header("Sites", 15))
	_hint("Works %d of %d at once." % [mini(n.level, n.sites.size()), n.sites.size()])
	for i in n.sites.size():
		var site: Dictionary = n.sites[i]
		var row := HBoxContainer.new()
		row.add_child(_option(WorldNodes.SITE_FLAGS, WorldNodes.SITE_NAMES, site.flag, func(v: String) -> void:
			data.checkpoint()
			site.flag = v
			_changed(false)))
		var yields := _text(", ".join(PackedStringArray(site.yields)), func(v: String) -> void:
			var ys: Array = []
			for part in v.split(",", false):
				if part.strip_edges() != "":
					ys.append(part.strip_edges())
			site.yields = ys)
		yields.placeholder_text = "material ids, comma separated"
		row.add_child(yields)
		var rm := Button.new()
		rm.text = "x"
		rm.pressed.connect(func() -> void:
			data.checkpoint()
			n.sites.remove_at(i)
			_changed(true))
		row.add_child(rm)
		_box.add_child(row)
	var add := Button.new()
	add.text = "Add site"
	add.pressed.connect(func() -> void:
		data.checkpoint()
		n.sites.append({"flag": "ore", "yields": []})
		_changed(true))
	_box.add_child(add)

func _links(n: Dictionary) -> void:
	var ls := data.links_of(n.id)
	_box.add_child(AetherStyle.section_header("Links (%d)" % ls.size(), 15))
	for l in ls:
		var other: String = l.b if l.a == n.id else l.a
		var o := data.node_by_id(other)
		var row := HBoxContainer.new()
		var name_btn := Button.new()
		name_btn.text = str(o.get("name", "")) if str(o.get("name", "")) != "" else other
		name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_btn.pressed.connect(func() -> void:
			layer.select(other))
		row.add_child(name_btn)
		var kind := Button.new()
		kind.text = "Sea" if l.sea else "Land"
		kind.tooltip_text = "Toggle land / sea link"
		kind.pressed.connect(func() -> void:
			data.checkpoint()
			l.sea = not l.sea
			_changed(true))
		row.add_child(kind)
		var rm := Button.new()
		rm.text = "x"
		rm.pressed.connect(func() -> void:
			data.toggle_link(n.id, other, false)
			_changed(true))
		row.add_child(rm)
		_box.add_child(row)

func delete_selected() -> void:
	if layer.selected == "":
		return
	data.remove_node(layer.selected)
	layer.select("")
	refresh.call_deferred()

# --- Widgets ---------------------------------------------------------------

func _row(label: String, field: Control) -> void:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(110, 0)
	l.add_theme_font_size_override("font_size", 15)
	row.add_child(l)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(field)
	_box.add_child(row)

func _hint(text_value: String) -> void:
	if text_value == "":
		return
	var l := Label.new()
	l.text = text_value
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", AetherStyle.TEXT_DIM)
	_box.add_child(l)

func _option(values: Array[String], names: Dictionary, current: String, on_pick: Callable) -> OptionButton:
	var ob := OptionButton.new()
	for i in values.size():
		ob.add_item(str(names.get(values[i], values[i])), i)
		if values[i] == current:
			ob.select(i)
	ob.item_selected.connect(func(i: int) -> void: on_pick.call(values[i]))
	return ob

func _text(value: String, on_edit: Callable) -> LineEdit:
	var le := LineEdit.new()
	le.text = value
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.focus_entered.connect(func() -> void: _armed = true)
	le.text_changed.connect(func(t: String) -> void:
		_arm_checkpoint()
		on_edit.call(t))
	return le

func _arm_checkpoint() -> void:
	if _armed:
		data.checkpoint()
		_armed = false
	data.dirty = true

## Rebuilds the panel when the edit changed which fields show.
func _changed(rebuild: bool) -> void:
	data.dirty = true
	if rebuild:
		refresh.call_deferred()
