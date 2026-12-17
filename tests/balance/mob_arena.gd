extends Node
## Real fights for every regular monster against an on-level player standing
## in the Hub. Pressure phase: the monster's own AI chases and attacks for
## PRESSURE_SECONDS after its first hit, untouched, for its real damage per
## second against the model's. Kill phase: the player answers with the
## reference hit (MobScalingModel.player_hit) every PLAYER_SWING seconds, and
## the time to kill is compared with the paper hits to kill. Flags units that
## never attack, hit far off their curve, or die far off the paper. The
## player's pools refill every frame, so the player never dies.
## Writes documents/reports/mob_arena/<stamp>.md and prints a summary.
## Run: Godot --headless --path . res://tests/balance/mob_arena.tscn --quit-after 9000000 -- [levels=1,31,61,89] [mobs=id,id] [repeats=1] [speed=2]

const PLAYER_SWING := 1.0
const ENGAGE_RANGE := 14.0
const PRESSURE_SECONDS := 12.0
const KILL_SECONDS := 60.0
## Real over paper time to kill outside this band is flagged.
const TTK_LOW := 0.5
const TTK_HIGH := 2.0
const SPAWN_DISTANCE := 8.0
const TIME_SCALE := 2.0
const PLAYER_POOL := 1.0e12
## Realised over model damage per second outside this band is flagged.
const DPS_LOW := 0.3
const DPS_HIGH := 2.0
## Seconds after spawn by which a unit should have landed a hit.
const ENGAGE_LIMIT := 15.0

var _player: Player
## Depths land on 3n - 2 (1, 31, 61), Tiers on 68 + n.
var _levels: Array[int] = [1, 31, 61, 89]
var _mobs: Array[String] = []
var _repeats := 1
var _speed := TIME_SCALE
var _verbose := false
var _rows: Array[Dictionary] = []

## Game seconds and damage taken, counted every physics step: awaiting
## physics_frame can skip steps when the machine is busy.
var _clock := 0.0
var _taken := 0.0
var _hits := 0
var _first_hit := -1.0

func _ready() -> void:
	process_physics_priority = -100
	_run.call_deferred()

func _physics_process(delta: float) -> void:
	_clock += delta
	if _player == null:
		return
	var lost := _refill()
	if lost > 0.0:
		if _verbose:
			print("    %.2f lost %.1f" % [_clock, lost])
		_hits += 1
		_taken += lost
		if _first_hit < 0.0:
			_first_hit = _clock

func _args() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"levels":
				_levels.clear()
				for v in kv[1].split(","):
					_levels.append(int(v))
			"mobs":
				for v in kv[1].split(","):
					_mobs.append(v)
			"repeats":
				_repeats = maxi(int(kv[1]), 1)
			"verbose":
				_verbose = kv[1] == "1"
			"speed":
				_speed = clampf(float(kv[1]), 0.25, 4.0)
	if _mobs.is_empty():
		_mobs = MobScalingModel.regular_ids()

func _run() -> void:
	_args()
	SaveManager.slot_prefix = "user://mob_arena_slot"
	GameState.reset_to_defaults()
	GameState.game_started = false
	add_child(load("res://levels/hub/Hub.tscn").instantiate())
	for i in 10:
		await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player") as Player
	# A pool no hit can empty: a fresh character's Life is one-shot from
	# about Area Level 20, and a dead player takes no more hits.
	_player.health.set_max_health(PLAYER_POOL)
	_player.health.current_health = PLAYER_POOL
	Engine.time_scale = _speed
	var started := Time.get_ticks_msec()
	for level in _levels:
		GameState.active_map = _figment_for(level)
		GameState.player_level = level
		for id in _mobs:
			for r in _repeats:
				_rows.append(await _fight(id, level))
	Engine.time_scale = 1.0
	GameState.active_map = null
	var path := _write_report((Time.get_ticks_msec() - started) / 1000.0)
	print("MOB ARENA DONE: %d fights, %d flagged, report %s" % [_rows.size(), _rows.filter(func(r: Dictionary) -> bool: return not (r["flags"] as Array).is_empty()).size(), path])
	get_tree().quit()

