extends CraftView
class_name BenchView
## A bench station's crafting layout (Gem Bench, Engineering Bench,
## Laboratory): CraftView with the blueprint drawn as a BenchScene and the
## slot tiles placed around it. Subclasses give the scene, slots, score bar,
## colours and words.

var scene: BenchScene

## The station's scene; the empty bench when nothing is known.
func _new_scene() -> BenchScene:
	return BenchScene.new()

func _accent() -> Color:
	return AetherStyle.GOLD

func _main_size() -> Vector2:
	return Vector2(250, 78)

func _blueprint_column() -> Control:
	var col := _column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if plan == null:
		col.add_child(_heading(_word("%s blueprint") % "—"))
		var empty := _new_scene()
		empty.empty_text = "No %s known yet." % _word("Styles").to_lower()
		col.add_child(empty)
		return col
	col.add_child(_heading(_word("%s blueprint") % StyleText.style_name(plan.style.id)))
	var source := MaterialSource.player()
	var need := CraftResolver.needed(plan)
	scene = _new_scene()
	col.add_child(scene)
	for slot in plan.style.material_slots():
		var role: StringName = slot["role"]
		var key: StringName = plan.picks.get(role, &"")
		var tile := _slot_tile(role, StyleText.role_name(role), key, _role_detail(slot, key, need, source), source, need)
		_place(tile)
		scene.colors[role] = MaterialCatalog.color_of(key) if key != &"" else Color(0, 0, 0, 0)
		if role == &"main" or role == &"band" or role == &"body":
			if tile is StationSlot:
				(tile as StationSlot).featured = true
			tile.custom_minimum_size = _main_size()
			tile.size = tile.custom_minimum_size
			scene.main = tile
		else:
			scene.top.append(tile)
	if _damascus_allowed():
		scene.extra.append(_place(_slot_tile(DAMASCUS, "Damascus", plan.damascus, _count_detail(plan.damascus, need, source, 0) if plan.damascus != &"" else "Optional", source, need)))
	if not plan.style.fuel_slot().is_empty():
		scene.colors[&"fuel"] = MaterialCatalog.color_of(plan.fuel) if plan.fuel != &"" else Color(0, 0, 0, 0)
		scene.extra.append(_place(_slot_tile(FUEL, "Fuel", plan.fuel, _count_detail(plan.fuel, need, source, 0) if plan.fuel != &"" else "Optional", source, need)))
	for i in CraftResolver.socket_count(plan.style, plan.level):
		var gem: StringName = plan.gems[i] if i < plan.gems.size() else &""
		scene.sockets.append(_place(_slot_tile(StringName("gem%d" % i), _socket_name(i), gem, _count_detail(gem, need, source, 0) if gem != &"" else "Optional", source, need)))
		scene.socket_colors.append(MaterialCatalog.color_of(gem) if gem != &"" else Color(0, 0, 0, 0))
	var score := CraftResolver.score(plan)
	scene.shine = clampf(score / Constants.RARITY_SCORE_MAX, 0.0, 1.0)
	scene.shine_color = Constants.CRAFTED_RARITY_COLOR.get(RarityScore.tier_for(score), _accent())
	if scene.main is StationSlot:
		(scene.main as StationSlot).glow_color = scene.shine_color
	_add_maker_row(col)
	col.add_child(_picker())
	return col

func _place(tile: Control) -> Control:
	scene.add_child(tile)
	tile.size = tile.custom_minimum_size
	return tile

func craft() -> void:
	super.craft()
	if scene and last_craft.get("ok", false):
		scene.set_ms = maxi(Time.get_ticks_msec(), 1)
		scene.set_ok = not last_craft.get("failed", false)

## Plays the after-craft effect without crafting (the capture tool).
func play_set(ok: bool) -> void:
	if scene:
		scene.set_ms = maxi(Time.get_ticks_msec(), 1)
		scene.set_ok = ok

## A rounded box for buttons in the station's look.
func _box(bg: Color, border: Color, width := 1, radius := 6) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 12.0
	box.content_margin_right = 8.0
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	box.shadow_color = Color(0, 0, 0, 0.4)
	box.shadow_size = 2
	return box

## Style buttons: dark fill, the accent when picked.
func _dress_list(button: Button, bg: Color, rim: Color, radius := 6) -> void:
	var a := _accent()
	button.add_theme_stylebox_override("normal", _box(bg, rim, 1, radius))
	button.add_theme_stylebox_override("hover", _box(bg.lightened(0.06), AetherStyle.GOLD, 1, radius))
	button.add_theme_stylebox_override("pressed", _box(bg.lerp(a, 0.25), a, 1, radius))
	button.add_theme_stylebox_override("hover_pressed", _box(bg.lerp(a, 0.32), a.lightened(0.2), 1, radius))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_pressed_color", a.lerp(Color.WHITE, 0.75))
	button.add_theme_color_override("font_hover_pressed_color", a.lerp(Color.WHITE, 0.8))

## The craft button in the accent, with a leading glyph.
func _dress_go(button: Button, glyph: String, radius := 6) -> void:
	var a := _accent()
	button.text = glyph + "  " + button.text
	button.add_theme_font_override("font", AetherStyle.title())
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_stylebox_override("normal", _box(a.darkened(0.62), a, 2, radius))
	button.add_theme_stylebox_override("hover", _box(a.darkened(0.48), a.lightened(0.3), 2, radius))
	button.add_theme_stylebox_override("pressed", _box(a.darkened(0.3), a.lerp(Color.WHITE, 0.8), 2, radius))
	button.add_theme_stylebox_override("disabled", _box(Color(0.08, 0.075, 0.07, 0.9), AetherStyle.BRONZE_DARK, 1, radius))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", a.lerp(Color.WHITE, 0.8))
	button.add_theme_color_override("font_hover_color", a.lerp(Color.WHITE, 0.9))
