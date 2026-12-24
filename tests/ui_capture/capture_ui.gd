extends Node
## Screenshots real UI states in the Hub for visual review.
## Run windowed: Godot --path . res://tests/ui_capture/capture_ui.tscn --resolution 1920x1080 -- <out.png> <mode>
## Modes: workshop, workshop_card, workshop_hub, sigils, outlines, station <id> (crafting overhaul), hud, engine, engine_far, engine_ui, rings (Alt range rings), portal, hud_fx (life damage trail + a spell coming off cooldown), inventory, inventory_icons, icons, character, abilities, web <spell_id>, fateboard, map, pause, graphics, graphics_end, controls, shop, stash, card, sockets, uniques, death, craft_preview, siphon, stash_materials. CAPTURE_POUCH=<grade> fills a pouch of that grade.

const CaptureTiming := preload("res://tests/ui_capture/CaptureTiming.gd")

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://ui.png"
	var mode: String = args[1] if args.size() > 1 else "hud"
	GameState.reset_to_defaults()
	GameState.debug_overlay_enabled = false
	GameState.coin = Coin.of(3, 47, 25)
	var hub: Node = load("res://levels/hub/Hub.tscn").instantiate()
	get_tree().root.add_child(hub)
	await get_tree().create_timer(1.0).timeout
	var player := get_tree().get_first_node_in_group("player") as Player
	_dress_player(player)
	# CAPTURE_WEAPON=res://... puts that weapon in the player's hands (keeps a greatsword off the centre of the shot).
	var held := OS.get_environment("CAPTURE_WEAPON")
	if held != "":
		(get_tree().get_first_node_in_group("player") as Player).equipment.equip(load(held) as Item, true)
	# CAPTURE_OFFHAND=res://... dual wields that weapon in the left hand.
	var off_path := OS.get_environment("CAPTURE_OFFHAND")
	if off_path != "":
		(get_tree().get_first_node_in_group("player") as Player).equipment.equip(load(off_path) as Item, true, -1, true)
	# CAPTURE_POUCH=<grade> carries that materials pouch, part filled.
	var pouch_grade := OS.get_environment("CAPTURE_POUCH")
	if pouch_grade != "":
		GameState.upgrade_pouch(pouch_grade.to_int())
		for id in [&"iron", &"hide", &"oak", &"salt", &"ruby", &"linen", &"coal"]:
			GameState.carry(id, randi_range(3, 140))
	# CAPTURE_BAGS=<g,g,..> equips bags of those grades (and one spare to carry).
	var bag_list := OS.get_environment("CAPTURE_BAGS")
	if bag_list != "":
		for g in bag_list.split(","):
			var bag := InventoryBag.make(g.to_int())
			GameState.add_to_inventory(bag)
			GameState.equip_bag(bag)
		GameState.add_to_inventory(InventoryBag.make(5))
	await get_tree().create_timer(0.5).timeout
	match mode:
		"split", "recombine":
			# The Slate bench: split shows the two halves, recombine its two inputs.
			var slates: Array[Slate] = []
			for i in 3:
				var s: Slate = load("res://data/slates/instances/ember_lattice.tres").duplicate(true)
				for k in [["flat_strength", true], ["increased_fire_damage", true], ["flat_life", false], ["flat_mana", false]]:
					var a := ItemAffix.new()
					a.stat_key = k[0]
					a.description = k[0]
					a.value = 6.0
					a.is_prefix = k[1]
					s.explicits.append(a)
				s.rarity = Constants.SlateRarity.RARE
				GameState.add_to_inventory(s)
				slates.append(s)
			var bench := SlateBenchScreen.open_for(get_tree(), SlateBenchScreen.Mode.SPLIT if mode == "split" else SlateBenchScreen.Mode.RECOMBINE)
			bench.place(slates[0])
			if mode == "split":
				bench.craft()
			else:
				bench.place(slates[1])
			await get_tree().create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out)
			get_tree().quit()
			return
		"station":
			# station <id> [bare]: that station's screen; bare hides all but the backdrop.
			for id in StyleCatalog.IDS:
				GameState.crafting.learn(id)
			var screen := WorkshopScreen.open_for(get_tree(), StringName(args[2] if args.size() > 2 else "forge"))
			screen._dev_fill()
			screen._status.text = ""
			if args.size() > 3 and args[3] == "bare":
				for child in screen._panel.get_children():
					if not child is StationBackdrop:
						child.modulate.a = 0.0
					elif (child as StationBackdrop)._painted:
						((child as StationBackdrop)._painted.material as ShaderMaterial).set_shader_parameter("opacity", 1.0)
			# The Salvage Station gets a crafted plate to break down;
			# CAPTURE_STRIKE=1 breaks it and shoots mid-scene.
			if screen.salvage_view:
				var sv := screen.salvage_view
				var plan := CraftPlan.make(StyleCatalog.get_def(&"plate"), 30, {&"main": &"steel", &"secondary": &"oak", &"liner": &"linen", &"trim": &"copper"})
				var made := CraftResolver.build_item(plan, CraftResolver.rng_for(plan, GameState.crafting))
				GameState.add_to_inventory(made)
				sv.picked = made
				# CAPTURE_LOOT=1 adds monster loot and picks a stack of it.
				if OS.get_environment("CAPTURE_LOOT") != "":
					GameState.inventory.add(MonsterLoot.key(&"notched_blade", 2), 6)
					GameState.inventory.add(MonsterLoot.key(&"inscribed_vellum", 3), 3)
					GameState.inventory.add(MonsterLoot.key(&"aether_cluster", 5), 2)
					sv.picked = null
					sv.picked_loot = MonsterLoot.key(&"notched_blade", 2)
				sv.rebuild()
				if OS.get_environment("CAPTURE_STRIKE") != "":
					await get_tree().create_timer(0.6).timeout
					sv.break_down()
					var at_s := OS.get_environment("CAPTURE_AT")
					await get_tree().create_timer(at_s.to_float() if at_s != "" else 0.4).timeout
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(out)
					get_tree().quit()
					return
			# CAPTURE_STRIKE=1 at a processing station runs a batch of 10 and
			# shoots mid-scene (CAPTURE_AT=seconds overrides when).
			if OS.get_environment("CAPTURE_STRIKE") != "" and screen.process_view:
				var pv := screen.process_view
				await get_tree().create_timer(0.6).timeout
				pv.recipe = {&"tannery": &"fine_leather", &"smelter": &"adamantium"}.get(pv.station, pv.recipe)
				pv._set_batch(10)
				pv.run()
				var at := OS.get_environment("CAPTURE_AT")
				await get_tree().create_timer(at.to_float() if at != "" else {&"tannery": 0.55, &"smelter": 1.4}.get(pv.station, 1.2)).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(out)
				get_tree().quit()
				return
			await get_tree().create_timer(1.5).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out)
			get_tree().quit()
			return
		"workshop", "workshop_card", "workshop_hub", "sigils", "outlines":
			await _capture_workshop(mode, hub, out)
			return
		"stations":
			# A camera over the west and east platforms, for station placement.
			var cam := Camera3D.new()
			hub.add_child(cam)
			cam.global_position = Vector3(0, 9, 14)
			cam.look_at(Vector3(0, 0, -2), Vector3.UP)
			cam.fov = 95.0
			cam.make_current()
			await get_tree().create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out)
			get_tree().quit()
			return
		"engine", "engine_far":
			# The Reality Engine up close (or from the hub floor), mid-animation.
			var engine := hub.get_node("RealityEngine") as Node3D
			var cam := Camera3D.new()
			hub.add_child(cam)
			var near := mode == "engine"
			cam.global_position = engine.global_position + (Vector3(0.6, 2.4, 4.6) if near else Vector3(3.0, 3.2, 11.0))
			cam.look_at(engine.global_position + Vector3(0, 1.9, 0), Vector3.UP)
			cam.fov = 70.0
			cam.make_current()
			await get_tree().create_timer(2.5).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out)
			get_tree().quit()
			return
		"engine_ui":
			# The selection with carried and stashed Figments and half a Fragment set.
			for tier in [3, 7, 12]:
				GameState.add_to_inventory(FigmentRoller.roll(tier))
			GameState.add_to_inventory(FigmentRoller.roll_depth(2))
			GameState.stash.tabs[0].add(FigmentRoller.roll(16))
			for id in Pinnacle.FRAGMENT_IDS.slice(0, 2):
				GameState.inventory.add(id, 1)
			(hub.get_node("RealityEngine") as RealityEngine)._open_selection()
			if args.has("pinnacle"):
				var engine_screen := _screen("reality_engine_screen") as RealityEngineScreen
				await get_tree().process_frame
				var rows := engine_screen.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("entry"))
				rows[rows.size() - 1].button_pressed = true
		"portal":
			# Both portal kinds a few metres ahead.
			for i in 2:
				var portal := Portal.new()
				portal.destination = Portal.Destination.HUB if i == 0 else Portal.Destination.MAP
				get_tree().current_scene.add_child(portal)
				var fwd := -player.global_transform.basis.z
				portal.global_position = player.global_position + fwd * 4.5 + player.global_transform.basis.x * (-1.4 if i == 0 else 1.4)
				portal.look_at(player.global_position, Vector3.UP, true)
				portal.set_physics_process(false)
			await get_tree().create_timer(1.0).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out)
			get_tree().quit()
			return
		"rings":
			# Holding Alt: the range rings around the player.
			var alt := InputEventKey.new()
			alt.keycode = KEY_ALT
			alt.pressed = true
			Input.parse_input_event(alt)
			player.camera.rotation.x = deg_to_rad(-28.0)
			await get_tree().create_timer(0.5).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out)
			get_tree().quit()
			return
		"hud_fx":
			# The Life trail just after a hit, and the first slot with a cooldown a moment after it ends.
			for i in AbilityLoadoutComponent.SLOT_COUNT:
				var ability := player.ability_cast.get_bar_ability(i)
				if ability and ability.get_final_cooldown(player.get_action_speed_multiplier(), player.stat_sheet) > 0.0:
					player.ability_cast._cooldowns[ability] = 0.45
					break
			player.health.apply_damage(player.health.current_health * 0.4)
			await get_tree().create_timer(0.55).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out)
			get_tree().quit()
			return
		"inventory":
			_screen("inventory_screen").open(true)
		"hero":
			var inv := _screen("inventory_screen") as InventoryScreen
			inv.open(true, false)
			# CAPTURE_LOCKED=1 shows the combat lock.
			if OS.get_environment("CAPTURE_LOCKED") != "":
				inv._combat_at_open = true
				inv._refresh_lock_banners()
				inv.status_label.text = "Equipping is locked in combat."
		"damage":
			_screen("damage_meter_screen").open()
		"story":
			await get_tree().process_frame
			_screen("story_screen").open()
		"character":
			_screen("character_screen").open()
		"abilities":
			_screen("abilities_screen").open()
		"web":
			var screen := _screen("abilities_screen")
			screen.open()
			var spell := load("res://data/abilities/instances/%s.tres" % (args[2] if args.size() > 2 else "ice_pulse")) as Ability
			spell.level = 12
			screen._open_web(spell)
		"fateboard":
			for slate_id in ["ember_lattice", "frostfire_nexus", "glacial_bastion", "stormtouched_array", "hollow_whisper", "piercing_vein"]:
				GameState.add_to_inventory(load("res://data/slates/instances/%s.tres" % slate_id).duplicate(true))
			if OS.get_cmdline_user_args().has("outlines"):
				FateBoardGrid.show_outlines = true
				var board: FateBoard = GameState.fate_board
				board.aether_capacity = 99
				for slate in GameState.get_inventory_items().filter(func(c): return c is Slate):
					var placed := false
					for dy in [1, -3, 4, -6]:
						for dx in range(-12, 13):
							if board.place_slate(slate, FateBoard.ANCHOR_CELL + Vector2i(dx, dy), 0, false, "", true) != "":
								GameState.remove_from_inventory(slate)
								placed = true
								break
						if placed:
							break
			if OS.get_cmdline_user_args().has("stars"):
				var star_lens := Lens.new()
				star_lens.item_id = "capture_star_lens"
				star_lens.display_name = "Large Lens"
				star_lens.radius = 4
				star_lens.radius_mod = "amplify_tag"
				star_lens.radius_tag = Constants.DamageType.FIRE
				GameState.fate_board.set_star_lens(0, star_lens)
			_screen("fate_board_editor").open()
			# "lenscover": hover a placed Slate holding a radius-3 Lens; "holding": hold a Slate (distance rings).
			if OS.get_cmdline_user_args().has("lenscover") or OS.get_cmdline_user_args().has("holding"):
				var grid := _screen("fate_board_editor").find_child("FateBoardGrid", true, false) as FateBoardGrid
				var board: FateBoard = GameState.fate_board
				# The real cursor would move the hover cell.
				grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var host: FateBoard.PlacedSlateData = board.placements.values()[0]
				var lens := Lens.new()
				lens.radius = 3
				lens.radius_mod = "cheap"
				lens.radius_value = 1.0
				host.slate = host.slate.duplicate(true)
				host.slate.lenses.append(lens)
				grid._zoom = 1.0
				grid._apply_zoom()
				grid.center_on_anchor()
				if OS.get_cmdline_user_args().has("holding"):
					grid.set_pending(load("res://data/slates/instances/ember_lattice.tres"), 0, false)
					grid._hover_cell = FateBoard.ANCHOR_CELL + Vector2i(3, -12)
				else:
					grid._hover_cell = host.cells[0]
				grid.queue_redraw()
			if OS.get_cmdline_user_args().has("stars"):
				var grid := _screen("fate_board_editor").find_child("FateBoardGrid", true, false) as FateBoardGrid
				grid._zoom = 0.8
				grid._apply_zoom()
				grid.center_on_anchor()
		"map":
			_screen("map_screen").open()
		"figment_tree":
			for style in MapTileset.all_ids().slice(0, 9):
				for tier in randi_range(4, 16):
					FigmentProgress.record(style, tier + 1)
			for id in ["terrain_trunk_1", "terrain_trunk_2", "snow_1", "snow_2", "snow_3", "snow_notable", "monsters_trunk_1",
					"monsters_trunk_2", "ascendant_1", "ascendant_2", "ascendant_notable", "rewards_trunk_1", "reward_uniques_1"]:
				FigmentTree.unlock(id)
			_screen("figment_tree_screen").open()
		"pause":
			_find_pause(hub).open()
		"graphics", "graphics_end", "controls":
			var pause := _find_pause(hub)
			pause.open()
			pause._show_settings(true)
			(pause.find_children("*", "TabContainer", true, false)[0] as TabContainer).current_tab = 3 if mode == "controls" else 1
			if mode == "graphics_end":
				await get_tree().process_frame
				(pause.find_children("*", "GraphicsTab", true, false)[0].get_child(0) as ScrollContainer).scroll_vertical = 9999
		"card":
			_show_card(player)
		"uniques":
			_show_uniques()
		"death":
			EventBus.player_died.emit()
		"icons":
			_show_icon_sheet()
		"shop":
			for i in 6:
				GameState.add_to_inventory(ItemRoller.roll(60, 1.0))
			# CAPTURE_LOOT=1 adds monster loot and sells one stack.
			if OS.get_environment("CAPTURE_LOOT") != "":
				GameState.inventory.add(MonsterLoot.key(&"cutpurse_pouch", 4), 5)
				GameState.inventory.add(MonsterLoot.key(&"golem_plating", 2), 3)
			(hub.get_node("GearShop") as GearShop)._open_shop()
			if OS.get_environment("CAPTURE_LOOT") != "":
				await get_tree().process_frame
				var vendor := get_tree().root.find_children("*", "VendorScreen", true, false)
				for entry in GameState.inventory.get_entries():
					if MonsterLoot.is_loot(entry.content) and MonsterLoot.id_of(entry.content) == &"cutpurse_pouch" and not vendor.is_empty():
						(vendor[0] as VendorScreen).sell(entry)
						break
				# CAPTURE_MARKET=1 sells 40 Steel, then hovers 10 more to show the lower demand.
				if OS.get_environment("CAPTURE_MARKET") != "" and not vendor.is_empty():
					var shop := vendor[0] as VendorScreen
					GameState.inventory.add(&"steel", 40)
					for entry in GameState.inventory.get_entries():
						if entry.content is StringName and entry.content == &"steel":
							shop.sell(entry)
							break
					GameState.inventory.add(&"steel", 10)
					shop._after_trade()
					for entry in GameState.inventory.get_entries():
						if entry.content is StringName and entry.content == &"steel":
							shop._hover_own(null, entry)
							break
		"stash", "stash_currency":
			_fill_stash(mode == "stash_currency")
		"stash_materials":
			var mats := GameState.stash.get_tab(SlotInventory.Accepts.MATERIAL)
			for def in MaterialCatalog.all().slice(0, 60):
				if def.is_trophy():
					for g in [4, 0, 2]:
						mats.add(MaterialCatalog.stack_key(def.id, g, &"wolf"), randi_range(1, 40))
				else:
					mats.add(def.id, randi_range(1, 260))
			var screen := _screen("stash_screen") as StashScreen
			screen.open()
			screen._select_tab(GameState.stash.tabs.find(mats))
		"spell_assign":
			var spells := _screen("abilities_screen") as AbilitiesScreen
			spells.open()
			await get_tree().process_frame
			spells._open_assign(spells._owned_abilities[0])
			spells._assign_panel.position = Vector2(700, 300)
		"spell_web":
			var spells := _screen("abilities_screen") as AbilitiesScreen
			spells.open()
			await get_tree().process_frame
			# A part-built web: Comet at level 12 with Molten Core taken.
			var comet := load("res://data/abilities/instances/comet.tres") as Ability
			comet.level = 12
			comet.web_points = {"potency": 3, "efficiency": 2, "reach": 2, "molten_core": 1, "reach_2": 1, "precision": 1}
			spells._open_web(comet)
		"compare":
			_show_compare(player)
		"inventory_icons":
			_fill_icon_inventory()
			_screen("inventory_screen").open(false)
	await get_tree().create_timer(2.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	await CaptureTiming.measure(self, out.get_file().get_basename())
	get_tree().quit()

func _fill_stash(currency: bool) -> void:
	var stash := GameState.stash
	for id in [&"tempering", &"shard_of_tharsis", &"maw_fragment_ash", &"crystallized_aether"]:
		stash.get_tab(SlotInventory.Accepts.CURRENCY).add(id, randi_range(3, 4200))
	stash.get_tab(SlotInventory.Accepts.CURRENCY).add(&"tempering", 51000)
	for k in 10:
		stash.tabs[0].add(ItemRoller.roll(30, 3.0))
	var screen := _screen("stash_screen") as StashScreen
	screen.open()
	if currency:
		screen._select_tab(stash.tabs.find(stash.get_tab(SlotInventory.Accepts.CURRENCY)))
		for k in 4:
			GameState.inventory.add(ItemRoller.roll(30, 3.0))
		screen._refresh()
		screen._on_currency_right_clicked(&"tempering")  # held on the cursor
	else:
		screen._search.text = "life"
		screen._apply_search()

## An inventory item's hover card beside the worn one.
func _show_compare(player: Player) -> void:
	var helmet: Item = null
	var worn: Item = null
	for i in 600:
		var item := ItemRoller.roll(40, 3.0)
		if item and item.equip_slot == Constants.EquipmentSlot.HELMET:
			if worn == null:
				worn = item
			elif helmet == null:
				helmet = item
				break
	player.equipment.equip(worn, true)
	var card: ItemCard = load("res://ui/item_card/ItemCard.tscn").instantiate()
	card.compare_against = ItemCompare.equipped_for(helmet)
	card.display_item(helmet)
	var shown := ItemCompare.wrap(card, helmet)
	var layer := CanvasLayer.new()
	layer.layer = 100
	get_tree().root.add_child(layer)
	layer.add_child(shown)
	shown.position = Vector2(400, 120)

func _screen(group: String) -> Node:
	return get_tree().get_first_node_in_group(group)

func _find_pause(root: Node) -> Node:
	return root.find_children("*", "PauseMenu", true, false)[0]

## Spells on the bar, a running cooldown, some damage and Ward, gear and loot.
func _dress_player(player: Player) -> void:
	var ids := ["cinder_lance", "ice_pulse", "stormcall", "black_hole"]
	for i in ids.size():
		var a := load("res://data/abilities/instances/%s.tres" % ids[i]) as Ability
		GameState.owned_ability_ids.append(a.ability_id)
		player.ability_loadout.equip(a, i)
	player.ability_cast._cooldowns[player.ability_loadout.get_equipped(2)] = 0.0
	var blink := load("res://data/abilities/instances/blink.tres") as Ability
	player.ability_cast._cooldowns[blink] = 2.0
	var greatsword := load("res://data/weapons/instances/crude_greatsword.tres") as Weapon
	if greatsword:
		player.equipment.equip(greatsword.duplicate(true))
	player.health.apply_damage(player.health.max_health * 0.25)
	player.ward.set_max_ward(60.0)
	player.ward.current_ward = 38.0
	player.ward.ward_changed.emit(player.ward.current_ward, player.ward.max_ward)
	player.mana.spend(player.mana.max_mana * 0.4)
	player.experience.add_xp(60.0)
	for k in 6:
		GameState.add_to_inventory(ItemRoller.roll(10, 3.0))
	GameState.inventory.add(&"tempering", 7)
	GameState.inventory.add(&"shard_of_tharsis", 2)

func _show_card(player: Player) -> void:
	var item := ItemRoller.roll(30, 4.0)
	for k in 10:
		if item is Weapon and item.affixes.size() >= 3:
			break
		item = ItemRoller.roll(30, 4.0)
	var layer := CanvasLayer.new()
	layer.layer = 100
	get_tree().root.add_child(layer)
	var card: ItemCard = load("res://ui/item_card/ItemCard.tscn").instantiate()
	card.display_item(item)
	layer.add_child(card)
	card.position = Vector2(1300, 140)
	var card2: ItemCard = load("res://ui/item_card/ItemCard.tscn").instantiate()
	card2.display_ability(player.ability_loadout.get_equipped(0), player.stat_sheet)
	layer.add_child(card2)
	card2.position = Vector2(860, 140)

## Every unique card, side by side.
func _show_uniques() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	get_tree().root.add_child(layer)
	var ids := UniqueCatalog.DEFS.map(func(d): return d["id"])
	for i in ids.size():
		var card: ItemCard = load("res://ui/item_card/ItemCard.tscn").instantiate()
		layer.add_child(card)
		card.display_item(UniqueRoller.build(UniqueCatalog.get_def(ids[i]), 80))
		card.position = Vector2(40 + i * 470, 60)

## Every IconArt key in a slot: gear types, currency, Slates, Figments,
## then every spell at 80px.
func _show_icon_sheet() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	get_tree().root.add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.07)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var flow := HFlowContainer.new()
	flow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flow.offset_left = 8
	flow.offset_top = 8
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	layer.add_child(flow)
	var contents: Array = []
	for key in IconArt.ART_ASPECT.keys():
		contents.append(StringName(key))
	for key in ["helmet", "gloves", "boots", "shield", "gauntlet", "bow"]:
		contents.append(StringName(key))
	for key in CurrencyText.get_instance().names.keys():
		contents.append(StringName(key))
	for path in DirAccess.get_files_at("res://data/slates/instances"):
		if path.ends_with(".tres"):
			contents.append(load("res://data/slates/instances/" + path))
	for tier in [1, 4, 7, 10]:
		contents.append(FigmentRoller.roll(tier))
	for k in 3:
		contents.append(LensRoller.roll(20, 1.0 + k * 2.0))
	for path in DirAccess.get_files_at("res://data/abilities/instances"):
		if path.ends_with(".tres"):
			contents.append(load("res://data/abilities/instances/" + path))
	var tome: SkillTome = load("res://data/abilities/skill_tome.gd").new()
	tome.ability_path = "res://data/abilities/instances/comet.tres"
	contents.append(tome)
	for content in contents:
		var cell := Panel.new()
		cell.custom_minimum_size = Vector2.ONE * (80.0 if content is Ability else 52.0)
		var icon := ItemIcon.fill(cell)
		icon.content = content
		icon.count = 7 if content is StringName else 0
		flow.add_child(cell)

