extends CraftView
class_name ForgeView
## The Forge's own crafting layout: the blueprint is laid out on a drawn
## anvil (ForgeAnvil) with ingot-mould slots (ForgeSlot), the rarity shown as
## hot metal (ForgeHeat), iron pattern tags for styles and a Strike button
## that throws sparks, or cracks the work on a failure.

const EMBER := Color(1.0, 0.55, 0.2)

const WORDS := {
	"Styles": "Patterns",
	"Style": "Pattern",
	"%s blueprint": "On the anvil: %s",
	"Result": "Quench",
	"Failure chance": "Chance to crack",
	"Craft": "Strike",
}

var _anvil: ForgeAnvil

func _word(text: String) -> String:
	return WORDS.get(text, text)

func staged() -> bool:
	return true

func _new_slot_tile() -> MaterialTile:
	return ForgeSlot.new()

func _new_score_bar() -> RarityBar:
	return ForgeHeat.new()

func _picker_height() -> float:
	return 190.0

func _dress_style_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _tag(Color(0.08, 0.075, 0.068, 0.94), AetherStyle.BRONZE_DARK.lightened(0.2)))
	button.add_theme_stylebox_override("hover", _tag(Color(0.13, 0.11, 0.09, 0.96), AetherStyle.GOLD))
	button.add_theme_stylebox_override("pressed", _tag(Color(0.2, 0.1, 0.05, 0.96), EMBER))
	button.add_theme_stylebox_override("hover_pressed", _tag(Color(0.24, 0.12, 0.06, 0.96), EMBER.lightened(0.2)))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.85, 0.65))
	button.add_theme_color_override("font_hover_pressed_color", Color(1.0, 0.85, 0.65))

func _dress_craft_button(button: Button) -> void:
	button.text = "⚒  " + button.text
	button.add_theme_font_override("font", AetherStyle.title())
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_stylebox_override("normal", _tag(Color(0.3, 0.11, 0.04, 0.97), EMBER, 2))
	button.add_theme_stylebox_override("hover", _tag(Color(0.45, 0.17, 0.05, 0.98), Color(1.0, 0.75, 0.4), 2))
	button.add_theme_stylebox_override("pressed", _tag(Color(0.6, 0.25, 0.07, 0.98), Color(1.0, 0.85, 0.55), 2))
	button.add_theme_stylebox_override("disabled", _tag(Color(0.08, 0.075, 0.07, 0.9), AetherStyle.BRONZE_DARK, 1))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", Color(1.0, 0.88, 0.7))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.85))

