class_name WorldRest
extends Node
## Waiting and sleeping in the Campaign world, and the day counter
## (GameState.world_day). Waiting works in any quiet spot and only turns the
## clock. Sleeping takes a bed (open_bed), heals, gives Rested and restocks the
## shops. Both open a RestScreen to pick the hour.

const HOURS := [["Dawn", 0.275], ["Noon", 0.5], ["Dusk", 0.745], ["Midnight", 0.0]]
const SWEEP_SECONDS := 3.0
## No waiting with a monster this near, or in combat.
const QUIET_RADIUS := 40.0
## Copper for a night at an inn: above the Gear Shop's Reroll Stock, since sleeping restocks it.
const BED_COST := 200
const RESTED := "rested"
const RESTED_SECONDS := 1200.0

signal finished(slept: bool)

var host: CampaignWorld
var busy := false
var _last := 0.0
var _sweep: Tween

func _init(world_host: CampaignWorld) -> void:
	host = world_host
	name = "Rest"

func _ready() -> void:
	add_to_group("world_rest")
	_last = host.atmosphere.time_of_day

## The open world's, or null anywhere else.
static func here(tree: SceneTree) -> WorldRest:
	return tree.get_first_node_in_group("world_rest") as WorldRest

func _process(_delta: float) -> void:
	var now := host.atmosphere.time_of_day
	if now < _last - 0.5:
		GameState.world_day += 1
	_last = now
	if _sweep != null and host.player.consumables.is_in_combat():
		_end_wait()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("wait_time") and not get_tree().paused and not AetherStyle.menu_open(get_tree()):
		get_viewport().set_input_as_handled()
		open_wait()

## Why the player can't rest right now, "" when they can.
func refusal() -> String:
	if busy:
		return "Already resting"
	if host.rail.riding:
		return "Not on the train"
	if not host.player.health.is_alive():
		return "Not now"
	if host.player.consumables.is_in_combat():
		return "Not in combat"
	for e in get_tree().get_nodes_in_group("enemy"):
		var enemy := e as Enemy
		if enemy and enemy.health.is_alive() and enemy.global_position.distance_to(host.player.global_position) < QUIET_RADIUS:
			return "Enemies are near"
	return ""

func open_wait() -> void:
	_open(false, 0)

func open_bed(cost := BED_COST) -> void:
	_open(true, cost)

func _open(bed: bool, cost: int) -> void:
	var why := refusal()
	if why != "":
		host.player.consumables.notify(why)
		return
	RestScreen.open_for(self, bed, cost)

## Share of a day from now until `time`; the hour it already is means a whole day.
func span_to(time: float) -> float:
	var span := fposmod(time - host.atmosphere.time_of_day, 1.0)
	return span if span > 0.01 else span + 1.0

func clock_text() -> String:
	return text_of(host.atmosphere.time_of_day)

static func text_of(time: float) -> String:
	var minutes := floori(fposmod(time, 1.0) * 1440.0)
	return "%02d:%02d" % [minutes / 60, minutes % 60]

func _advance(span: float) -> void:
	var t := host.atmosphere.time_of_day + span
	GameState.world_day += floori(t)
	_last = fposmod(t, 1.0)
	host.atmosphere.time_of_day = _last

## The sky sweeps round to `time`; a fight breaks it off.
func wait_until(time: float) -> void:
	busy = true
	var span := span_to(time)
	var done := [0.0]
	_sweep = create_tween()
	_sweep.tween_method(func(v: float) -> void:
		_advance(v - done[0])
		done[0] = v, 0.0, span, SWEEP_SECONDS).set_trans(Tween.TRANS_SINE)
	_sweep.finished.connect(_end_wait)

func _end_wait() -> void:
	if _sweep:
		_sweep.kill()
	_sweep = null
	busy = false
	finished.emit(false)

## A night in a bed. False when the player can't pay.
func sleep_until(time: float, cost: int) -> bool:
	if GameState.coin < cost:
		return false
	GameState.coin -= cost
	busy = true
	await host.fade(1.0, 0.8)
	_advance(span_to(time))
	var p := host.player
	p.health.current_health = p.health.max_health
	p.health.health_changed.emit(p.health.current_health, p.health.max_health)
	p.mana.restore(p.mana.max_mana)
	GameState.consumable_elixirs[RESTED] = RESTED_SECONDS
	restock_shops()
	await get_tree().create_timer(0.4).timeout
	await host.fade(0.0, 1.2)
	host.places.banner.announce("Day %d" % GameState.world_day, clock_text())
	busy = false
	SaveManager.save_game()
	finished.emit(true)
	return true

## New Gear Shop stock on the next visit, and every town wants goods again.
static func restock_shops() -> void:
	GameState.shop_stock = null
	GameState.markets = {}
