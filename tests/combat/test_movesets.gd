extends Node
## Moveset chains (Melee_Moveset_Overhaul.md section P): light chain on tap,
## heavy chain on hold, light-after-heavy hop, the RMB stance (block or
## readied parry) with its own chain, wall glances, the twirl moveset.
## Run: Godot --headless --path . res://tests/combat/test_movesets.tscn --quit-after 20000

var _checks := 0
var _failures := 0
var _arena: Node3D
var _player: Player

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _run() -> void:
	GameState.reset_to_defaults()
	GameState.game_started = false
	_arena = Node3D.new()
	add_child(_arena)
	_arena.add_child(_box(Vector3(80, 1, 80), Vector3(0, -0.5, 0)))
	_player = load("res://entities/player/Player.tscn").instantiate()
	_arena.add_child(_player)
	await _frames(3)
	for e in get_tree().get_nodes_in_group("enemy"):
		e.remove_from_group("enemy")
		e.queue_free()
	await _frames(2)
	await _test_chains()
	await _test_hop()
	await _test_dash_cancel()
	await _test_block_stance()
	await _test_parry_stance()
	await _test_glance()
	await _test_pirouette()
	_test_recipes()
	_test_old_guards()
	print("moveset tests: %d checks, %d failures" % [_checks, _failures])
	print("MOVESET_TEST_DONE")
	get_tree().quit(1 if _failures > 0 else 0)

