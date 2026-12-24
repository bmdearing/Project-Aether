class_name WorldGuide
extends Node
## Tells a character where to go in the open world, each time a tougher region
## starts to suit their level.

## A region suits you from this many levels below its Area Level.
const AHEAD := 1
## After the level-up banner.
const LEVEL_WAIT := 5.0
const TRAVELLED := "tip:travelled"

var host: CampaignWorld
## [{id, name, level}], easiest first: the regions with places in them.
var regions: Array[Dictionary] = []

func _init(world_host: CampaignWorld) -> void:
	host = world_host
	name = "Guide"

func _ready() -> void:
	var lived_in := {}
	for n in host.places.nodes.nodes:
		lived_in[str(n.get("region", ""))] = true
	for r in host.places.regions.regions:
		if lived_in.has(str(r.id)) and str(r.id) not in WorldWilds.EMPTY_REGIONS:
			regions.append(r)
	regions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return WorldRegions.level_of(a) < WorldRegions.level_of(b))
	EventBus.player_leveled_up.connect(_on_level_up)

## The toughest region that suits a level, or {}.
func region_for(level: int) -> Dictionary:
	var best := {}
	for r in regions:
		if best.is_empty() or WorldRegions.level_of(r) <= level + AHEAD:
			best = r
	return best

func _on_level_up(level: int) -> void:
	var r := region_for(level)
	if r.is_empty() or r == region_for(level - 1):
		return
	_say(str(r.name), "Suits your level now  ·  %s to travel there" % GameSettings.key_name("open_map"), LEVEL_WAIT)

func _say(title: String, subtitle: String, wait: float) -> void:
	await get_tree().create_timer(wait, false).timeout
	if not is_inside_tree():
		return
	host.places.banner.announce(title, subtitle, true)
