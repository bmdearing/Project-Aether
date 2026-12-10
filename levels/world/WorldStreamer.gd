class_name WorldStreamer
extends Node3D
## Loads what stands in the world one cell (CELL metres square) at a time,
## only around the player: cells within LOAD_CELLS are built, cells past
## UNLOAD_CELLS are freed. Providers say what a cell holds:
##
##   provider.plan(world, cell: Vector2i) -> Array   # pieces, on a worker thread
##   piece.prepare()                                  # heavy work, on a worker thread
##   piece.instantiate() -> Node3D                    # main thread, placed at piece.origin
##   piece.origin: Vector3                            # world metres
##
## Planning is deterministic per cell, so a cell rebuilt later holds the same
## things. Children sit at local coordinates (world metres minus the floating
## origin); set_offset() moves them when the origin moves.
## Caves are the first provider; towns, props and dungeons can follow.

signal piece_loaded(piece: RefCounted)
signal piece_unloaded(piece: RefCounted)

const CELL := 256.0
const LOAD_CELLS := 2
const UNLOAD_CELLS := 3
## Finished pieces instanced per frame, so a burst doesn't stall one frame.
const INSTANCE_PER_FRAME := 1

var world: WorldData
var providers: Array = []
var offset := Vector2i.ZERO
## cell -> {"pieces": Array, "nodes": Array, "task": int}
var _cells: Dictionary = {}
var _ready_queue: Array = []        ## [cell, piece] waiting for instantiate()
var _centre := Vector2i(1 << 30, 1 << 30)

func _init(data: WorldData) -> void:
	world = data
	name = "Streamer"

func cell_of(abs_p: Vector3) -> Vector2i:
	return Vector2i(floori(abs_p.x / CELL), floori(abs_p.z / CELL))

## Cells wrap east-west with the world.
func _wrap_cell(c: Vector2i) -> Vector2i:
	var n := roundi(world.size_m().x / CELL)
	return Vector2i(posmod(c.x + n / 2, n) - n / 2, c.y)

func update(abs_p: Vector3) -> void:
	var c := _wrap_cell(cell_of(abs_p))
	if c != _centre:
		_centre = c
		_refresh()
	_collect()

func _refresh() -> void:
	var keep := {}
	for dy in range(-LOAD_CELLS, LOAD_CELLS + 1):
		for dx in range(-LOAD_CELLS, LOAD_CELLS + 1):
			var c := _wrap_cell(_centre + Vector2i(dx, dy))
			keep[c] = true
			if not _cells.has(c):
				_start(c)
	for c: Vector2i in _cells.keys():
		if keep.has(c):
			continue
		var d := _wrap_cell(c - _centre)
		if maxi(absi(d.x), absi(d.y)) > UNLOAD_CELLS:
			_unload(c)

func _start(c: Vector2i) -> void:
	var pieces: Array = []
	var entry := {"pieces": pieces, "nodes": [], "task": -1}
	_cells[c] = entry
	var provs := providers.duplicate()
	var w := world
	# The worker only fills `pieces`; the main thread reads it once the task is done.
	entry["task"] = WorkerThreadPool.add_task(func():
		var found: Array = []
		for p in provs:
			found.append_array(p.plan(w, c))
		for piece in found:
			piece.prepare()
		pieces.append_array(found))

func _collect() -> void:
	for c: Vector2i in _cells:
		var entry: Dictionary = _cells[c]
		var task: int = entry["task"]
		if task >= 0 and WorkerThreadPool.is_task_completed(task):
			WorkerThreadPool.wait_for_task_completion(task)
			entry["task"] = -1
			for piece in entry["pieces"]:
				_ready_queue.append([c, piece])
	var n := 0
	while not _ready_queue.is_empty() and n < INSTANCE_PER_FRAME:
		var item: Array = _ready_queue.pop_front()
		var c: Vector2i = item[0]
		if not _cells.has(c):
			continue
		var piece: RefCounted = item[1]
		var node: Node3D = piece.instantiate()
		node.set_meta("piece", piece)
		add_child(node)
		node.position = _local(piece.origin)
		(_cells[c]["nodes"] as Array).append(node)
		piece_loaded.emit(piece)
		n += 1

func _unload(c: Vector2i) -> void:
	var entry: Dictionary = _cells[c]
	if int(entry["task"]) >= 0:
		WorkerThreadPool.wait_for_task_completion(entry["task"])
	for node: Node3D in entry["nodes"]:
		piece_unloaded.emit(node.get_meta("piece"))
		node.queue_free()
	_cells.erase(c)

## Every piece that is built and in the scene.
func loaded_pieces() -> Array:
	var out: Array = []
	for c in _cells:
		for node: Node3D in _cells[c]["nodes"]:
			out.append(node.get_meta("piece"))
	return out

## World metres to local coordinates, taking the shorter way round east-west.
func _local(abs_p: Vector3) -> Vector3:
	var w := world.size_m().x
	return Vector3(wrapf(abs_p.x - offset.x, -w * 0.5, w * 0.5), abs_p.y, abs_p.z - offset.y)

func set_offset(o: Vector2i) -> void:
	offset = o
	for c in _cells:
		for node: Node3D in _cells[c]["nodes"]:
			node.position = _local(node.get_meta("piece").origin)

## Waits for anything still being built (leaving the world, warping).
func finish_all() -> void:
	for c in _cells:
		var task: int = _cells[c]["task"]
		if task >= 0:
			WorkerThreadPool.wait_for_task_completion(task)
			_cells[c]["task"] = -1

## Drops every cell (a warp lands somewhere new).
func clear() -> void:
	for c in _cells.keys():
		_unload(c)
	_ready_queue.clear()
	_centre = Vector2i(1 << 30, 1 << 30)

## Builds the cells around `abs_p` before returning (start and warp).
func load_now(abs_p: Vector3) -> void:
	update(abs_p)
	finish_all()
	_collect_all()

func _collect_all() -> void:
	_collect()
	while not _ready_queue.is_empty():
		_collect()

func _exit_tree() -> void:
	finish_all()
