extends HBoxContainer
class_name TanneryView
## The Tannery's own screen: leather-tag recipes on the left, a hide on the
## stretching rack (TanneryRack) with its inputs and output as tags
## (TannerySlot), and a batch picker with a Tan button that scrapes the
## hide into leather.

signal status(text: String)

const TAN := Color(0.86, 0.6, 0.34)
const MAX_BATCH := 99

var station: StringName = &"tannery"
var recipe: StringName = &""
var batch := 1
var _rack: TanneryRack
var _body: Control

func _init(p_station: StringName = &"tannery") -> void:
	station = p_station
	add_theme_constant_override("separation", 22)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

func _ready() -> void:
	var ids := ProcessingRecipes.for_station(station)
	if recipe == &"" and not ids.is_empty():
		recipe = ids[0]
	rebuild()

func _progress() -> CraftingProgress:
	return GameState.crafting

func rebuild() -> void:
	var tan_ms := _rack.tan_ms if _rack else 0
	for child in get_children():
		remove_child(child)
		child.queue_free()
	batch = clampi(batch, 1, maxi(_max_batch(), 1))
	add_child(_recipes_column())
	add_child(_rack_column())
	add_child(_batch_column())
	_rack.tan_ms = tan_ms

## ---- Recipes -----------------------------------------------------------------

func _recipes_column() -> Control:
	var col := _column(220)
	col.add_child(_heading("Hides to tan"))
	for id in ProcessingRecipes.for_station(station):
		var r: Dictionary = ProcessingRecipes.RECIPES[id]
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = id == recipe
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var locked: bool = r.get("master", false) and not _progress().has_upgrade(station)
		b.text = StyleText.recipe_name(id) + ("\n  Master's upgrade" if locked else "\n  " + _inputs_text(id))
		b.custom_minimum_size = Vector2(0, 58)
		b.add_theme_font_size_override("font_size", 15)
		_dress_tag(b, locked)
		b.pressed.connect(func() -> void:
			recipe = id
			rebuild())
		col.add_child(b)
	return col

func _inputs_text(id: StringName) -> String:
	var parts: Array[String] = []
	for input in ProcessingRecipes.RECIPES[id]["inputs"]:
		parts.append(_want_name(input[0]))
	return " + ".join(parts)

func _want_name(want: StringName) -> String:
	var s := String(want)
	return "any %s" % MaterialText.category_name(StringName(s.substr(1))) if s.begins_with("@") else MaterialText.name_of(want)

func _dress_tag(b: Button, locked: bool) -> void:
	var leather := Color(0.2, 0.13, 0.08, 0.95)
	b.add_theme_stylebox_override("normal", _tag_box(leather if not locked else Color(0.1, 0.09, 0.08, 0.9), Color(0.45, 0.3, 0.18)))
	b.add_theme_stylebox_override("hover", _tag_box(leather.lightened(0.08), AetherStyle.GOLD))
	b.add_theme_stylebox_override("pressed", _tag_box(Color(0.32, 0.19, 0.09, 0.97), TAN, 2))
	b.add_theme_stylebox_override("hover_pressed", _tag_box(Color(0.36, 0.22, 0.1, 0.97), TAN.lightened(0.2), 2))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", AetherStyle.TEXT if not locked else AetherStyle.TEXT_DIM)
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.9, 0.75))
	b.add_theme_color_override("font_hover_pressed_color", Color(1.0, 0.92, 0.8))

