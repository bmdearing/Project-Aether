extends Node
## Current run/session state, and the live loadout source of truth
## SaveManager.gd serializes to disk - lets equip/ability changes survive
## a Hub<->Map scene reload (Player is a fresh instance every load) as
## well as an app restart.

const HUB_SCENE := "res://levels/hub/Hub.tscn"
const MAP_SCENE := "res://levels/generated_map/GeneratedMap.tscn"
const MAIN_MENU_SCENE := "res://ui/main_menu/MainMenu.tscn"
const WORLD_SCENE := "res://levels/world/World.tscn"

## Non-weapon defaults; weapons live in weapon sets.
const DEFAULT_EQUIPMENT_PATHS: Array[String] = [
	"res://data/armor/instances/padded_coat.tres",
]
## Set 1 starts empty.
const DEFAULT_WEAPON_SET_0_PATHS: Array[String] = [
	"res://data/weapons/instances/crude_greatsword.tres",
]
## Slot index = the ability_N hotkey; abilities start unequipped.
const DEFAULT_ABILITY_LOADOUT_PATHS: Array[String] = ["", "", "", ""]

var player_stat_sheet: Resource # StatSheet, assigned at runtime by Player.gd
var fate_board: Resource        # FateBoard, assigned at runtime
var player_equipment: Node      # EquipmentComponent, assigned at runtime by Player.gd

var debug_overlay_enabled: bool = true

## Gates MainMenu's "Continue Game" button and whether save_game() is a no-op.
var game_started: bool = false

var mouse_sensitivity: float = 0.0035
## Multiplied onto mouse_sensitivity while aiming a ranged weapon, and through a
## scope (which also slows the look by its zoom).
var aim_sensitivity: float = 1.0
var scope_sensitivity: float = 1.0
var invert_look: bool = false
## Held inputs that a press switches on and off instead: "sprint", "crouch",
## "aim" (RMB, ranged weapons), "stance" (RMB, the rest) -> true (HeldActions).
var toggles: Dictionary = {}
## When another window takes over (WindowFocus).
var pause_unfocused: bool = true
var mute_unfocused: bool = false
var master_volume: float = 1.0
## Mouse movement as the look turns with it.
func look_delta(relative: Vector2) -> Vector2:
	return Vector2(relative.x, -relative.y) if invert_look else relative

## Per-bus volume, 0-1 linear, by AudioManager.VOLUME_BUSES name.
var bus_volumes: Dictionary = {"Music": 1.0, "Effects": 1.0, "Ambience": 1.0, "Interface": 1.0}
var field_of_view: float = 80.0
var vsync: bool = true
## Draw item sockets on inventory art all the time, not just on hover.
var always_show_sockets: bool = true
## Never draw sockets on item art, even on hover (overrides the above).
var hide_sockets: bool = false
## Pale maps draw their clustered holes faint and sparse (trypophobia).
var reduce_hole_patterns: bool = false
## Camera walk bob, mouse sway and landing dip (hit kicks and shakes stay).
var camera_motion: bool = true
## Ink outlines and banded light (CelShading).
var cel_shading: bool = false
## Enemy nameplate options (Options > Nameplates); keys and defaults in
## NameplateOptions.DEFAULTS.
var nameplates: Dictionary = {}
## Graphics options (Settings > Graphics); keys and defaults in
## GraphicsOptions.DEFAULTS.
var graphics: Dictionary = {}

## Each entry is a resource_path String or a Dictionary
## (ItemSerializer.to_dict(), for rolled items with no path). Written by
## InventoryScreen via sync_equipment(), applied by Player._ready().
## Weapon-set slots are NOT in here - see weapon_set_refs below.
var equipment_refs: Array = DEFAULT_EQUIPMENT_PATHS.duplicate()

