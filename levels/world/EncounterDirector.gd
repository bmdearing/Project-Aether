extends RefCounted
## One temporary, unmarked site along the journey. No save state or map pin.
const Skirmish := preload("res://levels/world/WorldSkirmish.gd")
var clash: Skirmish
const SHOP := preload("res://entities/interactables/gear_shop/GearShop.tscn")
const Way := CreatureBand.Way
# Local group, behaviour, scenery, second wave (or trade for peaceful sites).
const SITES := {
	"Ransacked wagon": ["bandits", Way.STILL, ["wagon_wreck", "wreck_cargo"], 2],
	"Toll barricade": ["bandits", Way.CAMP, ["palisade", "watch_post"], 0],
	"Poachers": ["bandits", Way.ROAM, ["cage", "campfire"], 0],
	"Wolf kill": ["wolves", Way.GRAZE, ["ribcage", "bone_heap"], 0],
	"Den ambush": ["wolves", Way.STILL, ["beast_den"], 2],
	"Rooting herd": ["boars", Way.GRAZE, ["wreck_cargo"], 0],
	"Boar stampede": ["boars", Way.TREK, ["tent", "wagon_wreck"], 0],
	"Orc lookout": ["orcs", Way.CAMP, ["watch_post", "campfire"], 0],
	"Orc raiders": ["orcs", Way.TREK, ["airship_engine"], 2],
	"Disturbed burial": ["hollowed", Way.STILL, ["bone_heap", "dig_frame"], 2],
	"Lost procession": ["hollowed", Way.TREK, ["ruin_wall", "standing_stone"], 0],
	"Aether bloom": ["shardlings", Way.GRAZE, ["aether_altar"], 2],
	"Crystal sentries": ["shardlings", Way.CAMP, ["standing_stone", "star_shrine"], 0],
	"Maw feeding ground": ["maw", Way.ROAM, ["ribcage", "beast_den"], 2],
	"Field apothecary": ["", Way.STILL, ["tent", "campfire"], GearShop.Trade.APOTHECARY],
	"Supply stop": ["", Way.STILL, ["tent", "wreck_cargo"], GearShop.Trade.GENERAL],
}
var site_id := "journey_site"
var title := ""
var centre := Vector2.ZERO
var band: CreatureBand
var stall: GearShop
var delay := 12.0
var recent: Array[String] = []
var reserve: Array[Dictionary] = []
var _ordered := false

func population() -> int:
	return reserve.size() + (band.size() if band else 0)

func busy() -> bool:
	return band != null and band.fighting()

func try_site(r: WorldRoamers, here: Vector2, tick: float) -> void:
	if not title.is_empty():
		return
	delay -= tick
	if delay > 0.0:
		return
	delay = 5.0
	var v := r.host.player.velocity
	var heading := Vector2(v.x, v.z)
	if heading.length() < 1.0:
		var forward := -r.host.player.camera.global_basis.z
		heading = Vector2(forward.x, forward.z)
	for attempt in 8:
		var p := here + heading.normalized().rotated(randf_range(-0.55, 0.55)) * randf_range(136, 165)
		if not r.open_country(p) or not WorldWilds.level_ground(r.host.world, p, 10, 3):
			continue
		var row := r.wilds.row_at(p)
		if row.is_empty():
			continue
		var group := WorldWilds._pick(row, randf()) if randf() < 0.8 else ""
		var options: Array[String] = []
		for key: String in SITES:
			if SITES[key][0] == group and key not in recent:
				options.append(key)
		if not r.camp.title.is_empty() and r.wilds._delta(p, r.camp.centre).length() < 75:
			continue
		if group in Skirmish.MATCHES and randf() < 0.35 and start_clash(r, p, group):
			return
		if not options.is_empty() and start(r, p, options.pick_random()):
			return

func start_clash(r: WorldRoamers, p: Vector2, group: String) -> bool:
	var key: String = Skirmish.MATCHES[group][0]
	if key in recent or WorldRoamers.MAX_FOES - r.foes() < 4:
		return false
	centre = p
	title = key
	recent.append(key)
	if recent.size() > 2:
		recent.pop_front()
	clash = Skirmish.new()
	band = CreatureBand.new(r.host, p, 12, Way.STILL, r.host.area_level_at(p), Skirmish.formation(group))
	r.host.set_pieces.stand(site_id, p, 0, [
		{"model": "sites/wagon_wreck", "at": Vector2(-3, -8)},
		{"model": "sites/wreck_cargo", "at": Vector2(4, -6)}])
	return true