## A Depth for Area Level 1-67, else the Tier that lands on the level.
func _figment_for(level: int) -> FigmentItem:
	var f := FigmentItem.new()
	if level <= AreaLevel.DEPTHS * AreaLevel.LEVELS_PER_DEPTH:
		f.depth = ceili(level / float(AreaLevel.LEVELS_PER_DEPTH))
	else:
		f.tier = clampi(level - AreaLevel.ENDGAME_BASE, 1, FigmentMods.MAX_TIER)
	return f

func _fight(id: String, level: int) -> Dictionary:
	# Kills give XP; the player's Experience would level up from its own
	# level (1 in a fresh Hub) and drag GameState.player_level down with it,
	# which gave the next unit the far-over-level damage bonus.
	_player.experience.level = level
	_player.experience.xp = 0.0
	GameState.player_level = level
	var def := MobScalingModel.definition(id)
	var e := EnemyRoster.create_unit(id)
	var forward := -_player.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized() if forward.length() > 0.01 else Vector3.FORWARD
	add_child(e)
	e.global_position = _player.global_position + forward * SPAWN_DISTANCE
	var actual_level := e.level
	if _verbose:
		await get_tree().physics_frame
		_refill()
		_player._take_damage_single(100.0, Constants.DamageType.PIERCING, null)
		print("    probe: 100 Piercing costs %.1f; %s outgoing x%.2f, rarity %s" % [_refill(), id, e.get_outgoing_damage_multiplier(), str(e.rarity_component.rarity) if e.rarity_component and "rarity" in e.rarity_component else "-"])
	var row := {"id": id, "category": def.archetype_category, "ranged": def.is_ranged, "level": actual_level, "flags": []}
	var tier := AreaLevel.current_tier()
	row["tier"] = tier
	var model_dps := MobScalingModel.dps(def, actual_level, tier) * GameState.active_map.monster_damage_mult()
	var start := _clock
	_taken = 0.0
	_hits = 0
	_first_hit = -1.0
	var closest := INF
	# Pressure: the monster attacks freely.
	while _clock - start < ENGAGE_LIMIT + PRESSURE_SECONDS and (_first_hit < 0.0 or _clock - _first_hit < PRESSURE_SECONDS):
		await get_tree().physics_frame
		if is_instance_valid(e):
			closest = minf(closest, e.global_position.distance_to(_player.global_position))
	var first_hit := _first_hit - start if _first_hit >= 0.0 else -1.0
	var hits := _hits
	var engaged := _clock - _first_hit if _first_hit >= 0.0 else 0.0
	var real_dps := _taken / engaged if engaged > 1.0 else 0.0
	# Kill: the player swings the reference hit.
	# Armour, Evasion and any front guard in full: Kinetic weapon hits from the front.
	var paper_htk := MobScalingModel.frontal_hits_to_kill(def, actual_level, tier)
	var paper_ttk := maxf(ceilf(paper_htk) - 1.0, 0.0) * PLAYER_SWING
	# Long Tier 21 kills get room: the window is KILL_SECONDS or twice the paper.
	var kill_window := maxf(KILL_SECONDS, paper_ttk * TTK_HIGH + 5.0)
	var kill_start := _clock
	var next_swing := _clock
	var killed_at := -1.0
	while _clock - kill_start < kill_window and is_instance_valid(e):
		if e.health.current_health <= 0.0:
			killed_at = _clock - kill_start
			break
		await get_tree().physics_frame
		if _clock >= next_swing and is_instance_valid(e) and e.global_position.distance_to(_player.global_position) <= ENGAGE_RANGE:
			next_swing = _clock + PLAYER_SWING
			e.take_damage(MobScalingModel.player_hit(actual_level), Constants.DamageType.KINETIC, false, true)
	if killed_at < 0.0 and not is_instance_valid(e):
		killed_at = _clock - kill_start
	row["first_hit"] = first_hit
	row["hits"] = hits
	row["dps"] = real_dps
	row["model_dps"] = model_dps
	row["ratio"] = real_dps / model_dps if model_dps > 0.0 else 0.0
	row["killed_at"] = killed_at
	row["paper_ttk"] = paper_ttk
	row["closest"] = closest
	row["paper_htk"] = paper_htk
	var flags: Array = row["flags"]
	if first_hit < 0.0:
		flags.append("never hit the player")
	elif first_hit > ENGAGE_LIMIT:
		flags.append("first hit at %.0fs" % first_hit)
	if first_hit >= 0.0 and engaged > 2.0 and (row["ratio"] < DPS_LOW or row["ratio"] > DPS_HIGH):
		flags.append("DPS x%.2f of model" % row["ratio"])
	if killed_at < 0.0:
		flags.append("alive after %.0fs (paper %.0fs)" % [kill_window, paper_ttk])
	elif paper_ttk >= 2.0 and (killed_at / paper_ttk < TTK_LOW or killed_at / paper_ttk > TTK_HIGH):
		flags.append("died at %.1fs, paper %.1fs" % [killed_at, paper_ttk])
	if closest > ENGAGE_RANGE:
		flags.append("never closed in (%.1fm)" % closest)
	if absi(actual_level - level) > 2:
		flags.append("level %d, not %d" % [actual_level, level])
	if is_instance_valid(e):
		e.queue_free()
	_refill()
	for i in 3:
		await get_tree().physics_frame
	print("  %-26s AL%-3d first hit %5.1fs  hits %3d  dps %8.1f (model %8.1f, x%.2f)  dead %5.1fs (paper %4.1fs)  %s" % [id, actual_level, first_hit, hits, real_dps, model_dps, row["ratio"], killed_at, paper_ttk, ", ".join(flags)])
	return row

