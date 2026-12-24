extends Node
## Picks a spot for each star shrine and writes data/world/shrines.json: level,
## dry, lonely ground, each in its own slice of the compass as seen from
## Trevinstir, because that is where its constellation hangs (Constellations).
## Moving a shrine moves its constellation. Refuses to overwrite without "-- replace".
##   Godot --headless --path . res://tools/place_shrines.tscn [-- replace]

const FROM := "settlement_018"
## Metres from Trevinstir, near one first, and how far off its slice's middle one may be.
const DISTANCES := {"hound": 5000.0, "hammer": 22000.0, "lantern": 11000.0, "serpent": 34000.0, "tower": 17000.0, "eye": 45000.0, "spindle": 28000.0}
const SLICE := 14.0
const PLACE_GAP := 700.0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if FileAccess.file_exists(Constellations.PATH) and not args.has("replace"):
		print("shrines are placed already; pass -- replace to start again")
		get_tree().quit()
		return
	var world := WorldData.get_world()
	var net := WorldRoadNet.get_net(world)
	var nodes := WorldNodes.load_file()
	var regions := WorldRegions.load_file(world.width, world.height)
	var half := world.size_m() * 0.5
	var width := world.size_m().x
	var from := Vector2.ZERO
	var busy: Array[Vector3] = []
	for n in nodes.nodes:
		if n.id == FROM:
			from = Vector2(n.x, n.z)
		busy.append(Vector3(n.x, n.z, WorldPlaceTracker.radius(n) + PLACE_GAP))
	for s in WorldQuestSites.load_sites() + WorldRifts.load_sites():
		busy.append(Vector3(s.x, s.z, 600.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# The turn of the seven slices that leaves the most of them with land.
	var best: Array[Dictionary] = []
	var best_off := INF
	for start in range(0, 51, 6):
		var list: Array[Dictionary] = []
		var off := 0.0
		var i := 0
		for id: String in DISTANCES:
			var bearing := start + 360.0 / 7.0 * i
			i += 1
			var pick := {}
			var pick_off := INF
			for attempt in 900:
				var a := deg_to_rad(bearing + rng.randf_range(-SLICE, SLICE))
				var want: float = DISTANCES[id]
				var d := want * rng.randf_range(0.7, 1.25) if attempt < 500 else rng.randf_range(4000.0, 50000.0)
				var p := from + Vector2(sin(a), -cos(a)) * d
				p.x = fposmod(p.x, width)
				var miss := absf(d / want - 1.0)
				if miss >= pick_off or p.y < 2.0 * half.y * 0.04 or p.y > 2.0 * half.y * 0.96:
					continue
				var c := p - half
				if not WorldWilds.level_ground(world, c, 9.0, 1.6) or WorldWilds.near_road(net, c):
					continue
				if str(regions.region_at(world.to_pixel(Vector3(c.x, 0, c.y))).get("id", "")) in WorldWilds.EMPTY_REGIONS:
					continue
				if busy.any(func(b: Vector3) -> bool: return Vector2(b.x, b.y).distance_to(p) < b.z):
					continue
				pick = {"id": id, "x": roundf(p.x), "z": roundf(p.y)}
				pick_off = miss
			if pick.is_empty():
				off = INF
				break
			off += pick_off
			list.append(pick)
		print("slices from %d: off by %s" % [start, off])
		if off < best_off:
			best_off = off
			best = list
	if best.is_empty():
		print("FAIL no turn of the slices has land in all seven")
		get_tree().quit(1)
		return
	for s in best:
		# You stand in front and look over the slab toward the constellation.
		var dir := Constellations.direction_from(from, Vector2(s.x, s.z), width)
		s["turn"] = snappedf(rad_to_deg(atan2(-dir.x, -dir.z)), 0.1)
		var c := Vector2(s.x, s.z) - half
		var r := regions.region_at(world.to_pixel(Vector3(c.x, 0, c.y)))
		print("%s: %s, level %s, %s, %.1f km, %.0f deg up" % [s.id, r.get("name", "?"), r.get("level", "?"), world.style_at(Vector3(c.x, 0, c.y)),
			Vector2(wrapf(s.x - from.x, -width * 0.5, width * 0.5), s.z - from.y).length() / 1000.0, rad_to_deg(asin(dir.y))])
	var f := FileAccess.open(Constellations.PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "from": {"x": from.x, "z": from.y}, "width": width, "shrines": best}, "\t", false) + "\n")
	f.close()
	get_tree().quit()