func start(r: WorldRoamers, p: Vector2, key: String) -> bool:
	var spec: Array = SITES[key]
	var host := r.host
	if spec[0] == "":
		stall = SHOP.instantiate() as GearShop
		stall.trade = spec[3]
		var w := host.world.size_m().x
		stall.position = Vector3(wrapf(p.x - host.offset.x, -w * 0.5, w * 0.5), host.world.ground_at(p.x, p.y), p.y - host.offset.y)
		host.add_child(stall)
	else:
		var room := WorldRoamers.MAX_FOES - r.foes()
		if room < 3:
			return false
		var level := host.area_level_at(p)
		var info := {"group": spec[0], "seed": randi()}
		if level <= WorldRoamers.EASY_LEVEL:
			info.easy = true
		var posts := WorldWilds.posts_of(info)
		posts.resize(mini(room, posts.size()))
		for i in mini(spec[3], room - posts.size()):
			reserve.append({"unit": posts[i].unit, "at": Vector2(4 * i - 2, -8)})
		band = CreatureBand.new(host, p, 12, spec[1], level, posts)
	title = key
	centre = p
	recent.append(key)
	if recent.size() > 2:
		recent.pop_front()
	var pieces := []
	for i in spec[2].size():
		pieces.append({"model": "sites/" + spec[2][i], "at": Vector2(-4 if i == 0 else 4, -4), "turn": 25 if i == 0 else -30})
	host.set_pieces.stand(site_id, p, 0, pieces)
	return true

func advance(delta: float, here: Vector2, r: WorldRoamers) -> void:
	if title.is_empty():
		return
	var distance := r.wilds._delta(centre, here).length()
	if distance > WorldRoamers.GONE and (site_id == "journey_site" or hidden(r, centre)):
		clear(r.host)
		return
	if not band:
		return
	band.update(delta, here)
	if clash:
		clash.advance(band, delta, distance)
	if band.size() == 0:
		band.withdraw()
		band = null
		if not reserve.is_empty():
			band = CreatureBand.new(r.host, centre, 12, Way.TREK, r.host.area_level_at(centre), reserve.duplicate())
			reserve.clear()
			_ordered = false
	elif band.way == Way.TREK and not _ordered and distance < 85 and r.open_country(here) and not r.host.underground_at(r.host.player_world_position()):
		_ordered = band.move_to(here)

func clear(host: CampaignWorld) -> void:
	if title.is_empty():
		return
	if band:
		band.withdraw()
		band = null
	if is_instance_valid(stall):
		stall.queue_free()
		stall = null
	clash = null
	host.set_pieces.drop(site_id)
	title = ""
	reserve.clear()
	_ordered = false
	delay = randf_range(18, 32)

## The frustum planes face outward. A whole sphere must be beyond one
## plane, so neither the tents nor the sentries appear at a screen edge.
func hidden(r: WorldRoamers, p: Vector2) -> bool:
	var player := r.host.player
	var abs_pos := r.host.player_world_position()
	var by := r.wilds._delta(Vector2(abs_pos.x, abs_pos.z), p)
	var local := player.global_position + Vector3(by.x, 0, by.y)
	local.y = r.host.world.ground_at(p.x, p.y) + 3
	for plane in player.camera.get_frustum():
		if plane.distance_to(local) > 18.0:
			return true
	return false

func try_camp(r: WorldRoamers, here: Vector2, tick: float) -> void:
	if not title.is_empty():
		return
	delay -= tick
	if delay > 0:
		return
	delay = 4.0
	var room := WorldRoamers.MAX_FOES - r.foes()
	if room < 3:
		return
	var host := r.host
	var facing := -host.player.camera.global_basis.z
	var forward := Vector2(facing.x, facing.z).normalized()
	for attempt in 12:
		var angle := randf_range(1.05, 1.55) if attempt < 8 else randf_range(1.55, PI)
		var p := here + forward.rotated(angle if attempt % 2 else -angle) * randf_range(78, 125)
		if not hidden(r, p) or not r.open_country(p) or WorldWilds.near_road(host.flora.net, p):
			continue
		if not WorldWilds.level_ground(host.world, p, 13, 2.5):
			continue
		if not r.director.title.is_empty() and r.wilds._delta(p, r.director.centre).length() < 75:
			continue
		var row := r.wilds.row_at(p)
		var groups := {}
		for id: String in row:
			if id in ["bandits", "orcs"]:
				groups[id] = row[id]
		if groups.is_empty():
			for id: String in row:
				if id != "boars":
					groups[id] = row[id]
		if groups.is_empty():
			continue
		var occupied := false
		for spot: Vector3 in r.wilds.clearings(p, 50) + host.ruins.clearings(p, 50):
			if r.wilds._delta(p, Vector2(spot.x, spot.y)).length() < spot.z + 30:
				occupied = true
				break
		if occupied:
			continue
		title = WorldWilds._pick(groups, randf())
		centre = p
		var info := {"group": title, "seed": randi()}
		var level := host.area_level_at(p)
		if level <= WorldRoamers.EASY_LEVEL:
			info.easy = true
		var posts := WorldWilds.posts_of(info)
		posts.resize(mini(room, posts.size()))
		site_id = "temporary_camp"
		host.set_pieces.stand(site_id, p, randf_range(0, 360), WorldWilds.GROUPS[title].den)
		band = CreatureBand.new(host, p, 14, Way.CAMP, level, posts)
		return