## Damage the player took since the last call; refills Life and Ward.
func _refill() -> float:
	var h := _player.health
	var w := _player.ward
	if h.max_health < PLAYER_POOL:
		h.set_max_health(PLAYER_POOL)
	var lost := (h.max_health - h.current_health) + ((w.max_ward - w.current_ward) if w else 0.0)
	h.current_health = h.max_health
	if w:
		w.current_ward = w.max_ward
	return maxf(lost, 0.0)

func _write_report(seconds: float) -> String:
	var dir := "res://documents/reports/mob_arena/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var path := dir + "arena_%s.md" % stamp
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return "(could not write)"
	var flagged := _rows.filter(func(r: Dictionary) -> bool: return not (r["flags"] as Array).is_empty())
	f.store_line("# Mob arena %s" % stamp)
	f.store_line("")
	f.store_line("%d fights (levels %s, repeats %d, Normal rarity) in %.0f s real time. %d flagged." % [_rows.size(), str(_levels), _repeats, seconds, flagged.size()])
	f.store_line("")
	f.store_line("The player stands still with no gear. Pressure: the unit attacks freely for %.0f s after its first hit; model DPS is its hit over its attack cycle. Kill: the player answers with the reference hit (a plain standard unit takes %d) every %.1f s; paper kill time counts Armour, Evasion and front guards in full against these Kinetic weapon hits from the front. Level 89 runs as Tier 21, whose ramp (x%.1f Life, x%.1f damage) is in the model." % [PRESSURE_SECONDS, roundi(MobScalingModel.REF_HITS), PLAYER_SWING, AreaLevel.health_scale(89, 21) / AreaLevel.health_scale(89), AreaLevel.damage_scale(89, 21) / AreaLevel.damage_scale(89)])
	f.store_line("")
	if not flagged.is_empty():
		f.store_line("## Flagged")
		f.store_line("")
		for r in flagged:
			f.store_line("- **%s** AL%d: %s" % [r["id"], r["level"], ", ".join(r["flags"])])
		f.store_line("")
	f.store_line("## All fights")
	f.store_line("")
	f.store_line("| Unit | Type | AL | Tier | First hit (s) | Hits | DPS | Model DPS | Ratio | Kill time (s) | Paper kill time (s) |")
	f.store_line("|---|---|---|---|---|---|---|---|---|---|---|")
	for r in _rows:
		f.store_line("| %s | %s%s | %d | %d | %.1f | %d | %.1f | %.1f | %.2f | %.1f | %.1f |" % [r["id"], r["category"], " (ranged)" if r["ranged"] else "", r["level"], r["tier"], r["first_hit"], r["hits"], r["dps"], r["model_dps"], r["ratio"], r["killed_at"], r["paper_ttk"]])
	return path
