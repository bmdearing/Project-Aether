extends HBoxContainer
class_name CraftView
## The gear stations' crafting view (overhaul Phase G), in three columns:
##   Styles    - known styles at this station, item level, expertise.
##   Blueprint - one MaterialTile per slot (fuel and gem sockets included);
##               clicking one opens the picker below it.
##   Result    - a live preview of the item's card, the rarity ladder, the
##               failure chance, what a failure costs, and Craft.
## A staged() station splits this into pages the player moves between freely:
##   Pattern   - StyleCards, the piece, item level and expertise.
##   Materials - the drawing with the style's own slots, the picker, the result.
##   Finishing - the same with fuel, additions and gems; all optional.
## Rules live in CraftResolver; this only shows and edits a CraftPlan.
## The Forge also lists the Damascus fold recipe above its styles (two
## metals, fuel, folds and pairs -> billets, see Damascus).

signal status(text: String)

const FUEL := &"fuel"
const FOLD_FIRST := &"fold_first"
const FOLD_SECOND := &"fold_second"
const FOLD_FUEL := &"fold_fuel"

var station: StringName = &"forge"
var plan: CraftPlan
## Showing the Damascus fold recipe instead of a style.
var folding := false
var fold := Damascus.Fold.new()
## The slot the picker is choosing for: a role, FUEL, "gem<i>" or a FOLD_ slot.
var active_slot: StringName = &""

## The view for a station: each craft station has its own layout.
static func for_station(p_station: StringName) -> CraftView:
	if p_station == &"forge":
		return ForgeView.new(p_station)
	if p_station == &"loom":
		return LoomView.new(p_station)
	if p_station == &"tannery":
		return TanneryView.new(p_station)
	if p_station == &"gem_bench":
		return GemBenchView.new(p_station)
	if p_station == &"engineering_bench":
		return EngineeringView.new(p_station)
	if p_station == &"laboratory":
		return LaboratoryView.new(p_station)
	return CraftView.new(p_station)

func _init(p_station: StringName = &"forge") -> void:
	station = p_station
	add_theme_constant_override("separation", 22)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

func _ready() -> void:
	if staged():
		_restore_plan()
	rebuild()

## ---- Stages -----------------------------------------------------------------

enum Stage { PATTERN, MATERIALS, FINISHING }

var stage := Stage.PATTERN

## Whether this station shows its view in stages.
func staged() -> bool:
	return false

func go_to(to: Stage) -> void:
	stage = Stage.MATERIALS if folding and to == Stage.FINISHING else to
	if folding:
		active_slot = _next_fold_slot(FOLD_FIRST)
	elif plan != null and stage != Stage.PATTERN:
		var ids := _stage_slots()
		active_slot = ids[0] if not ids.is_empty() else &""
		for id in ids:
			if _current(id) == &"":
				active_slot = id
				break
	rebuild()

## The slots the current stage shows.
func _stage_slots() -> Array[StringName]:
	var ids: Array[StringName] = []
	if stage == Stage.MATERIALS:
		for slot in plan.style.material_slots():
			ids.append(slot["role"])
	elif stage == Stage.FINISHING:
		if not plan.style.fuel_slot().is_empty():
			ids.append(FUEL)
		if CraftResolver.working_grade(plan, _progress()) > 0:
			for slot in plan.style.addition_slots():
				ids.append(slot["role"])
		for i in CraftResolver.socket_count(plan.style, plan.level, plan.piece):
			ids.append(StringName("gem%d" % i))
	return ids

func _top_level(style: StyleDef) -> int:
	return maxi(GameState.player_level, style.min_level)

## Reopens on the last plan made here, at the materials.
func _restore_plan() -> void:
	var last: Dictionary = _progress().last_plans.get(station, {})
	if last.is_empty():
		return
	plan = last["plan"]
	var top := _top_level(plan.style)
	plan.level = top if last["top"] else mini(plan.level, top)
	_trim_additions()
	if not plan.picks.is_empty():
		stage = Stage.MATERIALS
		active_slot = _stage_slots()[0]

func _build_stages(styles: Array[StyleDef]) -> void:
	if plan != null:
		_progress().last_plans[station] = {"plan": plan, "top": plan.level >= _top_level(plan.style)}
	var root := _column(0)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 14)
	add_child(root)
	root.add_child(_stage_bar())
	var page := HBoxContainer.new()
	page.add_theme_constant_override("separation", 22)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(page)
	if stage == Stage.PATTERN or (plan == null and not folding):
		page.add_child(_pattern_page(styles))
		page.add_child(_setup_column())
		return
	page.add_child(_fold_blueprint_column() if folding else _blueprint_column())
	var picker := _picker()
	picker.custom_minimum_size.x = 494
	page.add_child(picker)
	page.add_child(_fold_result_column() if folding else _result_column())

