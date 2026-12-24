extends SceneTree
## Lays out towns from the regional building kits (data/world/town_kits.json) and
## bakes them to data/world/towns/<node id>.bin (TownGround).
##   Godot --headless --path . --script res://tools/build_kit_towns.gd [-- <folder for plans>] [node id ...]
## Run it again after changing PLANS, a kit's footprints, the roads or the land's heights.
##
## Every road that reaches the settlement is a street, on the road's own line, so paving
## and track meet. A round square lies at the node with the well in its middle; the hall
## faces the main road in and the trades stand beside it. Homes then fill both sides of
## the streets, nearest the square first.
## Coordinates are metres from the node, x east and z south.

const KITS := "res://data/world/town_kits.json"
const CARRIAGE := 3.4       ## half a street's carriageway, and half with its pavements
const PAVED := 5.2
const DIRT := 4.3           ## half a street's trodden ground, and the length over which it narrows into the road
const TAPER := 24.0
const REACH := 26.0         ## the worked ground runs back into the land over this many metres
const CLOSE := 1.2          ## flat margin round a building
const STEEP_TOWN := 0.09    ## steepest street with houses on it, and past the last of them
const STEEP_ROAD := 0.15
const STEP := 3.0
const LONGEST := 260.0
const DIG := 5.0            ## most a building's ground is cut or raised, and on the square's terrace
const DIG_SQUARE := 9.0

## By settlement size: how far the square's fronts stand from its middle, market stalls, whether
## the square is paved, homes and how many of them are large houses, shops, and how many errands
## the residents run. Small places are plain (user, 2026-12-24): small homes and dirt streets.
const SIZES := {
	"village": {"front": 21.0, "stalls": false, "square": false, "homes": 7, "grand": 0, "shops": 1, "walks": 2, "hall": false, "store": false},
	"town": {"front": 26.0, "stalls": true, "square": true, "homes": 15, "grand": 2, "shops": 2, "walks": 3, "hall": true, "store": true},
}
## Paving of a town's square (TownGround.KINDS), and what homes keep behind them.
const DRESS := {
	"clay": ["centre", "props/firewood"],
	"gothic": ["street", "props/firewood"],
	"norse": ["cobble", "props/firewood"],
	"desert": ["centre", "props/grain_sacks"],
	"stepped": ["centre", "props/firewood"],
	"island": ["cobble", "town/hb_nets"],
	"hellenic": ["centre", "props/firewood"],
}
## `lanes`: streets of the town's own where too few roads come in, [bearing clockwise from east, length, sway].
const PLANS := {
	"settlement_066": {"lanes": [[200, 95, 6]]},                    # Ventimara, clay
	"settlement_048": {"lanes": []},                                # Brezhava, gothic
	"settlement_078": {"lanes": [[75, 95, 7], [195, 100, -7]]},     # Kaldvik, norse
	"settlement_040": {"lanes": []},                                # Qa'at, desert
	"settlement_008": {"lanes": [[30, 95, -5], [75, 90, 6]]},      # Tezca, stepped
	"settlement_006": {"lanes": [[-25, 100, 7], [160, 95, -6]]},      # Aotai, island
	"settlement_037": {"lanes": []},                                # Megara, hellenic
}
## Half sizes of what stands outdoors.
const PROP := {
	"props/ore_coal": Vector2(1.9, 1.7), "props/ingot_stack": Vector2(0.9, 0.6), "props/water_trough": Vector2(2.0, 0.5),
	"props/crate_stack": Vector2(1.3, 1.2), "props/grain_sacks": Vector2(1.5, 1.0), "props/firewood": Vector2(1.7, 0.8),
	"town/hb_nets": Vector2(2.2, 1.3), "town/tv_stall": Vector2(1.6, 1.3), "town/tv_bench": Vector2(0.9, 0.4), "lamp": Vector2(0.4, 0.4),
}

