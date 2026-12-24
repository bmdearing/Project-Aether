extends PanelContainer
class_name ItemCard
## Rich stat card, built dynamically per call from whatever Item/Slate/
## Ability is passed in. `ItemSlotButton._make_custom_tooltip()` shows
## this via Godot's native tooltip system (auto-position/hide/lifecycle
## all native) - the card itself watches Alt (Patch v3.8 Section 5) and
## swaps its OWN content between the normal card and Alt Info in place,
## rather than a second floating card - release Alt and it swaps back.
##
## The 3 card types are deliberately given a distinct silhouette so a
## player can tell which one they're looking at before reading a word of
## it (user-reported: rarity-colored borders alone made a Rare Item and a
## Rare Slate look identical). Each type layers 3 independent cues -
## a colored type badge, a corner-radius/border-width "shape," and a
## faint background tint - so recognition doesn't depend on any single
## one landing: **Item** stays sharp-cornered with the existing rarity-
## color border (the genre-standard cue players already expect) plus an
## "ITEM" badge in that same rarity color. **Slate** is rounded with a
## thicker border and a fixed violet "SLATE" badge, independent of the
## Slate's own rarity color (still shown on the border) - a Common and a
## Mythic Slate should still both read as "Slate" at a glance. **Ability**
## is the most rounded of the three (no gear has soft corners; only
## spells do) with a "SPELL" badge and border both colored by the
## ability's own damage type instead of one flat color for every spell
## regardless of element - a fix that also makes different spells
## distinguishable from EACH OTHER, not just from items/Slates.

const AFFIX_COLOR := Color(0.45, 0.65, 0.95)
const IMPLICIT_COLOR := Color(0.9, 0.75, 0.3)  # gold/yellow - Patch v3.8b: implicits are visually distinct from rolled explicit mods
const REQUIREMENT_UNMET_COLOR := Color(0.9, 0.25, 0.25)  # Patch v3.8d - border/title/bottom-text when the player doesn't meet an item's requirements
const MORE_MOD_COLOR := Color(0.85, 0.55, 0.95)
const CORRUPTED_BADGE_COLOR := Color(0.6, 0.2, 0.8)
const STAT_COLOR := Color(0.85, 0.85, 0.85)
const AMMO_INFO_COLOR := SUBTITLE_COLOR  # Magazine/Reload lines on ranged weapons - dimmer than the stat lines around them
const SUBTITLE_COLOR := Color(0.65, 0.65, 0.65)
const FLAVOR_COLOR := Color(0.75, 0.65, 0.45)
const MODIFIED_VALUE_COLOR := Color(0.4, 0.6, 1.0)  # a card value changed by a mod on the item itself (v4.10)
const CARD_WIDTH := 300.0
var _width := CARD_WIDTH
const MOD_FONT := 15
const SMALL_FONT := 13
const TITLE_FONT := 18
## Pulls wrapped lines together; the serif is tall for its size.
const LINE_SPACING := -3
const STAT_LABEL_COLOR := Color(0.66, 0.62, 0.55)

const SLATE_BADGE_COLOR := Color(0.55, 0.35, 0.85)  # fixed - independent of the Slate's own rarity color, shown on the border instead

const ITEM_CORNER_RADIUS := 2
const SLATE_CORNER_RADIUS := 10
const ABILITY_CORNER_RADIUS := 16
const ITEM_BORDER_WIDTH := 2
const SLATE_BORDER_WIDTH := 4
const ABILITY_BORDER_WIDTH := 2

const ITEM_BG := Color(0.078, 0.074, 0.07, 0.97)
const SLATE_BG := Color(0.10, 0.08, 0.13, 0.97)
const ABILITY_BG := Color(0.07, 0.066, 0.062, 0.97)

## Which of these is non-null decides what Alt Info shows, and what a
## post-Alt-release re-render falls back to.
var _current_item: Item = null
var _current_slate: Slate = null
var _current_ability: Ability = null
var _current_stat_sheet: StatSheet = null
var _showing_alt: bool = false
## Context lines from the host, shown at the bottom of a Slate card (its
## chains on the Fate Board).
var footer_lines: Array[String] = []
## Multiplier on a Slate's attribute lines from its chain and Lenses, shown
## in brackets after each one. Below 0: the Slate isn't placed, so it shows
## what it gives as a chain of its own.
var slate_amplifier: float = -1.0
## Placed Slates: Lens "stronger modifiers" on its non-attribute lines (1 = none).
var slate_misc_amplifier: float = 1.0
## Placed Slates: what it costs where it sits ("7 Aether (5 base, +3 distance)").
var slate_cost_text: String = ""
## Abilities screen: a click hint at the card's bottom right ("LMB  Open page").
var ability_hint: String = ""
## Equipped items this card's item is compared with (ItemCompare): a
## "Equipping this" section lists what changes.
var compare_against: Array[Item] = []

## Not @onready - ItemSlotButton builds a card via instantiate() and
## calls display_item()/etc. on it immediately, before it's ever added
## to a SceneTree, so @onready (NOTIFICATION_READY) would still be null.
func _content() -> VBoxContainer:
	return $Margin/Content

func display_item(item: Item) -> void:
	_current_item = item
	_current_slate = null
	_current_ability = null
	_showing_alt = false
	if not EventBus.item_rarity_changed.is_connected(_on_item_rarity_changed):
		EventBus.item_rarity_changed.connect(_on_item_rarity_changed)
	_connect_craft_refresh()
	_render_item(item)

## Patch v3.9 - keeps a showing card's border/title color live if the
## item's rarity changes underneath it (e.g. a Cube craft while its
## hover tooltip is still up), instead of only updating on the next hover.
func _on_item_rarity_changed(item: Item) -> void:
	if item == _current_item and not _showing_alt:
		_render_item(item)

func display_slate(slate: Slate) -> void:
	_current_item = null
	_current_slate = slate
	_current_ability = null
	_showing_alt = false
	_connect_craft_refresh()
	_render_slate(slate)

func display_ability(ability: Ability, stat_sheet: StatSheet = null) -> void:
	_current_item = null
	_current_slate = null
	_current_ability = ability
	_current_stat_sheet = stat_sheet
	_showing_alt = false
	_render_ability(ability, stat_sheet)

const CURRENCY_COLOR := Color(0.85, 0.68, 0.3)
const BRAND_COLOR := Color(0.85, 0.3, 0.3)
const HINT_COLOR := Color(0.6, 0.75, 0.6)
const SOCKETED_COLOR := Color(0.55, 0.85, 0.9)
## Unique and Mythic modifiers read blue like every other item (user).
const UNIQUE_MOD_COLOR := AFFIX_COLOR
const LENS_HINT := "Right-click to pick up, then click a Slate with a free socket or a reached Star on the Fate Board. To take it out of a Slate, right-click the Slate off the board, then Ctrl+right-click it in the inventory."
const LENS_COLOR := Color(0.55, 0.9, 0.85)

## Orbs, Brands, Edicts and stones: name, stack size, what it does and how to use it.
func display_currency(id: StringName, count: int, hint: String = "") -> void:
	_current_item = null
	_current_slate = null
	_current_ability = null
	_clear()
	var kind := "BRAND" if String(id).begins_with("brand_") else ("EDICT" if String(id).begins_with("edict_") else "CURRENCY")
	var color := BRAND_COLOR if kind == "BRAND" else CURRENCY_COLOR
	if MaterialCatalog.is_material(id):
		kind = "TROPHY" if MaterialCatalog.def_of(id).is_trophy() else "MATERIAL"
		color = MaterialCatalog.color_of(id) if MaterialCatalog.grade_of(id) >= 0 else CURRENCY_COLOR
	elif MonsterLoot.is_loot(id):
		kind = "MONSTER LOOT"
		color = MonsterLoot.color_of(id)
	elif Consumables.is_consumable(id):
		kind = Consumables.kind_of(id).to_upper()
		color = Consumables.color_of(id)
	_set_card_style(color, ITEM_BG, ITEM_CORNER_RADIUS, ITEM_BORDER_WIDTH, AetherStyle.GOLD)
	_add_type_badge(kind, color)
	_add_title(CurrencyText.name_of(id), color)
	if MaterialCatalog.is_material(id):
		_add_subtitle("%s · Stack: %d" % [MaterialText.category_name(MaterialCatalog.def_of(id).category_key()), count])
		_add_material_lines(id)
	elif MonsterLoot.is_loot(id):
		_add_subtitle("Stack: %d" % count)
		_add_separator()
		_add_mod_line(MonsterLoot.description_of(id), STAT_COLOR)
		_add_value_line("Base price", STAT_LABEL_COLOR, "%s each" % Coin.format(MonsterLoot.sell_price(id)))
		var parts: Array[String] = []
		var yields := MonsterLoot.yields(id)
		for mat in yields:
			parts.append("%d %s" % [yields[mat], MaterialCatalog.name_of(mat)])
		_add_mod_line("Salvage: up to %s each, %d%% per unit." % [", ".join(parts), roundi(Constants.LOOT_SALVAGE_CHANCE * 100.0)], STAT_LABEL_COLOR, SMALL_FONT)
	else:
		_add_subtitle("Stack: %d" % count)
		var desc := CurrencyText.description_of(id)
		if desc != "":
			_add_separator()
			_add_mod_line(desc, STAT_COLOR)
	if hint != "":
		_add_separator()
		_add_mod_line(hint, HINT_COLOR)

const LANTERN_COLOR := Color(0.95, 0.65, 0.3)

