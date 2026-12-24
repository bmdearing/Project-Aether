extends RefCounted
class_name MapGraph
## Pure-data room-and-connection graph for a generated Map - no Node3D,
## no geometry. Separated from GeneratedMap.gd (which turns this into
## walls/floors) so the generation algorithm can be tested in isolation.
##
## Algorithm: randomized Prim's-style spanning-tree growth from a start
## cell on a grid of dims.x by dims.y cells - guarantees reachability while
## branching organically - then a few extra links between neighbouring
## rooms so some routes loop. Not doc-sourced, a standard roguelike technique.
## Open layouts use generate_field() instead: every cell of a shape mask,
## each joined to all its neighbours.

const GRID_SIZE := 5
const ROOM_COUNT_MIN := 7
const ROOM_COUNT_MAX := 10
## Chance to drop a cell from the growth frontier once it's produced a
## child, instead of leaving it available to branch again - lower values
## produce longer winding corridors, higher values produce bushier/more
## branching layouts with more dead ends.
const BRANCH_STOP_CHANCE := 0.35

## Open-field shapes (generate_field). "rect" is every cell.
const SHAPES: Array[String] = ["rect", "l", "t", "plus", "ring", "zigzag", "blob"]

class RoomData:
	var cell: Vector2i
	var is_start: bool = false
	var is_vault: bool = false
	var distance_from_start: int = 0
	var connections: Array[Vector2i] = []

var rooms: Dictionary = {}  # Vector2i -> RoomData
var start_cell: Vector2i
var vault_cell: Vector2i
## Grid width (x) and depth (y) in cells; grid_size is the larger of the two.
var dims: Vector2i = Vector2i(GRID_SIZE, GRID_SIZE)
var grid_size: int = GRID_SIZE
var branch_stop_chance: float = BRANCH_STOP_CHANCE
## Open fields: the mask's shape name.
var shape: String = "rect"

## edge_start: grow from the middle of a random outer side instead of the
## centre (open fields, so the walk crosses the map).
static func generate(room_count: int = -1, size: Variant = GRID_SIZE, count_range: Vector2i = Vector2i(ROOM_COUNT_MIN, ROOM_COUNT_MAX), branch_stop: float = BRANCH_STOP_CHANCE, loop_chance: float = 0.0, edge_start: bool = false) -> MapGraph:
	var graph := MapGraph.new()
	graph._set_dims(size)
	graph.branch_stop_chance = branch_stop
	if room_count <= 0:
		room_count = randi_range(count_range.x, count_range.y)
	room_count = mini(room_count, graph.dims.x * graph.dims.y)
	graph.start_cell = graph._pick_start()
	if edge_start:
		var d := graph.dims
		var mids := [Vector2i(d.x / 2, 0), Vector2i(d.x / 2, d.y - 1), Vector2i(0, d.y / 2), Vector2i(d.x - 1, d.y / 2)]
		if d.x > d.y:
			mids = [Vector2i(0, d.y / 2), Vector2i(d.x - 1, d.y / 2)]
		elif d.y > d.x:
			mids = [Vector2i(d.x / 2, 0), Vector2i(d.x / 2, d.y - 1)]
		graph.start_cell = mids[randi() % mids.size()]
	graph._carve(room_count)
	graph._assign_special_rooms()
	if loop_chance > 0.0:
		graph._add_loops(loop_chance)
	return graph

## Every cell of a size x size grid, each joined to all its neighbours - one
## open area. Start is the middle of a random edge, so the far side is the Vault.
static func generate_full_grid(size: int) -> MapGraph:
	return generate_field(Vector2i(size, size), "rect")