var world: WorldData
var kit: Dictionary
var foot: Dictionary
var node_at: Vector2
var streets: Array = []     ## {pts: PackedVector3Array (x, z, height), road, main, paved_to, cursor: [left, right]}
var plots: Array = []       ## {c, right, half, h, model}: what is solid
var pieces: Array = []
var lots: Array = []        ## the square's buildings: {bearing, counter}
var walks: Array = []
var middle := 0.0
var front := 26.0           ## the square's front line, from the middle
var arrive := Vector2.ZERO
var grand := 0              ## large houses still to stand
var homes_up := 0
var rng := RandomNumberGenerator.new()
var short := false

func _init() -> void:
	world = WorldData.get_world()
	world.towns.clear()
	var kits: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KITS))
	foot = kits.foot
	var nodes := WorldNodes.load_file()
	var folder := ""
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("settlement_"):
			only.append(a)
		else:
			folder = a
	for id: String in PLANS:
		if only.is_empty() or id in only:
			_town(nodes.node_by_id(id), kits.styles[kits.towns[id]], DRESS[kits.towns[id]], PLANS[id], folder)
	quit(1 if short else 0)

func _town(n: Dictionary, style: Dictionary, dress: Array, plan: Dictionary, folder: String) -> void:
	homes_up = 0
	for list: Array in [streets, plots, pieces, lots, walks]:
		list.clear()
	kit = style
	rng.seed = hash(n.id)
	node_at = Vector2(n.x, n.z) - world.size_m() * 0.5
	var size: Dictionary = SIZES[n.size]
	front = size.front
	middle = 0.0
	for i in 49:
		middle += _land(Vector2(i % 7 - 3, i / 7 - 3) * 9.0) / 49.0
	_trace_roads()
	for lane: Array in plan.lanes:
		var out := Vector2.from_angle(deg_to_rad(lane[0]))
		var pts: Array = []
		for k in range(0, int(lane[1] / STEP) + 1):
			pts.append(out * k * STEP + out.orthogonal() * lane[2] * sin(k * STEP / lane[1] * PI * 1.4))
		_add_street(pts, false)
	_square(size)
	var way: Vector3 = streets[0].pts[_along(streets[0], front - 6.0)]
	arrive = Vector2(way.x, way.y)
	grand = size.grand
	var homes: int = size.homes - _fill_square(size.homes / 2)
	if size.store:
		_line_street(streets[0], [kit.store], front + 34.0)
	homes -= _homes(homes)
	for s in streets:
		s.paved_to = maxf(maxf(s.cursor[0], s.cursor[1]) + 16.0, front + 24.0)
	_furnish(size, dress)
	_check(n)
	var town := _bake(n.id, dress, size.square)
	var buildings := pieces.filter(func(p: Dictionary) -> bool: return str(p.model).begins_with("buildings/")).size()
	print("%s (%s, %s): %d streets, %d buildings, %d homes short, %d pieces, %d walks, %s samples: %s" % [n.name, dress[0] if size.square else "track", n.size, streets.size(), buildings, homes, pieces.size(), walks.size(), town.size, error_string(town.save())])
	short = short or homes > 0
	if folder != "":
		_picture(town, folder.path_join(n.name.replace("'", "") + ".png"))

# ---------------------------------------------------------------- streets

## The land's height without its small bumps.
func _land(p: Vector2) -> float:
	var h := world.ground_at(node_at.x + p.x, node_at.y + p.y)
	for i in 8:
		var q := node_at + p + Vector2.from_angle(TAU * i / 8.0) * 7.0
		h += world.ground_at(q.x, q.y)
	return h / 9.0

