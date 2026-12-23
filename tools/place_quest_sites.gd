extends Node
## Suggests spots for quest areas and writes data/world/quest_sites.json: a few
## of each kind on level, dry ground that suits it, spread over the regions.
## It only fills an empty list; "-- replace" throws the present one away.
## "-- more" only tops the kinds up to their number. Move them afterwards in the World Map's editor.
##   Godot --headless --path . res://tools/place_quest_sites.tscn [-- replace]

const EACH := 4
## One roost for each dragon.
const COUNTS := {"roost": 7}
const APART := 5000.0
## Ground a kind likes; none listed = any.
const LIKES := {
	"stones": ["forest_river_valley", "forest_plains", "wetland_jungle", "snow_tundra", "forest_hills"],
	"den": ["forest_hills", "forest_aspen", "snow_taiga", "snow_tundra", "forest_plains"],
	"roost": ["desert_mesa", "desert_badlands", "snow_tundra", "forest_hills", "desert_plateau"],
	"ruin": ["wetland_bayou", "snow_frostwood", "forest_hills", "desert_dunes", "forest_plains"],
}

func _ready() -> void:
	var world := WorldData.get_world()
	var list := WorldQuestSites.load_sites()
	var more := OS.get_cmdline_user_args().has("more")
	if not list.is_empty() and not more and not OS.get_cmdline_user_args().has("replace"):
		print("%d sites already placed; pass -- replace to start again" % list.size())
		get_tree().quit()
		return
	if not more:
		list.clear()
	var net := WorldRoadNet.get_net(world)
	var nodes := WorldNodes.load_file()
	var regions := WorldRegions.load_file(world.width, world.height)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1223
	var half := world.size_m() * 0.5
	var towns: Array[Vector3] = []
	for n in nodes.nodes:
		towns.append(Vector3(n.x - half.x, n.z - half.y, WorldPlaceTracker.radius(n)))
	for kind: String in QuestSiteKinds.KINDS:
		var info: Dictionary = QuestSiteKinds.KINDS[kind]
		var used := {}
		var tries := 0
		var want: int = COUNTS.get(kind, EACH)
		var found := list.filter(func(s: Dictionary) -> bool: return s.kind == kind).size()
		while found < want and tries < 60000:
			tries += 1
			# Near a settlement or on a road, so that somebody has a reason to go there.
			var town := towns[rng.randi() % towns.size()]
			var p := Vector2(town.x, town.y) + Vector2.from_angle(rng.randf() * TAU) * (town.z + rng.randf_range(500.0, 4500.0))
			var turn := rng.randf() * 360.0
			if info.get("by_road", false):
				var s := net.segments[rng.randi() % net.segments.size()]
				var out := Vector2(s.z, s.w).orthogonal().normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
				p = Vector2(s.x, s.y) + Vector2(s.z, s.w) * 0.5 - out * 15.0
				turn = rad_to_deg(atan2(out.x, out.y))
			elif WorldWilds.near_road(net, p):
				continue
			if absf(p.x) > half.x * 0.98 or absf(p.y) > half.y * 0.9 or not WorldWilds.level_ground(world, p, float(info.clear), float(info.clear) * 0.16):
				continue
			if LIKES.has(kind) and not world.style_at(Vector3(p.x, 0, p.y)) in LIKES[kind]:
				continue
			var region := str(regions.region_at(world.to_pixel(Vector3(p.x, 0, p.y))).get("id", ""))
			if region == "" or region in WorldWilds.EMPTY_REGIONS or used.has(region):
				continue
			if list.any(func(s: Dictionary) -> bool: return Vector2(s.x - half.x, s.z - half.y).distance_to(p) < APART):
				continue
			if towns.any(func(t: Vector3) -> bool: return Vector2(t.x, t.y).distance_to(p) < t.z + 250.0):
				continue
			used[region] = true
			found += 1
			var s := WorldQuestSites.add_site(list, kind, p + half, turn)
			print("%s %s in %s (%s)" % [s.id, kind, region, world.style_at(Vector3(p.x, 0, p.y))])
		if found < want:
			print("only %d places for %s" % [found, kind])
	print(error_string(WorldQuestSites.save_sites(list)))
	get_tree().quit()