## Every cell of `shape_name` within a dims grid, each joined to all its
## neighbours. Start is an edge cell, the Vault the cell farthest from it.
static func generate_field(size: Variant, shape_name: String) -> MapGraph:
	var graph := MapGraph.new()
	graph._set_dims(size)
	graph.shape = shape_name if shape_name in SHAPES else "rect"
	for cell in graph._shape_cells(graph.shape):
		var room := RoomData.new()
		room.cell = cell
		graph.rooms[cell] = room
	for cell in graph.rooms:
		for dir in [Vector2i.RIGHT, Vector2i.DOWN]:
			var n: Vector2i = cell + dir
			if graph.rooms.has(n):
				graph.rooms[cell].connections.append(n)
				graph.rooms[n].connections.append(cell)
	graph.start_cell = graph._field_start()
	graph.rooms[graph.start_cell].is_start = true
	graph._compute_distances()
	graph._assign_special_rooms()
	return graph

func _set_dims(size: Variant) -> void:
	dims = size if size is Vector2i else Vector2i(int(size), int(size))
	dims = dims.max(Vector2i.ONE)
	grid_size = maxi(dims.x, dims.y)

func in_grid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < dims.x and cell.y < dims.y

## Square grids grow from the middle; long ones from the middle of a short
## end, so the run crosses the whole length.
func _pick_start() -> Vector2i:
	if dims.x == dims.y:
		return Vector2i(dims.x / 2, dims.y / 2)
	if dims.x > dims.y:
		return Vector2i(0 if randf() < 0.5 else dims.x - 1, dims.y / 2)
	return Vector2i(dims.x / 2, 0 if randf() < 0.5 else dims.y - 1)

## Named has_connection(), not is_connected() - Object already declares a
## built-in is_connected(signal, callable), and overriding it incompatibly
## is a hard compile error.
func has_connection(a: Vector2i, b: Vector2i) -> bool:
	return rooms.has(a) and rooms[a].connections.has(b)

## BFS reachability check from start_cell, used by tests.
func all_rooms_reachable() -> bool:
	var visited := {start_cell: true}
	var queue: Array[Vector2i] = [start_cell]
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		for neighbor in rooms[current].connections:
			if not visited.has(neighbor):
				visited[neighbor] = true
				queue.append(neighbor)
	return visited.size() == rooms.size()

func _carve(room_count: int) -> void:
	var start_room := RoomData.new()
	start_room.cell = start_cell
	start_room.is_start = true
	rooms[start_cell] = start_room

	var frontier: Array[Vector2i] = [start_cell]
	while rooms.size() < room_count and not frontier.is_empty():
		var idx := randi() % frontier.size()
		var current: Vector2i = frontier[idx]
		var candidates := _unvisited_neighbors(current)
		if candidates.is_empty():
			frontier.remove_at(idx)
			continue
		var next: Vector2i = candidates[randi() % candidates.size()]

		var room := RoomData.new()
		room.cell = next
		room.distance_from_start = rooms[current].distance_from_start + 1
		rooms[next] = room
		rooms[current].connections.append(next)
		room.connections.append(current)
		frontier.append(next)

		if randf() < branch_stop_chance:
			frontier.remove_at(idx)