## The hip lantern (paper doll): oil left, flasks carried and how to light it.
func display_lantern() -> void:
	_current_item = null
	_current_slate = null
	_current_ability = null
	_clear()
	_set_card_style(LANTERN_COLOR, ITEM_BG, ITEM_CORNER_RADIUS, ITEM_BORDER_WIDTH, AetherStyle.GOLD)
	_add_type_badge("LANTERN", LANTERN_COLOR)
	_add_title("Hip Lantern", LANTERN_COLOR)
	_add_subtitle("Lit" if GameState.lantern_lit else "Unlit")
	_add_separator()
	var share := clampf(GameState.lantern_oil / HipLantern.FULL, 0.0, 1.0)
	_add_mod_line("Oil: %s of light left (%d%%)" % [HipLantern.time_left_text(), roundi(share * 100.0)], STAT_COLOR)
	_add_mod_line("Oil flasks: %d" % GameState.lantern_flasks, STAT_COLOR)
	_add_mod_line("A full lantern burns for %d minutes" % roundi(HipLantern.FULL / 60.0), STAT_COLOR)
	_add_separator()
	_add_mod_line("Lights the dark around you and burns oil only while lit. Lighting an empty lantern pours in a flask.", AetherStyle.TEXT_DIM)
	_add_mod_line("Press %s to light it or put it out." % GameSettings.key_name("toggle_lantern"), HINT_COLOR)

## Alt is a hold: while it's down the card shows Alt Info in place, release
## swaps back. Polled, not read from input events: a tooltip popup never has
## keyboard focus, so a card inside one never receives key events.
func _process(_delta: float) -> void:
	if not is_visible_in_tree() or (_current_item == null and _current_slate == null and _current_ability == null):
		return
	var alt := Input.is_key_pressed(KEY_ALT)
	if alt and not _showing_alt:
		_showing_alt = true
		_render_alt_info()
	elif not alt and _showing_alt:
		_showing_alt = false
		if _current_item:
			_render_item(_current_item)
		elif _current_slate:
			_render_slate(_current_slate)
		elif _current_ability:
			_render_ability(_current_ability, _current_stat_sheet)

func _render_item(item: Item) -> void:
	_clear()
	var merged := _merged_explicit_lines(item)
	var requirements_met := _check_requirements_met(item)
	var rarity_color: Color = item.display_color()
	var frame := Vector2i(ITEM_BORDER_WIDTH, 1)
	if item.uses_crafted_rarity():
		frame = Constants.CRAFTED_RARITY_FRAME.get(item.crafted_rarity, frame)
	_set_card_style(rarity_color, ITEM_BG, ITEM_CORNER_RADIUS, frame.x, AetherStyle.GOLD if requirements_met else REQUIREMENT_UNMET_COLOR)
	_frame_lines = frame.y
	_set_rarity_fx(_rarity_fx_mode(item), rarity_color)
	_add_title(item.display_name, rarity_color)
	# Rarity and flags on one small line under the name; plain "Item" says nothing.
	var flags: Array = []
	if _item_badge(item) != "ITEM":
		flags.append([_item_badge(item), rarity_color])
	if MonsterInfrequent.is_fused(item):
		flags.append(["FUSED", Constants.MONSTER_INFREQUENT_COLOR.lightened(0.3)])
	if item.is_corrupted:
		flags.append(["CORRUPTED", CORRUPTED_BADGE_COLOR.lightened(0.25)])
	elif not item.is_craftable and not item is StyleRecipe and not item is MasterPlans:
		flags.append(["UNCRAFTABLE", CORRUPTED_BADGE_COLOR.lightened(0.25)])
	var equipment := GameState.player_equipment as EquipmentComponent
	if equipment and equipment.get_all_equipped_items().has(item):
		flags.append(["EQUIPPED", AetherStyle.GOLD])
	if not flags.is_empty():
		var flag_row := _add_type_badge(flags[0][0], flags[0][1])
		for flag in flags.slice(1):
			flag_row.add_child(_make_badge(flag[0], flag[1]))
	var type_pair := _item_type_pair(item)
	_add_leader_row(type_pair[0], STAT_COLOR, type_pair[1], STAT_COLOR)
	_mark_header()
	_add_separator()
	if item is Weapon:
		if item.quality > 0 or item.quality_cap_bonus > 0:
			var q := "+%d%%" % item.quality + (" (max %d%%)" % item.get_quality_cap() if item.quality_cap_bonus > 0 else "")
			_add_value_line("Quality", STAT_COLOR, q, q)
		if (item as Weapon).can_attack():
			_add_weapon_damage_rows(item as Weapon)
		_add_weapon_value_lines(item as Weapon)
		for line in _ranged_info_lines(item as Weapon):
			_add_ammo_info_line(line)
	if item is Armor or item is Shield:
		_add_defence_value_lines(item)
	for line in _item_stat_lines(item):
		_add_stat_line(line)
	if item is StyleRecipe:
		_add_mod_line(_recipe_line((item as StyleRecipe).style_id), AFFIX_COLOR)
	# Patch v3.8b: implicits (gold) then explicits (blue), with the
	# dividing line ONLY between the two groups - not shown at all if
	# either group is empty, and never shown before implicits.
	var implicits := item.affixes.filter(func(a: ItemAffix): return a.is_implicit)
	var explicits := item.affixes.filter(func(a: ItemAffix): return not a.is_implicit)
	if not item.affixes.is_empty() or item is Lens:
		_add_separator()
	for affix in implicits:
		_add_mod_line(StatKeys.implicit_text(affix), IMPLICIT_COLOR)
	if implicits.size() > 0 and explicits.size() > 0:
		_add_separator()
	if item is Lens and (item as Lens).radius_text() != "":
		_add_mod_line((item as Lens).radius_text(), LENS_COLOR)
		_add_mod_line(FateStars.lens_star_text(item as Lens), LENS_COLOR.darkened(0.15))
		if not item.affixes.is_empty():
			_add_separator()
	var mod_color := UNIQUE_MOD_COLOR if item.rarity >= Constants.ItemRarity.UNIQUE else AFFIX_COLOR
	for line: String in merged:
		_add_mod_line(line, mod_color)
	_add_gun_lines(item)
	_add_pairing_lines(item)
	_add_perk_lines(item)
	if item is Weapon:
		_add_stance_lines(item as Weapon, true)
	if item is Lens:
		_add_separator()
		_add_mod_line(LENS_HINT, HINT_COLOR)
	if item.reflect_source:
		_add_separator()
		_add_mod_line("Reflecting %s" % item.reflect_source.display_name, STAT_LABEL_COLOR)
		for affix in item.reflect_source.affixes:
			_add_mod_line(_affix_text(affix, false), SOCKETED_COLOR)
	# Only Uniques and Mythics carry real flavour: generated bases stored their
	# line name ("Speed Line", "Maximum Ward") there.
	if item.flavor_text != "" and item.rarity >= Constants.ItemRarity.UNIQUE:
		_add_separator()
		_add_flavor(item.flavor_text)
	# Patch v3.8d: requirements only ever appear on the main card when
	# UNMET - nothing is shown here at all if the player already meets
	# them (see _render_alt_info() for the always-shown version).
	if not requirements_met:
		_add_separator()
		for line in _requirement_lines(item):
			_add_mod_line(line, REQUIREMENT_UNMET_COLOR)
	for worn in compare_against:
		_add_separator()
		_add_mod_line("Equipping this instead of %s:" % worn.display_name, HINT_COLOR)
		var changes := ItemCompare.diff_lines(item, worn)
		if changes.is_empty():
			_add_mod_line("No stat changes", STAT_LABEL_COLOR)
		for change in changes:
			_add_mod_line(change["text"], ItemCompare.GAIN_COLOR if change["gain"] else ItemCompare.LOSS_COLOR)
	if item.mark != Item.Mark.NONE:
		_add_separator()
		if item.mark == Item.Mark.TRASH:
			_add_mod_line("Marked as Junk: sold when you open the Gear Shop.", ItemCompare.LOSS_COLOR)
		elif item.mark == Item.Mark.SALVAGE:
			_add_mod_line("Marked for Salvage: broken down when you open the Salvage Station.", Color(0.62, 0.78, 0.92))
		else:
			_add_mod_line("Favored: kept off the shop's sell list.", AetherStyle.GOLD)

## What learning a Style recipe would do for this character.
func _recipe_line(id: StringName) -> String:
	var progress := GameState.crafting
	if not progress.knows(id):
		return "Right-click to learn this style."
	var def := StyleCatalog.get_def(id)
	var next := progress.grade(id) + 1
	if def == null or next > def.max_grade():
		return "You know this style, and it has nothing more to teach."
	return "Right-click to raise this style to %s grade: %s." % [StyleText.grade_name(next), StyleText.grade_text(next)]

const PART_FACTOR_NAMES := {"share": "part", "rarity": "rarity", "folds": "folds", "band": "band"}

## Alt view of crafted gear: style and rarity, then each part with what it
## gives, its multipliers and the result.
func _add_crafted_lines(item: Item) -> void:
	if item.crafted_style == &"":
		return
	_add_separator()
	_add_mod_line("%s · rarity score %.1f · ×%.2f from rarity" % [StyleText.style_name(item.crafted_style), item.rarity_score, RarityScore.multiplier(item.rarity_score)], STAT_LABEL_COLOR, SMALL_FONT)
	if not item.craft_parts.is_empty():
		_add_section_heading("Parts")
		for part: Dictionary in item.craft_parts:
			var key: StringName = part["key"]
			var tier := MaterialCatalog.tier_of(key)
			_add_mod_line("%s: %s" % [StyleText.role_name(part["role"]), MaterialCatalog.name_of(key)], Constants.CRAFTED_RARITY_COLOR.get(tier, STAT_COLOR))
			var factors := ""
			for f in part["factors"]:
				factors += " ×%.2f %s" % [float(f[1]), PART_FACTOR_NAMES.get(String(f[0]), String(f[0]))]
			if (part["benefits"] as Array).is_empty():
				_add_mod_line("Gives nothing here.", STAT_LABEL_COLOR, SMALL_FONT)
			for b: Dictionary in part["benefits"]:
				var stat := String(b["stat_key"])
				var by_level := " ×%.2f level" % float(b["level"]) if b.has("level") else ""
				_add_mod_line("%s%s%s = %s" % [StatText.describe(stat, float(b["base"])), factors, by_level, StatText.describe(stat, float(b["value"]))], AFFIX_COLOR, SMALL_FONT)
		return
	var keys := item.craft_materials.keys()
	keys.sort_custom(func(a, b) -> bool: return int(item.craft_materials[a]) > int(item.craft_materials[b]))
	var parts: Array[String] = []
	for key in keys:
		parts.append("%d %s" % [item.craft_materials[key], MaterialCatalog.name_of(key)])
	if not parts.is_empty():
		_add_mod_line("Made from " + ", ".join(parts), STAT_LABEL_COLOR, SMALL_FONT)

