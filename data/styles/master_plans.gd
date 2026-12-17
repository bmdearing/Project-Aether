extends Item
class_name MasterPlans
## A found set of Master's plans: right-click it to install the Master's
## workbench at its station (CraftingProgress upgrade). Drop only.

@export var station: StringName

func _init() -> void:
	item_type = &"master_plans"
	is_craftable = false

static func make(station_id: StringName) -> MasterPlans:
	var plans := MasterPlans.new()
	plans.station = station_id
	plans.item_id = "master_plans_%s" % station_id
	plans.display_name = "Master's Plans: %s" % StyleText.station_name(station_id)
	plans.flavor_text = "Right-click to install the %s's Master's workbench. It unlocks Master's styles and materials there and lowers failure chance." % StyleText.station_name(station_id)
	return plans

## A random station that takes a Master's workbench.
static func roll(rng: RandomNumberGenerator = null) -> MasterPlans:
	var pool: Array[StringName] = []
	for id in StyleCatalog.STATIONS:
		if StyleCatalog.has_master(id):
			pool.append(id)
	if pool.is_empty():
		return null
	var i := rng.randi() % pool.size() if rng else randi() % pool.size()
	return make(pool[i])
