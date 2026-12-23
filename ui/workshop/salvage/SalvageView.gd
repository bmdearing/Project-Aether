extends HBoxContainer
class_name SalvageView
## The Salvage Station's screen: gear and monster loot from the inventory
## on the left (a loot stack breaks down whole), the
## picked piece in a vice by a grinding wheel (SalvageRig) with the
## materials it can return as iron tags, and Break down on the right, which
## plays the rig and marks each material as returned or lost.

signal status(text: String)

const STEEL := Color(0.78, 0.8, 0.84)

var picked: Item
## A monster loot stack picked instead of gear.
var picked_loot: StringName = &""
## The last breakdown: the piece and what came back, shown until the next pick.
var _broken: Item
var _broken_loot: StringName = &""
var _broken_count := 0
var _returned := {}
var _rig: SalvageRig

func _init() -> void:
	add_theme_constant_override("separation", 22)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

func _ready() -> void:
	rebuild()

func _progress() -> CraftingProgress:
	return GameState.crafting

## Salvageable gear, crafted pieces first.
func gear() -> Array[Item]:
	var crafted: Array[Item] = []
	var other: Array[Item] = []
	for entry in GameState.inventory.get_entries():
		if Salvage.can_salvage(entry.content):
			var item := entry.content as Item
			(other if item.craft_materials.is_empty() else crafted).append(item)
	return crafted + other

func rebuild() -> void:
	var play_ms := _rig.play_ms if _rig else 0
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var list := gear()
	var loot := loot_stacks()
	if picked != null and not list.has(picked):
		picked = null
	if picked_loot != &"" and not loot.has(picked_loot):
		picked_loot = &""
	if picked == null and picked_loot == &"" and _broken == null and _broken_loot == &"":
		if not list.is_empty():
			picked = list[0]
		elif not loot.is_empty():
			picked_loot = loot.keys()[0]
	add_child(_gear_column(list, loot))
	add_child(_rig_column())
	add_child(_action_column())
	if _rig:
		_rig.play_ms = play_ms

## ---- Gear list -----------------------------------------------------------------

## Monster loot in the inventory: key -> count.
func loot_stacks() -> Dictionary:
	var result := {}
	for entry in GameState.inventory.get_entries():
		if MonsterLoot.is_loot(entry.content):
			result[entry.content] = int(result.get(entry.content, 0)) + entry.count
	return result