## A Damascus billet: its layers, folds and what it does in a main slot.
func _add_billet_lines(key: StringName) -> void:
	var metals := Damascus.metals_of(key)
	var names: Array[String] = []
	for metal in metals:
		names.append(MaterialCatalog.name_of(metal))
	_add_value_line("Layers", STAT_LABEL_COLOR, " + ".join(names))
	_add_value_line("Folds", STAT_LABEL_COLOR, "%d" % Damascus.folds_of(key))
	_add_mod_line("Main slot only: counts as both metals, each at %d%% of the slot, main benefits ×%.2f." % [roundi(Constants.DAMASCUS_LAYER_SHARE * 100.0), Damascus.ceiling(key)], AFFIX_COLOR, SMALL_FONT)
	_add_mod_line("Crafts using it are %d%% more likely to fail." % roundi(Constants.DAMASCUS_FOLD_FAILURE * Damascus.folds_of(key) * 100.0), STAT_LABEL_COLOR, SMALL_FONT)

## Crafted guns: the gunmaker and its trait, then each part perk.
const GUN_COLOR := Color(0.9, 0.72, 0.34)

func _add_gun_lines(item: Item) -> void:
	var w := item as Weapon
	if w == null or (w.gun_maker == &"" and w.gun_perks.is_empty()):
		return
	_add_separator()
	if GunParts.MAKERS.has(w.gun_maker):
		_add_mod_line("%s · %s" % [GunParts.maker_name(w.gun_maker), GunParts.MAKERS[w.gun_maker]["trait"]], GUN_COLOR)
	for id in w.gun_perks:
		var def := GunParts.perk_def(id)
		if not def.is_empty():
			_add_mod_line("%s: %s" % [def["name"], GunParts.perk_text(id)], GUN_COLOR.lightened(0.3), SMALL_FONT)

## A material stack (overhaul Phase G): rarity value, lean, affinity and
## what it gives in each style role.
func _add_material_lines(key: StringName) -> void:
	var def := MaterialCatalog.def_of(key)
	if def == null:
		return
	_add_separator()
	var grade := MaterialCatalog.grade_of(key)
	if grade >= 0:
		_add_value_line("Grade", STAT_LABEL_COLOR, RarityText.crafted_name(grade))
		_add_value_line("Taken from", STAT_LABEL_COLOR, Trophies.source_name(MaterialCatalog.source_of(key)))
	var tier := MaterialCatalog.tier_of(key)
	if grade < 0:
		_add_leader_row("Rarity", STAT_LABEL_COLOR, RarityText.crafted_name(tier), Constants.CRAFTED_RARITY_COLOR[tier])
	_add_value_line("Rarity value", STAT_LABEL_COLOR, "%d" % roundi(MaterialCatalog.value_of(key)))
	_add_value_line("Base price", STAT_LABEL_COLOR, "%s each" % Coin.format(TownMarket.base_price(key)))
	if Damascus.is_billet(key):
		_add_billet_lines(key)
		return
	if def.broad_lean != MaterialDef.BroadLean.NONE:
		_add_value_line("Lean", STAT_LABEL_COLOR, String(MaterialDef.BroadLean.keys()[def.broad_lean]).capitalize())
	if def.affinity != &"":
		_add_value_line("Affinity", STAT_LABEL_COLOR, MaterialText.family_name(def.affinity))
	if def.damage_type >= 0:
		_add_value_line("Damage type", STAT_LABEL_COLOR, Constants.DAMAGE_TYPE_NAME.get(def.damage_type, "?"))
	if not def.fuel_compatible.is_empty():
		var boosts: Array[String] = []
		for c in def.fuel_compatible:
			boosts.append("magical materials" if c == &"magical" else MaterialText.category_name(c))
		_add_value_line("Fuel for", STAT_LABEL_COLOR, ", ".join(boosts))
	if not def.drops():
		_add_mod_line(MaterialText.holding_line(def), AetherStyle.GOLD, SMALL_FONT)
	if def.master:
		_add_mod_line("Master's material: needs a station's Master's workbench to work or use.", AetherStyle.GOLD, SMALL_FONT)
	if def.is_catalyst:
		_add_mod_line("Catalyst: needed by some processing recipes.", STAT_LABEL_COLOR, SMALL_FONT)
	_add_pairing_hints(def.id)
	if def.category in [MaterialDef.Category.FUEL]:
		return
	_add_section_heading("Benefits by part, before item level")
	if def.role_benefits.is_empty():
		_add_mod_line("None set yet (placeholder data). Goes in any part.", STAT_LABEL_COLOR, SMALL_FONT)
		return
	var roles: Array = def.role_benefits.keys()
	for role in roles:
		var lines: Array[String] = []
		for b in def.role_benefits[role]:
			var on := String(b.get("on", ""))
			lines.append(StatText.describe(b["stat_key"], float(b["value"])) + ("" if on == "" else " (%s)" % ("weapons" if on == "weapon" else "armour")))
		var part := "Any part" if StringName(role) == &"all" else StyleText.role_name(StringName(role))
		_add_mod_line("%s: %s" % [part, "; ".join(lines)], AFFIX_COLOR, SMALL_FONT)
	if not def.role_benefits.has(&"all") and def.category != MaterialDef.Category.GEM:
		var names: Array[String] = []
		for role in def.parts():
			names.append(StyleText.role_name(role))
		_add_mod_line("Only goes in: %s." % ", ".join(names), STAT_LABEL_COLOR, SMALL_FONT)

## A crafted item's material pairing; an unlearned one keeps its secret.
func _add_pairing_lines(item: Item) -> void:
	if not Pairings.has(item.pairing):
		return
	_add_separator()
	if not GameState.crafting.pairing_found(item.pairing):
		_add_mod_line("Holds a material pairing you haven't found. Pick it up to learn it.", Pairings.COLOR)
		return
	var names: Array[String] = []
	for m: StringName in Pairings.PAIRS[item.pairing]["materials"]:
		names.append(MaterialText.name_of(m))
	_add_mod_line("%s (%s)" % [Pairings.name_of(item.pairing), " + ".join(names)], Pairings.COLOR)
	_add_mod_line(Pairings.text_of(item.pairing, Pairings.value_of(item)), Pairings.COLOR.lightened(0.4))

## A material's pairings: a clue to the partner, or the found pairing with
## its strength at the player's level.
func _add_pairing_hints(material: StringName) -> void:
	var ids := Pairings.with_material(material)
	if ids.is_empty():
		return
	Pairings.scan(GameState.crafting, MaterialSource.player())
	for id in ids:
		if GameState.crafting.pairing_found(id):
			_add_mod_line("%s: with %s, %s." % [Pairings.name_of(id), MaterialText.name_of(Pairings.partner(id, material)), Pairings.KIND_TEXT[Pairings.PAIRS[id]["kind"]]], Pairings.COLOR)
			_add_mod_line("%s at item level %d." % [Pairings.text_of(id, Pairings.value_at(id, GameState.player_level)), GameState.player_level], Pairings.COLOR.lightened(0.4), SMALL_FONT)
		else:
			_add_mod_line(Pairings.clue(id, material), Pairings.COLOR)

## Monster Infrequent perks: a green section under the modifiers.
func _add_perk_lines(item: Item) -> void:
	if item.perks.is_empty():
		return
	_add_separator()
	var fused := MonsterInfrequent.is_fused(item)
	if fused:
		_add_section_heading("Fused perks")
	for id in item.perks:
		_add_mod_line(PerkCatalog.name_of(StringName(id)), Constants.MONSTER_INFREQUENT_COLOR)
		_add_mod_line(PerkCatalog.text_of(StringName(id), float(item.perks[id])), Constants.MONSTER_INFREQUENT_COLOR.lightened(0.35))
		if fused:
			var sources := PerkCatalog.source_names(StringName(id))
			if not sources.is_empty():
				_add_mod_line(_perk_source_line(StringName(id), sources[0]), Constants.MONSTER_INFREQUENT_COLOR.darkened(0.35), SMALL_FONT)