func _stage_bar() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var notes: Array[String] = ["Choose what to make", "", ""]
	if folding:
		var picked := [fold.first, fold.second, fold.fuel].filter(func(k: StringName) -> bool: return k != &"").size()
		notes = ["Fold Damascus", "%d of 3 chosen" % picked, "Nothing to add"]
	elif plan != null:
		var chosen := 0
		var slots := plan.style.material_slots()
		for slot in slots:
			chosen += 1 if plan.picks.get(slot["role"], &"") != &"" else 0
		var extras := CraftResolver.additions_used(plan) + plan.gems.size() + (1 if plan.fuel != &"" else 0)
		notes = [_plan_name(), "%d of %d chosen" % [chosen, slots.size()], "%d added" % extras if extras > 0 else "Optional"]
	var names: Array[String] = [_word("Style"), "Materials", "Finishing"]
	for i in names.size():
		var b := Button.new()
		b.text = "%d   %s\n%s" % [i + 1, names[i], notes[i]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_pressed = stage == i
		b.disabled = (i > 0 and plan == null and not folding) or (i == Stage.FINISHING and folding)
		b.custom_minimum_size = Vector2(0, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_dress_style_button(b)
		b.pressed.connect(go_to.bind(i))
		row.add_child(b)
	return row

## "Plate · Body", or just the style's name.
func _plan_name() -> String:
	var text := StyleText.style_name(plan.style.id)
	return text if plan.style.pieces.is_empty() else "%s  ·  %s" % [text, StyleText.piece_name(plan.piece)]

func _pattern_page(styles: Array[StyleDef]) -> Control:
	var col := _column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if styles.is_empty():
		col.add_child(_no_styles_label())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	var groups := group_styles(styles)
	for category in groups:
		for def: StyleDef in groups[category]:
			var card := StyleCard.new()
			card.shape = StyleOutline.shape_for(def)
			card.caption = StyleText.category_name(category)
			card.title = StyleText.style_name(def.id)
			card.detail = _makes_text(def)
			card.button_pressed = plan != null and plan.style == def and not folding
			_dress_style_button(card)
			card.pressed.connect(_choose_card.bind(def))
			grid.add_child(card)
	if offers_fold():
		var card := StyleCard.new()
		card.caption = "Billets"
		card.title = "Fold Damascus"
		card.detail = "Two metals into billets"
		card.button_pressed = folding
		_dress_style_button(card)
		card.pressed.connect(func() -> void:
			if folding:
				go_to(Stage.MATERIALS)
			else:
				select_fold())
		grid.add_child(card)
	return col

## Clicking the chosen card again moves on to the materials.
func _choose_card(def: StyleDef) -> void:
	if plan == null or plan.style != def:
		select_style(def)
	elif folding:
		folding = false
		rebuild()
	else:
		go_to(Stage.MATERIALS)

## The pattern page's right side: piece, item level, expertise, and on to the materials.
func _setup_column() -> Control:
	var col := _column(350)
	if folding:
		col.add_child(_heading("Damascus"))
		col.add_child(_small("Fold two different metals or alloys into billets for the main slot of any pattern. Folding never fails."))
	elif plan != null:
		col.add_child(_heading(StyleText.style_name(plan.style.id)))
		if not plan.style.pieces.is_empty():
			var pieces := HBoxContainer.new()
			pieces.add_theme_constant_override("separation", 6)
			for b in _piece_buttons():
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				pieces.add_child(b)
			col.add_child(pieces)
		_add_maker_row(col)
		_add_level_and_expertise(col)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	if plan != null or folding:
		var next := Button.new()
		next.text = "Choose materials"
		next.custom_minimum_size = Vector2(350, 46)
		_dress_style_button(next)
		next.add_theme_font_size_override("font_size", 20)
		next.pressed.connect(go_to.bind(Stage.MATERIALS))
		col.add_child(next)
	return col

func _no_styles_label() -> Label:
	var none := _label("You know no styles for this station yet. Style recipes drop from monsters: right-click one in your inventory to learn it.", 14, AetherStyle.TEXT_DIM)
	none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return none

func _progress() -> CraftingProgress:
	return GameState.crafting

## Styles shown as if known, for previewing ones not in StyleCatalog yet
## (the capture tool's stand-in jewellery).
var preview_styles: Array[StyleDef] = []

func known_styles() -> Array[StyleDef]:
	var result: Array[StyleDef] = preview_styles.duplicate()
	for def in StyleCatalog.for_station(station):
		if _progress().knows(def.id):
			result.append(def)
	return result

func select_style(def: StyleDef) -> void:
	folding = false
	var piece := plan.piece if plan != null else -1
	plan = CraftPlan.make(def, maxi(GameState.player_level, def.min_level))
	if not def.pieces.is_empty():
		plan.piece = piece if def.pieces.has(piece) else int(Constants.EquipmentSlot.BODY_ARMOUR)
	active_slot = (def.material_slots()[0]["role"] as StringName) if not def.material_slots().is_empty() else &""
	rebuild()

## The Forge's Damascus recipe.
func offers_fold() -> bool:
	return station == &"forge"

func select_fold() -> void:
	folding = true
	active_slot = _next_fold_slot(FOLD_FIRST)
	rebuild()

func rebuild() -> void:
	Pairings.scan(_progress(), MaterialSource.player())
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var styles := known_styles()
	if plan != null and not styles.has(plan.style):
		plan = null
	if plan == null and not styles.is_empty() and not folding:
		select_style(styles[0])
		return
	if staged():
		_build_stages(styles)
		return
	add_child(_styles_column(styles))
	if folding:
		add_child(_fold_blueprint_column())
		add_child(_fold_result_column())
		return
	add_child(_blueprint_column())
	add_child(_result_column())

## ---- Styles column ----------------------------------------------------------

func _styles_column(styles: Array[StyleDef]) -> Control:
	var col := _column(250)
	col.add_child(_heading(_word("Styles")))
	if styles.is_empty():
		col.add_child(_no_styles_label())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(250, 430)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if offers_fold():
		var fold_button := Button.new()
		fold_button.text = "Fold Damascus\nTwo metals into billets"
		fold_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		fold_button.toggle_mode = true
		fold_button.button_pressed = folding
		fold_button.custom_minimum_size = Vector2(236, 52)
		fold_button.pressed.connect(select_fold)
		_dress_style_button(fold_button)
		list.add_child(fold_button)
	var groups := group_styles(styles)
	for category in groups:
		var members: Array = groups[category]
		var open := is_expanded(category)
		var header := Button.new()
		header.text = "%s  %s  (%d)" % ["▾" if open else "▸", StyleText.category_name(category), members.size()]
		header.alignment = HORIZONTAL_ALIGNMENT_LEFT
		header.flat = true
		header.add_theme_color_override("font_color", AetherStyle.GOLD)
		header.add_theme_font_size_override("font_size", 16)
		header.pressed.connect(func() -> void:
			expanded[category] = not open
			rebuild())
		list.add_child(header)
		if not open:
			continue
		for def: StyleDef in members:
			var button := Button.new()
			button.text = "%s\n%s" % [StyleText.style_name(def.id), _makes_text(def)]
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.toggle_mode = true
			button.button_pressed = plan != null and plan.style == def and not folding
			button.custom_minimum_size = Vector2(236, 52)
			button.pressed.connect(func() -> void: select_style(def))
			var sigil := ProfessionSigil.new(def.profession, 38.0)
			sigil.position = Vector2(190, 7)
			sigil.size = sigil.custom_minimum_size
			button.add_child(sigil)
			_dress_style_button(button)
			list.add_child(button)
	if plan != null and not folding:
		_add_level_and_expertise(col)
	return col

func _add_level_and_expertise(col: Control) -> void:
	col.add_child(_spacer(10))
	col.add_child(_heading("Item level"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var top := _top_level(plan.style)
	row.add_child(_step_button("−", plan.level > plan.style.min_level, func() -> void: _set_level(plan.level - 1)))
	var value := _label(str(plan.level), 22, AetherStyle.GOLD_BRIGHT)
	value.add_theme_font_override("font", AetherStyle.numbers())
	value.custom_minimum_size = Vector2(56, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(value)
	row.add_child(_step_button("+", plan.level < top, func() -> void: _set_level(plan.level + 1)))
	col.add_child(row)
	col.add_child(_small("Up to your level (%d). Higher levels need more main ingots and use a better base." % top))
	col.add_child(_spacer(10))
	var profession := plan.style.profession
	var level := _progress().expertise(profession)
	var expertise_row := HBoxContainer.new()
	expertise_row.add_theme_constant_override("separation", 8)
	expertise_row.add_child(ProfessionSigil.new(profession, 30.0))
	var expertise_heading := _heading("%s expertise" % StyleText.profession_name(profession))
	expertise_heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	expertise_row.add_child(expertise_heading)
	col.add_child(expertise_row)
	col.add_child(_meter(_expertise_fraction(profession, level), "%d / %d" % [level, Constants.EXPERTISE_MAX_LEVEL]))
	col.add_child(_small("Lowers the failure chance. Each tier asks for a level; short levels add failure."))

## Category -> open; a category opens by default when it holds the
## selected style.
var expanded := {}

func is_expanded(category: StringName) -> bool:
	if expanded.has(category):
		return expanded[category]
	return plan != null and plan.style.category == category

## Styles by category, in StyleText.categories order (unknown ones last).
static func group_styles(styles: Array[StyleDef]) -> Dictionary:
	var order: Array = StyleText.get_instance().categories.keys()
	var sorted := styles.duplicate()
	sorted.sort_custom(func(a: StyleDef, b: StyleDef) -> bool:
		var ia := order.find(String(a.category))
		var ib := order.find(String(b.category))
		ia = ia if ia >= 0 else order.size()
		ib = ib if ib >= 0 else order.size()
		return ia < ib if ia != ib else StyleText.style_name(a.id) < StyleText.style_name(b.id))
	var groups := {}
	for def: StyleDef in sorted:
		if not groups.has(def.category):
			groups[def.category] = []
		(groups[def.category] as Array).append(def)
	return groups

func _set_level(level: int) -> void:
	plan.level = level
	_trim_additions()
	rebuild()

func _expertise_fraction(profession: StringName, level: int) -> float:
	if level >= Constants.EXPERTISE_MAX_LEVEL:
		return 1.0
	var xp: float = _progress().expertise_xp.get(profession, 0.0)
	var lo := CraftingProgress.xp_for_level(level)
	var hi := CraftingProgress.xp_for_level(level + 1)
	return clampf((xp - lo) / maxf(hi - lo, 1.0), 0.0, 1.0)

## ---- Blueprint column -------------------------------------------------------

func _blueprint_column() -> Control:
	var col := _column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if plan == null:
		return col
	col.add_child(_blueprint_heading())
	var source := MaterialSource.player()
	var need := CraftResolver.needed(plan)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	for slot in plan.style.material_slots():
		var role: StringName = slot["role"]
		var key: StringName = plan.picks.get(role, &"")
		grid.add_child(_slot_tile(role, StyleText.role_name(role), key, _role_detail(slot, key, need, source), source, need))
	if not plan.style.fuel_slot().is_empty():
		grid.add_child(_slot_tile(FUEL, "Fuel", plan.fuel, _count_detail(plan.fuel, need, source, 0) if plan.fuel != &"" else "Optional", source, need))
	for tile in _addition_tiles(need, source):
		grid.add_child(tile)
	for i in CraftResolver.socket_count(plan.style, plan.level, plan.piece):
		var gem: StringName = plan.gems[i] if i < plan.gems.size() else &""
		grid.add_child(_slot_tile(StringName("gem%d" % i), _socket_name(i), gem, _count_detail(gem, need, source, 0) if gem != &"" else "Optional", source, need))
	_add_maker_row(col)
	col.add_child(_spacer(6))
	col.add_child(_picker())
	return col

## A style's second line in the list: an armour family's defences, else the
## base it makes at this level.
func _makes_text(def: StyleDef) -> String:
	var base := ItemRoller.base_for_line(def.item_kind, plan.level if plan else 1)
	if not def.pieces.is_empty() and base is Armor:
		return StyleText.defence_text(base as Armor)
	if def.weapon_group != &"":
		return "%s moveset" % MovesetCatalog.NAMES.get(def.moveset, "")
	return base.display_name if base else ""

## "On the anvil: Plate", with an armour family's piece buttons on the right.
func _blueprint_heading() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var title := _heading(_word("%s blueprint") % (_plan_name() if staged() else StyleText.style_name(plan.style.id)))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	if staged():
		return row
	if plan.style.max_grade() > 0:
		row.add_child(_grade_label())
	for b in _piece_buttons():
		row.add_child(b)
	return row

## A button per piece an armour family makes.
func _piece_buttons() -> Array[Button]:
	var result: Array[Button] = []
	for piece: int in plan.style.pieces:
		var b := Button.new()
		b.text = StyleText.piece_name(piece)
		b.toggle_mode = true
		b.button_pressed = plan.piece == piece
		var base := ItemRoller.base_for_line(plan.style.line_for(piece), plan.level)
		b.tooltip_text = "Makes %s. The materials give %d%% of a body armour's stats." % [base.display_name if base else "nothing yet", roundi(float(CraftResolver.PIECE_SHARE.get(piece, 1.0)) * 100.0)]
		b.add_theme_font_size_override("font_size", 14)
		_dress_style_button(b)
		b.pressed.connect(func() -> void: select_piece(piece))
		result.append(b)
	return result

## The style's grade and how many additions this craft can take.
func _grade_label() -> Label:
	var grade := _progress().grade(plan.style.id)
	var working := CraftResolver.working_grade(plan, _progress())
	var text := "%s grade" % StyleText.grade_name(grade)
	if working > 0:
		text += "  ·  %d of %d addition%s" % [CraftResolver.additions_used(plan), working, "" if working == 1 else "s"]
	elif grade > 0:
		text += "  ·  additions from level %d" % Constants.STYLE_GRADE_LEVELS[1]
	var label := _label(text, 14, AetherStyle.GOLD if working > 0 else AetherStyle.TEXT_DIM)
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	var lines: Array[String] = ["Learning a style's recipe again raises its grade."]
	for g in range(1, plan.style.max_grade() + 1):
		lines.append("%s: %s." % [StyleText.grade_name(g), StyleText.grade_text(g)])
	lines.append("Each addition adds %d%% failure chance and doesn't change the rarity." % roundi(Constants.STYLE_ADDITION_FAILURE * 100.0))
	label.tooltip_text = "\n".join(lines)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return label

## One tile per addition the style offers; none until its grade allows one.
func _addition_tiles(need: Dictionary, source: MaterialSource) -> Array[MaterialTile]:
	var result: Array[MaterialTile] = []
	if CraftResolver.working_grade(plan, _progress()) <= 0:
		return result
	for slot in plan.style.addition_slots():
		var role: StringName = slot["role"]
		var key: StringName = plan.picks.get(role, &"")
		result.append(_slot_tile(role, StyleText.role_name(role), key, _role_detail(slot, key, need, source), source, need))
	return result

## Empties additions past what the craft can take, sparing the slot in keep.
func _trim_additions(keep: StringName = &"") -> void:
	var limit := CraftResolver.working_grade(plan, _progress())
	for role in plan.style.additions:
		if role != keep and CraftResolver.additions_used(plan) > limit:
			plan.picks.erase(role)
	if limit <= 0 and plan.style.additions.has(active_slot):
		active_slot = _next_empty_slot()

## Switches an armour family's piece, keeping the picked materials; gems past
## the new piece's sockets are dropped.
func select_piece(piece: int) -> void:
	plan.piece = piece
	plan.gems = plan.gems.slice(0, CraftResolver.socket_count(plan.style, plan.level, piece))
	if String(active_slot).begins_with("gem"):
		active_slot = _next_empty_slot()
	rebuild()

## Gun styles: one button per gunmaker and the chosen maker's lean and trait.
func _add_maker_row(col: Control) -> void:
	if plan == null or not GunParts.is_gun(plan.style):
		return
	if not GunParts.MAKERS.has(plan.maker):
		plan.maker = GunParts.MAKER_ORDER[0]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(_label(_word("Gunmaker"), 15, AetherStyle.GOLD))
	for id in GunParts.MAKER_ORDER:
		var b := Button.new()
		b.text = GunParts.MAKERS[id]["short"]
		b.toggle_mode = true
		b.button_pressed = plan.maker == id
		b.tooltip_text = "%s\n%s" % [GunParts.maker_name(id), GunParts.maker_text(id)]
		b.add_theme_font_size_override("font_size", 14)
		_dress_style_button(b)
		b.pressed.connect(func() -> void:
			plan.maker = id
			rebuild())
		row.add_child(b)
	col.add_child(row)
	var about := _small("%s — %s" % [GunParts.maker_name(plan.maker), GunParts.maker_text(plan.maker)])
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(about)

func _role_detail(slot: Dictionary, key: StringName, need: Dictionary, source: MaterialSource) -> String:
	if key == &"" and bool(slot.get("optional", false)):
		return "Optional"
	return _count_detail(key, need, source, CraftResolver.slot_count(plan, slot))

## Jewellery calls its gem socket the Enhancement.
func _socket_name(i: int) -> String:
	return "Enhancement" if plan.style.is_jewellery() else "Socket %d" % (i + 1)

func _count_detail(key: StringName, need: Dictionary, source: MaterialSource, fallback: int) -> String:
	var want: int = need.get(key, fallback)
	return "%d / %d" % [source.count(key), want] if key != &"" else "Needs %d" % want

func _slot_tile(id: StringName, heading: String, key: StringName, detail: String, source: MaterialSource, need: Dictionary) -> MaterialTile:
	var tile := _new_slot_tile()
	tile.key = key
	tile.heading = heading
	tile.detail = detail
	tile.selected = active_slot == id
	if key != &"" and source.count(key) < int(need.get(key, 0)):
		tile.detail_color = AetherStyle.DANGER
	tile.chosen.connect(func() -> void:
		active_slot = id
		rebuild())
	return tile

## The materials that fit the active slot, from the inventory and stash.
func _picker() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if active_slot == &"":
		return col
	col.add_child(_heading("Choose: %s" % _slot_name(active_slot)))
	var source := MaterialSource.player()
	var keys := source.material_keys(func(d: MaterialDef) -> bool: return _fits_active(d))
	# Materials that would complete a found pairing come first, marked.
	var pairs := {}
	for key in keys:
		var id := _completes(key)
		if id != &"":
			pairs[key] = id
	keys.sort_custom(func(a: StringName, b: StringName) -> bool:
		if pairs.has(a) != pairs.has(b):
			return pairs.has(a)
		return MaterialCatalog.value_of(a) > MaterialCatalog.value_of(b))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, _picker_height())
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	if staged():
		grid.columns = 2
	if _is_optional(active_slot) and _current(active_slot) != &"":
		var clear := MaterialTile.new()
		clear.detail = "Leave empty"
		clear.chosen.connect(func() -> void: _pick(&""))
		grid.add_child(clear)
	var want := _units_for(active_slot)
	for key in keys:
		var tile := MaterialTile.new()
		tile.key = key
		var tier := MaterialCatalog.tier_of(key)
		tile.detail = "Have %d  ·  %s %d" % [source.count(key), RarityText.crafted_name(tier), roundi(MaterialCatalog.value_of(key))]
		tile.detail_color = Constants.CRAFTED_RARITY_COLOR[tier].lerp(AetherStyle.TEXT_DIM, 0.3)
		tile.selected = key == _current(active_slot)
		if pairs.has(key):
			tile.heading = Pairings.name_of(pairs[key])
			tile.heading_color = Pairings.COLOR
		var locked := MaterialCatalog.is_master(key) and not _progress().has_upgrade(station)
		tile.dimmed = source.count(key) < want or locked
		tile.hint = "A Master's material: needs this station's Master's workbench." if locked else "Click to use it as %s." % _slot_name(active_slot).to_lower()
		tile.chosen.connect(func() -> void: _pick(key))
		grid.add_child(tile)
	if keys.is_empty():
		col.add_child(_small("You have nothing that fits. Materials live in your inventory and the stash's Materials tab."))
	return col

## The found pairing key would complete from the active slot, or &"".
func _completes(key: StringName) -> StringName:
	if folding or plan == null:
		return &""
	return Pairings.completes(plan, active_slot, MaterialCatalog.id_of(key), _progress())

## When the materials make several pairings, a button to choose each.
func _pairing_choice() -> Control:
	var found := Pairings.matches(plan).filter(func(id: StringName) -> bool: return _progress().pairing_found(id))
	if found.size() < 2:
		return null
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(_label("Pairing", 15, AetherStyle.GOLD))
	for id: StringName in found:
		var b := Button.new()
		b.text = Pairings.name_of(id)
		b.toggle_mode = true
		b.button_pressed = Pairings.active(plan) == id
		b.tooltip_text = Pairings.text_of(id, Pairings.value_at(id, plan.level))
		b.add_theme_font_size_override("font_size", 14)
		_dress_style_button(b)
		b.pressed.connect(func() -> void:
			plan.pairing = id
			rebuild())
		row.add_child(b)
	return row

func _slot_name(id: StringName) -> String:
	if id == FOLD_FIRST:
		return "First metal"
	if id == FOLD_SECOND:
		return "Second metal"
	if id == FUEL or id == FOLD_FUEL:
		return "Fuel"
	if String(id).begins_with("gem"):
		return "Gem"
	return StyleText.role_name(id)

func _is_fold_slot(id: StringName) -> bool:
	return id == FOLD_FIRST or id == FOLD_SECOND or id == FOLD_FUEL

func _is_optional(id: StringName) -> bool:
	if _is_fold_slot(id):
		return false
	return id == FUEL or String(id).begins_with("gem") or plan.style.is_optional(id)

func _fits_active(def: MaterialDef) -> bool:
	if active_slot == FOLD_FIRST or active_slot == FOLD_SECOND:
		return Damascus.foldable(def)
	if active_slot == FOLD_FUEL:
		return Damascus.is_fuel(def)
	if active_slot == FUEL:
		return plan.style.allows(FUEL, def)
	if String(active_slot).begins_with("gem"):
		return def.category == MaterialDef.Category.GEM
	return plan.style.allows(active_slot, def)

func _current(id: StringName) -> StringName:
	if id == FOLD_FIRST:
		return fold.first
	if id == FOLD_SECOND:
		return fold.second
	if id == FOLD_FUEL:
		return fold.fuel
	if id == FUEL:
		return plan.fuel
	if String(id).begins_with("gem"):
		var i := int(String(id).substr(3))
		return plan.gems[i] if i < plan.gems.size() else &""
	return plan.picks.get(id, &"")

## Units this slot would take with any material in it (for greying picks).
func _units_for(id: StringName) -> int:
	if id == FOLD_FUEL:
		return fold.folds * Constants.DAMASCUS_FOLD_FUEL * fold.pairs
	if _is_fold_slot(id):
		return fold.pairs
	if id == FUEL or String(id).begins_with("gem"):
		return 1
	var slot := plan.style.get_slot(id)
	return CraftResolver.slot_count(plan, slot) if not slot.is_empty() else 1

func _pick(key: StringName) -> void:
	if _is_fold_slot(active_slot):
		_pick_fold(key)
	elif active_slot == FUEL:
		plan.fuel = key
	elif String(active_slot).begins_with("gem"):
		var i := int(String(active_slot).substr(3))
		var gems: Array[StringName] = []
		for j in maxi(plan.gems.size(), i + 1):
			gems.append(plan.gems[j] if j < plan.gems.size() else &"")
		gems[i] = key
		plan.gems = gems.filter(func(g: StringName) -> bool: return g != &"")
	elif plan.style.additions.has(active_slot):
		if key == &"":
			plan.picks.erase(active_slot)
		else:
			plan.picks[active_slot] = key
			_trim_additions(active_slot)
	else:
		plan.picks[active_slot] = key
		active_slot = _next_empty_slot()
	rebuild()

func _next_empty_slot() -> StringName:
	for slot in plan.style.material_slots():
		if plan.picks.get(slot["role"], &"") == &"" and not bool(slot.get("optional", false)):
			return slot["role"]
	return plan.style.material_slots()[0]["role"] if plan.style.additions.has(active_slot) else active_slot

## ---- Damascus fold recipe (the Forge) --------------------------------------

func _pick_fold(key: StringName) -> void:
	if active_slot == FOLD_FIRST:
		fold.first = key
	elif active_slot == FOLD_SECOND:
		fold.second = key
	else:
		fold.fuel = key
	active_slot = _next_fold_slot(active_slot)
	_clamp_pairs()
	rebuild()

## The first empty fold slot, or keep.
func _next_fold_slot(keep: StringName) -> StringName:
	for id in [FOLD_FIRST, FOLD_SECOND, FOLD_FUEL]:
		if _current(id) == &"":
			return id
	return keep

func _clamp_pairs() -> void:
	fold.pairs = clampi(fold.pairs, 1, maxi(Damascus.max_pairs(fold, MaterialSource.player()), 1))

func _set_fold_count(n: int) -> void:
	fold.folds = n
	_clamp_pairs()
	rebuild()

func _set_pairs(n: int) -> void:
	fold.pairs = n
	rebuild()

## The two metal tiles and the fuel tile: [first, second, fuel].
func _fold_tiles() -> Array[MaterialTile]:
	var source := MaterialSource.player()
	var need := Damascus.needed(fold)
	var result: Array[MaterialTile] = []
	result.append(_slot_tile(FOLD_FIRST, "First metal", fold.first, _count_detail(fold.first, need, source, fold.pairs), source, need))
	result.append(_slot_tile(FOLD_SECOND, "Second metal", fold.second, _count_detail(fold.second, need, source, fold.pairs), source, need))
	result.append(_slot_tile(FOLD_FUEL, "Fuel", fold.fuel, _count_detail(fold.fuel, need, source, _units_for(FOLD_FUEL)), source, need))
	return result

func _stepper(text: String, value: int, lo: int, hi: int, on_set: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(_label(text, 15, AetherStyle.GOLD))
	row.add_child(_step_button("−", value > lo, func() -> void: on_set.call(value - 1)))
	var n := _label(str(value), 18, AetherStyle.GOLD_BRIGHT)
	n.add_theme_font_override("font", AetherStyle.numbers())
	row.add_child(n)
	row.add_child(_step_button("+", value < hi, func() -> void: on_set.call(value + 1)))
	return row

func _folds_stepper() -> HBoxContainer:
	var row := _stepper("Folds", fold.folds, 1, Constants.DAMASCUS_MAX_FOLDS, _set_fold_count)
	row.tooltip_text = "Each fold: stronger main benefits on the item, %d more fuel per pair, and a higher chance to crack when the billet is used." % Constants.DAMASCUS_FOLD_FUEL
	return row

func _pairs_stepper() -> HBoxContainer:
	var row := _stepper("Pairs", fold.pairs, 1, maxi(Damascus.max_pairs(fold, MaterialSource.player()), 1), _set_pairs)
	row.tooltip_text = "One of each metal per pair; each pair makes %d billets." % Constants.DAMASCUS_BILLETS_PER_PAIR
	return row

func _fold_blueprint_column() -> Control:
	var col := _column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_heading(_word("%s blueprint") % "Damascus"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	for tile in _fold_tiles():
		grid.add_child(tile)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.add_child(_folds_stepper())
	row.add_child(_pairs_stepper())
	col.add_child(row)
	col.add_child(_spacer(6))
	col.add_child(_picker())
	return col

func _fold_result_column() -> Control:
	var col := _column(350)
	col.add_child(_heading(_word("Result")))
	var paired := fold.first != &"" and fold.second != &"" and MaterialCatalog.id_of(fold.first) != MaterialCatalog.id_of(fold.second)
	if paired:
		var out := Damascus.output(fold)
		var bar := _new_score_bar()
		bar.set_score(MaterialCatalog.value_of(out))
		col.add_child(bar)
		var tile := MaterialTile.new()
		tile.key = out
		tile.heading = "Makes %d" % Damascus.made(fold)
		tile.detail = "Have %d" % MaterialSource.player().count(out)
		col.add_child(tile)
		col.add_child(_small("Pick it as a style's main material: it counts as both metals, each at %d%% of the slot." % roundi(Constants.DAMASCUS_LAYER_SHARE * 100.0)))
		col.add_child(_small("%d fold%s: main benefits ×%.2f, chance to crack ×%.2f." % [fold.folds, "" if fold.folds == 1 else "s", Damascus.ceiling(out), 1.0 + Constants.DAMASCUS_FOLD_FAILURE * fold.folds]))
	else:
		col.add_child(_small("Fold two different metals or alloys into Damascus billets. Folding never fails; the billets then go in the main slot of any pattern."))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	var why := Damascus.error(fold, _progress(), MaterialSource.player())
	if why != "":
		var err := _label(why, 14, AetherStyle.DANGER)
		err.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(err)
	var button := Button.new()
	button.text = "Fold"
	button.custom_minimum_size = Vector2(350, 46)
	button.add_theme_font_size_override("font_size", 20)
	button.disabled = why != ""
	_dress_craft_button(button)
	button.pressed.connect(do_fold)
	col.add_child(button)
	return col

func do_fold() -> void:
	var result := Damascus.fold(fold, _progress(), MaterialSource.player())
	last_craft = {"ok": result.get("ok", false), "failed": false}
	if not result.get("ok", false):
		status.emit(result.get("error", ""))
		return
	var made: Dictionary = result["made"]
	for key in made:
		status.emit("Folded %d %s." % [made[key], MaterialCatalog.name_of(key)])
	_clamp_pairs()
	rebuild()

## ---- Result column ----------------------------------------------------------

func _result_column() -> Control:
	var col := _column(350)
	if plan == null:
		return col
	col.add_child(_heading(_word("Result")))
	var score := CraftResolver.score(plan)
	var bar := _new_score_bar()
	bar.set_score(score)
	col.add_child(bar)
	var benefits := "Benefits ×%.2f from the materials' rarity. They also grow with item level." % RarityScore.multiplier(score)
	if staged():
		bar.tooltip_text = benefits
	else:
		col.add_child(_small(benefits))
	var choice := _pairing_choice()
	if choice:
		col.add_child(choice)
	var complete := true
	for slot in plan.style.material_slots():
		complete = complete and (plan.picks.get(slot["role"], &"") != &"" or bool(slot.get("optional", false)))
	if complete:
		var item := CraftResolver.build_item(plan, CraftResolver.rng_for(plan, _progress()))
		if item:
			var card: ItemCard = ItemSlotButton.new_item_card()
			card.display_item(item)
			var holder := ScrollContainer.new()
			holder.custom_minimum_size = Vector2(350, 260)
			holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
			holder.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			holder.add_child(card)
			col.add_child(holder)
		else:
			var none := _small("No base item for this style yet.")
			none.size_flags_vertical = Control.SIZE_EXPAND_FILL
			col.add_child(none)
	else:
		var hint := _small("Fill every slot to preview the item.")
		hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(hint)
	var failure := CraftResolver.failure_chance(plan, _progress())
	var risk := HBoxContainer.new()
	risk.add_child(_label(_word("Failure chance"), 16, AetherStyle.GOLD))
	var pct := _label("%d%%" % roundi(failure * 100.0), 22, _risk_color(failure))
	pct.add_theme_font_override("font", AetherStyle.numbers())
	pct.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	risk.add_child(pct)
	col.add_child(risk)
	if failure > 0.0 and complete:
		var lost := CraftResolver.failure_loss(plan)
		var parts: Array[String] = []
		for key in lost:
			parts.append("%d %s" % [lost[key], MaterialCatalog.name_of(key)])
		var scope := CraftResolver.loss_scope(CraftResolver.tier(plan))
		var text := "On failure you lose %s: %s." % ["everything" if scope >= 1.0 else "half of each stack", ", ".join(parts)]
		var safe := LastOf.kept(CraftResolver.needed(plan))
		if not safe.is_empty():
			text = "On failure you lose %s. You keep %s." % [", ".join(parts) if not parts.is_empty() else "nothing", LastOf.names(safe)]
		if staged():
			risk.mouse_filter = Control.MOUSE_FILTER_STOP
			risk.tooltip_text = text
		else:
			var loss := _label(text, 14, AetherStyle.TEXT)
			loss.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			col.add_child(loss)
	var why := CraftResolver.error(plan, _progress(), MaterialSource.player())
	if why != "":
		var err := _label(why, 14, AetherStyle.DANGER)
		err.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(err)
	var button := Button.new()
	button.text = _word("Craft")
	button.custom_minimum_size = Vector2(350, 46)
	button.add_theme_font_size_override("font_size", 20)
	button.disabled = why != ""
	_dress_craft_button(button)
	button.pressed.connect(craft)
	col.add_child(button)
	return col

func _risk_color(chance: float) -> Color:
	if chance <= 0.0:
		return AetherStyle.TEXT
	return AetherStyle.GOLD.lerp(AetherStyle.DANGER, clampf(chance / 0.6, 0.0, 1.0))

## The last craft's result (ok, failed, item, lost), for station effects.
var last_craft := {}

func craft() -> void:
	var result := CraftResolver.craft(plan, _progress(), MaterialSource.player())
	last_craft = result
	if not result.get("ok", false):
		status.emit(result.get("error", ""))
		return
	if result["failed"]:
		var parts: Array[String] = []
		for key in result["lost"]:
			parts.append("%d %s" % [result["lost"][key], MaterialCatalog.name_of(key)])
		status.emit("The craft failed. Lost %s." % (", ".join(parts) if not parts.is_empty() else "nothing"))
	else:
		var item: Item = result["item"]
		if not GameState.add_to_inventory(item):
			GameState.stash.store_anywhere(item)
		status.emit("Made %s (%s)." % [item.display_name, RarityText.crafted_name(item.crafted_rarity)])
	rebuild()

## ---- Station hooks (overridden by station views) ---------------------------

## A station's own word for a heading or button; the default is the text.
func _word(text: String) -> String:
	return text

func _dress_style_button(_button: Button) -> void:
	pass

func _dress_craft_button(_button: Button) -> void:
	pass

func _new_slot_tile() -> MaterialTile:
	return MaterialTile.new()

func _new_score_bar() -> RarityBar:
	return RarityBar.new()

func _picker_height() -> float:
	return 230.0

## ---- Small builders ---------------------------------------------------------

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

func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c

func _step_button(text: String, enabled: bool, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(36, 34)
	b.disabled = not enabled
	b.pressed.connect(on_press)
	return b

func _meter(fraction: float, text: String) -> Control:
	var m := Control.new()
	m.custom_minimum_size = Vector2(250, 22)
	m.draw.connect(func() -> void:
		AetherStyle.bar(m, Rect2(0, 6, m.size.x - 70, 10), fraction, AetherStyle.GOLD)
		AetherStyle.text(m, AetherStyle.numbers(), Vector2(m.size.x - 62, 17), text, 14, AetherStyle.TEXT))
	return m

func _label(text: String, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	return label