## A leather tag: square on the left, rounded on the right where it is cut.
func _tag_box(bg: Color, border: Color, width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.corner_radius_top_right = 14
	box.corner_radius_bottom_right = 14
	box.corner_radius_top_left = 2
	box.corner_radius_bottom_left = 2
	box.content_margin_left = 14.0
	box.content_margin_right = 10.0
	box.content_margin_top = 6.0
	box.content_margin_bottom = 6.0
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 2
	return box

## ---- Rack ----------------------------------------------------------------------

func _rack_column() -> Control:
	var col := _column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if recipe == &"":
		return col
	var r: Dictionary = ProcessingRecipes.RECIPES[recipe]
	var source := MaterialSource.player()
	col.add_child(_heading("On the rack: %s" % StyleText.recipe_name(recipe)))
	var picked := ProcessingRecipes.pick_inputs(recipe, source, batch)
	_rack = TanneryRack.new()
	var out: StringName = r["output"][0]
	_rack.leather_color = MaterialCatalog.color_of(out)
	# Trophy grades tint by rarity; the raw hide on the rack keeps its own colour.
	_rack.hide_color = MaterialCatalog.get_def(&"hide").icon_color
	_rack.output_text = "+%d %s" % [int(r["output"][1]) * batch, MaterialCatalog.name_of(out)]
	col.add_child(_rack)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for input in r["inputs"]:
		var want: StringName = input[0]
		var key := _picked_key(picked, want)
		var tile := TannerySlot.new()
		tile.key = key
		tile.heading = _want_name(want) if String(want).begins_with("@") else "Uses"
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var need: int = int(input[1]) * batch
		var have := _have(want, source)
		tile.detail = "%d / %d" % [have, need]
		if have < need:
			tile.detail_color = AetherStyle.DANGER
		if key == &"" and not String(want).begins_with("@"):
			tile.key = want
			tile.dimmed = true
		row.add_child(tile)
	var arrow := Label.new()
	arrow.text = "➜"
	arrow.add_theme_font_size_override("font_size", 22)
	arrow.add_theme_color_override("font_color", TAN)
	row.add_child(arrow)
	var result := TannerySlot.new()
	result.key = out
	result.heading = "Makes"
	result.detail = "+%d" % (int(r["output"][1]) * batch)
	result.detail_color = AetherStyle.GOLD_BRIGHT
	result.cured = true
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(result)
	col.add_child(row)
	return col

## The stack the batch will take for an input (the first, cheapest one).
func _picked_key(picked: Array, want: StringName) -> StringName:
	for pair in picked:
		if ProcessingRecipes._matches(want, pair[0]):
			return pair[0]
	return &""

func _have(want: StringName, source: MaterialSource) -> int:
	var total := 0
	for key in source.material_keys(func(_d: MaterialDef) -> bool: return true):
		if ProcessingRecipes._matches(want, key):
			total += source.count(key)
	return total

## ---- Batch and Tan -------------------------------------------------------------

func _max_batch() -> int:
	if recipe == &"":
		return 0
	var source := MaterialSource.player()
	var most := MAX_BATCH
	for input in ProcessingRecipes.RECIPES[recipe]["inputs"]:
		most = mini(most, floori(float(_have(input[0], source)) / maxi(int(input[1]), 1)))
	return most

func _batch_column() -> Control:
	var col := _column(210)
	col.add_child(_heading("Batch"))
	var most := _max_batch()
	var steps := HBoxContainer.new()
	steps.add_theme_constant_override("separation", 4)
	steps.add_child(_step("−", batch > 1, func() -> void: _set_batch(batch - 1)))
	var n := _label(str(batch), 24, AetherStyle.GOLD_BRIGHT)
	n.add_theme_font_override("font", AetherStyle.numbers())
	n.custom_minimum_size = Vector2(44, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	steps.add_child(n)
	steps.add_child(_step("+", batch < most, func() -> void: _set_batch(batch + 1)))
	steps.add_child(_step("10", most >= 10, func() -> void: _set_batch(10)))
	steps.add_child(_step("Max", most > 0, func() -> void: _set_batch(most)))
	col.add_child(steps)
	col.add_child(_small("Enough for %d." % most if most > 0 else "Not enough materials."))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	col.add_child(spacer)
	var profession: StringName = ProcessingRecipes.RECIPES[recipe].get("profession", &"") if recipe != &"" else &""
	if profession != &"":
		var level := _progress().expertise(profession)
		col.add_child(_heading("%s expertise" % StyleText.profession_name(profession)))
		col.add_child(_meter(_expertise_fraction(profession, level), "%d / %d" % [level, Constants.EXPERTISE_MAX_LEVEL]))
		col.add_child(_small("Each batch trains it."))
	var grow := Control.new()
	grow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(grow)
	var why := ProcessingRecipes.error(recipe, _progress(), MaterialSource.player(), batch) if recipe != &"" else "Pick a recipe."
	if why != "":
		col.add_child(_small(why))
	var tan := Button.new()
	tan.text = "Tan"
	tan.disabled = why != ""
	tan.custom_minimum_size = Vector2(0, 54)
	tan.add_theme_font_override("font", AetherStyle.title())
	tan.add_theme_font_size_override("font_size", 22)
	tan.add_theme_stylebox_override("normal", _tag_box(Color(0.38, 0.22, 0.1, 0.97), TAN, 2))
	tan.add_theme_stylebox_override("hover", _tag_box(Color(0.5, 0.3, 0.13, 0.98), TAN.lightened(0.3), 2))
	tan.add_theme_stylebox_override("pressed", _tag_box(Color(0.6, 0.38, 0.17, 0.98), Color(1.0, 0.9, 0.75), 2))
	tan.add_theme_stylebox_override("disabled", _tag_box(Color(0.08, 0.075, 0.07, 0.9), AetherStyle.BRONZE_DARK))
	tan.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	tan.add_theme_color_override("font_color", Color(1.0, 0.9, 0.75))
	tan.pressed.connect(tan_hides)
	col.add_child(tan)
	return col

func _set_batch(n: int) -> void:
	batch = n
	rebuild()

func tan_hides() -> void:
	var r := ProcessingRecipes.process(recipe, _progress(), MaterialSource.player(), batch)
	var parts: Array[String] = []
	for key in r.get("made", {}):
		parts.append("%d %s" % [r["made"][key], MaterialCatalog.name_of(key)])
	status.emit("Tanned %s." % ", ".join(parts) if r["ok"] else r["error"])
	var output := _rack.output_text if _rack else ""
	rebuild()
	if r["ok"]:
		_rack.output_text = output
		_rack.tan_ms = maxi(Time.get_ticks_msec(), 1)

## ---- Small helpers ---------------------------------------------------------------

func _expertise_fraction(profession: StringName, level: int) -> float:
	if level >= Constants.EXPERTISE_MAX_LEVEL:
		return 1.0
	var xp: float = _progress().expertise_xp.get(profession, 0.0)
	var lo := CraftingProgress.xp_for_level(level)
	var hi := CraftingProgress.xp_for_level(level + 1)
	return clampf((xp - lo) / maxf(hi - lo, 1.0), 0.0, 1.0)

func _column(width: float) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	if width > 0.0:
		col.custom_minimum_size = Vector2(width, 0)
	return col

func _heading(text: String) -> Label:
	var label := _label(AetherStyle.spaced(text.to_upper()), 14, AetherStyle.GOLD)
	label.add_theme_font_override("font", AetherStyle.serif())
	return label

func _small(text: String) -> Label:
	var label := _label(text, 13, AetherStyle.TEXT_DIM)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(120, 0)
	return label

func _step(text: String, enabled: bool, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(36, 34)
	b.disabled = not enabled
	b.pressed.connect(on_press)
	return b

func _meter(fraction: float, text: String) -> Control:
	var m := Control.new()
	m.custom_minimum_size = Vector2(220, 22)
	m.draw.connect(func() -> void:
		AetherStyle.bar(m, Rect2(0, 6, m.size.x - 70, 10), fraction, TAN)
		AetherStyle.text(m, AetherStyle.numbers(), Vector2(m.size.x - 62, 17), text, 14, AetherStyle.TEXT))
	return m

func _label(text: String, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	return label
