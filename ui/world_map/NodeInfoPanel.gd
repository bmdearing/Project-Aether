class_name NodeInfoPanel
extends PanelContainer
## The World Map's panel for a clicked Connections node (outside the Dev
## editor): what the node is, its population, and the player's taxes,
## workers and structures there (NodeLedger). A landmark shows only what and
## where it is.

signal closed

var _box: VBoxContainer

func _ready() -> void:
	add_theme_stylebox_override("panel", AetherStyle.panel_box(14.0))
	custom_minimum_size = Vector2(340, 0)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 6)
	add_child(_box)

func show_node(n: Dictionary, region_name: String) -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var title := str(n.get("name", ""))
	_box.add_child(AetherStyle.section_header(title if title != "" else str(n.get("id", "")), 20))
	var kind := _label(_kind_line(n, region_name), 14, AetherStyle.TEXT_DIM)
	kind.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(kind)
	if str(n.get("type", "")) != "landmark":
		_standing(n)
	var close := Button.new()
	close.text = "Close"
	close.pressed.connect(func() -> void: closed.emit())
	_box.add_child(close)
	visible = true

## Population, taxes, workers and structures.
func _standing(n: Dictionary) -> void:
	var s := NodeLedger.stats(n)
	_box.add_child(HSeparator.new())
	_row("Population", _count(s["population"]))
	_row("Taxes Garnished", Coin.format(s["taxes_garnished"]), "Taken from your earnings here by the node's taxes.")
	_row("Taxes Paid", Coin.format(s["taxes_paid"]), "Paid by you to the node's owner.")
	_box.add_child(HSeparator.new())
	_row("Workers Working", str(s["workers_working"]))
	_row("Idle Workers", str(s["workers_idle"]))
	_row("Total Workers", str(s["workers_total"]))
	_box.add_child(HSeparator.new())
	_row("Structures Owned", str(s["structures_owned"]))
	_row("Idle Structures", str(s["structures_idle"]))
	_row("Total Structures", str(s["structures_total"]))

static func _kind_line(n: Dictionary, region_name: String) -> String:
	var parts: Array[String] = []
	match str(n.get("type", "")):
		"settlement": parts.append(str(WorldNodes.SIZE_NAMES.get(str(n.get("size", "")), "Settlement")))
		"holding": parts.append(str(WorldNodes.KIND_NAMES.get(str(n.get("kind", "")), "Holding")))
		_: parts.append(WorldNodes.kind_name(n))
	var landmark := str(n.get("type", "")) == "landmark"
	if not landmark:
		parts.append("Level %d" % int(n.get("level", 1)))
	if region_name != "":
		parts.append(region_name)
	if landmark:
		return "  ·  ".join(parts)
	var owner := str(n.get("owner", ""))
	parts.append(FactionText.name_of(StringName(owner)) if owner != "" else "Unclaimed")
	return "  ·  ".join(parts)

static func _count(v: int) -> String:
	var s := str(v)
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return s + out

func _row(name_text: String, value: String, tip := "") -> void:
	var row := HBoxContainer.new()
	var k := _label(name_text, 15, AetherStyle.TEXT_DIM)
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(k)
	var v := _label(value, 15, AetherStyle.TEXT)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(v)
	row.tooltip_text = tip
	row.mouse_filter = Control.MOUSE_FILTER_PASS if tip != "" else Control.MOUSE_FILTER_IGNORE
	_box.add_child(row)

static func _label(text: String, size_px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	return l