## Every road within reach as a line leading away from the square.
func _trace_roads() -> void:
	var net := WorldRoadNet.get_net(world)
	var w := world.size_m().x
	var chains: Array = []
	var last := -9
	for id in net.segments.size():
		var s := net.segments[id]
		var a := Vector2(wrapf(s.x - node_at.x, -w * 0.5, w * 0.5), s.y - node_at.y)
		var b := a + Vector2(s.z, s.w)
		if minf(a.length(), b.length()) > LONGEST + 40.0:
			continue
		if id != last + 1 or (chains[-1][-1] as Vector2).distance_to(a) > 0.5:
			chains.append([a])
		chains[-1].append(b)
		last = id
	var found: Array = []
	for c: Array in chains:
		var fine: Array = [c[0]]
		for k in range(1, c.size()):
			var steps := ceili((c[k] - c[k - 1]).length() / STEP)
			for i in range(1, steps + 1):
				fine.append((c[k - 1] as Vector2).lerp(c[k], float(i) / steps))
		var near := 0
		for k in fine.size():
			if fine[k].length() < fine[near].length():
				near = k
		if fine[near].length() > 130.0:
			continue
		# A road past the square leaves it both ways.
		var back := fine.slice(0, near + 1)
		back.reverse()
		for part: Array in [back, fine.slice(near)]:
			if part.size() > 5:
				found.append(part)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0].length() < b[0].length())
	for part: Array in found:
		_add_street(part, true)

func _add_street(line: Array, road: bool) -> void:
	var h := middle
	if line[0].length() > front:       # it branches off another
		var best := INF
		for s in streets:
			for p: Vector3 in s.pts:
				var d := Vector2(p.x, p.y).distance_to(line[0])
				if d < best:
					best = d
					h = p.z
	var pts := PackedVector3Array()
	for i in line.size():
		var p: Vector2 = line[i]
		var land := _land(p)
		if i > 0 and p.length() > front - 4.0:
			var most: float = (STEEP_TOWN if p.length() < 125.0 else STEEP_ROAD) * p.distance_to(line[i - 1])
			h = clampf(land, h - most, h + most)
		pts.append(Vector3(p.x, p.y, h))
		if p.length() > LONGEST or (p.length() > 135.0 and absf(h - land) < 0.4):
			break
	streets.append({"pts": pts, "road": road, "main": streets.is_empty(), "paved_to": 0.0, "cursor": [front + 5.0, front + 5.0]})

## Where a street is `r` metres along from the middle of the square: the index of its point.
static func _along(s: Dictionary, r: float) -> int:
	var gone := Vector2(s.pts[0].x, s.pts[0].y).length()
	for i in range(1, s.pts.size()):
		gone += Vector2(s.pts[i].x - s.pts[i - 1].x, s.pts[i].y - s.pts[i - 1].y).length()
		if gone >= r:
			return i
	return -1

# ---------------------------------------------------------------- buildings

func _path(model: String) -> String:
	return ("town/" if model.ends_with("_lamp") else "buildings/") + model

## A plot for `models` wall to wall, the middle of its front at `at`, facing `face`.
func _plot(models: Array, at: Vector2, face: Vector2, h: float) -> Dictionary:
	var right := Vector2(face.y, -face.x)
	var ahead := 0.0
	var back := 0.0
	var spots: Array = []
	var x := 0.0
	var row: Dictionary = kit.get("row_width", {})
	for m: String in models:
		var f: Array = foot[m]
		var left: float = row[m] * 0.5 if models.size() > 1 else f[0]
		var wide: float = row[m] * 0.5 if models.size() > 1 else f[1]
		spots.append(x + left)
		x += left + wide
		ahead = maxf(ahead, f[2])
		back = maxf(back, f[3])
	var out: Array = []
	for i in models.size():
		out.append([models[i], at - face * ahead + right * (spots[i] - x * 0.5)])
	var eaves := 0.3 if models.size() > 1 else 0.0
	return {"c": at - face * (ahead + back) * 0.5, "right": right, "half": Vector2(x * 0.5 + eaves, (ahead + back) * 0.5), "h": h, "face": face, "models": out, "ahead": ahead}

static func _corners(p: Dictionary, slack := 0.0) -> PackedVector2Array:
	var r: Vector2 = p.right * (p.half.x + slack)
	var f: Vector2 = Vector2(-p.right.y, p.right.x) * (p.half.y + slack)
	return PackedVector2Array([p.c - r - f, p.c + r - f, p.c + r + f, p.c - r + f])