## Per-set primary/offhand refs, same shape as equipment_refs. Stored by
## index because an item can't tell which set it belongs to. Any weapon
## equip change must call sync_weapon_sets(), not just sync_equipment().
var weapon_set_refs: Array = [DEFAULT_WEAPON_SET_0_PATHS.duplicate(), []]
var active_weapon_set: int = 0

## Slot index = the ability_N hotkey; "" marks an empty slot.
var ability_loadout_paths: Array[String] = DEFAULT_ABILITY_LOADOUT_PATHS.duplicate()

## ability_id -> rank, for every ability ever upgraded.
var ability_levels: Dictionary = {}
## ability_id -> {web node id: points} (SkillWeb).
var skill_webs: Dictionary = {}

var player_level: int = 1
var player_xp: float = 0.0

## Each level above 1 grants this much of every stat (derived, not saved).
const STAT_GAIN_PER_LEVEL := 0.42

func get_level_stat_bonus() -> float:
	return (player_level - 1) * STAT_GAIN_PER_LEVEL

## Carried slot inventory and Hub stash. Holds every
## unequipped item, unplaced Slate and crafting currency the player owns;
## equipped gear lives on EquipmentComponent and placed Slates on the Fate Board.
## Bag slots after the fixed Backpack: the grade of the InventoryBag in each,
## -1 when empty. The inventory has one section per slot (bag_sections()).
var bags: Array[int] = empty_bags()
var inventory: SlotInventory = new_inventory()
var stash: Stash = Stash.create_default()
## Materials pouch: carried crafting materials (Accepts.POUCH). Its size is
## Constants.POUCH_SIZES[pouch_grade]; materials go here before the inventory.
var pouch_grade: int = 0
## Connections: the player's standing at each World Map node, node id ->
## {NodeLedger.FIELDS}. Read through NodeLedger.
var node_ledger: Dictionary = {}
var pouch: SlotInventory = new_pouch(0)

## Fate Board layout, kept current by sync_fate_board() and restored by
## Player on every scene load. Each entry: {"slate_ref": String resource_path (hand-authored palette
## Slate) or Dictionary (SlateSerializer data for a rolled drop),
## "origin": [x,y], "rotation_steps": int, "flipped": bool,
## "designated_ability_id": String ("" if none)}.
var fate_board_placements: Array = []
## FateBoard.LAYOUT_VERSION the placements were saved under (1: the old square board).
var fate_board_layout: int = FateBoard.LAYOUT_VERSION
## Star index (String) -> ItemSerializer data of the Lens set in that Star.
var fate_board_star_lenses: Dictionary = {}

## All money, in Copper (Coin.gd: 100 Copper = 1 Silver, 100 Silver = 1 Gold).
var coin: int = 0
## Whole Gold on top of `coin`; setting it keeps the Silver and Copper.
var gold: int:
	get:
		return floori(coin / float(Coin.COPPER_PER_GOLD))
	set(value):
		coin = value * Coin.COPPER_PER_GOLD + posmod(coin, Coin.COPPER_PER_GOLD)
## Seconds played on this character (counted while unpaused).
var play_time: float = 0.0
## The GearShop stock, kept until the player levels up or SHOP_RESTOCK_SECONDS
## of play pass. Null until first rolled.
var shop_stock: SlotInventory = null
var shop_stock_level: int = 0
var shop_stock_time: float = 0.0

