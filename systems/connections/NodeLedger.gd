extends RefCounted
class_name NodeLedger
## The numbers the World Map's node panel shows for a Connections node.
## Population comes from the node's kind, size and level. The rest is the
## player's own standing there, kept in GameState.node_ledger[id]; it stays
## at zero until the Connections economy (workers, structures, taxes) runs.

const POPULATION_BY_SIZE := {"camp": 60, "village": 300, "town": 1500, "city": 5000, "capital": 12000}
## Holdings and outposts are worked or garrisoned, not lived in; Hunting
## Grounds are wild and landmarks empty.
const POPULATION_HOLDING := 40
const POPULATION_OUTPOST := 25
## Each level past 1 adds this share of the base population.
const POPULATION_PER_LEVEL := 0.15
## Stored per node; the totals are worked out from them.
const FIELDS: Array[String] = ["taxes_garnished", "taxes_paid", "workers_working", "workers_idle", "structures_owned", "structures_idle"]

## A Holding's structure has three grades; 0 is an empty site.
const MAX_GRADE := 3
## Until Holdings can be claimed and built on, every site is a small working one.
const START_GRADE := 1

static func grade(id: String) -> int:
	return clampi(int((GameState.node_ledger.get(id, {}) as Dictionary).get("grade", START_GRADE)), 0, MAX_GRADE)

static func set_grade(id: String, to: int) -> void:
	var stored: Dictionary = GameState.node_ledger.get_or_add(id, {})
	stored["grade"] = clampi(to, 0, MAX_GRADE)

static func population(n: Dictionary) -> int:
	var base := 0
	match str(n.get("type", "")):
		"settlement": base = int(POPULATION_BY_SIZE.get(str(n.get("size", "village")), 300))
		"holding": base = 0 if str(n.get("kind", "")) == "hunting_ground" else POPULATION_HOLDING
		"outpost": base = POPULATION_OUTPOST
	return roundi(base * (1.0 + POPULATION_PER_LEVEL * (maxi(int(n.get("level", 1)), 1) - 1)))

## Structures the node has room for: a Settlement's level is how many
## structures can be bought, a Holding's how many sites it works at once.
static func structure_slots(n: Dictionary) -> int:
	return maxi(int(n.get("level", 1)), 1) if str(n.get("type", "")) in ["settlement", "holding"] else 0

static func entry(id: String) -> Dictionary:
	var stored: Dictionary = GameState.node_ledger.get(id, {})
	var result := {}
	for f in FIELDS:
		result[f] = int(stored.get(f, 0))
	return result

static func stats(n: Dictionary) -> Dictionary:
	var s := entry(str(n.get("id", "")))
	s["population"] = population(n)
	s["workers_total"] = s["workers_working"] + s["workers_idle"]
	s["structures_total"] = structure_slots(n)
	return s
