extends VBoxContainer
class_name CraftingWiki
## Wiki pages for crafting (overhaul Phase G): Materials, Styles, Trophies
## and Stations. Read from the catalogs, so they can't drift from the game.

enum Page { MATERIALS, STYLES, TROPHIES, STATIONS }

const WIDTH := 980.0
const LIST_HEIGHT := 610.0

var page: Page = Page.MATERIALS
## Rows shown, for tests.
var rows := 0

func _init(p_page: Page = Page.MATERIALS) -> void:
	page = p_page

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	custom_minimum_size = Vector2(WIDTH, 0)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDTH, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	match page:
		Page.MATERIALS: _materials(list)
		Page.STYLES: _styles(list)
		Page.TROPHIES: _trophies(list)
		Page.STATIONS: _stations(list)

func _intro(list: Control, text: String) -> void:
	var label := ModifierWiki._text(text, 13, ModifierWiki.MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(label)

func _heading(list: Control, text: String) -> void:
	list.add_child(ModifierWiki._text(text, 18, AetherStyle.GOLD))

func _row(list: Control, text: String, color: Color = AetherStyle.TEXT, size_px: int = 14) -> void:
	var label := ModifierWiki._text(text, size_px, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(label)
	rows += 1

## ---- Materials ------------------------------------------------------------

## Only the pairings the character has found.
func _pairings(list: Control) -> void:
	Pairings.scan(GameState.crafting, MaterialSource.player())
	var found := GameState.crafting.pairings
	_heading(list, "Pairings (%d of %d found)" % [found.size(), Pairings.PAIRS.size()])
	_row(list, "  Some materials pair up: use both in one item for an extra effect, one pairing per item. A material's card hints at its partner; owning both reveals the pairing.", ModifierWiki.MUTED)
	for id: StringName in Pairings.PAIRS:
		if not found.has(id):
			continue
		var pair: Dictionary = Pairings.PAIRS[id]
		_row(list, "  %s: %s + %s, %s. %s at item level %d." % [pair["name"], MaterialText.name_of(pair["materials"][0]), MaterialText.name_of(pair["materials"][1]), Pairings.KIND_TEXT[pair["kind"]], Pairings.text_of(id, Pairings.value_at(id, GameState.player_level)), GameState.player_level], Pairings.COLOR)

func _materials(list: Control) -> void:
	_intro(list, "Materials go into style slots at the workshop. Their rarity values, weighted by each slot's share, set a craft's rarity score and tier; leans and affinities steer what the item leans toward. Hover a material in the crafting screen for its benefits in each role.")
	_pairings(list)
	for c in MaterialDef.Category.values():
		if c == MaterialDef.Category.TROPHY:
			continue
		var defs := MaterialCatalog.of_category(c as MaterialDef.Category)
		if defs.is_empty():
			continue
		defs.sort_custom(func(a: MaterialDef, b: MaterialDef) -> bool: return a.rarity_value < b.rarity_value)
		_heading(list, "%s (%d)" % [MaterialText.category_name(MaterialDef.CATEGORY_KEYS[c]), defs.size()])
		for def in defs:
			_row(list, "  " + _material_text(def), def.icon_color.lerp(AetherStyle.TEXT, 0.35))

func _material_text(def: MaterialDef) -> String:
	var parts: Array[String] = ["%s: %s, value %d" % [MaterialText.name_of(def.id), RarityText.crafted_name(MaterialCatalog.tier_of(def.id)), roundi(def.rarity_value)]]
	if def.broad_lean != MaterialDef.BroadLean.NONE:
		parts.append("%s lean" % String(MaterialDef.BroadLean.keys()[def.broad_lean]).capitalize())
	if def.affinity != &"":
		parts.append("steers %s" % MaterialText.family_name(def.affinity))
	if def.damage_type >= 0:
		parts.append(Constants.DAMAGE_TYPE_NAME.get(def.damage_type, "?"))
	if not def.fuel_compatible.is_empty():
		var c: Array[String] = []
		for k in def.fuel_compatible:
			c.append("magical" if k == &"magical" else MaterialText.category_name(k))
		parts.append("fuel for " + ", ".join(c))
	if def.is_catalyst:
		parts.append("catalyst")
	if not def.drops():
		parts.append(MaterialText.holding_line(def).trim_suffix("."))
	return " · ".join(parts)

## ---- Styles ---------------------------------------------------------------

func _styles(list: Control) -> void:
	_intro(list, "A style is a recipe for one kind of item: its slots, what each takes and how much of the item each slot shapes. Styles are learned from Style recipes, which drop from monsters. Main ingots: 1 + level / %d, rounded up. From Heroic up, every slot takes more of its material: x1.25 at Heroic rising to x3 at Divine. Learning a style's recipe again raises its grade, if it offers additions: small optional slots that leave the rarity alone and add %d%% failure chance each. Guild grade: %s. Master's grade: %s." % [roundi(Constants.STYLE_INGOT_LEVEL_STEP), roundi(Constants.STYLE_ADDITION_FAILURE * 100.0), StyleText.grade_text(1), StyleText.grade_text(2)])
	for id in StyleCatalog.IDS:
		var def := StyleCatalog.get_def(id)
		var base := ItemRoller.base_for_line(def.item_kind, 1)
		_heading(list, StyleText.style_name(id))
		_row(list, "  Makes %s · %s, %s · from level %d" % ["helmet, body armour, gloves or boots (%s)" % StyleText.defence_text(base as Armor) if not def.pieces.is_empty() else (base.display_name if base else String(def.item_kind)), StyleText.station_name(def.station), StyleText.profession_name(def.profession), def.min_level], ModifierWiki.MUTED)
		if def.weapon_group != &"":
			_row(list, "  Swings with the %s moveset" % MovesetCatalog.NAMES.get(def.moveset, ""), AetherStyle.GOLD)
		for slot in def.slots:
			var cats: Array[String] = []
			for c in slot["allowed_categories"]:
				cats.append(MaterialText.category_name(c))
			var count := "ingots" if int(slot.get("count_rule", 0)) == StyleDef.CountRule.INGOTS else "1"
			_row(list, "  %s: %s · share %.1f · %s" % [StyleText.role_name(slot["role"]), ", ".join(cats), float(slot["share"]), count])
		for slot in def.addition_slots():
			var cats: Array[String] = []
			for c in slot["allowed_categories"]:
				cats.append(MaterialText.category_name(c))
			_row(list, "  Addition, %s: %s · share %.1f" % [StyleText.role_name(slot["role"]).to_lower(), ", ".join(cats), float(slot["share"])], AetherStyle.GOLD)
		_row(list, "  Gem sockets: %s" % ("as the base allows" if def.socket_count < 0 else str(def.socket_count)), ModifierWiki.MUTED)
	_heading(list, "Gunmakers")
	_row(list, "  Every gun is built for a gunmaker. Its parts also bend the gun's handling by material: metal barrels hit harder, alloy barrels and stocks tighten spread, wooden grips reload faster, gem sights add crit. Better materials bend it further.", ModifierWiki.MUTED)
	for id in GunParts.MAKER_ORDER:
		_row(list, "  %s: %s" % [GunParts.maker_name(id), GunParts.maker_text(id)])
	_heading(list, "Gun part perks")
	_row(list, "  Rare and better crafts can roll a perk on a part, up to %d per gun." % GunParts.MAX_PERKS, ModifierWiki.MUTED)
	for part in GunParts.PERKS:
		for id in GunParts.PERKS[part]:
			_row(list, "  %s (%s): %s" % [GunParts.PERKS[part][id]["name"], StyleText.role_name(part).to_lower(), GunParts.perk_text(id)])

## ---- Trophies -------------------------------------------------------------

func _trophies(list: Control) -> void:
	_intro(list, "Trophies drop from monsters (%d%% of kills) and fill any slot that takes a fitting material. Each carries a grade, rolled with the monster's level and your Item Rarity, and the name of the monster it came from." % roundi(Constants.TROPHY_DROP_CHANCE * 100.0))
	_heading(list, "Grades")
	var total := 0.0
	for w in Constants.TROPHY_GRADE_WEIGHTS:
		total += w
	for g in Constants.TROPHY_GRADE_VALUE.size():
		_row(list, "  %s: value %.1f · %.2f%% of drops at level 0" % [RarityText.crafted_name(g), Constants.TROPHY_GRADE_VALUE[g], 100.0 * Constants.TROPHY_GRADE_WEIGHTS[g] / total], Constants.CRAFTED_RARITY_COLOR.get(g, Color.WHITE))
	var sources := _trophy_sources()
	for def in MaterialCatalog.of_category(MaterialDef.Category.TROPHY):
		_heading(list, MaterialText.name_of(def.id))
		var names: Array = sources.get(def.id, [])
		names.sort()
		_row(list, "  " + (", ".join(names) if not names.is_empty() else "No monster drops it yet."), ModifierWiki.MUTED, 13)

## Trophy id -> monster names that drop it.
static func _trophy_sources() -> Dictionary:
	var result := {}
	var dir := "res://data/enemies/definitions/"
	for file in DirAccess.get_files_at(dir):
		var path := dir + file.trim_suffix(".remap")
		if not path.ends_with(".tres"):
			continue
		var def := load(path) as EnemyDefinition
		if def == null:
			continue
		for t in def.trophies:
			var names: Array = result.get(t, [])
			var shown := def.display_name if def.display_name != "" else String(Trophies.source_id(def)).capitalize()
			if not names.has(shown):
				names.append(shown)
			result[t] = names
	return result

## ---- Stations -------------------------------------------------------------

func _stations(list: Control) -> void:
	_intro(list, "The workshop sits on the hub's south-west platform. Crafting stations make gear from styles; processing stations turn raw materials into refined ones and never fail.")
	var text := StyleText.get_instance()
	for id in StyleCatalog.STATIONS:
		var info: Dictionary = StyleCatalog.STATIONS[id]
		_heading(list, StyleText.station_name(id))
		_row(list, "  " + String(text.station_descriptions.get(String(id), "")), ModifierWiki.MUTED)
		var styles := StyleCatalog.for_station(id)
		if not styles.is_empty():
			var names: Array[String] = []
			for s in styles:
				names.append(StyleText.style_name(s.id))
			_row(list, "  Styles: " + ", ".join(names))
		for recipe in ProcessingRecipes.for_station(id):
			_row(list, "  " + _recipe_text(recipe))
		if info.get("master", false):
			_row(list, "  Master's workbench (from Master's Plans, a rare drop): x%.1f failure chance; needed for Master's styles and materials and for Celestial and Divine crafts." % Constants.MASTER_FAILURE_MULT, AetherStyle.GOLD)
		if id == &"refinery":
			_row(list, "  Rime Tar Condenser (%s): refining Crude Oil also yields Rime Tar." % Coin.format(Constants.CONDENSER_UPGRADE_COST), AetherStyle.GOLD)

func _recipe_text(id: StringName) -> String:
	var recipe: Dictionary = ProcessingRecipes.RECIPES[id]
	var ins: Array[String] = []
	for input in recipe["inputs"]:
		var want := String(input[0])
		var name := "any %s" % MaterialText.category_name(StringName(want.substr(1))) if want.begins_with("@") else MaterialText.name_of(StringName(want))
		ins.append("%d %s" % [input[1], name])
	return "%s = %s" % [StyleText.recipe_name(id), " + ".join(ins)]
