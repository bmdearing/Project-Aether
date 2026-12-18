extends HBoxContainer
class_name ProcessView
## A processing station's screen (Smelter, Tannery, Refinery): recipes on the
## left in the station's look, its drawn scene (a ProcessStage) with the
## inputs and output as ProcessTags, and a batch picker with the station's
## action button, which plays the scene.

signal status(text: String)

const MAX_BATCH := 99

## Per station: accent, tag look, scene, and its words.
const STYLES := {
	&"tannery": {"accent": Color(0.86, 0.6, 0.34), "look": ProcessTag.Look.LEATHER, "list": "Hides to tan", "stage": "On the rack: %s", "go": "Tan", "done": "Tanned %s."},
	&"smelter": {"accent": Color(1.0, 0.52, 0.2), "look": ProcessTag.Look.IRON, "list": "Ores to smelt", "stage": "In the crucible: %s", "go": "Smelt", "done": "Smelted %s."},
	&"refinery": {"accent": Color(0.45, 0.8, 0.68), "look": ProcessTag.Look.BRASS, "list": "Oils to refine", "stage": "In the still: %s", "go": "Refine", "done": "Refined %s."},
}

var station: StringName = &"tannery"
var recipe: StringName = &""
var batch := 1
var _stage: ProcessStage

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

func _style() -> Dictionary:
	return STYLES.get(station, STYLES[&"smelter"])

func _accent() -> Color:
	return _style()["accent"]

func _progress() -> CraftingProgress:
	return GameState.crafting

func _new_stage() -> ProcessStage:
	match station:
		&"tannery": return TanneryRack.new()
		&"refinery": return RefineryStill.new()
	return SmelterFurnace.new()

func rebuild() -> void:
	var play_ms := _stage.play_ms if _stage else 0
	for child in get_children():
		remove_child(child)
		child.queue_free()
	batch = clampi(batch, 1, maxi(_max_batch(), 1))
	add_child(_recipes_column())
	add_child(_stage_column())
	add_child(_batch_column())
	if _stage:
		_stage.play_ms = play_ms

## ---- Recipes -----------------------------------------------------------------

func _recipes_column() -> Control:
	var col := _column(220)
	col.add_child(_heading(_style()["list"]))
	for id in ProcessingRecipes.for_station(station):
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = id == recipe
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var locked: bool = ProcessingRecipes.needs_master(id) and not _progress().has_upgrade(station)
		b.text = StyleText.recipe_name(id) + ("\n  Master's workbench" if locked else "\n  " + _inputs_text(id))
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.clip_text = true
		b.tooltip_text = _inputs_text(id)
		b.custom_minimum_size = Vector2(0, 58)
		b.add_theme_font_size_override("font_size", 15)
		_dress_recipe(b, locked)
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

func _dress_recipe(b: Button, locked: bool) -> void:
	var accent := _accent()
	var bg: Color
	var edge: Color
	match _style()["look"]:
		ProcessTag.Look.IRON:
			bg = Color(0.09, 0.085, 0.08, 0.95)
			edge = AetherStyle.BRONZE_DARK.lightened(0.25)
		ProcessTag.Look.BRASS:
			bg = Color(0.13, 0.105, 0.065, 0.95)
			edge = Color(0.62, 0.48, 0.25)
		_:
			bg = Color(0.2, 0.13, 0.08, 0.95)
			edge = Color(0.45, 0.3, 0.18)
	b.add_theme_stylebox_override("normal", _box(bg if not locked else Color(0.08, 0.075, 0.07, 0.9), edge))
	b.add_theme_stylebox_override("hover", _box(bg.lightened(0.08), AetherStyle.GOLD))
	b.add_theme_stylebox_override("pressed", _box(bg.lerp(accent, 0.22), accent, 2))
	b.add_theme_stylebox_override("hover_pressed", _box(bg.lerp(accent, 0.28), accent.lightened(0.2), 2))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", AetherStyle.TEXT if not locked else AetherStyle.TEXT_DIM)
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.92, 0.8))
	b.add_theme_color_override("font_hover_pressed_color", Color(1.0, 0.94, 0.85))