static func _touch(a: Dictionary, b: Dictionary, gap: float) -> bool:
	return not Geometry2D.intersect_polygons(_corners(a, gap * 0.5), _corners(b, gap * 0.5)).is_empty()

## Metres from a plot to a street's line; 0 on it.
static func _to_street(p: Dictionary, s: Dictionary) -> float:
	var c := _corners(p)
	var best := INF
	for i in range(1, s.pts.size()):
		var a := Vector2(s.pts[i - 1].x, s.pts[i - 1].y)
		var b := Vector2(s.pts[i].x, s.pts[i].y)
		if a.distance_to(p.c) > p.half.length() + PAVED + 8.0:
			continue
		if Geometry2D.is_point_in_polygon(b, c):
			return 0.0
		for k in 4:
			var near := Geometry2D.get_closest_points_between_segments(a, b, c[k], c[(k + 1) % 4])
			best = minf(best, near[0].distance_to(near[1]))
	return best

func _fits(p: Dictionary, gap: float) -> bool:
	for q in plots:
		if _touch(p, q, gap):
			return false
	for s in streets:
		if _to_street(p, s) < PAVED - 0.05:
			return false
	for c in _corners(p) + PackedVector2Array([p.c]):
		if c.length() < front - 1.5:
			return false
		var at := node_at + c
		var g := world.ground_at(at.x, at.y)
		if absf(g - p.h) > (DIG_SQUARE if p.h == middle else DIG) or world.water_at(at.x, at.y) > g - 0.3:
			return false
	return true

func _build(p: Dictionary, counter := -1) -> void:
	plots.append(p)
	for m: Array in p.models:
		var piece := {"model": _path(m[0]), "at": m[1], "turn": atan2(p.face.x, p.face.y), "h": p.h}
		if counter >= 0:
			piece["counter"] = {"trade": counter, "front": float(foot[m[0]][2])}
		pieces.append(piece)

## A building on the square at the free bearing nearest `want` (radians). The bearing, or NAN.
func _lot(models: Array, want: float, gap: float, most: float, counter := -1) -> float:
	for k in 720:
		var off := deg_to_rad(k / 2 * 0.5) * (1.0 if k % 2 else -1.0)
		if absf(off) > most:
			break
		var out := Vector2.from_angle(want + off)
		var p := _plot(models, out * front, -out, middle)
		if _fits(p, gap):
			_build(p, counter)
			lots.append({"bearing": wrapf(want + off, 0.0, TAU), "counter": counter, "wide": p.half.x})
			return want + off
	return NAN

func _square(size: Dictionary) -> void:
	pieces.append({"model": _path(kit.well), "at": Vector2.ZERO, "turn": 0.0, "h": middle})
	var road: Vector3 = streets[0].pts[_along(streets[0], front)]
	var head := Vector2(road.x, road.y).angle() + PI
	if size.hall:
		head = _lot([kit.hall], head, 2.5, PI)
	# GearShop.Trade: 1 general store, 2 inn, 3 apothecary.
	head = _lot([kit.inn], head, 2.5, PI, 2)
	for i: int in size.shops:
		if is_nan(_lot([kit.shop], head, 2.5, PI, 1 if i == 0 else 3)):
			push_error("no room on the square for a shop")
			short = true
	if is_nan(_lot([kit.forge], head, 2.5, PI)):
		push_error("no room on the square for the forge")
		short = true

## The next home's model: small ones by turns, now and then a large house.
func _home() -> String:
	return kit.homes[grand % 3] if grand > 0 and homes_up % 5 == 4 else kit.homes[3 + homes_up % 2]

func _housed() -> void:
	if grand > 0 and homes_up % 5 == 4:
		grand -= 1
	homes_up += 1

## Homes in what is left of the square's front, at most `most`.
func _fill_square(most: int) -> int:
	var done := 0
	for deg in range(0, 360, 10):
		if done == most:
			break
		if not is_nan(_lot([_home()], deg_to_rad(deg), 2.5, deg_to_rad(5))):
			_housed()
			done += 1
	return done

