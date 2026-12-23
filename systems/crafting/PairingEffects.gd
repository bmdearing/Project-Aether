extends Node
class_name PairingEffects
## Runs the material pairings (Pairings) on the player's equipped gear.
## Player refreshes it on equipment change. Copies of a pairing don't stack:
## the strongest counts. Damage goes through PerkEffects, so it never counts
## as a hit for perks or the strongest recent hit.

const ARC_COOLDOWN_MSEC := 1000
const BURST_RADIUS := 3.5
const DASH_SECONDS := 3.0

var pairings: Dictionary = {}  # StringName -> strongest value

var _player: Player
var _arc_ready_msec: int = 0
var _fast_until_msec: int = 0

func _ready() -> void:
	_player = get_parent() as Player
	EventBus.damage_dealt.connect(_on_damage_dealt)
	EventBus.enemy_died.connect(_on_enemy_died)
	EventBus.status_effect_applied.connect(_on_status_applied)
	EventBus.loot_picked_up.connect(_learn_from)
	EventBus.pairing_found.connect(_on_pairing_found)
	if _player:
		_player.dashed.connect(func(_direction: Vector3) -> void: _fast_until_msec = Time.get_ticks_msec() + int(DASH_SECONDS * 1000.0))

func refresh(items: Array[Item]) -> void:
	pairings = {}
	for item in items:
		if Pairings.has(item.pairing):
			pairings[item.pairing] = maxf(pairings.get(item.pairing, 0.0), Pairings.value_of(item))
			_learn_from(item)

func has(id: StringName) -> bool:
	return pairings.has(id)

func value(id: StringName) -> float:
	return pairings.get(id, 0.0)

## Gear that carries a pairing teaches it.
func _learn_from(item: Item) -> void:
	if item and Pairings.has(item.pairing):
		GameState.crafting.find_pairing(item.pairing)

func _on_pairing_found(id: StringName) -> void:
	if _player and _player.consumables:
		_player.consumables.notify("Pairing found: %s" % Pairings.name_of(id))

## "More" multiplier on a hit about to land on enemy (Enemy.take_damage).
func hit_multiplier(enemy: Enemy) -> float:
	if has(&"nightfall") and enemy.health.current_health >= enemy.health.max_health and enemy.get_ward() >= enemy.get_ward_max():
		return 1.0 + value(&"nightfall") / 100.0
	return 1.0

## Length of Ailments on the player (StatusEffectComponent).
func ailment_duration_multiplier() -> float:
	return 1.0 - value(&"burial_shroud") / 100.0

func move_speed_multiplier() -> float:
	return 1.0 + value(&"stormsail") / 100.0 if has(&"stormsail") and Time.get_ticks_msec() < _fast_until_msec else 1.0

func _physics_process(delta: float) -> void:
	if has(&"rootbound") and _player.shield_block.is_raised and _player.health.is_alive():
		_player.health.heal(_player.health.max_health * value(&"rootbound") / 100.0 * delta)

func _on_damage_dealt(source: Node, target: Node, amount: float, _damage_type: int, _more: bool, is_critical: bool) -> void:
	if pairings.is_empty() or source != _player or not target is Enemy or amount <= 0.0 or StatusEffectComponent.emitting_dot:
		return
	var status := (target as Enemy).status_effects
	if status == null:
		return
	if has(&"moonwound") and status.has_effect("bleed"):
		_player.health.heal(amount * value(&"moonwound") / 100.0)
	if has(&"cold_quench") and is_critical and (target as Enemy).health.is_alive():
		status.try_apply("chill", _player, amount * value(&"cold_quench") / 100.0, 1.0)

func _on_status_applied(target: Node, effect_id: String, _stacks: int) -> void:
	if effect_id != "shock" or not has(&"thunderhead") or not target is Enemy or Time.get_ticks_msec() < _arc_ready_msec:
		return
	_arc_ready_msec = Time.get_ticks_msec() + ARC_COOLDOWN_MSEC
	# After the hit that Shocked has been counted.
	_arc.call_deferred(target)

func _arc(from: Enemy) -> void:
	if not is_instance_valid(from):
		return
	var perks := _player.perk_effects
	var other := perks._nearest_other(from)
	if other == null:
		return
	var start := from.global_position + Vector3.UP
	var end := other.global_position + Vector3.UP
	SpellFx.burst(from.get_parent(), start, Color(0.65, 0.8, 1.0), 10, Vector2(1.0, 3.0), 0.3, Vector2(0.04, 0.09), 180.0, 0.0)
	SpellFx.burst(other.get_parent(), end, Color(0.65, 0.8, 1.0), 14, Vector2(1.0, 3.0), 0.35, Vector2(0.04, 0.1), 180.0, 0.0)
	if other.status_effects:
		other.status_effects.apply_effect("shock", _player)
	var damage := perks.recent_hit() * value(&"thunderhead") / 100.0
	if damage > 0.0:
		perks._perk_damage(other, damage, Constants.DamageType.LIGHTNING, true)

func _on_enemy_died(node: Node) -> void:
	if not has(&"brimstone") or not node is Enemy or not _player.health.is_alive():
		return
	var enemy := node as Enemy
	if enemy.status_effects == null or not enemy.status_effects.has_effect("ignite"):
		return
	# Deferred, so a chain of bursts runs one after another.
	_burst.call_deferred(enemy.get_parent(), enemy.global_position)

func _burst(parent: Node, at: Vector3) -> void:
	if not is_instance_valid(parent):
		return
	var perks := _player.perk_effects
	var damage := perks.recent_hit() * value(&"brimstone") / 100.0
	SpellFx.burst(parent, at + Vector3.UP * 0.6, Color(1.0, 0.5, 0.12), 22, Vector2(1.5, 4.0), 0.6, Vector2(0.06, 0.14), 70.0, -2.0)
	SpellFx.shockwave(parent, at + Vector3.UP * 0.1, BURST_RADIUS, Color(1.0, 0.5, 0.15))
	if damage <= 0.0:
		return
	for other in perks._enemies_near(at, BURST_RADIUS):
		if other.status_effects:
			other.status_effects.apply_effect("ignite", _player, damage)
		perks._perk_damage(other, damage, Constants.DamageType.FIRE, true)