## Character record, shown on the character sheet.
var player_name: String = ""
## Empty keeps the original hooded portrait for legacy characters.
var player_portrait: Dictionary = {}
## Campaign starts in the open world (World.tscn); Fragmented Reality in the Hub.
enum GameMode { CAMPAIGN, FRAGMENTED_REALITY }
var game_mode: GameMode = GameMode.FRAGMENTED_REALITY
## Campaign: where the player stands in the world, {"x", "y", "z", "yaw"}; empty = the start.
var world_spot: Dictionary = {}
## Campaign: which day it is; midnight starts the next (WorldRest).
var world_day: int = 1
## Campaign: regions and places already announced ("region:<id>", "place:<id>").
var world_discovered: Array = []
## Campaign: the world's simulated people (WorldSim.save_state()); empty = not populated yet.
var world_sim: Dictionary = {}
## Campaign: Aether Rifts fought (WorldRifts), id -> {"killed", "closed", "level"}.
var world_rifts: Dictionary = {}
## Campaign: creature ranges with kills (WorldWilds), id -> {"dead", "level", "at"}.
var world_wilds: Dictionary = {}
## Campaign: ruins whose chest is open (WorldRuins), id -> true.
var world_ruins: Dictionary = {}
## Campaign: quest areas (WorldQuestSites), id -> {"seen", "dead", "cleared", "level", "quiet"}.
var world_sites: Dictionary = {}
## Constellations found at their shrines, and the one attuned to ("" for none) (Constellations).
var constellations_found: Array = []
var attuned_constellation := ""
## Quest items fallen, carried or used (QuestItems), id -> {"state", "spot"}.
var quest_items: Dictionary = {}
## Hip lantern (HipLantern): seconds of light left in it, oil flasks carried, lit or not.
var lantern_oil := 1200.0
var lantern_flasks := 3
var lantern_lit := false
## Consumables (ConsumableEffects): the weapon oil {"id", "left" (combat seconds),
## "lo", "hi"} or {}, and elixir id -> seconds of play left.
var consumable_oil: Dictionary = {}
var consumable_elixirs: Dictionary = {}

## The scene a character plays from: the world in the Campaign, else the Hub.
func home_scene() -> String:
	return WORLD_SCENE if game_mode == GameMode.CAMPAIGN else HUB_SCENE

## Where the character last was, "hub" or "world" (saved; set by LoadingScreen on
## arrival). "" = a new character or an older save. Maps and arenas don't count:
## leaving the game there resumes at the place they were entered from.
var last_place := ""

## The scene Continue loads: where the character left off, whatever the mode.
func resume_scene() -> String:
	match last_place:
		"hub":
			return HUB_SCENE
		"world":
			return WORLD_SCENE
	return home_scene()

## Known styles, expertise, station upgrades (overhaul Phase D).
var crafting := CraftingProgress.new()
## Town demand (TownMarket): market id -> {good: [pressure, play_time]}.
var markets: Dictionary = {}
var deaths: int = 0
var kills: int = 0
## Pinnacle boss id (Pinnacle.BOSSES) -> times defeated.
var pinnacle_clears: Dictionary = {}

## Behaviors tab (inventory): RMB raises an equipped shield instead of
## entering the weapon stance; which stance page RMB uses.
var shield_on_rmb: bool = true
var stance_page: int = 0

## Ability ids unlocked via SkillTome or SpellTestShop.
var owned_ability_ids: Array[String] = []
## Booming Blade is a toggle that stays on across areas until cast again.
var booming_blade_on: bool = false
## Death Shroud, the same kind of toggle.
var death_shroud_on: bool = false
## Curses switched on as auras (their Hex Aura twist), by ability id.
var hex_auras: Array[String] = []
## Thunderstorm, Inner Power and Charged Reflexes: on until cast again.
var toggled_spells: Array[String] = []
## Reanimate and Restless Dead allies still standing, so they follow the player
## between areas (UndeadAlly). Each: {"definition", "level", "kind", "spell_level", "life"}.
var undead_allies: Array[Dictionary] = []

## First clears, "style_id:tier" -> times completed (FigmentProgress). Each
## key is one Figment Tree point.
var figment_completions: Dictionary = {}
## Deepest levelling Depth cleared (Fragmented Reality; AreaLevel.DEPTHS ends it).
var depth_cleared: int = 0
## Covenants state by order id (Covenants.state()).
var covenants: Dictionary = {}
## Open bounties (BountyBoard).
var bounties: Array = []
## True while a Pinnacle arena is loaded (Area Level 90).
var in_pinnacle: bool = false
## Allocated FigmentTreeNode.node_ids (the root is implicit).
var figment_tree_unlocked_nodes: Array[String] = []