func _render_slate(slate: Slate) -> void:
	_clear()
	var rarity_color: Color = Constants.SLATE_RARITY_COLOR.get(slate.rarity, Color.WHITE)
	_set_card_style(rarity_color, SLATE_BG, SLATE_CORNER_RADIUS, SLATE_BORDER_WIDTH)
	var slate_badges := _add_type_badge("SLATE", SLATE_BADGE_COLOR)
	if slate.is_corrupted:
		slate_badges.add_child(_make_badge("CORRUPTED", CORRUPTED_BADGE_COLOR))
	if slate.is_split:
		slate_badges.add_child(_make_badge("SPLIT", SLATE_BADGE_COLOR.lightened(0.3)))
	var tag_name: String = slate.category_tag_override if slate.category_tag_override != "" else Constants.DAMAGE_TYPE_NAME.get(slate.tag, "?")
	# Rolled Slates are named "<Tag> Slate"; the subtitle already names the tag,
	# so the title is plain "Slate". Unique Slates keep their own names.
	var title := slate.display_name
	if title.ends_with(" Slate") and Constants.DAMAGE_TYPE_NAME.values().has(title.trim_suffix(" Slate")):
		title = "Slate"
	_add_title(title, rarity_color)
	_add_subtitle("Slate - %s" % tag_name)
	_add_separator()
	_add_stat_line("Size: %d tiles" % slate.get_size())
	_add_stat_line("Aether Cost: %s" % slate_cost_text if slate_cost_text != "" else "Aether Cost: %d" % slate.lensed_aether_cost())
	if slate.is_hybrid:
		var secondary_name: String = Constants.DAMAGE_TYPE_NAME.get(slate.secondary_tag, "?")
		_add_stat_line("Hybrid: bridges %s / %s chains" % [tag_name, secondary_name])
	if slate.modifiers.size() > 0:
		_add_separator()
		for mod in slate.modifiers:
			_add_mod_line(_slate_mod_text(mod, slate), MORE_MOD_COLOR if mod.is_more_multiplier else AFFIX_COLOR)
		if slate_amplifier < 0.0 and slate.modifiers.any(func(m: SlateModifier): return EquipmentComponent.AFFIX_STAT_KEYS.has(m.stat_key)):
			_add_mod_line("Bracketed: as a chain of its own %d tiles (+%.0f%%). Bigger chains on the Fate Board raise it." % [slate.get_size(), (ChainCalculator.lone_multiplier(slate) - 1.0) * 100.0], HINT_COLOR)
	if slate.explicits.size() > 0:
		_add_separator()
		for affix in slate.explicits:
			var text := _affix_text(affix, false)
			if EquipmentComponent.is_misc_key(affix.key()):
				text += _lensed_suffix(affix.value)
			_add_mod_line(text, AFFIX_COLOR)
	if slate.sockets > 0:
		_add_separator()
		_add_stat_line("Lens sockets: %d / %d" % [slate.lenses.size(), slate.sockets])
		for lens in slate.lenses:
			_add_mod_line("%s: %s" % [lens.display_name, lens.radius_text()], LENS_COLOR)
			# Its rolled modifiers count on the Slate at face value.
			for affix in lens.affixes:
				_add_mod_line(_affix_text(affix, _showing_alt), SOCKETED_COLOR)
	if not footer_lines.is_empty():
		_add_separator()
		for line in footer_lines:
			_add_mod_line(line, HINT_COLOR)
	if slate.implicit_flavor_text != "":
		_add_separator()
		_add_flavor(slate.implicit_flavor_text)

## ---- Craft refresh -------------------------------------------------

## Re-renders after a craft on the shown item, so the marks stay current
## while the tooltip is up.
func _connect_craft_refresh() -> void:
	if not EventBus.craft_completed.is_connected(_on_craft_completed):
		EventBus.craft_completed.connect(_on_craft_completed)

func _on_craft_completed(target: Resource, _result: Variant) -> void:
	if _showing_alt or not is_inside_tree():
		return
	if target == _current_item:
		_render_item(_current_item)
	elif target == _current_slate:
		_render_slate(_current_slate)

## Patch v3.8 Section 4: Motion Value/Predicted Damage/Scaling Grade
## removed from the main card (Scaling Grade moved to Alt Info); Cast
## Type added; status effects now show their real display name
## (Constants.STATUS_EFFECT_NAME), not the raw id.
## "+6 Strength (+6.4 Strength)": an attribute line with its chain-boosted
## value. Other lines count at face value, so they're shown as written.
func _slate_mod_text(mod: SlateModifier, slate: Slate) -> String:
	var key := mod.stat_key
	if not EquipmentComponent.AFFIX_STAT_KEYS.has(key):
		return mod.description + (_lensed_suffix(mod.value) if EquipmentComponent.is_misc_key(StatKeys.canonical(key)) else "")
	var amplifier := slate_amplifier if slate_amplifier >= 0.0 else ChainCalculator.lone_multiplier(slate)
	var stat_name: String = Constants.Stat.keys()[EquipmentComponent.AFFIX_STAT_KEYS[key]].capitalize()
	var base := mod.description
	var label_at := base.rfind(" (")
	if label_at > 0 and base.ends_with(" Stat)"):
		base = base.substr(0, label_at)
	return "%s (%+.1f %s)" % [base, mod.value * amplifier, stat_name]

## " (13.2 with Lenses)" when a Lens in range makes this line stronger.
func _lensed_suffix(value: float) -> String:
	if is_equal_approx(slate_misc_amplifier, 1.0):
		return ""
	var text := ("%.2f" % (value * slate_misc_amplifier)).rstrip("0").rstrip(".")
	return " (%s with Lenses)" % text

func _render_ability(ability: Ability, stat_sheet: StatSheet) -> void:
	_clear()
	# Web conversions (Withering Scythe, Molten Core...) change the type the card shows.
	ability = PlayerAbilityCast.web_variant(ability)
	var element_color: Color = Constants.DAMAGE_TYPE_COLOR.get(ability.damage_type, AFFIX_COLOR)
	_set_card_style(element_color, ABILITY_BG, ABILITY_CORNER_RADIUS, ABILITY_BORDER_WIDTH)
	_add_title(ability.display_name, element_color)
	var sheet := stat_sheet if stat_sheet else _stat_sheet_for_card()
	# Tags beside the level when they fit, else on their own line under it.
	var tags := ", ".join(ability.get_tag_names())
	var level := _spell_level_text(ability, sheet)
	var font := AetherStyle.serif_text()
	if AetherStyle.text_width(font, tags, MOD_FONT) + AetherStyle.text_width(font, level, MOD_FONT) + 16.0 <= _width:
		_add_leader_row(tags, TAG_COLOR, level, STAT_COLOR)
	else:
		_add_leader_row("Skill" if ability.is_skill else "Spell", TAG_COLOR, level, STAT_COLOR)
		_add_mod_line(tags, TAG_COLOR, SMALL_FONT)
	if ability.is_skill:
		_add_mod_line("Requires %s" % ("any melee weapon" if ability.skill_weapon_types.is_empty() else ", ".join(ability.skill_weapon_types)), STAT_LABEL_COLOR, SMALL_FONT)
	_mark_header()
	_add_separator()
	_add_spell_damage_line(ability, sheet)
	# Two per row, WoW-style: "8 Mana ... 4.5m range".
	var cells: Array[String] = ["%.0f Mana" % ability.get_mana_cost(sheet)]
	if ability.get_radius(sheet) > 0.0:
		cells.append("%.1fm range" % ability.get_radius(sheet))
	cells.append(_get_cast_type_label(ability))
	if ability.cooldown_seconds > 0.0:
		cells.append("%.1fs cooldown" % ability.get_effective_cooldown(sheet))
	if ability.has_tag(Ability.TAG_LIMIT):
		cells.append("Limit %d" % ability.get_limit(sheet))
	cells.append("%s%% crit" % _format_num(snapped(ability.get_crit_chance(sheet) * 100.0, 0.1)))
	for i in range(0, cells.size(), 2):
		_add_leader_row(cells[i], STAT_COLOR, cells[i + 1] if i + 1 < cells.size() else "", STAT_COLOR)
	_add_overcap_lines(ability, sheet)
	if ability.applies_status_effects.size() > 0:
		var effect_names := ability.applies_status_effects.map(
			func(id): return Constants.STATUS_EFFECT_NAME.get(id, id)
		)
		_add_mod_line("%.0f%% chance to apply %s" % [ability.status_chance * 100.0, ", ".join(effect_names)], STAT_COLOR)
	var tree := get_tree() if is_inside_tree() else null
	var player: Player = (tree.get_first_node_in_group("player") as Player) if tree else null
	var effects := SpellEffectText.lines(ability, sheet, player)
	if not effects.is_empty():
		_add_separator()
		for line in effects:
			_add_mod_line(line, AFFIX_COLOR)
	if ability.description != "":
		_add_separator()
		_add_flavor(ability.description)
	if ability_hint != "":
		var hint := Label.new()
		hint.text = ability_hint
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hint.add_theme_font_size_override("font_size", 13)
		hint.add_theme_color_override("font_color", AetherStyle.GOLD)
		hint.custom_minimum_size = Vector2(_width, 0)
		_content().add_child(hint)

const SpellEffectText := preload("res://data/abilities/spell_effect_text.gd")
const TAG_COLOR := Color(0.72, 0.67, 0.6)
const OVERCAP_COLOR := Color(1.0, 0.78, 0.35)

## "Level 7" or "Level 22 (20 +2)" when gear adds levels.
func _spell_level_text(ability: Ability, stat_sheet: StatSheet) -> String:
	var effective := ability.get_effective_level(stat_sheet)
	if effective == ability.level:
		return "Level %d" % ability.level
	return "Level %d (%d %+d)" % [effective, ability.level, effective - ability.level]

## "<Type> Damage: min to max" - the spell's own base damage at its current
## level; the value turns blue when stats/gear modify it. Skipped for
## non-damaging spells (Blink, Purge).
func _add_spell_damage_line(ability: Ability, stat_sheet: StatSheet) -> void:
	if not ability.deals_damage():
		return
	var label := "%s Damage" % Constants.DAMAGE_TYPE_NAME.get(ability.damage_type, "?")
	var color: Color = Constants.DAMAGE_TYPE_COLOR.get(ability.damage_type, Color.WHITE)
	var base := ability.get_base_damage_range(stat_sheet)
	var line := {"label": label, "lo": base.x, "hi": base.y, "color": color}
	if stat_sheet:
		var boosted := ability.predict_damage_range(stat_sheet)
		if not boosted.is_equal_approx(base):
			line["boosted_lo"] = boosted.x
			line["boosted_hi"] = boosted.y
	var text := "%s to %s" % [damage_text(line.get("boosted_lo", base.x)), damage_text(line.get("boosted_hi", base.y))]
	_add_mod_line("%s %s" % [text, label], MODIFIED_VALUE_COLOR if line.has("boosted_lo") else color)

