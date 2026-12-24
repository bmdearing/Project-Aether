extends Node
## Waiting and sleeping in the Campaign world: the clock and day counter, what
## refuses it, and what a bed gives. With a folder (windowed), it saves pictures.
## Run: Godot --headless --path . res://tests/world/test_rest.tscn --quit-after 60000 [-- <folder>]

var _fails := 0

func _ready() -> void:
	_run.call_deferred()

func _process(_delta: float) -> void:
	if Time.get_ticks_msec() > 80000:
		print("FAIL stalled")
		get_tree().quit(1)

func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1

func _shot(file: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		return
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0].path_join(file))

## The inn's own button leads to the bed.
func _inn(w: CampaignWorld) -> void:
	var shop := preload("res://entities/interactables/gear_shop/GearShop.tscn").instantiate()
	if not "trade" in shop:
		shop.free()
		return
	shop.set("trade", 2)
	w.add_child(shop)
	shop.call("_on_body_entered", w.player)
	shop.call("_open_shop")
	var vendor := get_tree().get_first_node_in_group("vendor_screen") as VendorScreen
	await _shot("rest_inn.png")
	(vendor._action_row.get_child(-1) as Button).pressed.emit()
	var screen := get_tree().get_first_node_in_group("rest_screen") as RestScreen
	_check(screen.is_open() and screen._bed and not vendor.is_open() and get_tree().paused, "an inn's button opens the bed")
	screen.close()

func _run() -> void:
	var w := get_parent() as CampaignWorld
	while w.rest == null:
		await get_tree().process_frame
	for part in [w.wilds, w.roamers, w.meteors, w.critters]:
		part.enabled = false
		part.clear()
	await get_tree().create_timer(1.5).timeout
	var rest := w.rest
	# Never saves, and starts without what an earlier run left.
	GameState.game_started = false
	GameState.consumable_elixirs = {}
	GameState.world_day = 1
	w.atmosphere.time_of_day = 0.6
	await get_tree().process_frame
	_check(rest.refusal() == "", "a quiet spot allows it (%s)" % rest.refusal())
	rest.open_wait()
	await _shot("rest_wait.png")
	var screen := get_tree().get_first_node_in_group("rest_screen") as RestScreen
	_check(screen.is_open() and get_tree().paused, "the wait screen opens and pauses")
	var stock := SlotInventory.new(2, 2)
	GameState.shop_stock = stock
	GameState.markets = {"trevinstir": {"ore": [5.0, 0.0]}}
	screen.pick(0.0)
	await rest.finished
	var t := w.atmosphere.time_of_day
	_check(GameState.world_day == 2 and (t < 0.02 or t > 0.99), "waiting till midnight starts day 2 (day %d, %.3f)" % [GameState.world_day, t])
	_check(w.atmosphere.is_night(), "and it is night")
	_check(GameState.shop_stock == stock and not GameState.markets.is_empty() and not GameState.consumable_elixirs.has("rested"), "waiting restocks nothing and gives no Rested")
	rest.wait_until(0.5)
	await get_tree().create_timer(0.4).timeout
	w.player.consumables._last_hit_msec = Time.get_ticks_msec()
	await rest.finished
	_check(w.atmosphere.time_of_day < 0.45, "a fight breaks off the wait")
	_check(rest.refusal() == "Not in combat", "no resting in combat")
	w.player.consumables._last_hit_msec = -100000
	await get_tree().create_timer(1.0).timeout
	w.atmosphere.time_of_day = 0.9
	await get_tree().process_frame
	GameState.world_day = 5
	GameState.coin = 215
	w.player.health.current_health = 1.0
	rest.open_bed()
	await _shot("rest_bed.png")
	screen.pick(0.26)
	await rest.finished
	_check(GameState.world_day == 6 and absf(w.atmosphere.time_of_day - 0.26) < 0.02, "sleeping till dawn wakes on day 6")
	_check(GameState.coin == 15, "the bed costs 2 Silver")
	_check(w.player.health.current_health >= w.player.health.max_health - 0.1, "Life is full")
	_check(Consumables.bonus("experience_gain") >= 10.0, "Rested gives 10% Experience")
	_check(GameState.shop_stock == null and GameState.markets.is_empty(), "shops restock and prices recover")
	GameState.coin = 3
	_check(not await rest.sleep_until(0.5, WorldRest.BED_COST) and GameState.coin == 3, "no bed without the money")
	await _shot("rest_after.png")
	await _inn(w)
	_check(WorldRest.BED_COST > GearShop.REROLL_COST, "a bed costs more than rerolling the shop")
	print("DONE fails=%d" % _fails)
	get_tree().quit(_fails)
