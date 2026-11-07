extends Node
## Windowed probe: an Ascendant of each spellbook unit casts each spell at the
## player on a real map; logs every frame over SPIKE_MS while it plays, with
## pipeline compiles and node delta.
## Run windowed: Godot --path . res://tests/perf/probe_ascendant_spells.tscn --resolution 1600x900 -- [unit_id] [style]

const MAP := "res://levels/generated_map/GeneratedMap.tscn"
const SPIKE_MS := 25.0

var map: GeneratedMap
var player: Player

func _ready() -> void:
	_run.call_deferred()

func _pipelines() -> int:
	var total := 0
	for m in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		total += int(Performance.get_monitor(m))
	return total

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var only: String = args[0] if args.size() > 0 else ""
	var style: String = args[1] if args.size() > 1 else "dungeon_cellblock"
	GameState.reset_to_defaults()
	GameState.game_started = false
	var figment := FigmentRoller.roll(1)
	figment.tileset_id = style
	GameState.active_map = figment
	seed(7)
	map = load(MAP).instantiate()
	add_child(map)
	for i in 60:
		await get_tree().process_frame
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	player = get_tree().get_first_node_in_group("player") as Player
	player.set_physics_process(false)
	player.health.max_health = 1.0e9
	player.health.current_health = 1.0e9
	SpellWarmup.done = false
	await SpellWarmup.run(get_tree())
	for i in 30:
		await get_tree().process_frame
	if args.has("live"):
		await _live(only if only != "" else "legion_dreadknight")
		print("PROBE_DONE")
		get_tree().quit()
		return
	for unit_id in Constants.ASCENDANT_UNITS:
		if only != "" and unit_id != only:
			continue
		var e := EnemyRoster.create_unit(unit_id)
		map.add_child(e)
		var fwd := -player.global_transform.basis.z
		e.global_position = player.global_position + fwd * 7.0
		EnemyRarityComponent.attach(e, Constants.EnemyRarity.ASCENDANT, [] as Array[EnemyAffix])
		e.health.max_health = 1.0e9
		e.health.current_health = 1.0e9
		for i in 20:
			await get_tree().process_frame
		var brain := e.boss_brain
		if brain == null:
			print("NOBRAIN ", unit_id)
			continue
		brain.set_physics_process(false)
		for a in brain.abilities:
			for rep in 2:
				await _measure("%s/%s#%d" % [unit_id, a.id, rep], brain, a)
		brain.set_physics_process(true)
		e.queue_free()
		for i in 30:
			await get_tree().process_frame
	print("PROBE_DONE")
	get_tree().quit()

## A real fight: the player stands still with physics on, the Ascendant
## (rolled affixes) runs its own AI for 45 s.
func _live(unit_id: String) -> void:
	player.set_physics_process(true)
	var e := EnemyRoster.create_unit(unit_id)
	map.add_child(e)
	var gap := 8.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("gap="):
			gap = float(arg.trim_prefix("gap="))
	e.global_position = player.global_position - player.global_transform.basis.z * gap
	EnemyRarityComponent.attach(e, Constants.EnemyRarity.ASCENDANT, EnemyRarityComponent.roll_affixes(Constants.EnemyRarity.ASCENDANT))
	e.health.max_health = 1.0e9
	e.health.current_health = 1.0e9
	for i in 20:
		await get_tree().process_frame
	var events: PackedStringArray = []
	if e.boss_brain:
		e.boss_brain.ground_struck.connect(func(a: BossAbility, _c: Vector3, _r: float) -> void: events.append("struck:" + a.id))
		e.boss_brain.hazard_ended.connect(func(a: BossAbility, _c: Vector3, _r: float) -> void: events.append("ended:" + a.id))
	var start := Time.get_ticks_usec()
	var last := start
	var pipes := _pipelines()
	var worst := 0.0
	var frames := 0
	var only_cast := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("cast="):
			only_cast = arg.trim_prefix("cast=")
	var next_cast := 2.0
	var turn := 0
	while (Time.get_ticks_usec() - start) / 1.0e6 < 45.0:
		if e.boss_brain and (Time.get_ticks_usec() - start) / 1.0e6 >= next_cast:
			next_cast += 6.0
			var a: BossAbility = e.boss_brain.find(only_cast) if only_cast != "" else e.boss_brain.abilities[turn % e.boss_brain.abilities.size()]
			# Put the player back out at range so every pull drags the full way.
			player.global_position = e.global_position + (player.global_position - e.global_position).normalized() * gap
			turn += 1
			events.append("cast:" + a.id)
			e.boss_brain.cast(a)
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		frames += 1
		worst = maxf(worst, ms)
		var p := _pipelines()
		if ms > SPIKE_MS:
			print("SPIKE live t=%.1fs %.1fms pipelines+%d hazards=%d hp=%.0f events=%s" % [(now - start) / 1.0e6, ms, p - pipes, e.boss_brain.hazard_count() if e.boss_brain else -1, player.health.current_health, ", ".join(events)])
		elif not events.is_empty():
			print("EVENT t=%.1fs %.1fms %s" % [(now - start) / 1.0e6, ms, ", ".join(events)])
		events.clear()
		pipes = p
	print("LIVE frames=%d worst=%.1fms" % [frames, worst])

func _measure(label: String, brain: BossBrain, a: BossAbility) -> void:
	var last := Time.get_ticks_usec()
	var pipes := _pipelines()
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var worst := 0.0
	var t0 := Time.get_ticks_usec()
	brain.cast(a)
	var cast_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var t := 0.0
	# Hazards tick from _physics_process; run that by hand while the brain is held.
	while t < a.telegraph + maxf(a.duration, 1.5) + 1.0:
		brain._tick_hazards(get_physics_process_delta_time())
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		t += ms / 1000.0
		worst = maxf(worst, ms)
		var p := _pipelines()
		var n := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if ms > SPIKE_MS:
			print("SPIKE %s t=%.2fs %.1fms pipelines+%d nodes%+d" % [label, t, ms, p - pipes, n - nodes])
		pipes = p
		nodes = n
	print("CAST %s call=%.2fms worst=%.1fms" % [label, cast_ms, worst])