func _ready() -> void:
	EventBus.figment_completed.connect(_on_figment_completed)
	add_child(BasePreloader.new())
	EventBus.player_died.connect(_on_player_died)
	EventBus.enemy_died.connect(func(_enemy): kills += 1)
	EventBus.enemy_died.connect(_on_enemy_died_bounty)
	EventBus.player_leveled_up.connect(QuestItems.on_level_up)

func _process(delta: float) -> void:
	if game_started:
		play_time += delta

func _on_figment_completed(figment: FigmentItem) -> void:
	if figment == null:
		return
	if figment.is_levelling():
		FigmentProgress.record_depth(figment.depth)
	else:
		FigmentProgress.record(figment.tileset_id, figment.tier)

## Records a spell's web after a change, for saving.
func store_skill_web(ability: Ability) -> void:
	if ability.web_points.is_empty():
		skill_webs.erase(ability.ability_id)
	else:
		skill_webs[ability.ability_id] = ability.web_points.duplicate()

func sync_equipment(equipment: EquipmentComponent) -> void:
	equipment_refs = equipment.get_all_equipped_refs()

func sync_weapon_sets(equipment: EquipmentComponent) -> void:
	weapon_set_refs = [equipment.get_weapon_set_refs(0), equipment.get_weapon_set_refs(1)]
	active_weapon_set = equipment.active_weapon_set

func sync_ability_loadout(loadout: AbilityLoadoutComponent) -> void:
	ability_loadout_paths = loadout.get_all_paths()

## Called by FateBoard on every placement change. Palette Slates are saved
## by path; rolled drops in full, since they're no longer in the inventory.
func sync_fate_board(board: FateBoard) -> void:
	var data := []
	for placement_id in board.placements:
		var p: FateBoard.PlacedSlateData = board.placements[placement_id]
		var slate_ref
		if p.slate.resource_path != "" and p.slate.lenses.is_empty():
			slate_ref = p.slate.resource_path
		else:
			slate_ref = SlateSerializer.to_dict(p.slate)
		data.append({
			"slate_ref": slate_ref,
			"origin": [p.origin.x, p.origin.y],
			"rotation_steps": p.rotation_steps,
			"flipped": p.flipped,
			"designated_ability_id": p.designated_ability_id,
		})
	fate_board_placements = data
	fate_board_layout = FateBoard.LAYOUT_VERSION
	var stars := {}
	for star in board.star_lenses:
		stars[str(star)] = ItemSerializer.to_dict(board.star_lenses[star])
	fate_board_star_lenses = stars

func reset_to_defaults() -> void:
	equipment_refs = DEFAULT_EQUIPMENT_PATHS.duplicate()
	weapon_set_refs = [DEFAULT_WEAPON_SET_0_PATHS.duplicate(), []]
	active_weapon_set = 0
	ability_loadout_paths = DEFAULT_ABILITY_LOADOUT_PATHS.duplicate()
	ability_levels = {}
	skill_webs = {}
	owned_ability_ids = []
	booming_blade_on = false
	death_shroud_on = false
	hex_auras = []
	toggled_spells = []
	undead_allies = []
	_reset_all_ability_levels()
	player_level = 1
	player_xp = 0.0
	fate_board_placements = []
	fate_board_layout = FateBoard.LAYOUT_VERSION
	fate_board_star_lenses = {}
	bags = empty_bags()
	inventory = new_inventory()
	stash = Stash.create_default()
	pouch_grade = 0
	node_ledger = {}
	pouch = new_pouch(0)
	coin = 0
	play_time = 0.0
	shop_stock = null
	shop_stock_level = 0
	shop_stock_time = 0.0
	player_name = ""
	player_portrait = {}
	game_mode = GameMode.FRAGMENTED_REALITY
	last_place = ""
	world_spot = {}
	world_day = 1
	world_discovered = []
	world_sim = {}
	world_rifts = {}
	world_wilds = {}
	world_ruins = {}
	world_sites = {}
	constellations_found = []
	attuned_constellation = ""
	quest_items = {}
	lantern_oil = 1200.0
	lantern_flasks = 3
	lantern_lit = false
	consumable_oil = {}
	consumable_elixirs = {}
	crafting = CraftingProgress.new()
	markets = {}
	deaths = 0
	kills = 0
	pinnacle_clears = {}
	figment_completions = {}
	figment_tree_unlocked_nodes = []
	depth_cleared = 0
	covenants = {}
	bounties = []
	shield_on_rmb = true
	stance_page = 0
	portal_map_state = {}
	portals_opened = 0
	returning_through_portal = false
	through_town_portal = false

