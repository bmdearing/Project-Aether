extends Node
## Stone of Vharos (id shard_of_tharsis): No Change and Resocket at about even
## odds, and Resocket always changes a socketable item.
## Run: Godot --headless --path . res://tests/crafting/test_shard.tscn
## Exits 0 when every check passes.

const ROLLS := 2000

var _checks := 0
var _failures := 0

func _ready() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)

func _two_hander() -> Item:
	while true:
		var item := ItemRoller.roll(80, 1.0)
		if item is Weapon and (item as Weapon).is_two_handed and item.fixed_sockets() == 0:
			return item
	return null

func _run() -> void:
	seed(4242)
	var counts := {}
	var unchanged := 0
	for i in ROLLS:
		var item := _two_hander()
		var before := item.sockets
		var outcome := CorruptionSystem.corrupt(item, 80)
		_check(item.is_corrupted, "the item is corrupted")
		counts[outcome.tier] = int(counts.get(outcome.tier, 0)) + 1
		if outcome.tier == CorruptionSystem.OutcomeTier.RESOCKET and item.sockets == before:
			unchanged += 1
	_check(counts.size() == 2, "only No Change and Resocket happen (%s)" % str(counts))
	for tier in counts:
		_check(absf(counts[tier] / float(ROLLS) - 0.5) < 0.04, "%s is about 50%% (%d of %d)" % [CorruptionSystem.TIER_NAMES[tier], counts[tier], ROLLS])
	_check(unchanged == 0, "Resocket always changes the socket count (%d didn't)" % unchanged)
	_check(CurrencyText.name_of(&"shard_of_tharsis") == "Stone of Vharos", "the Shard is named the Stone of Vharos")

	print("shard tests: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)