## Stands `models` on whichever side of a street has room first, from `r` out.
func _line_street(s: Dictionary, models: Array, r: float) -> bool:
	for i in range(maxi(1, _along(s, r)), s.pts.size() - 1):
		for side in 2:
			if _beside(s, i, side, models, 3.0):
				return true
	push_error("no room for " + str(models))
	short = true
	return false

func _beside(s: Dictionary, i: int, side: int, models: Array, gap: float) -> bool:
	var p: Vector3 = s.pts[i]
	var a: Vector3 = s.pts[maxi(i - 2, 0)]
	var b: Vector3 = s.pts[mini(i + 2, s.pts.size() - 1)]
	var dir := Vector2(b.x - a.x, b.y - a.y).normalized()
	var out := Vector2(-dir.y, dir.x) * (1.0 if side else -1.0)
	# Bends push a front back a little from the pavement.
	for back: float in [0.0, 0.5, 1.0, 1.8]:
		var plot := _plot(models, Vector2(p.x, p.y) + out * (PAVED + back), -out, p.z)
		if _fits(plot, gap):
			_build(plot)
			s.cursor[side] = maxf(s.cursor[side], _reach_of(s, i) + plot.half.x)
			return true
	return false

static func _reach_of(s: Dictionary, i: int) -> float:
	var gone := Vector2(s.pts[0].x, s.pts[0].y).length()
	for k in range(1, i + 1):
		gone += Vector2(s.pts[k].x - s.pts[k - 1].x, s.pts[k].y - s.pts[k - 1].y).length()
	return gone

## Homes along the streets, always on the side that has got least far.
func _homes(want: int) -> int:
	var ends: Array = []
	for s in streets:
		for side in 2:
			ends.append({"s": s, "side": side, "i": maxi(1, _along(s, front + 6.0))})
	var done := 0
	var turn := 0
	while done < want and not ends.is_empty():
		ends.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _reach_of(a.s, a.i) < _reach_of(b.s, b.i))
		var e: Dictionary = ends[0]
		var models: Array = [_home()]
		if kit.has("row_width") and turn % 3 == 1 and want - done >= 2:
			models = [kit.homes[3], kit.homes[3]]
			if want - done >= 3 and rng.randf() < 0.5:
				models.append(kit.homes[3])
		var gap := rng.randf_range(2.5, 5.0)
		if _beside(e.s, e.i, e.side, models, gap):
			if models.size() == 1:
				_housed()
			done += models.size()
			turn += 1
			e.i += int(plots[-1].half.x / STEP)
		e.i += 1
		if e.i >= e.s.pts.size() - 2 or _reach_of(e.s, e.i) > 150.0:
			ends.erase(e)
	return done

# ---------------------------------------------------------------- outdoors

## Stands a prop if nothing is in its way.
func _prop(model: String, at: Vector2, face: Vector2, h: float, on_square := false) -> bool:
	var p := {"c": at, "right": Vector2(face.y, -face.x), "half": PROP.get(model, PROP.lamp), "h": h, "prop": true}
	if at.distance_to(arrive) < 2.6:
		return false
	for q in plots:
		if _touch(p, q, 0.1):
			return false
	for path: PackedVector2Array in walks:
		for k in range(1, path.size()):
			if Geometry2D.get_closest_point_to_segment(at, path[k - 1], path[k]).distance_to(at) < p.half.length() * 0.8 + 0.5:
				return false
	if not on_square:
		for s in streets:
			if _to_street(p, s) < CARRIAGE + 0.1:
				return false
	plots.append(p)
	pieces.append({"model": model, "at": at, "turn": atan2(face.x, face.y), "h": h})
	return true

