extends Node
## Aether Rifts in the Campaign world, at a spot this test sets in memory:
## one stands there near the player, opens at its region's Area Level, keeps its
## foes on the ground through an origin shift, shuts with its kills when you
## leave, and closes for good. Never saves (game_started stays false).
## Run: Godot --headless --path . res://tests/world/test_world_rifts.tscn --quit-after 60000

const ID := "test_rift"

var _fails := 0

func _ready() -> void:
	_run.call_deferred()

func _process(_delta: float) -> void:
	if Time.get_ticks_msec() > 100000:
		print("FAIL stalled")
		get_tree().quit(1)

func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		_fails += 1

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _life(w: CampaignWorld) -> void:
	w.player.health.max_health = 1.0e9
	w.player.health.current_health = 1.0e9

## The only rift, 510 m from the world's start.
static func add_rift(w: CampaignWorld, id: String) -> Dictionary:
	var s := {"id": id, "x": 57613.0, "z": 20548.0}
	w.rifts.sites.assign([s])
	return s

## Puts the player `away` metres east of the rift.
func _stand(w: CampaignWorld, n: Dictionary, away: float) -> void:
	var x := float(n.x) - w.world.size_m().x * 0.5 + away
	var z := float(n.z) - w.world.size_m().y * 0.5
	w.player.global_position = Vector3(x - w.offset.x, w.world.ground_at(x, z) + 0.3, z - w.offset.y)
	w.player.velocity = Vector3.ZERO
	w.collision.build_now(w.player.global_position)

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	GameState.player_level = 7
	var w := get_parent() as CampaignWorld
	await _frames(20)
	w.player.set_physics_process(false)
	var n := add_rift(w, ID)
	_check(WorldRifts.is_unknown(ID), "nobody knows of it at first")
	await _frames(30)
	_check(w.rifts.rift(ID) == null, "nothing stands there from far off")
	_stand(w, n, 100.0)
	await _frames(30)
	var r := w.rifts.rift(ID)
	_check(r != null and r.stage == AetherRift.Stage.DORMANT, "a shut rift stands near you")
	if r == null:
		get_tree().quit(1)
		return
	var a := r.global_position + Vector3(w.offset.x, 0.0, w.offset.y)
	_check(absf(a.y - w.world.ground_at(a.x, a.z)) < 0.5, "on the ground")
	_stand(w, n, 7.0)
	await _frames(20)
	_check(r.stage == AetherRift.Stage.POURING and GameState.world_rifts.has(ID), "it opens near you and is known")
	for i in 400:
		_life(w)
		await get_tree().physics_frame
	var foes := r.living()
	_check(foes.size() >= 5 and foes.all(func(e: Enemy) -> bool: return e.level == w.rifts.rift(ID).level and e.level == AreaLevel.current()), "Aetherials of the area's level came out (%d)" % foes.size())
	if foes.size() < 3:
		get_tree().quit(1)
		return
	# The floating origin moves mid-fight.
	var gap := foes[0].global_position - r.global_position
	w._shift_loose(Vector3(1024.0, 0.0, 0.0))
	w.collision.shift(Vector2i(1024, 0), w.offset + Vector2i(1024, 0))
	w._set_offset(w.offset + Vector2i(1024, 0))
	_check((foes[0].global_position - r.global_position).distance_to(gap) < 0.01, "an origin shift carries rift and foes together")
	await _frames(30)
	foes = r.living()
	_check(foes.all(func(e: Enemy) -> bool:
		return absf(e.global_position.y - w.world.ground_at(e.global_position.x + w.offset.x, e.global_position.z + w.offset.y)) < 1.5), "foes stand on the ground")
	for i in 3:
		foes[i].health.apply_damage(1.0e12)
	await _frames(5)
	_stand(w, n, 90.0)
	await _frames(40)
	var again := w.rifts.rift(ID)
	_check(again != null and again.stage == AetherRift.Stage.DORMANT and again.killed == 3 and again.living().is_empty(), "leaving shuts it and keeps the kills (%d)" % (again.killed if again else -1))
	_stand(w, n, 7.0)
	var frames := 0
	while is_instance_valid(again) and again.stage != AetherRift.Stage.CLOSED and frames < 4000:
		_life(w)
		frames += 1
		if frames % 15 == 0:
			for e in again.living():
				e.health.apply_damage(1.0e12)
		await get_tree().physics_frame
	await _frames(90)
	_check(is_instance_valid(again) and again.sent == AetherRift.TOTAL and WorldRifts.is_closed(ID), "beaten, it is closed")
	_check(w.find_children("*", "LootPickup", false, false).size() >= 3, "it leaves loot")
	# What a save file would hold.
	GameState.world_rifts = JSON.parse_string(JSON.stringify(GameState.world_rifts))
	_check(WorldRifts.is_closed(ID), "its record survives JSON")
	_stand(w, n, 400.0)
	await _frames(30)
	_check(w.rifts.rift(ID) == null, "it is taken down far away")
	_stand(w, n, 7.0)
	await _frames(60)
	var last := w.rifts.rift(ID)
	_check(last != null and last.stage == AetherRift.Stage.CLOSED, "it stays closed for good")
	print("DONE fails=", _fails)
	get_tree().quit(1 if _fails > 0 else 0)