## Called when a map scene launches without going through the main menu.
## Sets enough state for the scene to function without a full new_game() call.
## active_map stays null - map scenes that need it set it themselves.
func initialize_standalone() -> void:
	if game_started:
		return
	player_level = 5
	coin = 0
	game_started = true

## Scans the whole instances directory (not a fixed list) since a Tome-
## found ability from a previous session still needs its level reset.
func _reset_all_ability_levels() -> void:
	var dir_path := "res://data/abilities/instances/"
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var file_name := dir.get_next().trim_suffix(".remap")
	while file_name != "":
		if file_name.ends_with(".tres"):
			var ability: Ability = load(dir_path + file_name) as Ability
			if ability:
				ability.level = 1
				ability.web_points = {}
		file_name = dir.get_next().trim_suffix(".remap")
	dir.list_dir_end()

## Set by RealityEngine.gd right before loading MAP_SCENE - Enemy.gd reads
## this to scale itself. Null means no modifiers (e.g. TestArena).
var active_map: FigmentItem = null

## Adds to the carried inventory; false if it (or some of a currency
## stack) didn't fit.
func add_to_inventory(content, count: int = 1) -> bool:
	return carry(content, count) == 0

## Picks something up: crafting materials fill the pouch first, then the
## inventory. Returns how many didn't fit.
func carry(content, count: int = 1) -> int:
	if content is StringName:
		crafting.note_material(content)
	if pouch and pouch.accepts_content(content):
		count = pouch.add(content, count)
		if count == 0:
			return 0
	return inventory.add(content, count)

## ---- Bags ---------------------------------------------------------------------

static func empty_bags() -> Array[int]:
	var result: Array[int] = []
	result.resize(Constants.BAG_SLOTS)
	result.fill(-1)
	return result

static func sections_for(bag_grades: Array[int]) -> Array[int]:
	var result: Array[int] = [Constants.BACKPACK_SIZE]
	for g in bag_grades:
		result.append(InventoryBag.slots_of(g) if g >= 0 else 0)
	return result

static func new_inventory(bag_grades: Array[int] = empty_bags()) -> SlotInventory:
	var inv := SlotInventory.new(Constants.INVENTORY_SIZE.x, 1)
	inv.set_sections(sections_for(bag_grades))
	return inv

func bag_sections() -> Array[int]:
	return sections_for(bags)