func _furnish(size: Dictionary, dress: Array) -> void:
	lots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.bearing < b.bearing)
	# A resident goes from a market stall, or in a village from the well, to the door of a
	# building beside it, and back.
	var used := {}
	for want_counter in [true, false]:
		for i in lots.size():
			var j := (i + 1) % lots.size()
			if walks.size() >= size.walks or used.has(i) or used.has(j) or (want_counter and lots[j].counter < 0 and lots[i].counter < 0):
				continue
			var a: float = lots[i].bearing
			var b: float = lots[j].bearing
			if lots[j].counter < 0 and lots[i].counter >= 0:
				var c := a
				a = b
				b = c
			if absf(angle_difference(a, b)) > deg_to_rad(80):
				continue
			used[i] = true
			used[j] = true
			var from := Vector2.from_angle(a)
			var to := Vector2.from_angle(b)
			walks.append(PackedVector2Array([from * (15.6 if size.stalls else 7.0), from * (front - 9.0), to * (front - 9.0), to * (front - 4.5)]))
			if size.stalls:
				_prop("town/tv_stall", from * 11.8, from, middle, true)
	for k in 3:
		var out := Vector2.from_angle(TAU * k / 3.0 + 0.5)
		_prop("town/tv_bench", out * 8.0, -out, middle, true)
	# What each trade needs, against its own walls: fuel and stock behind, work in hand by the door.
	for p: Dictionary in plots.duplicate():
		if p.has("prop"):
			continue
		var model: String = p.models[0][0]
		var by := func(prop: String, x: float, z: float) -> void:
			_prop(prop, p.c + p.right * x + p.face * z, p.face if z > 0.0 else -p.face, p.h, p.c.length() < 50.0 and z > 0.0)
		var side: float = p.half.x
		var ahead: float = p.half.y
		if model == kit.inn:
			by.call("props/water_trough", -side + 2.6, ahead + 0.7)
		elif model == kit.forge:
			by.call("props/ore_coal", 1.0 - side + 1.9, -ahead - 2.0)
			by.call("props/ingot_stack", side - 1.6, -ahead - 1.0)
		elif model == kit.store:
			by.call("props/crate_stack", side - 2.0, -ahead - 1.5)
			by.call("props/grain_sacks", -side + 2.0, -ahead - 1.3)
		elif model == kit.shop:
			by.call("props/crate_stack", 0.0, -ahead - 1.5)
		elif model in kit.homes and rng.randf() < 0.6:
			by.call(dress[1], 0.0, -ahead - 1.5)
	# Lamps between the square's buildings, then down alternate sides of the streets.
	for i in lots.size():
		var a: float = lots[i].bearing
		var b: float = lots[(i + 1) % lots.size()].bearing
		var gap := fposmod(b - a, TAU)
		var mid := Vector2.from_angle(a + gap * 0.5)
		if gap < deg_to_rad(75):
			_prop(_path(kit.lamp), mid * (front - 3.6), -mid, middle, streets.all(func(s: Dictionary) -> bool: return _off_line(s, mid * (front - 3.6)) > CARRIAGE + 0.4))
	for s in streets:
		var left := 1.0
		var r := front + 9.0
		while r < s.paved_to - 14.0:
			var i := _along(s, r)
			if i < 0:
				break
			var p: Vector3 = s.pts[i]
			var q: Vector3 = s.pts[i - 1]
			var out := Vector2(q.y - p.y, p.x - q.x).normalized() * left
			var at := Vector2(p.x, p.y) + out * (CARRIAGE + 0.6)
			if at.length() > front + 2.0:
				_prop(_path(kit.lamp), at, -out, NAN)
			left = -left
			r += 21.0

static func _off_line(s: Dictionary, p: Vector2) -> float:
	var best := INF
	for i in range(1, s.pts.size()):
		best = minf(best, Geometry2D.get_closest_point_to_segment(p, Vector2(s.pts[i - 1].x, s.pts[i - 1].y), Vector2(s.pts[i].x, s.pts[i].y)).distance_to(p))
	return best

## Nothing may overlap, stand in a street or stand in a resident's way.
func _check(n: Dictionary) -> void:
	for i in plots.size():
		for j in i:
			if _touch(plots[i], plots[j], 0.0):
				push_error("%s: %s overlaps %s" % [n.name, plots[i], plots[j]])
				short = true
		if not plots[i].has("prop"):
			for s in streets:
				if _to_street(plots[i], s) < PAVED - 0.06:
					push_error("%s: %s stands in a street" % [n.name, plots[i].models])
					short = true
	for p in pieces:
		assert(ResourceLoader.exists("res://assets/models/doodads/%s.glb" % p.model), str(p.model))

