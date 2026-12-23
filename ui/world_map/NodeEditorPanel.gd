class_name NodeEditorPanel
extends PanelContainer
## The World Map editor's side panel (Dev mode), in two modes:
##   Nodes: the type the next Ctrl+click places, and every field of the selected node.
##   Regions / Countries: the brush, and the region or country list (name,
##   colour, add, remove). Both paint the same way into their own files.
##   Factions: territory worked out from node owners, with a legend; nodes
##   stay editable so owner and level changes show at once.
## Edits write straight into WorldNodes / WorldRegions; WorldMapScreen saves
## on Ctrl+S, the Save button, or when the map or editor closes.

signal save_requested
signal mode_changed(mode: String)

var layer: WorldMapNodeLayer
var data: WorldNodes
var region_layer: WorldMapRegionLayer
var regions: WorldRegions
var countries: WorldRegions

var _box: VBoxContainer
var _status: Label
## Legend rows of the Factions view, by owner: [label]
var _legend := {}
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
	_box.add_child(AetherStyle.section_header("Map editor"))
	var modes := HBoxContainer.new()
	for m: String in ["nodes", "regions", "countries", "factions"]:
		var b := Button.new()
		b.text = m.capitalize()
		b.toggle_mode = true
		b.button_pressed = mode() == m
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: mode_changed.emit(m))
		modes.add_child(b)
	_box.add_child(modes)
	_status = Label.new()
	_status.add_theme_color_override("font_color", AetherStyle.TEXT_DIM)
	_status.add_theme_font_size_override("font_size", 14)
	_box.add_child(_status)
	_update_status()
	var save := Button.new()
	save.text = "Save  (Ctrl+S)"
	save.pressed.connect(func() -> void: save_requested.emit())
	_box.add_child(save)
	_legend.clear()
	if region_layer.active:
		_region_fields()
		return
	if region_layer.factions:
		_faction_legend()
	var keys: Array[String] = []
	var names := {}
	for s in WorldNodes.SIZES:
		keys.append("settlement:" + s)
		names["settlement:" + s] = WorldNodes.SIZE_NAMES[s]
	for k in WorldNodes.HOLDING_KINDS:
		keys.append("holding:" + k)
		names["holding:" + k] = WorldNodes.KIND_NAMES[k]
	keys.append("outpost")
	names["outpost"] = "Outpost"
	keys.append("landmark")
	names["landmark"] = "Landmark"
	var place := _option(keys, names, layer.new_type, func(v: String) -> void: layer.new_type = v)
	_row("Ctrl+click places", place)
	_hint("Click a node to select it, drag to move it. Shift+click another node to link or unlink it. Delete removes, Ctrl+Z undoes.")
	var n := data.node_by_id(layer.selected)
	if n.is_empty():
		_hint("%d nodes, %d links." % [data.nodes.size(), data.links.size()])
		_symbol_legend()
		return
	_box.add_child(AetherStyle.section_divider())
	_node_fields(n)

func mode() -> String:
	if region_layer.active:
		return "countries" if region_layer.data.kind == "country" else "regions"
	return ("factions" if region_layer.factions else "nodes")

func _update_status() -> void:
	if _status != null:
		_status.text = "Unsaved changes" if data.dirty or regions.dirty or (countries != null and countries.dirty) else "Saved"

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_update_status()

