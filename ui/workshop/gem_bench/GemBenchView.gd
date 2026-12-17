extends CraftView
class_name GemBenchView
## The Gem Bench's own crafting layout: a ring held upright in a jeweller's
## clamp (GemBenchMount) drawn in the picked materials (main = the band,
## secondary = the stone, trim = an inlay), velvet-tray slots (GemBenchSlot),
## the rarity as a row of cut gems (GemBenchGems), and a Set button that
## closes the claws with a sparkle, or fractures the stone on a failure.

const AMETHYST := Color(0.72, 0.52, 1.0)

const WORDS := {
	"Styles": "Designs",
	"%s blueprint": "On the bench: %s",
	"Result": "Finished piece",
	"Failure chance": "Chance to fracture",
	"Craft": "Set",
}

var _mount: GemBenchMount

func _word(text: String) -> String:
	return WORDS.get(text, text)

func _new_slot_tile() -> MaterialTile:
	return GemBenchSlot.new()

func _new_score_bar() -> RarityBar:
	return GemBenchGems.new()

func _picker_height() -> float:
	return 190.0

func _dress_style_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _velvet(Color(0.1, 0.07, 0.13, 0.94), AetherStyle.BRONZE_DARK.lightened(0.3)))
	button.add_theme_stylebox_override("hover", _velvet(Color(0.15, 0.1, 0.19, 0.96), AetherStyle.GOLD))
	button.add_theme_stylebox_override("pressed", _velvet(Color(0.2, 0.12, 0.3, 0.96), AMETHYST))
	button.add_theme_stylebox_override("hover_pressed", _velvet(Color(0.24, 0.15, 0.35, 0.96), AMETHYST.lightened(0.2)))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_pressed_color", Color(0.93, 0.88, 1.0))
	button.add_theme_color_override("font_hover_pressed_color", Color(0.95, 0.9, 1.0))

func _dress_craft_button(button: Button) -> void:
	button.text = "◆  " + button.text
	button.add_theme_font_override("font", AetherStyle.title())
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_stylebox_override("normal", _velvet(Color(0.24, 0.12, 0.36, 0.97), AMETHYST, 2))
	button.add_theme_stylebox_override("hover", _velvet(Color(0.33, 0.18, 0.48, 0.98), AMETHYST.lightened(0.3), 2))
	button.add_theme_stylebox_override("pressed", _velvet(Color(0.42, 0.25, 0.6, 0.98), Color(0.95, 0.9, 1.0), 2))
	button.add_theme_stylebox_override("disabled", _velvet(Color(0.08, 0.075, 0.07, 0.9), AetherStyle.BRONZE_DARK, 1))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", Color(0.93, 0.88, 1.0))
	button.add_theme_color_override("font_hover_color", Color(0.97, 0.94, 1.0))

## A velvet-lined box with a fine gold rim.
func _velvet(bg: Color, border: Color, width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(6)
	box.content_margin_left = 12.0
	box.content_margin_right = 8.0
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	box.shadow_color = Color(0, 0, 0, 0.4)
	box.shadow_size = 2
	return box

## ---- Blueprint on the bench ---------------------------------------------------

func _blueprint_column() -> Control:
	var col := _column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if plan == null:
		# No designs known yet: the bench waits with an empty clamp.
		col.add_child(_heading("On the bench"))
		var empty := GemBenchMount.new()
		empty.empty_text = "No jewellery designs known yet."
		col.add_child(empty)
		return col
	col.add_child(_heading(_word("%s blueprint") % StyleText.style_name(plan.style.id)))
	var source := MaterialSource.player()
	var need := CraftResolver.needed(plan)
	_mount = GemBenchMount.new()
	col.add_child(_mount)
	for slot in plan.style.material_slots():
		var role: StringName = slot["role"]
		var key: StringName = plan.picks.get(role, &"")
		var tile := _slot_tile(role, StyleText.role_name(role), key, _count_detail(key, need, source, StyleDef.count_for(slot, plan.level)), source, need)
		_place(tile)
		_mount.colors[role] = MaterialCatalog.color_of(key) if key != &"" else Color(0, 0, 0, 0)
		if role == &"main":
			var main_tile := tile as GemBenchSlot
			main_tile.featured = true
			main_tile.custom_minimum_size = Vector2(250, 78)
			main_tile.size = main_tile.custom_minimum_size
			_mount.main = tile
		else:
			_mount.top.append(tile)
	if _damascus_allowed():
		_mount.extra.append(_place(_slot_tile(DAMASCUS, "Damascus", plan.damascus, _count_detail(plan.damascus, need, source, 0) if plan.damascus != &"" else "Optional", source, need)))
	if not plan.style.fuel_slot().is_empty():
		_mount.extra.append(_place(_slot_tile(FUEL, "Fuel", plan.fuel, _count_detail(plan.fuel, need, source, 0) if plan.fuel != &"" else "Optional", source, need)))
	for i in CraftResolver.socket_count(plan.style, plan.level):
		var gem: StringName = plan.gems[i] if i < plan.gems.size() else &""
		_mount.sockets.append(_place(_slot_tile(StringName("gem%d" % i), "Socket %d" % (i + 1), gem, _count_detail(gem, need, source, 0) if gem != &"" else "Optional", source, need)))
		_mount.socket_colors.append(MaterialCatalog.color_of(gem) if gem != &"" else Color(0, 0, 0, 0))
	var score := CraftResolver.score(plan)
	_mount.shine = clampf(score / Constants.RARITY_SCORE_MAX, 0.0, 1.0)
	_mount.shine_color = Constants.CRAFTED_RARITY_COLOR.get(RarityScore.tier_for(score), AMETHYST)
	if _mount.main:
		(_mount.main as GemBenchSlot).glow_color = _mount.shine_color
	col.add_child(_picker())
	return col

func _place(tile: Control) -> Control:
	_mount.add_child(tile)
	tile.size = tile.custom_minimum_size
	return tile

func craft() -> void:
	super.craft()
	if _mount and last_craft.get("ok", false):
		_mount.set_ms = maxi(Time.get_ticks_msec(), 1)
		_mount.set_ok = not last_craft.get("failed", false)
