extends Resource
class_name MeleeMoveset
## A weapon's moveset (overhaul section P): a light chain (tap LMB), a heavy
## chain (hold LMB), and the RMB stance with its own chain. Each chain plays
## in order and loops; a light right after a heavy picks up at
## light_after_heavy.

@export var weapon_type: String = ""
## The named moveset (MovesetCatalog.NAMED), empty for the type's default.
@export var moveset_id: StringName = &""
## The old stance behaviors (page A, B), used while `stance` is null.
@export var guards: Array[MeleeStanceBehavior] = []
@export var light: Array[MeleeMove] = []
@export var heavy: Array[MeleeMove] = []
@export var light_after_heavy: int = 1
## Null: RMB still runs the weapon's old stance (guards).
@export var stance: MeleeStance = null

## Every move once, light chain first (tests, probes).
func all_moves() -> Array[MeleeMove]:
	var out: Array[MeleeMove] = []
	for list in [light, heavy, stance.chain if stance else []]:
		for m in list:
			if not out.has(m):
				out.append(m)
	return out

## Guard for a stance page (0 = A, 1 = B); page B falls back to A.
func guard(page: int) -> MeleeStanceBehavior:
	if guards.is_empty():
		return null
	return guards[page] if page < guards.size() else guards[0]
