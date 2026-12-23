extends Node
## Casts every damaging spell for real at stationary dummies and prints the
## DPS that lands at level 20, on one enemy and on a pack of five, with the
## baseline character (no gear, no web points, no ailments, unlimited Mana).
## Spells recast as fast as their cast time and recovery allow; fields with a
## limit are kept at the limit. "busy" is the share of the time spent casting.
## Skills are left out: they deal the weapon's own hit.
## Runs in real time (HitCooldown reads the clock), so split it with a shard:
## Godot --headless --path . res://tests/balance/probe_spell_dps.tscn -- <shard> <shards> [spell ids]

const DIR := "res://data/abilities/instances/"
const LEVEL := 20
const LIFE := 1.0e9
## Long enough for lingering casts (Spark, Winter's Eye, fields) to overlap fully.
const WARM_UP := {"spark": 6.0, "winters_eye": 4.0, "blizzard": 5.0, "flame_wall": 6.0, "tornado": 6.0, "caltrops": 1.0}
const WARM_UP_DEFAULT := 1.5
const WINDOW := 5.0
const PLAYER_Z := 3.5
const PACK := [Vector3(0, 0, 0), Vector3(1.8, 0, 0), Vector3(-1.8, 0, 0), Vector3(1.0, 0, -1.8), Vector3(-1.0, 0, -1.8)]
## Seconds between uses where it isn't the cast time: a field's duration over
## its limit, a channel's length, or an assumed trigger rate.
const EVERY := {
	"blizzard": 5.0 / 3.0, "flame_wall": 3.0, "tornado": 2.0, "caltrops": 5.0, "linger": 6.0, "pale_thread": 5.0,
	"flame_jets": 1.8, "wraith": 20.0, "invocation_of_arach": 15.0, "thunderstorm": 2.0,
	"frost_armor": 1.0, "booming_blade": 1.0, "earths_answer": 1.6,
}
const NOTES := {
	"frost_armor": "hit once a second", "booming_blade": "added to a swing a second", "invocation_of_arach": "one spider",
	"earths_answer": "stage 4", "corpse_explosion": "without the corpse's Life", "shatter": "one Chill each cast",
}

var _player: Player
var _cast: PlayerAbilityCast
var _arena: Node3D

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	var args := OS.get_cmdline_user_args()
	var shard := int(args[0]) if args.size() > 1 else 0
	var shards := int(args[1]) if args.size() > 1 else 1
	_arena = Node3D.new()
	add_child(_arena)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(120, 1, 120)
	shape.shape = box
	shape.position.y = -0.5
	body.add_child(shape)
	_arena.add_child(body)
	_player = load("res://entities/player/Player.tscn").instantiate()
	_arena.add_child(_player)
	for i in 3:
		await get_tree().physics_frame
	_player.set_physics_process(false)
	_cast = _player.ability_cast
	var ids := []
	for f in DirAccess.get_files_at(DIR):
		f = f.trim_suffix(".remap")
		var a := load(DIR + f) as Ability if f.ends_with(".tres") else null
		if a and a.deals_damage() and not a.is_skill:
			ids.append(f.get_basename())
	# Named spells after the shard numbers measure only those.
	if args.size() > 2:
		ids = ids.filter(func(id: String) -> bool: return args.slice(2).has(id))
	var job := 0
	for id: String in ids:
		for count: int in [1, 5]:
			if job % shards == shard:
				await _measure(id, count)
			job += 1
	print("PROBE DONE")
	get_tree().quit()

