extends CraftView
class_name LoomView
## The Loom's own crafting layout: the blueprint is a drawn loom (LoomFrame)
## whose garment takes the picked materials' colours, spool slots (LoomSlot),
## the rarity as a woven band (LoomBand), fabric-label styles and a Weave
## button that throws the shuttle, or snaps warp threads on a failure.

const INDIGO := Color(0.48, 0.56, 0.95)

const WORDS := {
	"Styles": "Drafts",
	"%s blueprint": "On the loom: %s",
	"Result": "Off the loom",
	"Failure chance": "Chance to snag",
	"Craft": "Weave",
}

var _frame: LoomFrame

func _word(text: String) -> String:
	return WORDS.get(text, text)

func _new_slot_tile() -> MaterialTile:
	return LoomSlot.new()

func _new_score_bar() -> RarityBar:
	return LoomBand.new()

func _picker_height() -> float:
	return 190.0

func _dress_style_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _label_box(Color(0.1, 0.09, 0.075, 0.94), Color(0.42, 0.36, 0.27)))
	button.add_theme_stylebox_override("hover", _label_box(Color(0.15, 0.13, 0.1, 0.96), AetherStyle.GOLD))
	button.add_theme_stylebox_override("pressed", _label_box(Color(0.1, 0.11, 0.2, 0.96), INDIGO))
	button.add_theme_stylebox_override("hover_pressed", _label_box(Color(0.13, 0.14, 0.26, 0.96), INDIGO.lightened(0.2)))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_pressed_color", Color(0.85, 0.88, 1.0))
	button.add_theme_color_override("font_hover_pressed_color", Color(0.9, 0.92, 1.0))

func _dress_craft_button(button: Button) -> void:
	button.add_theme_font_override("font", AetherStyle.title())
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_stylebox_override("normal", _label_box(Color(0.12, 0.14, 0.32, 0.97), INDIGO, 2))
	button.add_theme_stylebox_override("hover", _label_box(Color(0.17, 0.2, 0.44, 0.98), INDIGO.lightened(0.3), 2))
	button.add_theme_stylebox_override("pressed", _label_box(Color(0.24, 0.28, 0.56, 0.98), Color(0.85, 0.88, 1.0), 2))
	button.add_theme_stylebox_override("disabled", _label_box(Color(0.08, 0.075, 0.07, 0.9), AetherStyle.BRONZE_DARK, 1))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", Color(0.88, 0.9, 1.0))
	button.add_theme_color_override("font_hover_color", Color(0.95, 0.96, 1.0))

## A sewn-in cloth label: soft corners and a thick hem on the left.
func _label_box(bg: Color, border: Color, width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.border_width_left = width + 4
	box.set_corner_radius_all(5)
	box.content_margin_left = 14.0
	box.content_margin_right = 8.0
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 2
	return box

## ---- Blueprint on the loom --------------------------------------------------

func _blueprint_column() -> Control:
	var col := _column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if plan == null:
		return col
	col.add_child(_blueprint_heading())
	var source := MaterialSource.player()
	var need := CraftResolver.needed(plan)
	_frame = LoomFrame.new()
	_frame.outline = StyleOutline.shape_for(plan.style, plan.piece)
	_frame.lit = StyleOutline.lit_for(plan)
	col.add_child(_frame)
	for slot in plan.style.material_slots():
		var role: StringName = slot["role"]
		var key: StringName = plan.picks.get(role, &"")
		var tile := _slot_tile(role, StyleText.role_name(role), key, _count_detail(key, need, source, CraftResolver.slot_count(plan, slot)), source, need)
		_place(tile)
		_frame.colors[role] = MaterialCatalog.color_of(key) if key != &"" else Color(0, 0, 0, 0)
		if role == &"main":
			var main_tile := tile as LoomSlot
			main_tile.featured = true
			main_tile.custom_minimum_size = Vector2(250, 82)
			main_tile.size = main_tile.custom_minimum_size
			_frame.main = tile
		else:
			_frame.top.append(tile)
			_frame.top_roles.append(role)
	if not plan.style.fuel_slot().is_empty():
		_frame.fuel = _place(_slot_tile(FUEL, "Fuel", plan.fuel, _count_detail(plan.fuel, need, source, 0) if plan.fuel != &"" else "Optional", source, need))
		(_frame.fuel as LoomSlot).mark = LoomSlot.Mark.PLAIN
		_frame.fuel_lit = plan.fuel != &""
	for tile in _addition_tiles(need, source):
		_frame.extra.append(_place(tile))
	for i in CraftResolver.socket_count(plan.style, plan.level, plan.piece):
		var gem: StringName = plan.gems[i] if i < plan.gems.size() else &""
		var bead := _slot_tile(StringName("gem%d" % i), "Socket %d" % (i + 1), gem, _count_detail(gem, need, source, 0) if gem != &"" else "Optional", source, need) as LoomSlot
		bead.mark = LoomSlot.Mark.BEAD
		_frame.sockets.append(_place(bead))
		_frame.socket_colors.append(MaterialCatalog.color_of(gem) if gem != &"" else Color(0, 0, 0, 0))
	var score := CraftResolver.score(plan)
	_frame.sheen = clampf(score / Constants.RARITY_SCORE_MAX, 0.0, 1.0)
	_frame.sheen_color = Constants.CRAFTED_RARITY_COLOR.get(RarityScore.tier_for(score), INDIGO)
	if _frame.main:
		(_frame.main as LoomSlot).glow_color = _frame.sheen_color
	col.add_child(_picker())
	return col

func _place(tile: Control) -> Control:
	_frame.add_child(tile)
	tile.size = tile.custom_minimum_size
	return tile

func craft() -> void:
	super.craft()
	if _frame and last_craft.get("ok", false):
		_frame.weave_ms = maxi(Time.get_ticks_msec(), 1)
		_frame.weave_ok = not last_craft.get("failed", false)
