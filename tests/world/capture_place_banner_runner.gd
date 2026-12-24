extends Node
## Windowed check of the place banners in the Campaign world: border hold,
## place enter/leave radius, discovery, then a screenshot of the grouped
## banner at Brack. Saves to the folder after "--" (default user://).
## Never saves the game.

var _out := "user://"
var _fails := 0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	call_deferred("_run")

func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file))
	print("saved ", file)

func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_fails += 0 if ok else 1

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout

func _run() -> void:
	GameState.game_started = false
	GameState.world_discovered = []
	var w := get_parent() as CampaignWorld
	while w.places == null:  # the first town loads before the tracker exists
		await get_tree().process_frame
	w.atmosphere.time_of_day = 0.4
	w.atmosphere.weather = 0
	var brack := w.places.nodes.node_by_id("settlement_001")
	var home := w.places.regions.region_at(WorldNodes.pixel_of(brack, w.world.mpp)) if not brack.is_empty() else {}
	if home.is_empty():
		print("FAIL  needs settlement_001 in a region in data/world")
		get_tree().quit()
		return
	var home_idx := w.places.regions.index_at(WorldNodes.pixel_of(brack, w.world.mpp))
	var mpp := w.world.mpp
	var at := WorldNodes.pixel_of(brack, mpp)
	var r := WorldPlaceTracker.radius(brack)

	var lands := WorldRegions.load_file(w.world.width, w.world.height, "user://none_c.json", "user://none_c.bin")
	lands.kind = "country"
	var kingdom := lands.add_region()
	kingdom.name = "Tressermore"
	lands.paint(at, 60.0, kingdom.index)
	var t := WorldPlaceTracker.new(w, w.places.regions, w.places.nodes, lands)
	add_child(t)
	t.set_process(false)
	var outside := at + Vector2(-400, 0)
	for i in 80:
		if w.places.regions.index_at(outside) == 0:
			break
		outside.x -= 50.0
	t.update_at(outside, 0.25)
	var far := t.region
	t.place = "settlement_001"  # already in the place: only the border is crossed
	t.update_at(at, 0.25)
	_check(t.region != home_idx, "region border has to hold before it counts")
	for i in 4:
		t.update_at(at, 0.25)
	_check(t.region == home_idx, "region counts after holding")
	t.region = far
	t.place = ""
	t._last_shown.clear()
	t.banner._queue.clear()
	t.update_at(at, 0.25)
	_check(t.region == home_idx, "a new place settles its region at once")
	var group := t.banner._take_group() if not t.banner._queue.is_empty() else {}
	_check(group.get("title", "") == str(brack.name) and group.get("lines", []) == PackedStringArray(["%s  ·  Tressermore" % home.name]), "place and region share one banner, the place leading: %s" % group)
	t.banner.announce("One", "", false, PlaceBanner.Rank.PLACE)
	_check(t.banner.showing and t.banner._queue.size() == 1, "a lone banner waits its moment")
	t.banner._queue.clear()
	_check(t.place == "settlement_001", "entering Brack's grounds")
	t.update_at(at + Vector2(r * 1.2 / mpp, 0), 0.25)
	_check(t.place == "settlement_001", "still in Brack a little past its edge")
	t.update_at(at + Vector2(r * 1.6 / mpp, 0), 0.25)
	_check(t.place == "", "left Brack well past its edge")
	_check(GameState.world_discovered.has("region:" + str(home.id)) and GameState.world_discovered.has("place:settlement_001"), "discovered saved")
	t.update_at(at, 0.25)
	_check(t.banner._queue.size() <= 1, "no repeat banner within the repeat time")
	t.queue_free()

	# Live: stand at Brack and let the real tracker announce it.
	GameState.world_discovered = []
	var p := w.world.from_pixel(at)
	var before := w.player_world_position()
	w.player.global_position += Vector3(p.x - before.x, 0.0, p.z - before.z)
	w.player.global_position.y = w.world.ground_at(p.x, p.z) + 0.1
	w.player.velocity = Vector3.ZERO
	w.places.countries = lands
	w.places.region = -1
	w.places.place = ""
	w.places._last_shown.clear()
	await _wait(3.2)
	await _shot("banner_grouped.png")
	_check(w.places.banner._queue.is_empty(), "nothing left waiting behind the grouped banner")
	print("DONE fails=%d" % _fails)
	get_tree().quit()
