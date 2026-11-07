extends Node
## Windowed GroundFx cost probe on a real map: frame times with no patches,
## a steady stream (one patch every 0.25 s, mixed kinds), and a 40-patch cap
## of big burning/shocked ground. Logs spike frames with pipeline compiles and
## which spawns/expiries landed in them.
## Run windowed: Godot --path . res://tests/perf/probe_ground_fx.tscn --resolution 1600x900 -- [style]

const MAP := "res://levels/generated_map/GeneratedMap.tscn"
const SPIKE_MS := 25.0
const KINDS := [GroundFx.Kind.BURNING, GroundFx.Kind.SHOCKED, GroundFx.Kind.CHILLED, GroundFx.Kind.DECAYED, GroundFx.Kind.PALLID, GroundFx.Kind.FISSURE, GroundFx.Kind.PERMAFROST]

var map: GeneratedMap
var player: Player
var _events: PackedStringArray = []

func _ready() -> void:
	_run.call_deferred()

func _pipelines() -> int:
	var total := 0
	for m in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		total += int(Performance.get_monitor(m))
	return total

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var style: String = args[0] if args.size() > 0 else "dungeon_cellblock"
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
	player.health.max_health = 1.0e8
	player.health.current_health = 1.0e8
	SpellWarmup.done = false
	await SpellWarmup.run(get_tree())
	for i in 30:
		await get_tree().process_frame
	await _phase("baseline", 4.0, func(_t: float) -> void: pass)
	var state := {"next": 0.0, "i": 0}
	await _phase("stream", 12.0, func(t: float) -> void:
		if t >= state.next:
			state.next = t + 0.25
			var k: int = KINDS[state.i % KINDS.size()]
			state.i += 1
			_spawn(k, randf_range(1.0, 2.2), 4.0))
	for i in 90:
		await get_tree().process_frame
	await _phase("cap40", 8.0, func(t: float) -> void:
		if t < 0.05:
			for i in 40:
				_spawn(GroundFx.Kind.BURNING if i % 2 == 0 else GroundFx.Kind.SHOCKED, 2.5, 6.0))
	for i in 120:
		await get_tree().process_frame
	# Each kind again after every patch is gone: does coming back hitch?
	for k in KINDS:
		var before := Time.get_ticks_usec()
		_spawn(k, 1.5, 0.6)
		await get_tree().process_frame
		await get_tree().process_frame
		print("REAPPEAR %s frame=%.1fms %s" % [GroundFx.NAMES[k], (Time.get_ticks_usec() - before) / 1000.0, ", ".join(_events)])
		_events.clear()
		for i in 90:
			await get_tree().process_frame
		_events.clear()
	print("PROBE_DONE")
	get_tree().quit()

func _spawn(kind: int, radius: float, lasts: float) -> void:
	var fwd := -player.global_transform.basis.z
	var spot := player.global_position + fwd * randf_range(3.0, 10.0) + fwd.cross(Vector3.UP) * randf_range(-5.0, 5.0)
	var t0 := Time.get_ticks_usec()
	var g := GroundFx.spawn(map, spot, radius, kind as GroundFx.Kind, Color(0, 0, 0, 0), lasts, 0.8)
	var us := Time.get_ticks_usec() - t0
	_events.append("spawn:%s %.2fms" % [GroundFx.NAMES[kind], us / 1000.0])
	g.tree_exiting.connect(func() -> void: _events.append("free:" + GroundFx.NAMES[kind]))

func _phase(label: String, seconds: float, tick: Callable) -> void:
	var times: Array[float] = []
	var procs: Array[float] = []
	var start := Time.get_ticks_usec()
	var last := start
	var pipes := _pipelines()
	var spikes := 0
	_events.clear()
	while (Time.get_ticks_usec() - start) / 1.0e6 < seconds:
		tick.call((Time.get_ticks_usec() - start) / 1.0e6)
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		times.append(ms)
		procs.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		var p := _pipelines()
		if ms > SPIKE_MS and times.size() > 3:
			spikes += 1
			print("SPIKE %s %.1fms pipelines+%d decals=%d events=%s" % [label, ms, p - pipes, get_tree().root.find_children("*", "Decal", true, false).size(), ", ".join(_events)])
		pipes = p
		_events.clear()
	var sorted := times.duplicate()
	sorted.sort()
	var avg := 0.0
	for t in times:
		avg += t
	avg /= maxf(times.size(), 1)
	var pavg := 0.0
	for t in procs:
		pavg += t
	pavg /= maxf(procs.size(), 1)
	print("PHASE %s frames=%d avg=%.2fms p99=%.2fms worst=%.2fms proc_avg=%.2fms spikes=%d nodes=%d particles=%d decals=%d" % [label, times.size(), avg,
		sorted[int(sorted.size() * 0.99)], sorted[-1], pavg, spikes, Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		get_tree().root.find_children("*", "CPUParticles3D", true, false).size(), get_tree().root.find_children("*", "Decal", true, false).size()])