func _add_overcap_lines(ability: Ability, stat_sheet: StatSheet) -> void:
	var over := ability.get_levels_over_cap(stat_sheet)
	if over <= 0:
		return
	_add_separator()
	_add_mod_line("Beyond level %d (+%d):" % [Ability.MAX_LEVEL, over], OVERCAP_COLOR)
	if ability.deals_damage():
		_add_mod_line("Next level adds %d%% of a level's Damage" % roundi(Ability.next_level_steps(ability.get_effective_level(stat_sheet)) * 100.0), OVERCAP_COLOR)
	_add_mod_line("%d%% reduced Cooldown" % roundi(over * Ability.OVERCAP_COOLDOWN_REDUCTION * 100.0), OVERCAP_COLOR)
	if ability.has_tag(Ability.TAG_AREA):
		_add_mod_line("%d%% increased Area" % roundi(over * Ability.OVERCAP_AREA * 100.0), OVERCAP_COLOR)
	if ability.has_tag(Ability.TAG_DURATION):
		_add_mod_line("%d%% increased Duration" % roundi(over * Ability.OVERCAP_DURATION * 100.0), OVERCAP_COLOR)
	if ability.has_tag(Ability.TAG_PROJECTILE):
		_add_mod_line("%d%% increased Projectile Speed" % roundi(over * Ability.OVERCAP_PROJECTILE_SPEED * 100.0), OVERCAP_COLOR)
	if ability.has_tag(Ability.TAG_LIMIT) and over / Ability.OVERCAP_LEVELS_PER_LIMIT > 0:
		_add_mod_line("+%d to Limit" % (over / Ability.OVERCAP_LEVELS_PER_LIMIT), OVERCAP_COLOR)

func _get_cast_type_label(ability: Ability) -> String:
	match ability.cast_type:
		Ability.CastType.INSTANT:
			return "Instant"
		Ability.CastType.CAST_TIME:
			# With the character's Cast Speed and the spell's own web.
			return "%.2fs cast" % ability.get_cast_time(_stat_sheet_for_card())
		Ability.CastType.CHANNELED:
			return "Channeled"
	return "Instant"

## Patch v3.8 Section 5. Replaces the whole card content in place - no
## title/badge/border, just the requested lines, so it's visually obvious
## this is a different mode, not a taller version of the normal card.
## Roll-time code (ItemRoller/CraftingSystem) bakes " (Tier N)" into
## ItemAffix.description, so the main card can't just print it as-is: the
## main view strips the suffix, Alt Info restores it from affix.tier. Done
## here at display time rather than at the source so items already saved
## with the suffix are handled too. Implicits never carry a tier.
const TIER_SUFFIX := " (Tier "

func _affix_text(affix: ItemAffix, show_tier: bool) -> String:
	var text := affix.description
	var tier_at := text.rfind(TIER_SUFFIX)
	if tier_at != -1 and text.ends_with(")"):
		text = text.substr(0, tier_at)
	if affix.value_high > 0.0:
		return _flat_text(affix, show_tier)
	# Tiers show in their own column (_add_affix_row), not in the text.
	if show_tier and not affix.is_implicit and affix.value_max > affix.value_min:
		text = _with_range(text, affix)
	return text

## "Adds 12 to 140 Lightning Damage"; Alt adds each end's range.
func _flat_text(affix: ItemAffix, show_range: bool) -> String:
	var type := FlatDamage.type_of_key(affix.stat_key)
	var local := FlatDamage.is_local_key(affix.stat_key)
	if not show_range or type == -1:
		return affix.description if type == -1 else FlatDamage.text(type, affix.value, affix.value_high, local)
	return "Adds %d(%d-%d) to %d(%d-%d) %s Damage%s" % [roundi(affix.value), roundi(affix.value_min), roundi(affix.value_max),
		roundi(affix.value_high), roundi(affix.value_high_min), roundi(affix.value_high_max), FlatDamage.type_name(type), "" if local else " to Attacks"]

static var _number_regex: RegEx

## Puts the roll range right after the rolled number: "+23(20-25) Strength".
func _with_range(text: String, affix: ItemAffix) -> String:
	if is_equal_approx(affix.value_min, affix.value_max) or affix.value_max == 0.0:
		return text
	if _number_regex == null:
		_number_regex = RegEx.create_from_string("\\d+(\\.\\d+)?")
	var m := _number_regex.search(text)
	# A whole-number roll gets a whole-number range: "+12(10-13)", not "(10.2-12.8)".
	var whole := m != null and not m.get_string().contains(".")
	var lo := roundf(affix.value_min) if whole else affix.value_min
	var hi := roundf(affix.value_max) if whole else affix.value_max
	var range_text := "(%s-%s)" % [_format_num(lo), _format_num(hi)]
	if m == null:
		return "%s %s" % [text, range_text]
	return text.substr(0, m.get_end()) + range_text + text.substr(m.get_end())

const STANCE_COLOR := Color(0.95, 0.8, 0.5)

## The weapon's stance(s) - what holding RMB does with it.
## Stance section. Compact (main card): the selected page only, as
## "Stance: Name ... cooldown" plus one line of what it does. Full (Alt):
## every page, with its description too.
func _add_stance_lines(w: Weapon, compact: bool = false) -> void:
	_add_moveset_lines(w)
	var pages: Array[int] = []
	if w.is_conduit:
		if not StanceInfo.for_conduit(w).is_empty():
			pages.append(0)
	else:
		for page in 2:
			var info := StanceInfo.for_weapon(w, page)
			if not info.is_empty() and (page == 0 or info["name"] != StanceInfo.for_weapon(w, 0).get("name", "")):
				pages.append(page)
	if pages.is_empty():
		return
	if compact:
		pages = [GameState.stance_page if pages.has(GameState.stance_page) else pages[0]]
	_add_separator()
	for page in pages:
		var info := StanceInfo.for_conduit(w) if w.is_conduit else StanceInfo.for_weapon(w, page)
		var label := "Stance" if pages.size() == 1 else "Stance %s" % ["A", "B"][page]
		_add_leader_row("%s: %s" % [label, info["name"]], STANCE_COLOR, StanceInfo.cooldown_text(w, page), STAT_COLOR)
		var effect := StanceInfo.effect_line(w, page)
		_add_flavor_line(effect)
		if not compact and effect != info["desc"]:
			_add_flavor_line(info["desc"])

## The moveset's name and its two LMB chains, for weapons that have a named one.
func _add_moveset_lines(w: Weapon) -> void:
	var moveset_name := MovesetCatalog.display_name(w)
	if moveset_name == "":
		return
	var ms := MovesetCatalog.get_moveset(w.weapon_type, {}, WeaponStance.moveset_id_for(w))
	var names := func(chain: Array[MeleeMove]) -> String:
		return ", ".join(chain.map(func(m: MeleeMove) -> String: return m.move_name.to_lower()))
	_add_separator()
	_add_leader_row("Moveset: %s" % moveset_name, STANCE_COLOR, "", STAT_COLOR)
	_add_flavor_line("Tap: %s. Hold: %s." % [names.call(ms.light), names.call(ms.heavy)])