## Inventory holding one of everything the icon pass covers.
func _fill_icon_inventory() -> void:
	for id in [&"tempering", &"shard_of_tharsis", &"crystallized_aether"]:
		GameState.inventory.add(id, randi_range(1, 40))
	for id in Pinnacle.FRAGMENT_IDS:
		GameState.inventory.add(id, 1)
	for tier in [2, 5, 9]:
		GameState.add_to_inventory(FigmentRoller.roll(tier))
	for path in ["aetheric_conduit", "ember_lattice", "frostfire_nexus", "stormtouched_array"]:
		GameState.add_to_inventory(load("res://data/slates/instances/%s.tres" % path).duplicate(true))
	GameState.add_to_inventory(LensRoller.roll(20, 3.0))

## The crafting overhaul's workshop: the Forge screen mid-plan, a crafted
## item card beside a material card, or the hub's workshop platform.
func _capture_workshop(mode: String, hub: Node, out: String) -> void:
	for id in StyleCatalog.IDS:
		GameState.crafting.learn(id)
	GameState.crafting.add_xp(&"armorsmith", 260.0)
	var picks := {&"main": &"steel", &"secondary": &"hardened_leather", &"liner": &"silk", &"trim": &"silver"}
	if mode == "outlines":
		_capture_outlines()
	elif mode == "workshop_hub":
		var cam := Camera3D.new()
		hub.add_child(cam)
		cam.global_position = Vector3(-9.0, 7.5, 24.0)
		cam.look_at(Vector3(-18, 0.5, 14), Vector3.UP)
		cam.fov = 70.0
		cam.make_current()
	elif mode == "sigils":
		var layer := CanvasLayer.new()
		layer.layer = 50
		get_tree().root.add_child(layer)
		var dim := ColorRect.new()
		dim.color = Color(0.05, 0.05, 0.06)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.add_child(dim)
		var keys: Array = ProfessionSigil.COLORS.keys()
		for i in keys.size():
			var at := Vector2(80 + (i % 6) * 300, 120 + (i / 6) * 420)
			var big := ProfessionSigil.new(keys[i], 220.0)
			big.position = at
			big.size = Vector2(220, 220)
			layer.add_child(big)
			var small := ProfessionSigil.new(keys[i], 38.0)
			small.position = at + Vector2(90, 240)
			small.size = Vector2(38, 38)
			layer.add_child(small)
			var name_label := Label.new()
			name_label.text = String(keys[i])
			name_label.position = at + Vector2(20, 300)
			layer.add_child(name_label)
	elif mode == "workshop":
		# workshop [loom|gem|engineering|lab]: the Forge mid-plan, the Loom
		# weaving a robe, or a bench station with a stand-in style (none of
		# them has real styles yet).
		var args := OS.get_cmdline_user_args()
		var loom := args.has("loom")
		var bench: StringName = &"gem_bench" if args.has("gem") else (&"engineering_bench" if args.has("engineering") else (&"laboratory" if args.has("lab") else (&"tannery" if args.has("tannery") else &"")))
		# CAPTURE_LEVEL=60: that player level, with every Master's workbench.
		if OS.get_environment("CAPTURE_LEVEL") != "":
			GameState.player_level = OS.get_environment("CAPTURE_LEVEL").to_int()
			for id in StyleCatalog.STATIONS:
				GameState.crafting.add_upgrade(id)
		var screen := WorkshopScreen.open_for(get_tree(), &"loom" if loom else (bench if bench != &"" else &"forge"))
		screen._dev_fill()
		screen._status.text = ""
		if bench == &"tannery":
			screen.set_making(true)
		var view := screen.craft_view
		if bench == &"gem_bench":
			# workshop gem [amulet] [bare]: a real ring or amulet.
			var amulet := args.has("amulet")
			view.select_style(StyleCatalog.get_def(&"amulet" if amulet else &"ring"))
			picks = {&"band": &"palladium"}
			if not args.has("bare"):
				picks[&"setting"] = &"ruby"
			if amulet:
				picks[&"chain"] = &"silver"
		elif bench == &"tannery":
			picks = {&"main": &"hardened_leather", &"secondary": &"steel", &"liner": &"silk", &"trim": &"copper"}
		elif bench != &"":
			var stand_in := _stand_in_style(bench)
			view.preview_styles.append(stand_in["def"])
			GameState.crafting.known_styles.append((stand_in["def"] as StyleDef).id)
			view.select_style(stand_in["def"])
			picks = stand_in["picks"]
		else:
			view.select_style(StyleCatalog.get_def(&"cloth_robe" if loom else &"plate"))
		if loom:
			picks = {&"main": &"brocade", &"secondary": &"silver", &"liner": &"silk", &"trim": &"copper"}
		# CAPTURE_STYLE=<id> shows that style; CAPTURE_PICKS=main:steel,trim:silver
		# (or "none") sets its materials.
		var style_id := OS.get_environment("CAPTURE_STYLE")
		if style_id != "":
			view.select_style(StyleCatalog.get_def(StringName(style_id)))
		# CAPTURE_PIECE=0..3: helmet, body, gloves or boots of an armour family.
		if OS.get_environment("CAPTURE_PIECE") != "":
			view.select_piece(OS.get_environment("CAPTURE_PIECE").to_int())
		var pick_list := OS.get_environment("CAPTURE_PICKS")
		if pick_list != "":
			picks = {}
			for pair in pick_list.split(",", false):
				if pair.contains(":"):
					picks[StringName(pair.get_slice(":", 0))] = StringName(pair.get_slice(":", 1))
		for role in picks:
			view.active_slot = role
			view._pick(picks[role])
		if pick_list == "" and not view.plan.style.fuel_slot().is_empty():
			view.active_slot = &"fuel"
			view._pick(&"coal_coke")
		if pick_list != "":
			pass
		elif bench == &"gem_bench":
			view.active_slot = &"gem0"
			view._pick(&"sapphire")
			view.active_slot = &"setting"
		else:
			view.active_slot = &"secondary"
		# workshop fold: the Forge's Damascus recipe, steel and silver.
		if args.has("fold"):
			view.select_fold()
			for pick in [&"steel", &"silver", &"coal_coke"]:
				view._pick(pick)
			view.fold.folds = 3
			view.fold.pairs = 4
			view.active_slot = &"fold_second"
		# CAPTURE_STAGE=0..2: a staged station's page (the materials by default).
		if view.staged():
			var page := OS.get_environment("CAPTURE_STAGE")
			view.go_to(page.to_int() if page != "" else CraftView.Stage.MATERIALS)
		view.rebuild()
		# CAPTURE_STRIKE=1 crafts just before the shot (the Forge's sparks).
		if OS.get_environment("CAPTURE_STRIKE") != "":
			await get_tree().create_timer(0.6).timeout
			var fail := OS.get_environment("CAPTURE_FAIL") != ""
			if view is BenchView:
				# Stand-in styles have no base to craft: play the effect directly.
				(view as BenchView).play_set(not fail)
			else:
				view.craft()
			# CAPTURE_FAIL=1 shows the failure look (crack or snapped warp) instead.
			if fail and view is ForgeView:
				(view as ForgeView)._anvil.strike_ok = false
			if fail and view is LoomView:
				(view as LoomView)._frame.weave_ok = false
			var hold := OS.get_environment("CAPTURE_AT")
			await get_tree().create_timer(float(hold) if hold != "" else (0.7 if fail else (0.45 if bench != &"" else 0.15))).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out)
			get_tree().quit()
			return
	else:
		var plan := CraftPlan.make(StyleCatalog.get_def(&"plate"), 60, picks)
		plan.fuel = &"coal_coke"
		var item := CraftResolver.build_item(plan, CraftResolver.rng_for(plan, GameState.crafting))
		var layer := CanvasLayer.new()
		layer.layer = 50
		get_tree().root.add_child(layer)
		var dim := ColorRect.new()
		dim.color = Color(0, 0, 0, 0.7)
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.add_child(dim)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 40)
		row.position = Vector2(560, 120)
		layer.add_child(row)
		var card: ItemCard = ItemSlotButton.new_item_card()
		card.display_item(item)
		row.add_child(card)
		var mat: ItemCard = ItemSlotButton.new_item_card()
		mat.display_currency(&"steel", 120, "Click to use it as main.")
		row.add_child(mat)
		var trophy: ItemCard = ItemSlotButton.new_item_card()
		trophy.display_currency(MaterialCatalog.stack_key(&"teeth", 4, &"orc_grunt"), 6)
		row.add_child(trophy)
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()