func _tag(bg: Color, border: Color, width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.border_width_left = width + 2
	box.set_corner_radius_all(2)
	box.content_margin_left = 12.0
	box.content_margin_right = 8.0
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	box.shadow_color = Color(0, 0, 0, 0.4)
	box.shadow_size = 2
	return box

## ---- Blueprint on the anvil -------------------------------------------------
## The materials stage shows the pattern's own slots; finishing shows fuel,
## additions and sockets. The drawing carries every pick in both.

func _blueprint_column() -> Control:
	var col := _column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if plan == null:
		return col
	col.add_child(_blueprint_heading())
	var finishing := stage == Stage.FINISHING
	if finishing and plan.style.max_grade() > 0:
		col.add_child(_grade_label())
	var source := MaterialSource.player()
	var need := CraftResolver.needed(plan)
	_anvil = ForgeAnvil.new()
	_anvil.outline = StyleOutline.shape_for(plan.style, plan.piece)
	_anvil.lit = StyleOutline.lit_for(plan)
	col.add_child(_anvil)
	for slot in plan.style.material_slots():
		var role: StringName = slot["role"]
		var key: StringName = plan.picks.get(role, &"")
		_anvil.colors[role] = MaterialCatalog.color_of(key) if key != &"" else Color(0, 0, 0, 0)
		if finishing:
			continue
		var tile := _slot_tile(role, StyleText.role_name(role), key, _count_detail(key, need, source, CraftResolver.slot_count(plan, slot)), source, need)
		_place(tile)
		if role == &"main":
			var slot_tile := tile as ForgeSlot
			slot_tile.hot = true
			slot_tile.custom_minimum_size = Vector2(250, 82)
			slot_tile.size = slot_tile.custom_minimum_size
			_anvil.main = tile
		else:
			_anvil.top.append(tile)
			_anvil.top_roles.append(role)
	if finishing and not plan.style.fuel_slot().is_empty():
		_anvil.fuel = _place(_slot_tile(FUEL, "Fuel", plan.fuel, _count_detail(plan.fuel, need, source, 0) if plan.fuel != &"" else "Optional", source, need))
		_anvil.fuel_lit = plan.fuel != &""
	if finishing:
		for tile in _addition_tiles(need, source):
			_anvil.top.append(_place(tile))
	for i in CraftResolver.socket_count(plan.style, plan.level, plan.piece):
		var gem: StringName = plan.gems[i] if i < plan.gems.size() else &""
		if finishing:
			_anvil.top.append(_place(_slot_tile(StringName("gem%d" % i), "Socket %d" % (i + 1), gem, _count_detail(gem, need, source, 0) if gem != &"" else "Optional", source, need)))
		_anvil.socket_colors.append(MaterialCatalog.color_of(gem) if gem != &"" else Color(0, 0, 0, 0))
	var score := CraftResolver.score(plan)
	_anvil.heat = clampf(score / Constants.RARITY_SCORE_MAX, 0.0, 1.0)
	_anvil.heat_color = Constants.CRAFTED_RARITY_COLOR.get(RarityScore.tier_for(score), EMBER)
	if _anvil.main:
		(_anvil.main as ForgeSlot).hot_color = _anvil.heat_color.lerp(EMBER, 0.35)
	return col

func _place(tile: Control) -> Control:
	_anvil.add_child(tile)
	tile.size = tile.custom_minimum_size
	return tile

func craft() -> void:
	super.craft()
	_strike()

func do_fold() -> void:
	super.do_fold()
	_strike()

func _strike() -> void:
	if _anvil and last_craft.get("ok", false):
		_anvil.strike_ms = maxi(Time.get_ticks_msec(), 1)
		_anvil.strike_ok = not last_craft.get("failed", false)

## ---- Damascus on the anvil ----------------------------------------------------
## The first metal on the face, the second on the left with the folds above
## it, fuel in the hearth, pairs over the face.

func _fold_blueprint_column() -> Control:
	var col := _column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_heading(_word("%s blueprint") % "Damascus"))
	_anvil = ForgeAnvil.new()
	col.add_child(_anvil)
	var tiles := _fold_tiles()
	var first := tiles[0] as ForgeSlot
	first.hot = true
	first.custom_minimum_size = Vector2(250, 82)
	_anvil.main = _place(first)
	_anvil.damascus = _place(tiles[1])
	_anvil.fuel = _place(tiles[2])
	_anvil.fuel_lit = fold.fuel != &""
	var folds := _folds_stepper()
	_anvil.add_child(folds)
	folds.size = folds.get_combined_minimum_size()
	_anvil.folds = folds
	var pairs := _pairs_stepper()
	pairs.custom_minimum_size = pairs.get_combined_minimum_size()
	_anvil.top.append(_place(pairs))
	if fold.first != &"" and fold.second != &"":
		var value := MaterialCatalog.value_of(Damascus.output(fold))
		_anvil.heat = clampf(value / Constants.RARITY_SCORE_MAX, 0.0, 1.0)
		_anvil.heat_color = Constants.CRAFTED_RARITY_COLOR.get(RarityScore.tier_for(value), EMBER)
		first.hot_color = _anvil.heat_color.lerp(EMBER, 0.35)
	return col