func _box(size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	return body

func _equip(weapon_type: String) -> void:
	var w := Weapon.new()
	w.weapon_type = weapon_type
	w.base_damage_min = 20.0
	w.base_damage_max = 20.0
	w.equip_slot = Constants.EquipmentSlot.PRIMARY_WEAPON
	_player.equipment.primary_weapon = w

func _moveset() -> MeleeMoveset:
	return _player.weapon_stance.moveset_for(_player.equipment.primary_weapon)

func _wait_idle() -> void:
	var frames := 0
	while not _player.melee_attack.is_idle() and frames < 600:
		await get_tree().physics_frame
		frames += 1

## Waits for the current swing's recovery, then queues `attack` into it.
func _chain(attack: Callable) -> void:
	var melee := _player.melee_attack
	var frames := 0
	while frames < 400 and melee._state != PlayerMeleeAttack.State.RECOVERY:
		await get_tree().physics_frame
		frames += 1
	attack.call()

func _lapse() -> void:
	await _wait_idle()
	await _frames(int(PlayerMeleeAttack.CHAIN_WINDOW * 60.0) + 6)

## Plays a chain of attacks back to back; returns the move each one played.
func _play(attacks: Array) -> Array[MeleeMove]:
	var melee := _player.melee_attack
	var got: Array[MeleeMove] = []
	for i in attacks.size():
		if i == 0:
			(attacks[0] as Callable).call()
		else:
			await _chain(attacks[i])
			var frames := 0
			while frames < 400 and (melee.is_idle() or melee._state == PlayerMeleeAttack.State.RECOVERY):
				await get_tree().physics_frame
				frames += 1
		got.append(melee.current_move())
	await _lapse()
	return got

func _test_chains() -> void:
	var melee := _player.melee_attack
	for t in ["Shortsword", "Greatsword", "Rapier", "Mace", "Spear", "Halberd", "Gauntlet", "Whip"]:
		_equip(t)
		await _frames(2)
		var set := _moveset()
		_check(set != null and not set.light.is_empty() and not set.heavy.is_empty(), t + " has light and heavy chains")
	_equip("Greatsword")
	await _lapse()
	var set := _moveset()
	var got := await _play([melee.try_light, melee.try_light, melee.try_light, melee.try_light])
	var want: Array[MeleeMove] = [set.light[0], set.light[1], set.light[2], set.light[0]]
	_check(got == want, "light chain plays in order and loops (%s)" % _names(got))
	got = await _play([melee.try_light])
	_check(got[0] == set.light[0], "a lapsed chain starts over")
	got = await _play([melee.try_heavy, melee.try_heavy])
	_check(got[0] == set.heavy[0] and got[1] == set.heavy[1], "heavy chain plays in order (%s)" % _names(got))
	_check(got[0].motion_mult > set.light[0].motion_mult, "a heavy hits harder than a light")
	await _lapse()
	melee.try_light()
	await _frames(3)
	melee.try_light()
	var frames := 0
	while frames < 400 and melee.current_move() == set.light[0]:
		await get_tree().physics_frame
		frames += 1
	_check(melee.current_move() == set.light[1], "a press during the windup is remembered for the next attack")
	await _lapse()

func _test_hop() -> void:
	var melee := _player.melee_attack
	_equip("Shortsword")
	await _lapse()
	var set := _moveset()
	var got := await _play([melee.try_heavy, melee.try_light])
	_check(got[1] == set.light[set.light_after_heavy], "a light after a heavy picks up at step %d (%s)" % [set.light_after_heavy, _names(got)])

func _test_dash_cancel() -> void:
	var melee := _player.melee_attack
	_equip("Greatsword")
	await _lapse()
	melee.try_light()
	await _frames(3)
	melee.try_light()
	_player._start_dash(Vector3.FORWARD)
	_check(melee.is_idle(), "a dash drops a swing mid-windup")
	melee.try_light()
	_check(melee.is_idle(), "no swing starts mid-dash")
	await _frames(60)
	_check(melee.is_idle(), "the press made before the dash is dropped too")
	await _lapse()

func _enemy_at(offset: Vector3) -> Node3D:
	var n := Node3D.new()
	_arena.add_child(n)
	n.global_position = _player.global_position + _player.global_transform.basis * offset
	return n

func _test_block_stance() -> void:
	var melee := _player.melee_attack
	var block := _player.shield_block
	_equip("Greatsword")
	await _lapse()
	_player.rotation = Vector3.ZERO
	var set := _moveset()
	_check(set.stance != null and set.stance.defence == MeleeStance.Defence.BLOCK, "Greatsword has a block stance")
	_player.weapon_stance._enter_stance()
	await _frames(3)
	_check(_player.weapon_stance.melee_stance() == set.stance, "RMB holds the Greatsword stance")
	_check(block.weapon_guard and not block.is_raised, "the stance guards without a shield")
	var front := _enemy_at(Vector3(0, 0, -2))
	var back := _enemy_at(Vector3(0, 0, 2))
	var before := block.composure
	_check(block.try_block(10.0, front), "a hit from the front is blocked")
	_check(block.composure < before, "blocking costs Composure")
	_check(not block.try_block(10.0, back), "a hit from behind is not blocked")
	melee.try_stance_attack()
	_check(melee.current_move() == set.stance.chain[0], "stance LMB starts the stance chain (pommel smack)")
	await _frames(2)
	_check(not block.weapon_guard, "no block while swinging")
	var got: Array[MeleeMove] = [melee.current_move()]
	await _chain(melee.try_stance_attack)
	var frames := 0
	while frames < 400 and melee._state == PlayerMeleeAttack.State.RECOVERY:
		await get_tree().physics_frame
		frames += 1
	got.append(melee.current_move())
	_check(got[1] == set.stance.chain[1], "the stance chain continues (%s)" % _names(got))
	await _wait_idle()
	_player.weapon_stance._exit_stance()
	await _frames(2)
	_check(not block.weapon_guard, "letting go of RMB drops the guard")
	front.queue_free()
	back.queue_free()
	block.composure = block.get_max_composure()
	await _lapse()

func _test_parry_stance() -> void:
	var melee := _player.melee_attack
	var block := _player.shield_block
	_equip("Shortsword")
	await _lapse()
	_player.rotation = Vector3.ZERO
	var set := _moveset()
	_check(set.stance != null and set.stance.defence == MeleeStance.Defence.PARRY, "Shortsword has a readied-parry stance")
	var front := _enemy_at(Vector3(0, 0, -2))
	_check(not _player.parry_handler.attempt_parry(front, null), "no parry without the stance or a timed press")
	_player.weapon_stance._enter_stance()
	await _frames(3)
	_check(block.parry_ready and not block.weapon_guard, "the stance readies a parry, not a block")
	_check(not block.try_block(10.0, front), "a readied parry does not block")
	_check(_player.parry_handler.attempt_parry(front, null), "the readied parry catches a hit from the front")
	melee.try_stance_attack()
	_check(melee._followup, "the attack right after a parry is a follow-up")
	await _wait_idle()
	_player.weapon_stance._exit_stance()
	await _frames(2)
	front.queue_free()
	block.composure = block.get_max_composure()
	await _lapse()

func _test_glance() -> void:
	_equip("Shortsword")
	await _frames(2)
	_player.global_position = Vector3.ZERO
	_player.rotation = Vector3.ZERO
	_player.velocity = Vector3.ZERO
	await _lapse()
	# Wall to the player's right: the first light (a cut from the right)
	# glances off it; with the wall gone the same cut runs its full length.
	var wall := _box(Vector3(0.2, 3, 4), Vector3(0.9, 1.5, -0.5))
	_arena.add_child(wall)
	await _frames(2)
	var melee := _player.melee_attack
	melee.try_light()
	var frames := 0
	while not melee.is_idle() and frames < 400:
		await get_tree().physics_frame
		frames += 1
	var glance_frames := frames
	wall.queue_free()
	await _lapse()
	melee.try_light()
	frames = 0
	while not melee.is_idle() and frames < 400:
		await get_tree().physics_frame
		frames += 1
	_check(glance_frames < frames, "a cut into a wall glances (%d frames vs %d clear)" % [glance_frames, frames])
	await _lapse()

func _test_pirouette() -> void:
	_equip("Greatsword")
	_check(_moveset().moveset_id == &"", "an uncrafted Greatsword keeps its own moveset")
	var w := _player.equipment.primary_weapon
	w.crafted_style = &"whirling_greatsword"
	_player.equipment.primary_weapon = null
	_player.equipment.primary_weapon = w
	await _frames(40)
	var set := _moveset()
	_check(set.moveset_id == MovesetCatalog.TWIRL, "the Malice style gives the twirl moveset")
	_check(set.stance != null, "the twirl moveset keeps the Greatsword stance")
	_player.global_position = Vector3.ZERO
	var facing := _player.rotation.y
	var behind := EnemyRoster.create_unit("unchartered_brigand")
	_arena.add_child(behind)
	behind.global_position = _player.global_position + _player.global_transform.basis.z * 1.6
	behind.move_speed = 0.0
	behind.evasion_value = 0.0
	behind.health.max_health = 1.0e6
	behind.health.current_health = 1.0e6
	var em := behind.get_node_or_null("MeleeAttack")
	if em:
		em.set_physics_process(false)
	await _frames(3)
	var melee := _player.melee_attack
	melee.try_heavy()
	_check(melee.current_move() != null and melee.current_move().clip == &"PIROUETTE", "the twirl heavy is a pirouette")
	var turned := 0.0
	var frames := 0
	while not melee.is_idle() and frames < 400:
		await get_tree().physics_frame
		frames += 1
		turned = maxf(turned, absf(wrapf(_player.rotation.y - facing, -PI, PI)))
	_check(turned < 0.01, "pirouette never turns the view (%.3f rad)" % turned)
	_check(behind.health.current_health < 1.0e6, "pirouette hits an enemy behind")
	behind.queue_free()

## Greatsword recipes: shape and moveset are separate, looted and crafted.
func _test_recipes() -> void:
	var expect := {
		&"claymore": ["Claymore", "Guard"], &"headsmans_claymore": ["Claymore", "Cleave"],
		&"zweihander": ["Zweihander", "Montante"], &"wardens_zweihander": ["Zweihander", "Guard"],
		&"flamberge": ["Flamberge", "Halfsword"], &"whirling_greatsword": ["Greatsword", "Twirl"],
	}
	for id: StringName in expect:
		var plan := CraftPlan.make(StyleCatalog.get_def(id), 40, {&"main": &"iron", &"secondary": &"copper", &"trim": &"granite"})
		var made := CraftResolver.build_item(plan) as Weapon
		_check(made.display_name.ends_with(StyleText.style_name(id)), "%s names its craft (%s)" % [id, made.display_name])
		_check(String(WeaponRecipe.shape_of(made)) == expect[id][0] and MovesetCatalog.display_name(made) == expect[id][1], "%s: shape and moveset" % id)
		var saved := ItemSerializer.from_dict(JSON.parse_string(JSON.stringify(ItemSerializer.to_dict(made)))) as Weapon
		_check(MovesetCatalog.display_name(saved) == expect[id][1], "%s keeps its moveset through a save" % id)
		for affix in made.affixes:
			_check(not affix.is_implicit or StatKeys.implicit_text(affix) != "", "%s: its trait has text" % id)
	var seen := {}
	for i in 400:
		var drop := ItemRoller.roll(50, 1.0, func(b: Item) -> bool: return ItemRoller.RECIPE_LINES.has(b.base_line_id), Constants.ItemRarity.COMMON) as Weapon
		seen[drop.recipe] = int(seen.get(drop.recipe, 0)) + 1
		_check(drop.weapon_type == "Greatsword" and drop.display_name == StyleText.style_name(drop.recipe), "a dropped greatsword has a recipe")
	_check(seen.size() == 8, "every greatsword recipe drops (%s)" % seen)
	var back := ItemSerializer.from_dict(ItemSerializer.to_dict(ItemRoller.roll(50, 1.0, func(b: Item) -> bool: return b.base_line_id == "greatsword_line1", Constants.ItemRarity.COMMON))) as Weapon
	_check(back.recipe != &"", "a looted recipe survives a save")
	var old := Weapon.new()
	old.weapon_type = "Claymore"
	old.base_damage_min = 100.0
	old.base_damage_max = 100.0
	old = ItemSerializer.from_dict(ItemSerializer.to_dict(old)) as Weapon
	_check(old.weapon_type == "Greatsword" and is_equal_approx(old.base_damage_min, 116.0), "an old Claymore becomes a Greatsword")
	_check(ItemSerializer.from_dict(ItemSerializer.to_dict(old)).base_damage_min == 116.0, "and only once")
	var foe := load("res://data/enemies/definitions/legion_dreadknight.tres") as EnemyDefinition
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var worn := EnemyLoadout.generate(foe, 40, 0, 0.0, 1.0, rng).filter(func(i: Item) -> bool: return i is Weapon)
	_check(worn.size() == 1 and StyleCatalog.get_def(worn[0].crafted_style).weapon_group == &"greatsword", "a Dreadknight carries a greatsword recipe")

## Weapons without a built stance keep their old RMB stances for now.
func _test_old_guards() -> void:
	_equip("Katana")
	var set := _moveset()
	_check(set.stance == null and set.guards.size() >= 1, "Katana keeps its old stance until its own is built")
	_player.weapon_stance.set_stance_page(WeaponStance.StancePage.A)
	_check(_player.weapon_stance.get_ready_behavior() == set.guard(0), "page A = first old guard")

func _names(moves: Array) -> String:
	return ", ".join(moves.map(func(m: MeleeMove) -> String: return m.move_name if m else "none"))
