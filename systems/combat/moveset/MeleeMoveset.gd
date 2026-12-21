extends Resource
class_name MeleeMoveset
## A weapon type's moveset (moveset overhaul M1/R1): its guards (the RMB
## stances, page A then B) and its move rows. A missing row falls back to the
## same direction standing, then to the neutral row (M3).

@export var weapon_type: String = ""
## The named moveset (MovesetCatalog.NAMED), empty for the type's default.
@export var moveset_id: StringName = &""
@export var guards: Array[MeleeStanceBehavior] = []
@export var moves: Array[MeleeMove] = []
## Most flow stacks (F2): chained swings that change direction.
@export var flow_max: int = 3

func move_for(direction: AttackDirection.Dir, state: StringName = &"stand") -> MeleeMove:
	var standing: MeleeMove = null
	var neutral: MeleeMove = null
	for m in moves:
		if m.direction == direction and m.state == state:
			return m
		if m.direction == direction and m.state == &"stand":
			standing = m
		if m.direction == AttackDirection.Dir.NEUTRAL and m.state == &"stand":
			neutral = m
	return standing if standing else neutral

## Guard for a stance page (0 = A, 1 = B); page B falls back to A.
func guard(page: int) -> MeleeStanceBehavior:
	if guards.is_empty():
		return null
	return guards[page] if page < guards.size() else guards[0]