# ---------------------------------------------------------------- the ground

func _bake(id: String, dress: Array, square: bool) -> TownGround:
	var t := TownGround.new()
	t.id = id
	t.centre = node_at
	t.walks = walks.duplicate()
	t.arrive = arrive
	var box := Rect2(Vector2.ZERO, Vector2.ZERO).grow(front + 2.0)
	for s in streets:
		for p: Vector3 in s.pts:
			box = box.expand(Vector2(p.x, p.y))
	for p in plots:
		box = box.merge(Rect2(p.c, Vector2.ZERO).grow(p.half.length()))
	box = box.grow(REACH + 2.0)
	t.origin = (node_at + box.position).floor()
	t.size = Vector2i(box.size.ceil())
	var cells := t.size.x * t.size.y
	var from := t.origin - node_at
	var sum := PackedFloat32Array()
	var tot := PackedFloat32Array()
	var near := PackedFloat32Array()        # metres to the nearest thing built
	var own := PackedFloat32Array()         # the floor under a building
	var way := PackedFloat32Array()         # metres inside the carriageway, and inside the paving
	var pave := PackedFloat32Array()
	for a: PackedFloat32Array in [sum, tot, near, own, way, pave]:
		a.resize(cells)
	near.fill(REACH)
	own.fill(NAN)
	way.fill(-9.0)
	pave.fill(-9.0)
	t.style.resize(cells)
	var track := TownGround.KINDS.find("track")
	t.style.fill(track)
	var each := func(area: Rect2, work: Callable) -> void:
		for j in range(maxi(0, floori(area.position.y - from.y)), mini(t.size.y, ceili(area.end.y - from.y))):
			for i in range(maxi(0, floori(area.position.x - from.x)), mini(t.size.x, ceili(area.end.x - from.x))):
				work.call(j * t.size.x + i, from + Vector2(i, j))
	var add := func(at: int, off: float, h: float) -> void:
		if off < REACH:
			var k := 1.0 / (0.05 + off * off)
			sum[at] += h * k
			tot[at] += k
			near[at] = minf(near[at], off)
	for s in streets:
		var gone := Vector2(s.pts[0].x, s.pts[0].y).length()
		# One nearest point per street, or its many short pieces would outweigh the rest.
		var best := {}
		for i in range(1, s.pts.size()):
			var a := Vector2(s.pts[i - 1].x, s.pts[i - 1].y)
			var b := Vector2(s.pts[i].x, s.pts[i].y)
			gone += a.distance_to(b)
			var paved: bool = gone < s.paved_to
			var wide := DIRT * minf((s.paved_to - gone) / TAPER, 1.0)     # it narrows into the road
			var ab := b - a
			each.call(Rect2(a, Vector2.ZERO).expand(b).grow(PAVED + REACH), func(at: int, p: Vector2) -> void:
				var f := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
				var c := p.distance_to(a + ab * f)
				if not best.has(at) or c < best[at].x:
					best[at] = Vector2(c, lerpf(s.pts[i - 1].z, s.pts[i].z, f))
				if paved:
					pave[at] = maxf(pave[at], wide - c))
		for at: int in best:
			add.call(at, maxf(best[at].x - PAVED, 0.0), best[at].y)
	for p in plots:
		if p.has("prop"):
			continue
		var f := Vector2(-p.right.y, p.right.x)
		each.call(Rect2(p.c, Vector2.ZERO).grow(p.half.length() + CLOSE + REACH), func(at: int, q: Vector2) -> void:
			var d: Vector2 = Vector2(absf((q - p.c).dot(p.right)), absf((q - p.c).dot(f))) - p.half
			if maxf(d.x, d.y) < 0.75:
				own[at] = p.h
			add.call(at, (d - Vector2.ONE * CLOSE).max(Vector2.ZERO).length(), p.h))
	var centre := TownGround.KINDS.find(dress[0]) if square else track
	each.call(Rect2(Vector2.ZERO, Vector2.ZERO).grow(front + 2.0 + REACH), func(at: int, p: Vector2) -> void:
		var off := p.length() - front - 1.0
		add.call(at, maxf(off, 0.0), middle)
		if off < 0.5:
			t.style[at] = centre
			if square:
				way[at] = maxf(-9.0, minf(front - 4.6 - p.length(), p.length() - 6.6))
		pave[at] = maxf(pave[at], -off))
	t.ground.resize(cells * 4)
	for j in t.size.y:
		for i in t.size.x:
			var at := j * t.size.x + i
			var land := world.ground_at(t.origin.x + i, t.origin.y + j)
			var k := 1.0 / 196.0
			t.ground[at * 4] = own[at] if not is_nan(own[at]) else (sum[at] + land * k) / (tot[at] + k)
			t.ground[at * 4 + 1] = 1.0 - smoothstep(5.0, REACH - 1.0, near[at])
			t.ground[at * 4 + 2] = way[at]
			t.ground[at * 4 + 3] = pave[at]
	for p: Dictionary in pieces:
		var a: Vector2 = node_at + p.at
		var h: float = p.h
		if is_nan(h):
			h = t.level(a.x - t.origin.x, a.y - t.origin.y, world.ground_at(a.x, a.y))
		var piece := {"model": p.model, "x": a.x, "y": h, "z": a.y, "turn": p.turn}
		if p.has("counter"):
			piece["counter"] = p.counter
		t.pieces.append(piece)
	return t

