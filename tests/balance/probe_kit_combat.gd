extends Node
## Crafted kits worn by a live character with no Fate Board or skills, against
## a plain standard monster of the same Area Level: seconds of basic attacks to
## kill it, and how many of its hits kill you (Life + Ward, defences in).
## Kits: "matched" (best materials of the tier usual for the level), "grand"
## (Grand at most) and "loot" (LOOT_KITS random sets as monsters carry them).
## Averages four builds. No Figment Tier ramp.
## Run: Godot --headless --path . res://tests/balance/probe_kit_combat.tscn --quit-after 9000

const LEVELS := [1, 10, 20, 30, 40, 50, 60, 70, 80, 89]
const LOOT_KITS := 6
const ARMOUR := [Constants.EquipmentSlot.HELMET, Constants.EquipmentSlot.BODY_ARMOUR, Constants.EquipmentSlot.GLOVES, Constants.EquipmentSlot.BOOTS]
const BUILDS := [[&"plate", &"whirling_greatsword"], [&"leathers", &"blade"], [&"plate", &"revolver"], [&"leathers", &"bow"]]
const SLOTS := ARMOUR + [Constants.EquipmentSlot.AMULET, Constants.EquipmentSlot.PRIMARY_WEAPON, Constants.EquipmentSlot.OFFHAND]
const SAMPLES := 60
var _player: Player

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(5)
	SaveManager.slot_prefix = "user://probe_kit_combat_slot"
	GameState.reset_to_defaults()
	GameState.game_started = false
	await _enter_hub()
	for kind: String in ["matched", "grand", "loot"]:
		print("== %s kits" % kind)
		for level: int in LEVELS:
			var tier := RarityScore.tier_for(level * Constants.LOOT_TIER_PER_LEVEL)
			var total := Vector3.ZERO
			var count := 0
			for build: Array in BUILDS:
				for i in (LOOT_KITS if kind == "loot" else 1):
					var rng: RandomNumberGenerator = null
					if kind == "loot":
						rng = RandomNumberGenerator.new()
						rng.seed = 100 + i
					total += _measure(level, _kit(build, level, mini(1, tier) if kind == "grand" else tier, rng))
					count += 1
			total /= count
			print("AL %-3d dps %7.0f  kill in %5.1f s  dies to %4.1f hits" % [level, total.x, total.y, total.z])
	print("PROBE DONE")
	get_tree().quit()

## (damage per second, seconds to kill, hits to die).
func _measure(level: int, kit: Array[Item]) -> Vector3:
	var weapon := _wear(level, kit)
	return _rate(level, _weapon_dps(weapon))

## Puts the kit on at `level` and returns its weapon.
func _wear(level: int, kit: Array[Item]) -> Weapon:
	GameState.player_level = level
	_player.experience.level = level
	_player._on_leveled_up(level)
	var eq := _player.equipment
	for slot in SLOTS:
		eq.unequip(slot)
	for r in 2:
		eq.unequip(Constants.EquipmentSlot.RING, r)
	var weapon: Weapon = null
	for item in kit:
		if item == null:
			continue
		eq.equip(item, true)
		if item is Weapon:
			weapon = item
	_player._apply_derived_stats()
	return weapon

## Worn gear's damage per second with basic attacks.
func _weapon_dps(weapon: Weapon) -> float:
	var sheet := _player.stat_sheet
	var dps := 0.0
	if weapon:
		var speed := _player.get_attack_speed_multiplier(weapon)
		if weapon.is_ranged:
			var interval := maxf(PlayerRangedAttack.BASE_FIRE_COOLDOWN, maxf(weapon.cycle_time, weapon.get_draw_time())) / speed
			var mag := float(weapon.magazine_size)
			var shot := weapon.predict_damage(1.0, sheet)
			dps = shot * mag / (mag * interval + weapon.reload_time / speed) if mag > 0.0 else shot / interval
		else:
			dps = weapon.predict_damage(_player.melee_attack._effective_motion_value(weapon), sheet) / PlayerMeleeAttack.swing_seconds(weapon.weapon_type) * speed
	return dps

func _rate(level: int, dps: float) -> Vector3:
	var hit := float(Constants.MOB_BASE_DAMAGE["standard"]) * AreaLevel.damage_scale(level)
	var life := float(Constants.MOB_BASE_HEALTH["standard"]) * AreaLevel.health_scale(level)
	var pool := _player.health.max_health + _player.ward.max_ward
	var phys := 0.0
	for i in SAMPLES:
		phys += _taken(hit, Constants.DamageType.KINETIC) / SAMPLES
	return Vector3(dps, life / dps if dps > 0.0 else 0.0, pool / maxf(phys, 0.01))

func _taken(amount: float, type: int) -> float:
	var h := _player.health
	var w := _player.ward
	h.current_health = h.max_health
	w.current_ward = w.max_ward
	_player._take_damage_single(amount, type, null)
	var lost := (h.max_health - h.current_health) + (w.max_ward - w.current_ward)
	h.current_health = h.max_health
	w.current_ward = w.max_ward
	return minf(lost, h.max_health + w.max_ward)

func _enter_hub() -> void:
	add_child(load("res://levels/hub/Hub.tscn").instantiate())
	for i in 10:
		await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player") as Player
	_player.process_mode = Node.PROCESS_MODE_DISABLED

func _kit(styles: Array, level: int, tier: int, rng: RandomNumberGenerator) -> Array[Item]:
	var items: Array[Item] = []
	for slot in ARMOUR:
		items.append(_make(styles[0], level, tier, rng, slot))
	for s: StringName in [&"amulet", &"ring", &"ring", styles[1]]:
		items.append(_make(s, level, tier, rng, -1))
	return items

func _make(id: StringName, level: int, tier: int, rng: RandomNumberGenerator, slot: int) -> Item:
	var style := StyleCatalog.get_def(id)
	var used := rng
	if used == null:
		used = RandomNumberGenerator.new()
		used.seed = 7
	if rng:
		return EnemyLoadout.build(EnemyLoadout.kit_style(style, style.line_for(slot)) if slot >= 0 else style, null, level, EnemyLoadout.lean_for(0, 1.0), 1.0, rng)
	var plan := CraftPlan.make(style, level)
	plan.piece = slot
	if GunParts.is_gun(style):
		plan.maker = &"ironvale"
	for s in style.material_slots():
		if s.get("optional", false):
			continue
		plan.picks[s["role"]] = _pick(style, s, tier)
	return CraftResolver.build_item(plan, used)

func _pick(style: StyleDef, slot: Dictionary, tier: int) -> StringName:
	for t in range(tier, -1, -1):
		for cat in slot["allowed_categories"]:
			for def in MaterialCatalog.all():
				if def.category_key() == cat and MaterialCatalog.tier_of(def.id) == t and style.allows(slot["role"], def) and not def.benefits_for(style.benefit_role(slot["role"], def)).is_empty():
					return def.id
	return &""