## A button box in the station's look: a cut leather tag, a square iron
## plate, or a rounded brass label.
func _box(bg: Color, border: Color, width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	match _style()["look"]:
		ProcessTag.Look.IRON:
			box.set_corner_radius_all(1)
			box.border_width_left = width + 2
		ProcessTag.Look.BRASS:
			box.set_corner_radius_all(9)
		_:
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

## ---- Scene and tags -------------------------------------------------------------

func _stage_column() -> Control:
	var col := _column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if recipe == &"":
		return col
	var r: Dictionary = ProcessingRecipes.RECIPES[recipe]
	var source := MaterialSource.player()
	col.add_child(_heading(_style()["stage"] % StyleText.recipe_name(recipe)))
	var picked := ProcessingRecipes.pick_inputs(recipe, source, batch)
	var pouch: int = r.get("pouch", r.get("bag", -1))
	var out: StringName = r["output"][0] if pouch < 0 else &""
	var made_name := (MaterialsPouch.name_of(pouch) if r.has("pouch") else InventoryBag.name_of(pouch)) if pouch >= 0 else ""
	_stage = _new_stage()
	if pouch >= 0:
		_stage.output_color = MaterialsPouch.color_of(pouch)
		_stage.output_text = made_name
	else:
		_stage.output_color = MaterialCatalog.color_of(out)
		_stage.output_text = "+%d %s" % [int(r["output"][1]) * batch, MaterialCatalog.name_of(out)]
	col.add_child(_stage)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for input in r["inputs"]:
		var want: StringName = input[0]
		var key := _picked_key(picked, want)
		var tile := _tag()
		tile.key = key
		tile.heading = _want_name(want) if String(want).begins_with("@") else "Uses"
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
	arrow.add_theme_color_override("font_color", _accent())
	row.add_child(arrow)
	var result := _tag()
	result.key = out
	result.heading = "Makes"
	if pouch >= 0:
		result.title_text = made_name
		result.title_color = MaterialsPouch.color_of(pouch)
		result.detail = "%d slots" % (MaterialsPouch.slots_of(pouch) if r.has("pouch") else InventoryBag.slots_of(pouch))
	else:
		result.detail = "+%d" % (int(r["output"][1]) * batch)
	result.detail_color = AetherStyle.GOLD_BRIGHT
	result.finished = true
	row.add_child(result)
	var by: Array = r.get("byproduct", [])
	if not by.is_empty():
		var extra := _tag()
		extra.key = by[0]
		extra.heading = "Byproduct"
		var has: bool = _progress().has_upgrade(by[2])
		extra.detail = "+%d" % (int(by[1]) * batch) if has else "Needs %s" % StyleText.station_name(by[2])
		extra.detail_color = AetherStyle.GOLD_BRIGHT if has else AetherStyle.TEXT_DIM
		extra.finished = has
		extra.dimmed = not has
		row.add_child(extra)
	col.add_child(row)
	return col

func _tag() -> ProcessTag:
	var tile := ProcessTag.new()
	tile.look = _style()["look"]
	tile.accent = _accent()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return tile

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

## ---- Batch and the action ---------------------------------------------------------

func _max_batch() -> int:
	if recipe == &"":
		return 0
	var source := MaterialSource.player()
	var most := MAX_BATCH
	for input in ProcessingRecipes.RECIPES[recipe]["inputs"]:
		most = mini(most, floori(float(_have(input[0], source)) / maxi(int(input[1]), 1)))
	if ProcessingRecipes.RECIPES[recipe].has("pouch") or ProcessingRecipes.RECIPES[recipe].has("bag"):
		return mini(most, 1)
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
	var accent := _accent()
	var go := Button.new()
	go.text = _style()["go"]
	go.disabled = why != ""
	go.custom_minimum_size = Vector2(0, 54)
	go.add_theme_font_override("font", AetherStyle.title())
	go.add_theme_font_size_override("font_size", 22)
	go.add_theme_stylebox_override("normal", _box(accent.darkened(0.6), accent, 2))
	go.add_theme_stylebox_override("hover", _box(accent.darkened(0.45), accent.lightened(0.3), 2))
	go.add_theme_stylebox_override("pressed", _box(accent.darkened(0.3), Color(1.0, 0.92, 0.8), 2))
	go.add_theme_stylebox_override("disabled", _box(Color(0.08, 0.075, 0.07, 0.9), AetherStyle.BRONZE_DARK))
	go.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	go.add_theme_color_override("font_color", Color(1.0, 0.93, 0.82))
	go.pressed.connect(run)
	col.add_child(go)
	return col

func _set_batch(n: int) -> void:
	batch = n
	rebuild()

## Processes the batch and plays the scene.
func run() -> void:
	var r := ProcessingRecipes.process(recipe, _progress(), MaterialSource.player(), batch)
	var parts: Array[String] = []
	for key in r.get("made", {}):
		parts.append("%d %s" % [r["made"][key], MaterialCatalog.name_of(key)])
	if r["ok"] and r.has("bag"):
		status.emit("Made the %s: right-click it in your inventory to put it in a bag slot." % InventoryBag.name_of(r["bag"]))
	elif r["ok"] and r.has("pouch"):
		status.emit("Stitched the %s: %d slots for materials." % [MaterialsPouch.name_of(r["pouch"]), MaterialsPouch.slots_of(r["pouch"])])
	else:
		status.emit(_style()["done"] % ", ".join(parts) if r["ok"] else r["error"])
	var output := _stage.output_text if _stage else ""
	rebuild()
	if r["ok"]:
		_stage.output_text = output
		_stage.play_ms = maxi(Time.get_ticks_msec(), 1)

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
	m.custom_minimum_size = Vector2(200, 22)
	var accent := _accent()
	m.draw.connect(func() -> void:
		AetherStyle.bar(m, Rect2(0, 6, m.size.x - 70, 10), fraction, accent)
		AetherStyle.text(m, AetherStyle.numbers(), Vector2(m.size.x - 62, 17), text, 14, AetherStyle.TEXT))
	return m

func _label(text: String, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	return label