## Every style's StyleOutline: empty, main part only, and filled.
func _capture_outlines() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 50
	get_tree().root.add_child(layer)
	var sheet := ColorRect.new()
	sheet.color = Color(0.05, 0.05, 0.06)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(sheet)
	var full := {}
	var mats := {&"main": &"steel", &"body": &"steel", &"secondary": &"rugged_leather", &"barrel": &"bronze", &"liner": &"silk", &"grip": &"rugged_leather", &"stock": &"oak", &"trim": &"copper", &"sight": &"ruby"}
	for role in mats:
		full[role] = MaterialCatalog.color_of(mats[role])
	var ids := StyleCatalog.IDS.filter(func(id: StringName) -> bool: return not StyleOutline.shape_of(id).is_empty())
	sheet.draw.connect(func() -> void:
		for i in ids.size():
			var at := Vector2(85 + (i % 4) * 478, 75 + (i / 4) * 130)
			var sets := [{}, {&"main": full[&"main"], &"body": full[&"body"]}, full]
			var gems: Array[Color] = [Color(0.8, 0.15, 0.2), Color(0, 0, 0, 0)]
			for k in 3:
				StyleOutline.draw(sheet, StyleOutline.shape_of(ids[i]), at + Vector2(k * 155, 0), 0.4, sets[k], gems, AetherStyle.GOLD)
			AetherStyle.text(sheet, AetherStyle.numbers(), at + Vector2(-75, -46), String(ids[i]), 14, AetherStyle.TEXT))