## A small dim centred line (stance effects).
func _add_flavor_line(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(_width, 0)
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", STAT_LABEL_COLOR)
	_content().add_child(label)

## Alt view's modifier rows: implicits, then each explicit with its slot tag
## on the left and roll position on the right.
func _add_alt_affix_tiers(item: Item) -> void:
	var implicits := item.affixes.filter(func(a: ItemAffix): return a.is_implicit)
	var explicits := item.affixes.filter(func(a: ItemAffix): return not a.is_implicit)
	if not implicits.is_empty():
		_add_separator()
		for affix: ItemAffix in implicits:
			_add_affix_row("Implicit", StatKeys.implicit_text(affix), "", IMPLICIT_COLOR)
	if not explicits.is_empty():
		_add_separator()
		var color := UNIQUE_MOD_COLOR if item.rarity >= Constants.ItemRarity.UNIQUE else AFFIX_COLOR
		for affix: ItemAffix in explicits:
			_add_alt_affix_row(affix, item, color)

func _add_alt_affix_row(affix: ItemAffix, owner: Item, color: Color, font_size: int = MOD_FONT) -> void:
	# Tierless (ModRange): how high in its item-level range the roll landed.
	var pct := ModRange.roll_percent(affix) if not affix.is_implicit else -1
	var tier := "%d%%" % pct if pct >= 0 else ""
	_add_affix_row(_slot_tag(affix, owner), _affix_text(affix, true), tier, color, font_size)

## "Prefix"/"Suffix"; Uniques have no prefix/suffix split.
func _slot_tag(affix: ItemAffix, owner: Item) -> String:
	if owner.rarity >= Constants.ItemRarity.UNIQUE:
		return ""
	return "Prefix" if affix.is_prefix else "Suffix"

const SLOT_TAG_WIDTH := 46.0
const TIER_WIDTH := 30.0

## One Alt modifier row: slot tag | text with its range | tier.
func _add_affix_row(tag: String, text: String, tier: String, color: Color, font_size: int = MOD_FONT) -> void:
	var row := AffixRow.new()
	row.tag = tag
	row.text = text
	row.tier = tier
	row.add_theme_constant_override("separation", 4)
	var tag_label := Label.new()
	tag_label.custom_minimum_size = Vector2(SLOT_TAG_WIDTH, 0)
	tag_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if tag != "":
		tag_label.text = tag
		tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_label.add_theme_font_override("font", AetherStyle.serif_text())
		tag_label.add_theme_font_size_override("font_size", 11)
		tag_label.add_theme_color_override("font_color", STAT_LABEL_COLOR)
		tag_label.add_theme_stylebox_override("normal", AetherStyle.glass_box(Color(STAT_LABEL_COLOR, 0.35), Color(1, 1, 1, 0.04), 1, 2.0))
	row.add_child(tag_label)
	var body := _make_text_label(text, color, font_size)
	body.custom_minimum_size = Vector2(_width - SLOT_TAG_WIDTH - TIER_WIDTH - 8.0, 0)
	row.add_child(body)
	var tier_label := Label.new()
	tier_label.text = tier
	tier_label.custom_minimum_size = Vector2(TIER_WIDTH, 0)
	tier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tier_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tier_label.size_flags_vertical = Control.SIZE_FILL
	tier_label.add_theme_font_override("font", AetherStyle.numbers())
	tier_label.add_theme_font_size_override("font_size", 14)
	tier_label.add_theme_color_override("font_color", STAT_LABEL_COLOR)
	row.add_child(tier_label)
	_content().add_child(row)

## Alt modifier row; ItemText copies it as one line.
class AffixRow extends HBoxContainer:
	var tag: String
	var text: String
	var tier: String

	func plain_text() -> String:
		var out := text
		var extra := " ".join([tag, tier].filter(func(s: String): return s != ""))
		return out + ("  [%s]" % extra if extra != "" else "")

## Main card, one line per stat: modifiers feeding the same stat add up (two
## Intellect rolls read as one), and a hybrid splits into its parts so they
## merge too. Alt keeps every modifier separate.
func _merged_explicit_lines(item: Item) -> Array[String]:
	var totals: Dictionary = {}  # stat -> [template, total, first affix]
	var order: Array[String] = []
	for affix: ItemAffix in item.affixes:
		if affix.is_implicit:
			continue
		for part in _line_parts(affix):
			if not totals.has(part[0]):
				totals[part[0]] = [part[1], 0.0, affix]
				order.append(part[0])
			totals[part[0]][1] += part[2]
	var lines: Array[String] = []
	for stat in order:
		var entry: Array = totals[stat]
		lines.append(StatText.describe_value(entry[0], stat, entry[1]) if entry[0] != "" else _affix_text(entry[2], false))
	return lines

## Letter-spaced small caps between sections.
func _add_section_heading(text: String) -> void:
	var label := Label.new()
	label.text = AetherStyle.spaced(text.to_upper())
	label.add_theme_font_override("font", AetherStyle.title())
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", STAT_LABEL_COLOR)
	_content().add_child(label)

## [stat, template, value] for each stat a modifier feeds. One without a known
## template (Uniques, corruption implicits) keeps its own line.
func _line_parts(affix: ItemAffix) -> Array:
	var template := ModRoller.template_for(affix)
	if template == "":
		return [["#%d" % affix.get_instance_id(), "", affix.value]]
	if affix.key() == "local_hybrid_weapon_damage":
		var flat := maxf(roundf(affix.value * StatText.HYBRID_FLAT_PER_PERCENT), 1.0)
		return [["local_increased_weapon_damage", "+%d%% increased Weapon Damage", affix.value], ["local_flat_weapon_damage", "Adds %d to %d Weapon Damage", flat]]
	return [[affix.key(), template, affix.value]]

## Alt keeps the card's name plate, with the item level in the subtitle.
func _add_alt_header(item: Item) -> void:
	var rarity_color: Color = item.display_color()
	_add_title(item.display_name, rarity_color)
	_add_subtitle("%s  ·  Item Level %d" % [_item_type_line(item), item.item_level])
	_add_separator()

func _render_alt_info() -> void:
	_clear()
	if _current_item != null:
		_add_alt_header(_current_item)
	if _current_item is Weapon:
		var w := _current_item as Weapon
		if w.honed:
			_add_stat_line("Honed: +%d%% base damage" % roundi((Weapon.HONED_DAMAGE_MULTIPLIER - 1.0) * 100.0))
		for line in _requirement_lines(w):
			_add_stat_line(line)
		_add_stance_lines(w)
		_add_alt_affix_tiers(w)
	elif _current_item != null:
		for line in _requirement_lines(_current_item):
			_add_stat_line(line)
		_add_alt_affix_tiers(_current_item)
	if _current_item != null:
		_add_crafted_lines(_current_item)
	elif _current_slate != null:
		_render_slate(_current_slate)  # Slates have no extra detail yet
	elif _current_ability != null:
		var base := _current_ability.get_base_damage_range()
		_add_stat_line("Level 1 Damage: %.0f to %.0f" % [_current_ability.base_damage_min, _current_ability.base_damage_max])
		_add_stat_line("Level %d Base Damage: %.0f to %.0f" % [_current_ability.level, base.x, base.y])
		if not _current_ability.is_skill:
			var per := _current_ability.get_damage_per_level()
			_add_stat_line("Damage per Level: %.1f to %.1f" % [per.x, per.y])
			var next := per * Ability.next_level_steps(_current_ability.level)
			_add_stat_line("Next level: +%.1f to %.1f damage" % [next.x, next.y])

## Bug fix (2026-09-06, user-reported): returned null whenever no Player
## node is in the scene tree at hover time, leaving the blue stat
## contribution number blank/zero. GameState.player_stat_sheet is the same
## StatSheet instance Player.gd assigns itself to at boot (autoloads/
## GameState.gd:31) - a reliable fallback for exactly this gap.
## Display-only twin of EquipmentComponent._requirement_block_reason(), from
## GameState.player_level so shop/menu contexts get a real answer.
func _check_requirements_met(item: Item) -> bool:
	return ItemRequirements.block_reason(item, GameState.player_level) == ""

## Shared between the Alt Info panel (always shown) and the main card
## (shown only when unmet, in red - see _render_item()).
func _requirement_lines(item: Item) -> Array[String]:
	var lines: Array[String] = []
	var req := ItemRequirements.of(item)
	if req["level"] > 1:
		lines.append("Requires Level %d" % req["level"])
	return lines

## Bug fix (2026-09-06, user-reported): returned null whenever no Player
## node is in the scene tree at hover time, leaving the blue stat
## contribution number blank/zero. The real trigger turned out to be
## narrower than "shop/menu contexts" - ItemSlotButton._make_custom_
## tooltip() calls display_item() on a freshly-instantiate()'d ItemCard
## BEFORE returning it, i.e. before Godot's tooltip system ever adds the
## card to the SceneTree, so get_tree() itself is null at that exact
## moment for EVERY hover, not just ones with no Player. Guarding only
## "is player null" (the brief's own proposed fix) still crashes on the
## unconditional get_tree() call before ever reaching that check - the
## tree itself has to be checked first. GameState.player_stat_sheet is
## the same StatSheet instance Player.gd assigns itself to at boot
## (autoloads/GameState.gd:31), a reliable fallback either way.
func _stat_sheet_for_card() -> StatSheet:
	# is_inside_tree() first: get_tree() on a node outside the tree returns
	# null but also prints an engine error with a backtrace - on every
	# tooltip build, since tooltip cards are built before being added.
	var tree := get_tree() if is_inside_tree() else null
	var player: Player = (tree.get_first_node_in_group("player") as Player) if tree else null
	if player:
		return player.stat_sheet
	return GameState.player_stat_sheet as StatSheet

## "<Type> Damage: lo to hi" - the item's own per-hit range, in the type it
## deals (its Infusion if infused): the base in white, or in blue with this
## item's flat added damage and local increased Weapon Damage applied. The
## character's Strength is deliberately NOT included - the card shows the
## item, the character screen shows damage with stats. Primary damage type
## always shown; extra lines only for a
## "gain_as_damage" affix.
func _build_attack_power_lines(weapon: Weapon) -> Array:
	var lines := []
	var local_mult := weapon.get_local_multiplier("local_increased_weapon_damage") * weapon.get_quality_multiplier()
	var range := weapon.get_base_range()
	var added := weapon.get_flat_added_damage()
	var primary_color: Color = Constants.DAMAGE_TYPE_COLOR.get(weapon.get_damage_type(), Color.WHITE)
	lines.append({
		"label": "%s Damage" % Constants.DAMAGE_TYPE_NAME.get(weapon.get_damage_type(), "?"),
		"lo": range.x,
		"hi": range.y,
		"color": primary_color,
	})
	for affix in weapon.affixes:
		if affix.stat_key == "gain_as_damage" and affix.damage_type != -1:
			var color: Color = Constants.DAMAGE_TYPE_COLOR.get(affix.damage_type, Color.WHITE)
			lines.append({
				"label": "%s Damage" % Constants.DAMAGE_TYPE_NAME.get(affix.damage_type, "?"),
				"lo": range.x * (affix.value / 100.0),
				"hi": range.y * (affix.value / 100.0),
				"color": color,
			})
	lines[0]["boosted_lo"] = (range.x + added.x) * local_mult
	lines[0]["boosted_hi"] = (range.y + added.y) * local_mult
	for line in lines.slice(1):
		line["boosted_lo"] = line["lo"] * local_mult
		line["boosted_hi"] = line["hi"] * local_mult
	# This weapon's own "Adds X to Y <Type> Damage": on the primary line when
	# it's the same type, else its own line (blue: it all comes from mods).
	var typed := weapon.get_local_typed_damage()
	for t: int in typed:
		var v: Vector2 = typed[t] * local_mult
		if t == weapon.get_damage_type():
			lines[0]["boosted_lo"] += v.x
			lines[0]["boosted_hi"] += v.y
			continue
		lines.append({
			"label": "%s Damage" % Constants.DAMAGE_TYPE_NAME.get(t, "?"),
			"lo": 0.0, "hi": 0.0, "boosted_lo": v.x, "boosted_hi": v.y,
			"color": Constants.DAMAGE_TYPE_COLOR.get(t, Color.WHITE),
		})
	# Shotguns: show what ONE pellet hits for, times the pellet count.
	if weapon.is_ranged and weapon.pellet_count > 1:
		for line in lines:
			for key in ["lo", "hi", "boosted_lo", "boosted_hi"]:
				line[key] = line[key] / weapon.pellet_count
			line["pellets"] = weapon.pellet_count
	return lines

## Small hits (low-level full-auto guns, single pellets) keep a decimal so
## they don't read as 0 to 1.
static func damage_text(value: float) -> String:
	return "%.1f" % value if value < 10.0 and not is_equal_approx(value, roundf(value)) else "%.0f" % value

## "Label: value" - one value only. When modified_text is non-empty and
## differs from base_text (a mod on this item changes it), the modified
## value replaces the base one and is shown in blue; otherwise the base
## value in white.
func _add_value_line(label: String, label_color: Color, base_text: String, modified_text: String = "") -> void:
	var is_modified := modified_text != "" and modified_text != base_text
	_add_leader_row(label, label_color, modified_text if is_modified else base_text, MODIFIED_VALUE_COLOR if is_modified else STAT_COLOR)

## Crit Chance, Spell Power, and Attack/Cast Speed, each with its local mod
## (v4.10) shown as a blue modified value. Local weapon damage and crit
## (Weapon._base_hit()), attack speed (Player.get_action_speed_multiplier())
## and a primary Conduit's spell damage and cast speed are all real.
func _add_weapon_value_lines(w: Weapon) -> void:
	if w.is_conduit and w.get_conduit_spell_damage_bonus() > 0.0:
		_add_value_line("Spell Damage", STAT_COLOR, "+%.0f%%" % w.get_conduit_spell_damage_bonus())
	var cast_speed := w.get_local_multiplier("local_increased_cast_speed")
	if cast_speed > 1.0:
		_add_value_line("Cast Speed", STAT_COLOR, "1.00", "%.2f" % cast_speed)

## "155 to 233 Fire Damage ... Speed 1.20", then "(53.9 damage per second)
## ... Crit 5%". Values in blue when a mod on the item changes them.
func _add_weapon_damage_rows(w: Weapon) -> void:
	var base_speed := WeaponSpeed.attacks_per_second(w, false)
	var speed := WeaponSpeed.attacks_per_second(w)
	var per_hit := 0.0
	var lines := _build_attack_power_lines(w)
	for i in lines.size():
		var line: Dictionary = lines[i]
		var suffix := " x%d" % line["pellets"] if line.has("pellets") else ""
		var base_text := "%s to %s%s" % [damage_text(line["lo"]), damage_text(line["hi"]), suffix]
		var text := base_text
		if line.has("boosted_lo"):
			text = "%s to %s%s" % [damage_text(line["boosted_lo"]), damage_text(line["boosted_hi"]), suffix]
			per_hit += (float(line["boosted_lo"]) + float(line["boosted_hi"])) / 2.0 * int(line.get("pellets", 1))
		else:
			per_hit += (float(line["lo"]) + float(line["hi"])) / 2.0 * int(line.get("pellets", 1))
		var color: Color = MODIFIED_VALUE_COLOR if text != base_text else line["color"]
		var right := "Speed %.2f" % speed if i == 0 else ""
		_add_leader_row("%s %s" % [text, line["label"]], color, right, MODIFIED_VALUE_COLOR if not is_equal_approx(speed, base_speed) else STAT_COLOR)
	var base_crit := _format_num(snapped(w.get_base_crit_chance() * 100.0, 0.1))
	var crit := _format_num(snapped(w.get_local_crit_chance() * 100.0, 0.1))
	_add_leader_row("(%.1f damage per second)" % (per_hit * speed), STAT_LABEL_COLOR, "Crit %s%%" % crit, MODIFIED_VALUE_COLOR if crit != base_crit else STAT_COLOR)

## "120 Armour", "25% Block Chance": in blue with this item's own flat and
## increased modifiers applied.
func _add_defence_value_lines(item: Item) -> void:
	for pair in [["armor", "Armour"], ["evasion", "Evasion"], ["ward", "Ward"]]:
		var base := float(item.get(pair[0] + "_value"))
		var local := item.get_local_defence(pair[0])
		if base > 0.0 or local > 0.0:
			_add_mod_line("%.0f %s" % [local, pair[1]], MODIFIED_VALUE_COLOR if roundi(local) != roundi(base) else STAT_COLOR)
	if item is Shield:
		var s := item as Shield
		var block := "%.0f" % (s.get_local_block_chance() * 100.0)
		_add_mod_line("%s%% Block Chance" % block, MODIFIED_VALUE_COLOR if block != "%.0f" % (s.block_chance * 100.0) else STAT_COLOR)

## Magazine ("current / reserve") and Reload lines for firearms; bows get a
## single Draw line instead (v4.7), since they have no magazine and
## unlimited arrows. A weapon with
## no reload time (the crossbow - its delay is its shot cycle) skips Reload.
func _ranged_info_lines(weapon: Weapon) -> Array[String]:
	var lines: Array[String] = []
	if weapon.get_draw_time() > 0.0:
		lines.append("Draw: %ss" % _format_num(weapon.get_draw_time()))
		return lines
	if not weapon.is_ranged or weapon.ammo_type == Constants.AmmoType.ARROW or weapon.magazine_size <= 0:
		return lines
	lines.append("Magazine: %d" % weapon.magazine_size)
	if weapon.reload_per_shell:
		lines.append("Reload: per shell")
	elif weapon.reload_time > 0.0:
		lines.append("Reload: %ss" % _format_num(weapon.reload_time))
	return lines

func _add_ammo_info_line(text: String) -> void:
	_add_stat_line(text)

func _format_num(v: float) -> String:
	return str(int(round(v))) if v == round(v) else "%.1f" % v

## "UNIQUE" / "MYTHIC" for those rarities, else "ITEM".
func _item_badge(item: Item) -> String:
	if not item.perks.is_empty():
		return "MONSTER INFREQUENT"
	if item.rarity == Constants.ItemRarity.MYTHIC:
		return "MYTHIC"
	if item.rarity == Constants.ItemRarity.UNIQUE:
		return "UNIQUE"
	if item.uses_crafted_rarity():
		return RarityText.crafted_name(item.crafted_rarity).to_upper()
	return "ITEM"

## [left, right] under the name: hands or slot, then the base type
## ("Two-Hand", "Claymore"); other items keep their type line on the left.
func _item_type_pair(item: Item) -> Array[String]:
	if item is Lens or item is FigmentItem:
		return [_item_type_line(item), ""]
	if item is Weapon:
		var w := item as Weapon
		if w.is_offhand and not w.is_main_hand:
			return ["Off Hand", w.weapon_type]
		return ["Two-Hand" if w.is_two_handed else "One-Hand", w.weapon_type]
	if item is Shield:
		return ["Off Hand", "Shield"]
	if item is Armor or item.is_equipment():
		var slot := String(Constants.EquipmentSlot.find_key(item.equip_slot)).capitalize()
		return [slot, ""]
	return [_item_type_line(item), ""]

func _item_type_line(item: Item) -> String:
	if item is Lens:
		return "Lens  ·  Radius %d" % (item as Lens).radius
	if item is Weapon:
		var w := item as Weapon
		if w.is_offhand and not w.is_main_hand:
			return "Offhand"
		var tags: Array[String] = []
		if w.is_two_handed:
			tags.append("Two-Handed")
		if w.is_ranged:
			tags.append("Ranged")
		return "%s%s" % [w.weapon_type, " (%s)" % ", ".join(tags) if tags.size() > 0 else ""]
	if item is Armor:
		return "Armour - %s" % String(Constants.EquipmentSlot.find_key(item.equip_slot)).capitalize()
	if item is Shield:
		return "Offhand"
	if item is FigmentItem:
		var fig := item as FigmentItem
		return "Figment - Depth %d" % fig.depth if fig.is_levelling() else "Figment - Tier %d" % fig.tier
	if item is SkillTome:
		return "Skill Tome"
	if item is StyleRecipe:
		return "Style Recipe"
	if item is MasterPlans:
		return "Master's Plans"
	if not item.is_equipment():
		return "Currency"
	return String(Constants.EquipmentSlot.find_key(item.equip_slot)).capitalize()

## Patch v3.8 Section 3: Scaling Grade and the raw damage/socket-count
## text lines moved out of here (Scaling Grade -> Alt Info, damage -> the
## weapon damage lines built separately, sockets -> the socket row;
## Spell Power/Crit Chance/speeds -> _add_weapon_value_lines(), v4.10) -
## this only covers what's left: Infused type and the shared item-level/
## requirement lines every item type shows.
func _item_stat_lines(item: Item) -> Array[String]:
	var lines: Array[String] = []
	if item is Weapon:
		var w := item as Weapon
		if w.infused_damage_type != -1:
			lines.append("Infused: %s" % Constants.DAMAGE_TYPE_NAME.get(w.infused_damage_type, "?"))
	elif item is FigmentItem:
		var m := item as FigmentItem
		if MapTileset.display_name_of(m.tileset_id) != "":
			lines.append("Area: %s (%s)" % [MapTileset.display_name_of(m.tileset_id), MapTileset.family_of(m.tileset_id).capitalize()])
		lines.append("Area Level %d" % m.area_level())
		if m.is_levelling():
			lines.append("Levelling stage (Depth %d of %d)" % [m.depth, AreaLevel.DEPTHS])
		else:
			lines.append("%s Band (Tiers %d-%d)" % [FigmentMods.band_name(m.tier), FigmentMods.band_range(m.band()).x, FigmentMods.band_range(m.band()).y])
		# Figments rolled before the mod pools (v4.72) carry these instead.
		if not is_equal_approx(m.enemy_damage_multiplier, 1.0):
			lines.append("Monster Damage: %.0f%%" % (m.enemy_damage_multiplier * 100.0))
		if not is_equal_approx(m.enemy_health_multiplier, 1.0):
			lines.append("Monster Life: %.0f%%" % (m.enemy_health_multiplier * 100.0))
		if m.is_hellscape:
			lines.append("Hellscape: Monster Life x%.1f, damage x%.1f, speed x%.1f" % [Constants.HELLSCAPE_LIFE_MULT, Constants.HELLSCAPE_DAMAGE_MULT, Constants.HELLSCAPE_SPEED_MULT])
		lines.append("Pack Size: +%.0f%%" % ((m.pack_size_multiplier - 1.0) * 100.0))
		# Added to the player's own Item Rarity on every kill here (Loot.multipliers()).
		lines.append("Item Rarity: +%.0f%%" % ((m.loot_rarity_multiplier - 1.0) * 100.0))
		if not m.is_levelling() and not FigmentProgress.is_band_completed(m.tileset_id, m.band()):
			lines.append("First %s clear in this band: +1 Figment Tree point" % (MapTileset.display_name_of(m.tileset_id) if MapTileset.display_name_of(m.tileset_id) != "" else "clear"))
	return lines

## Removed now, not just queued: a queued child still counts toward this
## frame's size, which made the card jump when its content changed.
func _clear() -> void:
	_width = CARD_WIDTH
	_header_node = null
	for child in _content().get_children():
		_content().remove_child(child)
		child.queue_free()

## A plain dark plate with a thin frame (gold for items, red when the player
## can't use it, the Slate/element colour otherwise). Higher crafted tiers
## add inner lines in the accent colour.
func _set_card_style(accent: Color, bg_color: Color, corner_radius: int, border_width: int, frame: Color = Color(0, 0, 0, 0)) -> void:
	_set_rarity_fx(-1, accent)
	_accent = accent
	_frame = frame if frame.a > 0.0 else accent
	_frame_lines = 1
	var box := StyleBoxFlat.new()
	box.bg_color = Color(bg_color.r * 0.6, bg_color.g * 0.6, bg_color.b * 0.6, 0.94)
	box.border_color = Color(_frame, 0.8)
	box.set_border_width_all(1 if corner_radius <= ITEM_CORNER_RADIUS else maxi(border_width - 1, 1))
	box.set_corner_radius_all(mini(corner_radius, 8))
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 6
	add_theme_stylebox_override("panel", box)
	queue_redraw()

var _accent: Color = AetherStyle.GOLD
var _frame: Color = AetherStyle.GOLD
## Frame lines; higher crafted tiers draw more (the first is the border).
var _frame_lines := 1

const RARITY_FX_SHADER := preload("res://shaders/item_card_rarity.gdshader")
## Falling motes over the name block for Celestial, Divine and Mythic items.
var _rarity_fx: ColorRect = null

## 0 Celestial, 1 Divine, 2 Mythic, -1 none.
func _rarity_fx_mode(item: Item) -> int:
	if item.rarity == Constants.ItemRarity.MYTHIC:
		return 2
	if item.uses_crafted_rarity():
		if item.crafted_rarity == Constants.CraftedRarity.DIVINE:
			return 1
		if item.crafted_rarity == Constants.CraftedRarity.CELESTIAL:
			return 0
	return -1

## The overlay fills the card (the PanelContainer sizes it); the shader only
## draws above header_end, which _draw keeps in step with the wash.
func _set_rarity_fx(mode: int, color: Color) -> void:
	if mode < 0:
		if _rarity_fx:
			_rarity_fx.visible = false
		return
	if _rarity_fx == null:
		_rarity_fx = ColorRect.new()
		_rarity_fx.name = "RarityFx"
		_rarity_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rarity_fx.material = ShaderMaterial.new()
		(_rarity_fx.material as ShaderMaterial).shader = RARITY_FX_SHADER
		add_child(_rarity_fx)
		move_child(_rarity_fx, 0)
	_rarity_fx.visible = true
	var fx_mat := _rarity_fx.material as ShaderMaterial
	fx_mat.set_shader_parameter("mode", mode)
	fx_mat.set_shader_parameter("tint", color)
	queue_redraw()

## The name block ends at this node: the rarity wash and gold rule stop here.
var _header_node: Control = null

func _mark_header() -> void:
	_header_node = _content().get_child(-1) as Control

func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		queue_redraw()

## The name block on a wash of the accent colour, closed by a gold rule that
## fades at both ends; gold corner brackets; crafted tiers add inner lines.
func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	if is_instance_valid(_header_node) and _header_node.is_inside_tree():
		var bottom := _header_node.global_position.y - global_position.y + _header_node.size.y + 4.0
		# One quad with per-corner colours: a smooth fade, no banding.
		var top := Color(_accent, 0.34)
		var low := Color(_accent, 0.06)
		draw_polygon(PackedVector2Array([Vector2(1, 1), Vector2(size.x - 1, 1), Vector2(size.x - 1, bottom), Vector2(1, bottom)]), PackedColorArray([top, top, low, low]))
		if _rarity_fx and _rarity_fx.visible:
			var fx_mat := _rarity_fx.material as ShaderMaterial
			fx_mat.set_shader_parameter("rect_size", _rarity_fx.size)
			fx_mat.set_shader_parameter("header_end", bottom - _rarity_fx.position.y)
		var clear := Color(AetherStyle.GOLD, 0.0)
		draw_polyline_colors(PackedVector2Array([Vector2(0, bottom), Vector2(size.x / 2.0, bottom), Vector2(size.x, bottom)]), PackedColorArray([clear, Color(AetherStyle.GOLD, 0.7), clear]), 1.0)
	AetherStyle.corner_frame(self, rect, AetherStyle.GOLD, 0.05, 1.5)
	for i in range(1, _frame_lines):
		draw_rect(rect.grow(-3.0 * i), Color(_accent, 0.3 + 0.15 * i), false, 1.0)

## A small line under the title naming the card's kind (Unique, Slate,
## Spell...); returns the row so flags (Corrupted) can follow it.
func _add_type_badge(text: String, color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.set_meta(&"badges", true)
	row.add_theme_constant_override("separation", 0)
	row.add_child(_make_badge(text, color, true))
	_content().add_child(row)
	return row

func _make_badge(text: String, color: Color, first: bool = false) -> Label:
	var badge := Label.new()
	badge.text = ("" if first else "  ·  ") + text.capitalize()
	badge.add_theme_font_override("font", AetherStyle.serif_text())
	badge.add_theme_font_size_override("font_size", SMALL_FONT)
	badge.add_theme_color_override("font_color", color)
	return badge

## The name always comes first, even when the kind line was added before it.
func _add_title(text: String, color: Color) -> void:
	var label := Label.new()
	label.add_theme_font_override("font", AetherStyle.title())
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(_width, 0)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", TITLE_FONT)
	label.add_theme_constant_override("line_spacing", LINE_SPACING)
	_content().add_child(label)
	var first := _content().get_child(0)
	if first != label and first.has_meta(&"badges"):
		_content().move_child(label, 0)

func _add_subtitle(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", AetherStyle.serif_text())
	label.add_theme_font_size_override("font_size", SMALL_FONT)
	label.add_theme_color_override("font_color", SUBTITLE_COLOR)
	_content().add_child(label)
	if _header_node == null:
		_header_node = label

## A small gap between sections (ItemText still copies it as a separator).
func _add_separator() -> void:
	var divider := CardDivider.new()
	divider.custom_minimum_size = Vector2(_width, 6)
	_content().add_child(divider)

## "Label: value" lines become a two-column row (label left, value right);
## anything else is a plain line.
func _add_stat_line(text: String) -> void:
	var split := text.find(": ")
	if split > 0:
		_add_leader_row(text.left(split), STAT_LABEL_COLOR, text.substr(split + 2), STAT_COLOR)
		return
	_add_mod_line(text, STAT_COLOR)

func _add_leader_row(label: String, label_color: Color, value: String, value_color: Color) -> void:
	var row := LeaderRow.new()
	row.label = label
	row.label_color = label_color
	row.value = value
	row.value_color = value_color
	row.custom_minimum_size = Vector2(_width, 18)
	_content().add_child(row)

func _add_mod_line(text: String, color: Color, font_size: int = MOD_FONT) -> void:
	_content().add_child(_make_text_label(text, color, font_size))

## A left-aligned, wrapping body line in the card's text weight.
func _make_text_label(text: String, color: Color, font_size: int = MOD_FONT) -> Label:
	var label := Label.new()
	label.text = text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(_width, 0)
	label.add_theme_font_override("font", AetherStyle.serif_text())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("line_spacing", LINE_SPACING)
	label.add_theme_color_override("font_color", color)
	return label

func _add_flavor(text: String) -> void:
	var label := Label.new()
	label.text = "\"%s\"" % text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(_width, 0)
	label.add_theme_font_override("font", AetherStyle.serif_italic())
	label.add_theme_font_size_override("font_size", MOD_FONT)
	label.add_theme_constant_override("line_spacing", LINE_SPACING)
	label.add_theme_color_override("font_color", FLAVOR_COLOR)
	_content().add_child(label)

## A gap between sections; draws nothing.
class CardDivider extends Control:
	pass

## Label on the left, value on the right.
class LeaderRow extends Control:
	var label: String
	var label_color: Color
	var value: String
	var value_color: Color

	static func _has_digit(s: String) -> bool:
		for c in s:
			if c >= "0" and c <= "9":
				return true
		return false

	func _draw() -> void:
		var font := AetherStyle.serif_text()
		var y := size.y - 4.0
		var shadow := Color(0, 0, 0, 0.85)
		AetherStyle.text(self, font, Vector2(1, y + 1), label, ItemCard.MOD_FONT, shadow)
		AetherStyle.text(self, font, Vector2(0, y), label, ItemCard.MOD_FONT, label_color)
		if value != "":
			# Values with a number use the HUD number face; words stay in the serif.
			var numeric := _has_digit(value)
			var face := AetherStyle.numbers() if numeric else font
			var px := ItemCard.MOD_FONT + (1 if numeric else 0)
			AetherStyle.text(self, face, Vector2(1, y + 1), value, px, shadow, HORIZONTAL_ALIGNMENT_RIGHT, size.x)
			AetherStyle.text(self, face, Vector2(0, y), value, px, value_color, HORIZONTAL_ALIGNMENT_RIGHT, size.x)

## "From the Unchartered Cutthroat" for a monster type; bosses are named
## ("From Aurelia"), and a name already starting with "The" isn't doubled
## ("From the Sealed King").
static func _perk_source_line(id: StringName, source: String) -> String:
	if source.begins_with("The "):
		return "From the %s" % source.substr(4)
	return ("From %s" if PerkCatalog.is_boss(id) else "From the %s") % source