## Puts a carried bag in a bag slot (slot -1: the first empty one, else the
## smallest smaller bag). A bag it replaces goes back to the inventory with
## its items keeping their places where the new bag has room. Returns why
## not, or "" when done.
func equip_bag(bag: InventoryBag, slot: int = -1) -> String:
	if slot < 0:
		slot = bags.find(-1)
	if slot < 0:
		var smallest := -1
		for i in bags.size():
			if bags[i] < bag.grade and (smallest < 0 or bags[i] < bags[smallest]):
				smallest = i
		slot = smallest
	if slot < 0 or slot >= bags.size():
		return "No free bag slot, and no smaller bag to replace."
	var old := bags[slot]
	var new_total := inventory.slot_count() - (InventoryBag.slots_of(old) if old >= 0 else 0) + bag.slots()
	var after := inventory.get_entries().size() - (1 if inventory.has_content(bag) else 0) + (1 if old >= 0 else 0)
	if after > new_total:
		return "Not enough room for what that bag holds."
	inventory.remove_content(bag)
	bags[slot] = bag.grade
	inventory.set_sections(bag_sections())
	if old >= 0:
		inventory.add(InventoryBag.make(old))
	return ""

## Takes the bag out of a slot, back into the inventory. It must be empty.
func unequip_bag(slot: int) -> String:
	if slot < 0 or slot >= bags.size() or bags[slot] < 0:
		return ""
	if not inventory.section_entries(slot + 1).is_empty():
		return "Empty the bag first."
	var grade := bags[slot]
	bags[slot] = -1
	inventory.set_sections(bag_sections())
	if inventory.add(InventoryBag.make(grade)) > 0:
		bags[slot] = grade
		inventory.set_sections(bag_sections())
		return "No room for the bag."
	return ""

## Deposit at the Hub, or on a settlement's grounds in the open world
## (WorldPlaceTracker sets safe_zone).
var safe_zone := ""

func in_safe_zone() -> bool:
	var tree := get_tree()
	return safe_zone != "" or (tree != null and tree.get_first_node_in_group("hub") != null)

## ---- Materials pouch ---------------------------------------------------------

static func new_pouch(grade: int) -> SlotInventory:
	var slots: int = Constants.POUCH_SIZES[clampi(grade, 0, Constants.POUCH_SIZES.size() - 1)]
	var pouch_inv := SlotInventory.new(Constants.POUCH_WIDTH, ceili(float(slots) / Constants.POUCH_WIDTH), SlotInventory.Accepts.POUCH)
	pouch_inv.capacity = slots
	return pouch_inv

func pouch_size() -> int:
	return Constants.POUCH_SIZES[pouch_grade]

func max_pouch_grade() -> int:
	return Constants.POUCH_SIZES.size() - 1

## Swaps in a bigger pouch; the materials move over in their slots. False
## when grade isn't bigger than the one carried.
func upgrade_pouch(grade: int) -> bool:
	if grade <= pouch_grade or grade > max_pouch_grade():
		return false
	pouch_grade = grade
	var slots := pouch_size()
	var leftovers := pouch.refit(Constants.POUCH_WIDTH, ceili(float(slots) / Constants.POUCH_WIDTH), slots)
	for pair in leftovers:
		inventory.add(pair[0], pair[1])
	EventBus.pouch_upgraded.emit(grade)
	return true

func remove_from_inventory(content) -> bool:
	return inventory.remove_content(content)

## Every non-currency item and Slate in the carried inventory.
func get_inventory_items() -> Array:
	var items := []
	for entry in inventory.get_entries():
		if not entry.is_currency():
			items.append(entry.content)
	return items

## The map left through a portal (GeneratedMap.capture_state()), restored
## when the player takes the Hub's return portal. Empty when no run is
## open. Saved, so a run survives quitting from the Hub.
var portal_map_state: Dictionary = {}
var portals_opened: int = 0
## Set by the Hub return portal just before loading MAP_SCENE.
var returning_through_portal: bool = false
## Set by the portals between the Hub and Trevinstir: the scene being loaded
## puts the player in front of its own end.
var through_town_portal: bool = false
## Pinnacle boss id the arena should spawn (set by Pinnacle.enter()).
var pending_pinnacle: String = ""

func _on_player_died() -> void:
	deaths += 1
	portal_map_state = {}

func _on_enemy_died_bounty(enemy: Node) -> void:
	if enemy is Enemy:
		BountyBoard.record_kill((enemy as Enemy).definition)