## A bench station's stand-in style and picks for captures.
func _stand_in_style(bench: StringName) -> Dictionary:
	var def := StyleDef.new()
	def.station = bench
	def.socket_count = 2
	var picks := {}
	match bench:
		&"gem_bench":
			def.id = &"signet_ring"
			def.category = &"jewellery"
			def.profession = &"jewelsmith"
			def.slots = [_slot(&"main", [&"metal", &"alloy"]), _slot(&"secondary", [&"metal", &"alloy"]), _slot(&"trim", [&"metal", &"alloy"])]
			picks = {&"main": &"silver", &"secondary": &"copper", &"trim": &"palladium"}
		&"engineering_bench":
			def.id = &"clockwork_bracer"
			def.category = &"gadgets"
			def.profession = &"engineer"
			def.slots = [_slot(&"main", [&"metal", &"alloy"]), _slot(&"secondary", [&"metal", &"alloy"]), _slot(&"trim", [&"metal", &"alloy", &"wood"]), {"role": &"fuel", "allowed_categories": [&"fuel"], "share": 0.4, "count_rule": 0}]
			picks = {&"main": &"bronze", &"secondary": &"copper", &"trim": &"steel"}
		_:
			def.id = &"healing_draught"
			def.category = &"draughts"
			def.profession = &"alchemist"
			def.slots = [_slot(&"main", [&"herb"]), _slot(&"secondary", [&"trophy", &"herb"]), _slot(&"trim", [&"wood", &"crop"]), {"role": &"fuel", "allowed_categories": [&"fuel"], "share": 0.4, "count_rule": 0}]
			picks = {&"main": &"dewbloom", &"secondary": MaterialCatalog.stack_key(&"ichor", 3, &"dire_wolf"), &"trim": &"oak"}
	return {"def": def, "picks": picks}

func _slot(role: StringName, cats: Array) -> Dictionary:
	return {"role": role, "allowed_categories": cats, "share": 0.8 if role == &"main" else (0.4 if role == &"secondary" else 0.2), "count_rule": 0}
