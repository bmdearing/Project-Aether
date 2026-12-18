extends Node
class_name ConsumableEffects
## Runs the player's consumables (Consumables): potion restores flowing in,
## the weapon oil's combat-only clock and the elixirs' hour. Player adds it
## in _ready(). Keeps StatSheet.consumable_misc_bonus in step with what's active.

## In combat: an enemy within this range is fighting, or you hit or were hit lately.
const COMBAT_RANGE := 45.0
const COMBAT_GRACE_MSEC := 5000
const COMBAT_CHECK_EVERY := 0.5

## A potion refused ("Still drinking", "No Healing Draught"): the HUD flashes it.
signal notice(text: String)

var player: Player
## restore kind ("life"/"mana") -> {"per_second", "left"}
var _flowing: Dictionary = {}
var _in_combat := false
var _combat_check := 0.0
var _last_hit_msec := -100000
var _applied_key := ""

func _ready() -> void:
	player = get_parent() as Player
	EventBus.damage_dealt.connect(_on_damage_dealt)
	_sync_bonus()

func _on_damage_dealt(source: Node, target: Node, _amount: float, _type: int, _is_dot: bool, _is_crit: bool) -> void:
	if source == player or target == player:
		_last_hit_msec = Time.get_ticks_msec()

func notify(text: String) -> void:
	if text != "":
		notice.emit(text)

func is_in_combat() -> bool:
	return _in_combat

## Potions ------------------------------------------------------------------

## Drinks a potion of `restore` ("life"/"mana") from the inventory. Returns a
## message for the HUD when it can't, "" when it drank.
func drink_potion(restore: String) -> String:
	var id: StringName = &"potion_health" if restore == "life" else &"potion_mana"
	var label := "Life" if restore == "life" else "Mana"
	if GameState.inventory.count_of(id) <= 0:
		return "No %s" % Consumables.name_of(id)
	if _flowing.has(restore):
		return "Still drinking"
	if _is_full(restore):
		return "Already at full %s" % label
	if not GameState.inventory.remove_currency(id, 1):
		return "No %s" % Consumables.name_of(id)
	var d := Consumables.def_of(id)
	var full := player.health.max_health if restore == "life" else player.mana.max_mana
	var over := float(d["over"])
	_flowing[restore] = {"per_second": full * float(d["amount"]) / over, "left": over}
	if SoundLib.library and SoundLib.library.item_pickup:
		AudioManager.play_2d(SoundLib.library.item_pickup, -6.0)
	return ""

func _is_full(restore: String) -> bool:
	if restore == "life":
		return player.health.current_health >= player.health.max_health - 0.01
	return player.mana.current_mana >= player.mana.max_mana - 0.01

## Seconds a potion of `restore` still flows; 0 when none.
func flowing_left(restore: String) -> float:
	return float(_flowing.get(restore, {}).get("left", 0.0))

## Oils and elixirs ------------------------------------------------------------

## Uses an oil or elixir from the inventory. Returns what happened, for the status line.
func use_from_inventory(id: StringName) -> String:
	var kind := Consumables.kind_of(id)
	if kind == "potion":
		var msg := drink_potion(Consumables.def_of(id)["restore"])
		return msg if msg != "" else "Drank a %s." % Consumables.name_of(id)
	if kind != "oil" and kind != "elixir":
		return ""
	if not GameState.inventory.remove_currency(id, 1):
		return "You have no %s." % Consumables.name_of(id)
	if kind == "oil":
		var replaced := String(GameState.consumable_oil.get("id", ""))
		var dmg := Consumables.oil_damage(id, GameState.player_level)
		GameState.consumable_oil = {"id": String(id), "left": Consumables.OIL_COMBAT_SECONDS, "lo": dmg.x, "hi": dmg.y}
		_sync_bonus()
		if replaced != "" and replaced != String(id):
			return "Coated your weapons in %s (replacing %s)." % [Consumables.name_of(id), Consumables.name_of(StringName(replaced))]
		return "Coated your weapons in %s." % Consumables.name_of(id)
	GameState.consumable_elixirs[String(id)] = Consumables.ELIXIR_SECONDS
	_sync_bonus()
	return "Drank %s: %s for an hour." % [Consumables.name_of(id), Consumables.def_of(id)["text"]]

func _process(delta: float) -> void:
	if player == null or get_tree().paused:
		return
	for restore in _flowing.keys():
		var f: Dictionary = _flowing[restore]
		var step := minf(delta, float(f["left"]))
		if restore == "life":
			if player.health.is_alive():
				player.health.heal(float(f["per_second"]) * step)
		else:
			player.mana.restore(float(f["per_second"]) * step)
		f["left"] = float(f["left"]) - step
		if float(f["left"]) <= 0.0:
			_flowing.erase(restore)

	_combat_check -= delta
	if _combat_check <= 0.0:
		_combat_check = COMBAT_CHECK_EVERY
		_in_combat = _check_combat()

	var changed := false
	var oil: Dictionary = GameState.consumable_oil
	if not oil.is_empty() and _in_combat:
		oil["left"] = float(oil.get("left", 0.0)) - delta
		if float(oil["left"]) <= 0.0:
			GameState.consumable_oil = {}
			changed = true
	for id in GameState.consumable_elixirs.keys():
		var left := float(GameState.consumable_elixirs[id]) - delta
		if left <= 0.0:
			GameState.consumable_elixirs.erase(id)
			changed = true
		else:
			GameState.consumable_elixirs[id] = left
	if changed:
		_sync_bonus()

func _check_combat() -> bool:
	if Time.get_ticks_msec() - _last_hit_msec < COMBAT_GRACE_MSEC:
		return true
	var range_sq := COMBAT_RANGE * COMBAT_RANGE
	for node in get_tree().get_nodes_in_group("enemy"):
		var e := node as Enemy
		if e and e.is_in_combat() and e.health.is_alive() and e.global_position.distance_squared_to(player.global_position) <= range_sq:
			return true
	return false

## Pushes the active oil/elixir bonuses onto the stat sheet when they change.
func _sync_bonus() -> void:
	var bonus := Consumables.active_bonus()
	var key := str(bonus)
	if key == _applied_key or player == null or player.stat_sheet == null:
		return
	_applied_key = key
	player.stat_sheet.consumable_misc_bonus = bonus


## What the HUD's status row shows: [{"id", "left"}] for the oil and elixirs.
func hud_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not GameState.consumable_oil.is_empty():
		out.append({"id": "consumable:" + String(GameState.consumable_oil["id"]), "left": float(GameState.consumable_oil.get("left", 0.0)), "stacks": 1})
	for id in GameState.consumable_elixirs:
		out.append({"id": "consumable:" + String(id), "left": float(GameState.consumable_elixirs[id]), "stacks": 1})
	return out