## Plan view, two pixels a metre: ground with 2 m contours, paving, plots and errands.
func _picture(t: TownGround, path: String) -> void:
	const Z := 2
	var img := Image.create(t.size.x * Z, t.size.y * Z, false, Image.FORMAT_RGB8)
	for j in (t.size.y - 1) * Z:
		for i in (t.size.x - 1) * Z:
			var p := Vector2(i, j) / Z
			var g := t.level(p.x, p.y, world.ground_at(t.origin.x + p.x, t.origin.y + p.y))
			var c := Color(0.42, 0.48, 0.3).lerp(Color(0.8, 0.74, 0.58), clampf((g - middle + 15.0) / 30.0, 0.0, 1.0))
			if fposmod(g, 2.0) < 0.12:
				c = c.darkened(0.3)
			if t.paved(p.x, p.y) > 0.0:
				c = Color(0.75, 0.73, 0.7)
			if t.on_carriageway(p.x, p.y):
				c = Color(0.55, 0.53, 0.52)
			img.set_pixel(i, j, c)
	var from := t.origin - node_at
	var dot := func(p: Vector2, c: Color) -> void:
		var x := Vector2i((p - from) * Z)
		if Rect2i(Vector2i.ZERO, img.get_size()).has_point(x):
			img.set_pixelv(x, c)
	for p in plots:
		var f := Vector2(-p.right.y, p.right.x)
		var c := Color.YELLOW if p.has("prop") else Color(0.55, 0.2, 0.15)
		if not p.has("prop"):
			var m: String = p.models[0][0]
			c = {kit.hall: Color(0.5, 0.2, 0.6), kit.inn: Color(0.15, 0.3, 0.7), kit.shop: Color(0.1, 0.55, 0.5), kit.forge: Color(0.15, 0.15, 0.15), kit.store: Color(0.8, 0.45, 0.1)}.get(m, c)
		for x in range(int(-p.half.x * Z), int(p.half.x * Z) + 1):
			for y in range(int(-p.half.y * Z), int(p.half.y * Z) + 1):
				dot.call(p.c + p.right * x / Z + f * y / Z, c)
	for w: PackedVector2Array in walks:
		for k in range(1, w.size()):
			for i in 60:
				dot.call(w[k - 1].lerp(w[k], i / 60.0), Color.RED)
	img.save_png(path)
