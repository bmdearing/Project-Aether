extends RefCounted
class_name CorruptionOutcome
## What a Stone of Vharos did to an item (CorruptionSystem picks it).

var success: bool = true
var reason: String = ""
var outcome_name: String = ""
var tier: int = 1
var description: String = ""

func _init(p_success: bool = true, p_reason: String = "") -> void:
	success = p_success
	reason = p_reason

func apply(_item: Item, _power_level: int) -> void:
	pass  # Overridden per outcome below.

## Rerolls the socket count, 1 up to CorruptionSystem.resocket_cap() (past the
## usual ceiling).
class Resocket extends CorruptionOutcome:
	func apply(item: Item, _power_level: int) -> void:
		var cap := CorruptionSystem.resocket_cap(item)
		if cap <= 0:
			return
		var count := randi_range(1, cap)
		if count == item.sockets and cap > 1:
			count = (count % cap) + 1
		item.max_sockets = maxi(item.max_sockets, count)
		item.sockets = count
		EventBus.item_sockets_changed.emit(item)