func _gear_column(list: Array[Item], loot: Dictionary) -> Control:
	var col := _column(260)
	col.add_child(_heading("Break down"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	if not loot.is_empty():
		rows.add_child(_heading("Monster loot"))
		for key in loot:
			rows.add_child(_loot_button(key, int(loot[key])))
		rows.add_child(_heading("Gear"))
	for item in list:
		rows.add_child(_gear_button(item))
	if list.is_empty():
		rows.add_child(_small("No gear in your inventory."))
	col.add_child(scroll)
	return col

func _gear_button(item: Item) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = item == picked
	b.custom_minimum_size = Vector2(0, 50)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = item.display_name
	var bg := Color(0.09, 0.09, 0.1, 0.95)
	b.add_theme_stylebox_override("normal", _box(bg, Color(0.36, 0.36, 0.38)))
	b.add_theme_stylebox_override("hover", _box(bg.lightened(0.06), AetherStyle.GOLD))
	b.add_theme_stylebox_override("pressed", _box(bg.lerp(STEEL, 0.15), STEEL, 2))
	b.add_theme_stylebox_override("hover_pressed", _box(bg.lerp(STEEL, 0.2), STEEL, 2))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var crafted := not item.craft_materials.is_empty()
	var sub := "%d materials" % _units(item) if crafted else "Not crafted: returns nothing"
	b.draw.connect(func() -> void:
		IconArt.draw(b, item, Rect2(8, 7, 36, 36))
		var font := AetherStyle.serif_text()
		var tw := b.size.x - 60.0
		AetherStyle.text(b, font, Vector2(52, 21), _fit(font, item.display_name, 15, tw), 15, item.display_color(), HORIZONTAL_ALIGNMENT_LEFT, tw)
		AetherStyle.text(b, AetherStyle.serif_text(), Vector2(52, 39), sub, 12, AetherStyle.TEXT_DIM if crafted else AetherStyle.DANGER.lightened(0.2), HORIZONTAL_ALIGNMENT_LEFT, tw))
	b.pressed.connect(func() -> void:
		picked = item
		picked_loot = &""
		_clear_broken()
		rebuild())
	return b

func _loot_button(key: StringName, count: int) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = key == picked_loot
	b.custom_minimum_size = Vector2(0, 50)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = MonsterLoot.name_of(key)
	var bg := Color(0.09, 0.09, 0.1, 0.95)
	b.add_theme_stylebox_override("normal", _box(bg, Color(0.36, 0.36, 0.38)))
	b.add_theme_stylebox_override("hover", _box(bg.lightened(0.06), AetherStyle.GOLD))
	b.add_theme_stylebox_override("pressed", _box(bg.lerp(STEEL, 0.15), STEEL, 2))
	b.add_theme_stylebox_override("hover_pressed", _box(bg.lerp(STEEL, 0.2), STEEL, 2))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var units := 0
	for v in MonsterLoot.yields(key).values():
		units += int(v)
	var sub := "x%d  ·  up to %d materials" % [count, units * count]
	b.draw.connect(func() -> void:
		IconArt.draw(b, key, Rect2(8, 7, 36, 36))
		var font := AetherStyle.serif_text()
		var tw := b.size.x - 60.0
		AetherStyle.text(b, font, Vector2(52, 21), _fit(font, MonsterLoot.name_of(key), 15, tw), 15, MonsterLoot.color_of(key), HORIZONTAL_ALIGNMENT_LEFT, tw)
		AetherStyle.text(b, AetherStyle.serif_text(), Vector2(52, 39), sub, 12, AetherStyle.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, tw))
	b.pressed.connect(func() -> void:
		picked = null
		picked_loot = key
		_clear_broken()
		rebuild())
	return b

func _clear_broken() -> void:
	_broken = null
	_broken_loot = &""
	_broken_count = 0
	_returned = {}

func _units(item: Item) -> int:
	var n := 0
	for key in item.craft_materials:
		n += int(item.craft_materials[key])
	return n

## ---- The vice and the returns ------------------------------------------------

func _shown() -> Item:
	return _broken if _broken != null else picked

func _rig_column() -> Control:
	var loot_key := _broken_loot if _broken_loot != &"" else (picked_loot if _broken == null else &"")
	if loot_key != &"":
		return _loot_rig_column(loot_key)
	var col := _column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var item := _shown()
	col.add_child(_heading("In the vice: %s" % item.display_name if item else "In the vice"))
	_rig = SalvageRig.new()
	_rig.item = item
	if item:
		_rig.item_color = item.display_color()
	col.add_child(_rig)
	if item == null:
		return col
	col.add_child(_heading("Got back" if _broken else "Can return"))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	for key in item.craft_materials:
		var units := int(item.craft_materials[key])
		var tag := ProcessTag.new()
		tag.look = ProcessTag.Look.IRON
		tag.accent = STEEL
		tag.custom_minimum_size = Vector2(170, 70)
		tag.key = key
		if _broken:
			var got := int(_returned.get(key, 0))
			tag.heading = "Returned" if got > 0 else "Lost"
			tag.detail = "+%d of %d" % [got, units] if got > 0 else "0 of %d" % units
			tag.detail_color = AetherStyle.GOLD_BRIGHT if got > 0 else AetherStyle.DANGER
			tag.finished = got > 0
			tag.dimmed = got == 0
		else:
			tag.heading = "All of it" if LastOf.is_limited(key) else "Up to"
			tag.detail = "%d" % units
		flow.add_child(tag)
	if item.craft_materials.is_empty():
		col.add_child(_small("Only crafted gear returns materials. This piece would be destroyed for nothing."))
	col.add_child(flow)
	return col

func _loot_rig_column(key: StringName) -> Control:
	var col := _column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var count := _broken_count if _broken_loot != &"" else int(loot_stacks().get(key, 0))
	col.add_child(_heading("In the vice: %s x%d" % [MonsterLoot.name_of(key), count]))
	_rig = SalvageRig.new()
	_rig.item = key
	_rig.item_color = MonsterLoot.color_of(key)
	col.add_child(_rig)
	col.add_child(_heading("Got back" if _broken_loot != &"" else "Can return"))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	var yields := MonsterLoot.yields(key)
	for mat in yields:
		var units := int(yields[mat]) * count
		var tag := ProcessTag.new()
		tag.look = ProcessTag.Look.IRON
		tag.accent = STEEL
		tag.custom_minimum_size = Vector2(170, 70)
		tag.key = mat
		if _broken_loot != &"":
			var got := int(_returned.get(mat, 0))
			tag.heading = "Returned" if got > 0 else "Lost"
			tag.detail = "+%d of %d" % [got, units] if got > 0 else "0 of %d" % units
			tag.detail_color = AetherStyle.GOLD_BRIGHT if got > 0 else AetherStyle.DANGER
			tag.finished = got > 0
			tag.dimmed = got == 0
		else:
			tag.heading = "Up to"
			tag.detail = "%d" % units
		flow.add_child(tag)
	col.add_child(flow)
	return col

## ---- Chance and the action --------------------------------------------------

func _action_column() -> Control:
	var col := _column(230)
	col.add_child(_heading("Return chance"))
	var item := picked
	var p := Salvage.chance(item, _progress()) if item else Salvage.chance(Item.new(), _progress())
	var loot_key := picked_loot if picked_loot != &"" else (_broken_loot if picked == null else &"")
	if loot_key != &"":
		p = Constants.LOOT_SALVAGE_CHANCE
	var big := _label("%d%%" % roundi(p * 100.0), 30, STEEL)
	big.add_theme_font_override("font", AetherStyle.numbers())
	col.add_child(big)
	if loot_key != &"":
		col.add_child(_small("Each unit comes back on its own roll. Monster loot breaks down whole, at a flat chance; selling it to the Gear Shop is the other choice (%s each)." % Coin.format(MonsterLoot.sell_price(loot_key))))
	else:
		col.add_child(_small("Each unit comes back on its own roll. Expertise in the piece's profession raises the chance, up to %d%%." % roundi(Constants.SALVAGE_CAP * 100.0)))
	if item and LastOf.holds(item):
		col.add_child(_small("You get back all of the %s." % LastOf.names(LastOf.kept(item.craft_materials))))
	if item and not item.perks.is_empty():
		var warn := _small("Carries a Monster Infrequent perk: breaking it down destroys the perk.")
		warn.add_theme_color_override("font_color", AetherStyle.DANGER.lightened(0.2))
		col.add_child(warn)
	var grow := Control.new()
	grow.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(grow)
	var go := Button.new()
	go.text = "⚒  Break down"
	go.disabled = item == null and picked_loot == &""
	go.custom_minimum_size = Vector2(0, 54)
	go.add_theme_font_override("font", AetherStyle.title())
	go.add_theme_font_size_override("font_size", 22)
	go.add_theme_stylebox_override("normal", _box(Color(0.2, 0.21, 0.23), STEEL, 2))
	go.add_theme_stylebox_override("hover", _box(Color(0.27, 0.28, 0.31), STEEL.lightened(0.3), 2))
	go.add_theme_stylebox_override("pressed", _box(Color(0.34, 0.35, 0.38), Color.WHITE, 2))
	go.add_theme_stylebox_override("disabled", _box(Color(0.08, 0.075, 0.07, 0.9), AetherStyle.BRONZE_DARK))
	go.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	go.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
	go.pressed.connect(_confirm)
	col.add_child(go)
	return col

func _confirm() -> void:
	if picked_loot != &"":
		break_down()
		return
	if picked == null:
		return
	if picked.perks.is_empty():
		break_down()
		return
	var dialog := ConfirmationDialog.new()
	dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	dialog.dialog_text = "%s carries a Monster Infrequent perk. Breaking it down destroys the perk. Go ahead?" % picked.display_name
	dialog.confirmed.connect(break_down)
	add_child(dialog)
	dialog.popup_centered()

## Breaks the picked piece down and plays the rig.
func break_down() -> void:
	if picked_loot != &"":
		_break_down_loot(picked_loot)
		return
	var item := picked
	if item == null or not GameState.inventory.remove_content(item):
		return
	var back := Salvage.salvage(item, _progress())
	var source := MaterialSource.player()
	var parts: Array[String] = []
	var total := 0
	for key in back:
		source.add(key, back[key])
		parts.append("%d %s" % [back[key], MaterialCatalog.name_of(key)])
		total += int(back[key])
	status.emit("Broke down %s: got %s." % [item.display_name, ", ".join(parts) if not parts.is_empty() else "nothing"])
	picked = null
	_broken_loot = &""
	_broken = item
	_returned = back
	rebuild()
	_rig.output_text = "+%d" % total if total > 0 else "Nothing"
	_rig.play_ms = maxi(Time.get_ticks_msec(), 1)

## Breaks a whole monster loot stack down.
func _break_down_loot(key: StringName) -> void:
	var count := GameState.inventory.count_of(key)
	if count <= 0 or not GameState.inventory.remove_currency(key, count):
		return
	var back := MonsterLoot.salvage(key, count, _progress())
	var source := MaterialSource.player()
	var parts: Array[String] = []
	var total := 0
	for mat in back:
		source.add(mat, back[mat])
		parts.append("%d %s" % [back[mat], MaterialCatalog.name_of(mat)])
		total += int(back[mat])
	status.emit("Broke down %d %s: got %s." % [count, MonsterLoot.name_of(key), ", ".join(parts) if not parts.is_empty() else "nothing"])
	picked_loot = &""
	_broken = null
	_broken_loot = key
	_broken_count = count
	_returned = back
	rebuild()
	_rig.output_text = "+%d" % total if total > 0 else "Nothing"
	_rig.play_ms = maxi(Time.get_ticks_msec(), 1)

## ---- Small helpers ---------------------------------------------------------------

func _column(width: float) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	if width > 0.0:
		col.custom_minimum_size = Vector2(width, 0)
	return col

func _heading(text: String) -> Label:
	var label := _label(AetherStyle.spaced(text.to_upper()), 14, AetherStyle.GOLD)
	label.add_theme_font_override("font", AetherStyle.serif())
	label.clip_text = true
	return label

func _small(text: String) -> Label:
	var label := _label(text, 13, AetherStyle.TEXT_DIM)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(120, 0)
	return label

func _label(text: String, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	return label

func _box(bg: Color, border: Color, width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(2)
	box.content_margin_left = 10.0
	box.content_margin_right = 10.0
	box.content_margin_top = 6.0
	box.content_margin_bottom = 6.0
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 2
	return box

static func _fit(font: Font, s: String, px: int, w: float) -> String:
	if font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= w:
		return s
	var cut := s
	while cut.length() > 1 and font.get_string_size(cut + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
		cut = cut.left(cut.length() - 1)
	return cut + "…"
