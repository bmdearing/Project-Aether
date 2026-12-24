extends Node
## Headless checks of the aqueduct railway: stations stand level and dry, the
## stairs and platform hold you, a ticket takes the fare and the ride ends on
## the platform of the stop you picked.

var _fails := 0

func _ready() -> void:
	call_deferred("_run")

func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1

func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _run() -> void:
	GameState.game_started = false
	var w := get_parent() as CampaignWorld
	await _ticks(10)
	var rail := w.rail
	var p := w.player
	w.wilds.enabled = false
	_check(rail.net.lines.size() == 3 and rail.stops.size() >= 20, "lines and stations load")
	var worst := 0.0
	var wet := 0
	for s in rail.stops:
		for x: float in [-22.0, 0.0, 20.0]:
			for z: float in [-7.0, 6.0, 12.0]:
				var q := rail.from_station(s, Vector3(x, 0.0, z))
				worst = maxf(worst, absf(w.world.ground_at(q.x, q.z) - s.at.y))
				wet += 1 if w.world.water_at(q.x, q.z) > w.world.ground_at(q.x, q.z) + 0.05 else 0
	_check(worst < 0.6, "ground level under every station (%.2f m off at most)" % worst)
	_check(wet == 0, "every station is dry")
	# Neighbouring shuttles never share a platform.
	var clash := false
	for sh in rail._shuttles:
		for t in range(0, int(sh.half * 2.0), 7):
			var here: Array = WorldRail.shuttle_at(sh.line, sh.leg, sh.half, t)
			clash = clash or here[0] < sh.line.stop(sh.leg) - 0.1 or here[0] > sh.line.stop(sh.leg + 1) + 0.1
			for other in rail._shuttles:
				if other.line == sh.line and other.leg == sh.leg + 1:
					clash = clash or absf(WorldRail.shuttle_at(sh.line, other.leg, other.half, t)[0] - here[0]) < RailTrain.LENGTH
	_check(not clash, "shuttles keep to their legs and never meet")
	var from: WorldRail.Stop = null
	for s in rail.stops:
		if s.line.stations[s.index].name == "Trevinstir":
			from = s
	w.stand_at(rail.from_station(from, WorldRail.OUTSIDE + Vector3.UP * 0.3))
	await _ticks(20)
	_check(from.node != null and from.train != null, "the station stands with a train waiting")
	_check(p.is_on_floor(), "you stand at the foot of the stairs")
	# Up the stairs, by hand: a capsule pushed along them.
	p.set_physics_process(false)
	for leg: Vector3 in [Vector3(20.0, 0.0, 11.9), Vector3(-0.8, 9.2, 11.9), Vector3(-0.8, 9.2, 8.0), WorldRail.KIOSK + Vector3(0.8, 8.0, 0.0)]:
		var goal := rail.from_station(from, leg)
		for i in 500:
			var flat := goal - w.player_world_position()
			flat.y = 0.0
			if flat.length() < 0.2:
				break
			p.velocity = flat.normalized() * 6.0 + Vector3.UP * (p.velocity.y - 0.4 if not p.is_on_floor() else -1.0)
			p.move_and_slide()
			await get_tree().physics_frame
		print("walked to ", leg, ": ", (w.player_world_position() - from.at).snapped(Vector3.ONE * 0.1), " of ", (goal - from.at).snapped(Vector3.ONE * 0.1))
	p.set_physics_process(true)
	await _ticks(5)
	_check(absf(w.player_world_position().y - from.at.y - 9.15) < 0.4, "the stairs lead up to the platform")
	await get_tree().process_frame
	_check(rail._near == from, "the ticket window answers")
	var list := rail.departures(from)
	for d in list:
		print("  ", d.name, " ", roundi(d.metres / 1000.0), " km  ", Coin.format(d.fare), "  level ", d.level)
	var to: WorldRail.Stop = list[list.size() - 1].stop
	GameState.coin = 0
	_check(not await rail.board(to), "no fare, no ride")
	GameState.coin = 5000
	var screen := DeparturesScreen.open_for(get_tree(), rail, from)
	_check(screen.is_open() and screen._rows.get_child_count() == list.size() + 1, "the board lists every stop")
	screen.close()
	_check(await rail.board(to), "boarded")
	_check(GameState.coin == 5000 - int(list[list.size() - 1].fare), "the fare is paid")
	_check(p.is_action_locked() and not w.wilds.enabled, "no fighting aboard")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 9000:
		await get_tree().process_frame
	var gone := absf(rail._ride_s - from.line.stop(from.index))
	_check(gone > 40.0 and p.global_position.distance_to(rail.riding.saloon().global_position) < 3.0, "the train carries you (%.0f m)" % gone)
	w._store_spot()
	var spot := Vector3(GameState.world_spot.x, from.at.y, GameState.world_spot.z)
	_check(spot.distance_to(rail.from_station(from, WorldRail.OUTSIDE)) < 1.0, "saving aboard keeps the station you left")
	await rail.skip()
	_check(absf(rail._ride_s - to.line.stop(to.index)) < 500.0, "skipped to the last stretch")
	await rail.arrived
	await _ticks(60)
	var at := w.player_world_position() - to.at
	print("arrived ", at)
	_check(Vector2(at.x, at.z).length() < 12.0 and absf(at.y - 9.15) < 0.4 and p.is_on_floor(), "you get off onto the platform")
	_check(not p.is_action_locked() and w.wilds.enabled and rail.riding == null, "everything works again")
	print("DONE fails=", _fails)
	get_tree().quit()
