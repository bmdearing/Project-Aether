extends Node

func _ready() -> void:
	run.call_deferred()

func run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	var host := get_parent() as CampaignWorld
	var r := host.roamers
	r.set_physics_process(false)
	host.player.set_physics_process(false)
	var d := r.director
	# Open country outside Trevinstir, where a new character starts.
	var start := host.world.from_pixel(Vector2(host.world.start_pixel) + Vector2(0.5, 0.5))
	for i in 2000:
		var out := Vector2(start.x, start.z) + Vector2.from_angle(i * 2.4) * (400.0 + i * 2.0)
		if r.open_country(out) and WorldWilds.level_ground(host.world, out, 10.0, 3.0) and not r.wilds.row_at(out).is_empty():
			start = Vector3(out.x, 0.0, out.y)
			break
	host.stand_at(start)
	var here := Vector2(start.x, start.z)
	var p := here + Vector2(80, 0)
	for key: String in d.SITES:
		assert(d.start(r, p, key))
		assert(host.set_pieces.has(d.site_id))
		for prop: String in d.SITES[key][2]:
			assert(ResourceLoader.exists("res://assets/models/doodads/sites/" + prop + ".glb"))
		if d.band:
			assert(r.foes() <= r.MAX_FOES)
			var count := d.reserve.size()
			d.band.withdraw()
			d.advance(0.1, here, r)
			assert(d.population() == count)
		else:
			assert(d.stall.is_inside_tree() and d.stall.trade == d.SITES[key][3])
		d.advance(0.1, p + Vector2(300, 0), r)
		assert(d.title.is_empty() and d.population() == 0 and not host.set_pieces.has(d.site_id))
		await get_tree().process_frame
	print("PASS all ", d.SITES.size(), " sites, waves, shops and cleanup")
	d.try_site(r, here, 1.0)
	assert(d.title.is_empty())
	var tries := 0
	for i in 60:
		host.player.rotation.y = i * 2.4
		d.try_site(r, here, 40.0)
		tries += 1
		if not d.title.is_empty():
			break
	print("INFO a site after ", tries, " looks round")
	assert(not d.title.is_empty())
	assert(d.centre.distance_to(here) > 130)
	host.stand_at(start)
	assert(d.title.is_empty())
	print("PASS placement, cooldown and warp")
	var c := r.camp
	for i in 100:
		var q := here + Vector2.from_angle(i * 2.4) * (200 + i * 12)
		if not r.open_country(q) or WorldWilds.near_road(host.flora.net, q):
			continue
		host.player.global_position = Vector3(q.x - host.offset.x, host.world.ground_at(q.x, q.y) + 1, q.y - host.offset.y)
		c.try_camp(r, q, 10)
		if not c.title.is_empty():
			break
	assert(c.band != null and c.hidden(r, c.centre))
	assert(not WorldWilds.near_road(host.flora.net, c.centre))
	var target := Vector3(c.centre.x - host.offset.x, host.world.ground_at(c.centre.x, c.centre.y), c.centre.y - host.offset.y)
	host.player.camera.look_at(target)
	assert(not c.hidden(r, c.centre))
	c.advance(0.1, c.centre + Vector2(300, 0), r)
	assert(c.band != null)
	r.clear()
	assert(c.band == null and not host.set_pieces.has(c.site_id))
	print("PASS hidden camp, visible retention, warp cleanup")
	host.stand_at(start)
	var xp := GameState.player_xp
	for group: String in d.Skirmish.MATCHES:
		assert(d.start_clash(r, p, group))
		for frame in 600:
			d.advance(0.1, here, r)
			if not d.clash.active:
				break
			await get_tree().physics_frame
		assert(not d.clash.active and d.population() in [1, 2], "battle did not resolve " + group)
		assert(GameState.player_xp == xp)
		print("PASS ", group, " battle, survivors ", d.population())
		d.clear(host)
	assert(d.start_clash(r, p, "bandits"))
	while d.band.members.size() < 4:
		d.advance(0.1, here, r)
		await get_tree().physics_frame
	d.band.members[0].foe.mark_in_combat()
	d.advance(0.2, here, r)
	assert(not d.clash.active and d.population() == 4)
	r.clear()
	assert(d.clash == null)
	print("PASS player intervention and cleanup")
	get_tree().quit()