func _measure(id: String, count: int) -> void:
	for group in ["enemy", "minion", "tornado_field"]:
		for n in get_tree().get_nodes_in_group(group):
			n.remove_from_group(group)
			n.queue_free()
	GameState.booming_blade_on = false
	GameState.toggled_spells.clear()
	_cast._thread_remaining = 0.0
	for i in 5:
		await get_tree().physics_frame
	_player.global_position = Vector3(0, 0, PLAYER_Z)
	_player.rotation.y = 0.0
	_player.camera.rotation.x = -0.15
	var dummies: Array[Enemy] = []
	for i in count:
		dummies.append(_dummy(PACK[i]))
	var a := load(DIR + id + ".tres") as Ability
	a.level = LEVEL
	a.status_chance = 0.0
	var cast_time := a.get_cast_time(_player.stat_sheet) if a.cast_type == Ability.CastType.CAST_TIME else 0.0
	var every: float = EVERY.get(id, maxf(maxf(cast_time, a.base_recovery_time), a.cooldown_seconds))
	if id == "thunderstorm":
		_player.ability_loadout.equip(a, 0)
	if id == "earths_answer":
		cast_time = every
	elif id == "flame_jets":
		cast_time = every
	# Whole uses in the window, so a slow spell isn't rounded up or down.
	var window := maxf(roundf(WINDOW / every), 1.0) * every
	if id in ["wraith", "invocation_of_arach"]:
		window = WINDOW
	for i in 5:
		await get_tree().physics_frame
	var time := 0.0
	var next := 0.0
	var lead: float = WARM_UP.get(id, WARM_UP_DEFAULT)
	var warm := lead if every < maxf(lead, WINDOW) else 0.0
	warm = ceilf(warm / every) * every
	var before := 0.0
	var started := false
	while time < warm + window:
		if not started and time >= warm:
			started = true
			before = _lost(dummies)
		if time >= next:
			next += every
			_use(id, a, dummies)
		_player.mana.current_mana = 1.0e6
		for i in count:
			var d := dummies[i]
			# Their AI drifts and leaps even at 0 move speed.
			if id != "black_hole":
				d.global_position = PACK[i]
				d.velocity = Vector3.ZERO
			if d.stance:
				d.stance.current_stance = 0.0
		await get_tree().physics_frame
		time += get_physics_process_delta_time()
	# One-off uses and fields still in the air land just after the window.
	if warm == 0.0 and not id in ["wraith", "invocation_of_arach"]:
		await get_tree().create_timer(1.0).timeout
	var dps := (_lost(dummies) - before) / window
	var hit := a.predict_damage(_player.stat_sheet)
	print("SPELL %-20s x%d  dps %6.0f  hit %5.0f  every %5.2fs  busy %3.0f%%  mana/s %5.1f  %s" % [id, count, dps, hit, every, cast_time / every * 100.0, a.get_mana_cost(_player.stat_sheet) * (2.2 if id == "earths_answer" else 1.0) / every, NOTES.get(id, "")])

func _use(id: String, a: Ability, dummies: Array[Enemy]) -> void:
	match id:
		"thunderstorm":
			if not GameState.toggled_spells.has(id):
				_cast._cast(a, _player.global_position)
		"booming_blade":
			GameState.booming_blade_on = true
			_cast.on_melee_swing()
		"frost_armor":
			_cast._cast(a, _player.global_position)
			_cast.trigger_frost_armor_retaliation(dummies[0])
		"earths_answer":
			_cast._fire_earths_answer(a, PlayerAbilityCast.EARTHS_ANSWER_STAGES, 1.0, true)
		"invocation_of_arach":
			_cast._summon_spider(Vector3(0.8, 0, 1.0))
		"corpse_explosion":
			_cast._corpse_blast(a, Vector3.ZERO, 0.0, 1.0, true, false)
		"shatter":
			dummies[0].status_effects.apply_effect("chill", null)
			_cast._cast(a, Vector3.ZERO)
		_:
			_cast._cast(a, Vector3.ZERO if a.is_ground_targeted else _player.global_position)

func _dummy(pos: Vector3) -> Enemy:
	var e := EnemyRoster.create_unit("unchartered_brigand")
	_arena.add_child(e)
	e.global_position = pos
	e.move_speed = 0.0
	e.evasion_value = 0.0
	e.armor_value = 0.0
	e.resistance = 0.0
	e.health.max_health = LIFE
	e.health.current_health = LIFE
	var melee := e.get_node_or_null("MeleeAttack")
	if melee:
		melee.set_physics_process(false)
	return e

func _lost(dummies: Array[Enemy]) -> float:
	var total := 0.0
	for d in dummies:
		total += LIFE - d.health.current_health
	return total
