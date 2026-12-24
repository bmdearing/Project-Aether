extends Node

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	var town := TownGround.load_file(TownGround.DIR + WorldTowns.PORTAL_TOWN + ".bin")
	var found := []
	for p in town.pieces:
		if p.model in WorldTowns.STORES and Vector2(p.x, p.z).distance_to(town.centre) < 43:
			print(p.model)
			found.append(WorldTowns.STORES[p.model])
	found.sort()
	assert(found == [1, 2, 3])
	GameState.initialize_standalone()
	var player := preload("res://entities/player/Player.tscn").instantiate() as Player
	add_child(player)
	GameState.coin = 100
	for trade in found:
		var shop := preload("res://entities/interactables/gear_shop/GearShop.tscn").instantiate() as GearShop
		shop.trade = trade
		add_child(shop)
		shop._on_body_entered(player)
		player.health.current_health = 1
		player.mana.current_mana = 1
		shop._open_shop()
		var screen := get_tree().get_first_node_in_group("vendor_screen") as VendorScreen
		assert(screen.is_open())
		print(screen.config.title)
		if trade == GearShop.Trade.INN:
			screen._action_row.get_child(-1).pressed.emit()
			assert(GameState.coin == 90 and not screen.config.has("action"))
			assert(player.health.current_health == player.health.max_health and player.mana.current_mana == player.mana.max_mana)
		elif trade == GearShop.Trade.APOTHECARY:
			assert(screen.buy(screen.config.stock.get_entries()[0]))
			assert(GameState.coin == 86)
		screen.close()
	print("PASS shops")
	get_tree().quit()