func _unvisited_neighbors(cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for dir in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var n: Vector2i = cell + dir
		if in_grid(n) and not rooms.has(n):
			result.append(n)
	return result

## Links about loop_chance of the rooms to a neighbouring room they weren't
## joined to, so some routes come back around. A loop never goes around a
## step of the way from the start to the Vault, so that way stays the only
## one (a climb on it stays required) and the Vault keeps its single way in.
func _add_loops(loop_chance: float) -> void:
	var spine := {}
	var main := _tree_path(start_cell, vault_cell)
	for i in main.size() - 1:
		spine[_edge_key(main[i], main[i + 1])] = true
	var candidates: Array = []
	var keys := rooms.keys()
	keys.sort()
	for cell in keys:
		for dir in [Vector2i.RIGHT, Vector2i.DOWN]:
			var n: Vector2i = cell + dir
			if not rooms.has(n) or has_connection(cell, n) or cell == vault_cell or n == vault_cell:
				continue
			var around := _tree_path(cell, n)
			var crosses := false
			for i in around.size() - 1:
				crosses = crosses or spine.has(_edge_key(around[i], around[i + 1]))
			if not crosses:
				candidates.append([cell, n])
	candidates.shuffle()
	for i in mini(roundi(rooms.size() * loop_chance), candidates.size()):
		var a: Vector2i = candidates[i][0]
		var b: Vector2i = candidates[i][1]
		rooms[a].connections.append(b)
		rooms[b].connections.append(a)
	_compute_distances()

## Adds a dead-end cell joined to `from`, a cell next to it.
func add_cell(cell: Vector2i, from: Vector2i) -> void:
	var room := RoomData.new()
	room.cell = cell
	rooms[cell] = room
	room.connections.append(from)
	rooms[from].connections.append(cell)
	_compute_distances()

## Joins two neighbouring rooms unless that opens a second way round some step
## of the way from the start to the Vault (see _add_loops).
func link(a: Vector2i, b: Vector2i) -> bool:
	if has_connection(a, b):
		return true
	if a == vault_cell or b == vault_cell:
		return false
	var main := _tree_path(start_cell, vault_cell)
	rooms[a].connections.append(b)
	rooms[b].connections.append(a)
	for i in main.size() - 1:
		if not _splits(main[i], main[i + 1]):
			rooms[a].connections.erase(b)
			rooms[b].connections.erase(a)
			return false
	_compute_distances()
	return true

## Whether the Vault can't be reached from the start without the step a-b.
func _splits(a: Vector2i, b: Vector2i) -> bool:
	var seen := {start_cell: true}
	var queue: Array[Vector2i] = [start_cell]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for n in rooms[c].connections:
			if seen.has(n) or (c == a and n == b) or (c == b and n == a):
				continue
			if n == vault_cell:
				return false
			seen[n] = true
			queue.append(n)
	return true

static func _edge_key(a: Vector2i, b: Vector2i) -> String:
	return "%s|%s" % [a, b] if a < b else "%s|%s" % [b, a]

## Cells along the (spanning-tree) route from a to b, both included.
func _tree_path(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var came := {a: a}
	var queue: Array[Vector2i] = [a]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c == b:
			break
		for n in rooms[c].connections:
			if not came.has(n):
				came[n] = c
				queue.append(n)
	var path: Array[Vector2i] = []
	if not came.has(b):
		return path
	var c := b
	while c != a:
		path.push_front(c)
		c = came[c]
	path.push_front(a)
	return path

## BFS distance from the start for every room.
func _compute_distances() -> void:
	for cell in rooms:
		rooms[cell].distance_from_start = -1
	rooms[start_cell].distance_from_start = 0
	var queue: Array[Vector2i] = [start_cell]
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		for n in rooms[current].connections:
			if rooms[n].distance_from_start < 0:
				rooms[n].distance_from_start = rooms[current].distance_from_start + 1
				queue.append(n)

## Vault = the room with the greatest graph distance from start: the boss
## room (GeneratedMap). One per map.
func _assign_special_rooms() -> void:
	var farthest: Vector2i = start_cell
	var farthest_dist := -1
	var keys := rooms.keys()
	keys.sort()
	for cell in keys:
		var d: int = rooms[cell].distance_from_start
		if d > farthest_dist:
			farthest_dist = d
			farthest = cell
	vault_cell = farthest
	rooms[vault_cell].is_vault = true

## ---- Field shapes ------------------------------------------------------------

## Cells of a shape, always one connected piece of at least half the grid
## (falls back to the full rectangle on grids too small for it).
func _shape_cells(shape_name: String) -> Array[Vector2i]:
	var all: Array[Vector2i] = []
	for y in dims.y:
		for x in dims.x:
			all.append(Vector2i(x, y))
	if dims.x < 3 or dims.y < 3:
		return all
	var w := dims.x
	var h := dims.y
	var flip_x := randf() < 0.5
	var flip_y := randf() < 0.5
	var keep := func(c: Vector2i) -> bool:
		var x := w - 1 - c.x if flip_x else c.x
		var y := h - 1 - c.y if flip_y else c.y
		match shape_name:
			"l":
				# The far quarter is cut away.
				return not (x >= w / 2 and y < h / 2)
			"t":
				# A bar along one side and a stem down the middle.
				var stem := maxi(1, w / 3)
				var lo := (w - stem) / 2
				return y < maxi(1, h / 3) or (x >= lo and x < lo + stem + (1 if w >= 5 else 0))
			"plus":
				var bx := maxi(1, w / 3)
				var by := maxi(1, h / 3)
				var x0 := (w - bx) / 2
				var y0 := (h - by) / 2
				var arm_x := x >= x0 - (1 if w >= 5 else 0) and x < x0 + bx + (1 if w >= 5 else 0)
				var arm_y := y >= y0 - (1 if h >= 5 else 0) and y < y0 + by + (1 if h >= 5 else 0)
				return arm_x or arm_y
			"ring":
				# A hollow middle: a lake, a crag or a sinkhole to walk around.
				return x == 0 or y == 0 or x == w - 1 or y == h - 1 or (w >= 5 and h >= 5 and (x == 1 or x == w - 2) and (y == 1 or y == h - 2))
			"zigzag":
				# A band stepping across the grid diagonally.
				var t := float(x) / maxf(w - 1, 1) * (h - 1)
				return absf(y - t) <= maxf(1.0, h / 3.0)
		return true
	var cells: Array[Vector2i] = []
	if shape_name == "blob":
		cells = _blob(all.size() * 3 / 4)
	else:
		for c in all:
			if keep.call(c):
				cells.append(c)
	if cells.size() < all.size() / 2 or not _connected(cells):
		return all
	return cells

## A random connected growth from the middle covering `count` cells.
func _blob(count: int) -> Array[Vector2i]:
	var taken := {Vector2i(dims.x / 2, dims.y / 2): true}
	var frontier: Array[Vector2i] = [Vector2i(dims.x / 2, dims.y / 2)]
	while taken.size() < count and not frontier.is_empty():
		var c: Vector2i = frontier[randi() % frontier.size()]
		var options: Array[Vector2i] = []
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if in_grid(c + d) and not taken.has(c + d):
				options.append(c + d)
		if options.is_empty():
			frontier.erase(c)
			continue
		var n: Vector2i = options.pick_random()
		taken[n] = true
		frontier.append(n)
	var out: Array[Vector2i] = []
	out.assign(taken.keys())
	out.sort()
	return out

static func _connected(cells: Array[Vector2i]) -> bool:
	if cells.is_empty():
		return false
	var members := {}
	for c in cells:
		members[c] = true
	var seen := {cells[0]: true}
	var queue: Array[Vector2i] = [cells[0]]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if members.has(c + d) and not seen.has(c + d):
				seen[c + d] = true
				queue.append(c + d)
	return seen.size() == cells.size()

## A cell on the grid's outer edge: the middle of a random side when the
## shape has it, else the edge cell whose farthest cell is farthest away.
func _field_start() -> Vector2i:
	var mids := [Vector2i(dims.x / 2, 0), Vector2i(dims.x / 2, dims.y - 1), Vector2i(0, dims.y / 2), Vector2i(dims.x - 1, dims.y / 2)]
	if shape == "rect":
		# Long fields start at a short end.
		if dims.x > dims.y:
			mids = [Vector2i(0, dims.y / 2), Vector2i(dims.x - 1, dims.y / 2)]
		elif dims.y > dims.x:
			mids = [Vector2i(dims.x / 2, 0), Vector2i(dims.x / 2, dims.y - 1)]
		return mids[randi() % mids.size()]
	var best := Vector2i(-1, -1)
	var best_reach := -1
	var keys := rooms.keys()
	keys.sort()
	for cell in keys:
		var c: Vector2i = cell
		if not (c.x == 0 or c.y == 0 or c.x == dims.x - 1 or c.y == dims.y - 1):
			continue
		var reach := _eccentricity(c) * 4 + randi() % 4
		if reach > best_reach:
			best_reach = reach
			best = c
	return best if best.x >= 0 else rooms.keys()[0]

func _eccentricity(from: Vector2i) -> int:
	var dist := {from: 0}
	var queue: Array[Vector2i] = [from]
	var far := 0
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		far = maxi(far, dist[c])
		for n in rooms[c].connections:
			if not dist.has(n):
				dist[n] = dist[c] + 1
				queue.append(n)
	return far