func _node_fields(n: Dictionary) -> void:
	_row("Type", _option(WorldNodes.TYPES, WorldNodes.TYPE_NAMES, n.type, func(v: String) -> void:
		data.checkpoint()
		WorldNodes.set_type(n, v)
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
	if n.type == "landmark":
		_hint("A place with no level or owner. Link it like any other node; tick Quest if something happens here.")
	else:
		_level_and_owner(n)
	var painted := regions.region_at(WorldNodes.pixel_of(n, layer.view.world.mpp))
	var region_label := Label.new()
	region_label.text = str(painted.get("name", "(none)")) if not painted.is_empty() else "(none: paint one in Regions)"
	region_label.add_theme_font_size_override("font_size", 15)
	_row("Region", region_label)
	match n.type:
		"settlement":
			_row("Tier", _option(WorldNodes.SIZES, WorldNodes.SIZE_NAMES, n.size, func(v: String) -> void:
				data.checkpoint()
				n.size = v
				_changed(false)))
		"holding":
			_row("Kind", _option(WorldNodes.HOLDING_KINDS, WorldNodes.KIND_NAMES, n.kind, func(v: String) -> void:
				data.checkpoint()
				WorldNodes.set_kind(n, v)
				_changed(true)))
			if n.kind == "hunting_ground":
				_family(n)
			else:
				_sites(n)
	var flags := GridContainer.new()
	flags.columns = 2
	for f in WorldNodes.flags_for(n.type):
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

func _level_and_owner(n: Dictionary) -> void:
	var level := SpinBox.new()
	level.min_value = 1
	level.max_value = WorldNodes.MAX_LEVEL
	level.value = n.level
	level.value_changed.connect(func(v: float) -> void:
		data.checkpoint()
		n.level = int(v)
		_changed(false))
	_row("Level", level)
	if n.type == "holding" and n.kind == "hunting_ground":
		_hint("Level: extra parts and spawns, and lures for specific types.")
	else:
		_hint({"settlement": "Level: how many structures can be bought here.",
			"holding": "Level: how many sites can be worked at once.",
			"outpost": "Level: how far its raid coverage reaches."}.get(n.type, ""))
	_row("Owner", _option(WorldNodes.OWNERS, WorldNodes.OWNER_NAMES, n.owner, func(v: String) -> void:
		data.checkpoint()
		n.owner = v
		_changed(false)))

## Every symbol with its name, two columns.
func _symbol_legend() -> void:
	_box.add_child(AetherStyle.section_header("Symbols", 15))
	var samples: Array[Dictionary] = []
	for s in WorldNodes.SIZES:
		samples.append({"type": "settlement", "size": s, "level": 1, "label": WorldNodes.SIZE_NAMES[s]})
	for k in WorldNodes.HOLDING_KINDS:
		samples.append({"type": "holding", "kind": k, "level": 1, "label": WorldNodes.KIND_NAMES[k]})
	samples.append({"type": "outpost", "level": 1, "label": "Outpost"})
	samples.append({"type": "landmark", "label": "Landmark"})
	var rows := ceili(samples.size() / 2.0)
	var legend := Control.new()
	legend.custom_minimum_size = Vector2(0, rows * 56.0 + 14.0)
	legend.draw.connect(func() -> void:
		var col_w := legend.size.x * 0.5
		for i in samples.size():
			var s := samples[i]
			var at := Vector2(30.0 + col_w * floorf(float(i) / rows), 34.0 + 56.0 * (i % rows))
			NodeSymbols.draw(legend, s, at, 1.0, false, false)
			AetherStyle.text_outlined(legend, AetherStyle.serif(), at + Vector2(34, 6), str(s.label), 16, AetherStyle.TEXT))
	_box.add_child(legend)

func _family(n: Dictionary) -> void:
	var fams: Array[String] = [""]
	var fam_names := {"": "(none)"}
	for f in CreatureType.BY_FACTION:
		fams.append(str(f))
		fam_names[str(f)] = str(f).capitalize()
	_row("Family", _option(fams, fam_names, n.family, func(v: String) -> void:
		data.checkpoint()
		n.family = v
		_changed(false)))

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
		n.sites.append({"flag": WorldNodes.KIND_SITE.get(n.kind, "ore"), "yields": []})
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

# --- Factions --------------------------------------------------------------

func _faction_legend() -> void:
	_hint("Territory comes from who owns each node: settlements reach furthest (by size, more with level), outposts by level, holdings a little. Sea stays unowned. Change owners here and it updates.")
	for i in range(1, WorldNodes.OWNERS.size()):
		var o := WorldNodes.OWNERS[i]
		var row := HBoxContainer.new()
		var sw := ColorRect.new()
		sw.color = WorldNodes.OWNER_COLORS.get(o, Color.WHITE)
		sw.custom_minimum_size = Vector2(22, 22)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(sw)
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 15)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		_box.add_child(row)
		_legend[o] = l
	update_legend()
	_box.add_child(AetherStyle.section_divider())

## Fills the legend's node counts and land held (FactionTerritory cells).
func update_legend() -> void:
	if _legend.is_empty():
		return
	var cell_km := FactionTerritory.CELL * layer.view.world.mpp / 1000.0
	for i in range(1, WorldNodes.OWNERS.size()):
		var o := WorldNodes.OWNERS[i]
		var n := 0
		for node in data.nodes:
			if node.owner == o:
				n += 1
		var held := region_layer.faction_counts[i] if region_layer.faction_counts.size() > i else 0
		(_legend[o] as Label).text = "%s   ·   %d node%s   ·   %s km²" % [WorldNodes.OWNER_NAMES[o], n, "" if n == 1 else "s",
			String.num_int64(roundi(held * cell_km * cell_km))]

# --- Regions ---------------------------------------------------------------

func _region_fields() -> void:
	var painted := region_layer.data
	var kind := painted.kind
	var plural := "Countries" if kind == "country" else "Regions"
	_hint("Left-drag paints, Shift+drag erases. A stroke stays on the land or the water it starts on. Ctrl+click fills the joined land (or sea) of one %s. Alt+click picks one. Ctrl+Z undoes." % kind)
	var size_label := Label.new()
	size_label.add_theme_font_size_override("font_size", 15)
	size_label.text = "Brush  %.1f km" % region_layer.brush_km
	_box.add_child(size_label)
	var slider := HSlider.new()
	slider.min_value = WorldMapRegionLayer.MIN_KM
	slider.max_value = WorldMapRegionLayer.MAX_KM
	slider.step = 0.5
	slider.value = region_layer.brush_km
	slider.value_changed.connect(func(v: float) -> void:
		region_layer.brush_km = v
		size_label.text = "Brush  %.1f km" % v)
	_box.add_child(slider)
	_box.add_child(AetherStyle.section_divider())
	_box.add_child(AetherStyle.section_header("%s (%d)" % [plural, painted.regions.size()], 15))
	var eraser := Button.new()
	eraser.text = "Eraser"
	eraser.toggle_mode = true
	eraser.button_pressed = region_layer.brush == 0
	eraser.pressed.connect(func() -> void:
		region_layer.brush = 0
		refresh.call_deferred())
	_box.add_child(eraser)
	for r in painted.regions:
		var row := HBoxContainer.new()
		var pick := Button.new()
		pick.toggle_mode = true
		pick.button_pressed = region_layer.brush == r.index
		pick.text = "Paint" if region_layer.brush != r.index else "Painting"
		pick.custom_minimum_size = Vector2(92, 0)
		pick.tooltip_text = "id: %s" % r.id
		var index: int = r.index
		pick.pressed.connect(func() -> void:
			region_layer.brush = index
			refresh.call_deferred())
		row.add_child(pick)
		var col := ColorPickerButton.new()
		col.color = r.color
		col.edit_alpha = false
		col.custom_minimum_size = Vector2(40, 0)
		for st in ["normal", "hover", "pressed", "focus"]:
			col.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		col.pressed.connect(func() -> void: painted.checkpoint())
		col.color_changed.connect(func(c: Color) -> void:
			r.color = c
			painted.dirty = true
			region_layer.sync())
		row.add_child(col)
		var name_edit := LineEdit.new()
		name_edit.text = r.name
		name_edit.placeholder_text = kind.capitalize() + " name"
		name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_edit.focus_entered.connect(func() -> void: _armed = true)
		name_edit.text_changed.connect(func(t: String) -> void:
			if _armed:
				painted.checkpoint()
				_armed = false
			r.name = t
			painted.dirty = true)
		row.add_child(name_edit)
		if kind == "region":
			row.add_child(_level_box(painted, r))
		var rm := Button.new()
		rm.text = "x"
		rm.tooltip_text = "Remove the %s and clear its painting" % kind
		rm.pressed.connect(func() -> void:
			painted.remove_region(index)
			if region_layer.brush == index:
				region_layer.brush = 0
			region_layer.sync(true)
			refresh.call_deferred())
		row.add_child(rm)
		_box.add_child(row)
	var add := Button.new()
	add.text = "Add " + kind
	add.pressed.connect(func() -> void:
		var r := painted.add_region()
		if not r.is_empty():
			region_layer.brush = r.index
		region_layer.sync()
		refresh.call_deferred())
	_box.add_child(add)
	_hint("The number is the region's Area Level. Nodes take the region painted under them when you save." if kind == "region" else "The region banner names the country you stand in.")

## Area Level of a region: its creatures, rifts and quest areas.
func _level_box(painted: WorldRegions, r: Dictionary) -> SpinBox:
	var box := SpinBox.new()
	box.min_value = 1
	box.max_value = AreaLevel.ENDGAME_BASE
	box.value = WorldRegions.level_of(r)
	box.tooltip_text = "Area Level"
	box.get_line_edit().add_theme_constant_override("minimum_character_width", 2)
	box.value_changed.connect(func(v: float) -> void:
		painted.checkpoint()
		r["level"] = int(v)
		painted.dirty = true)
	return box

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
