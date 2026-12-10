class_name WorldCollision
extends StaticBody3D
## Walkable ground of the Campaign world: a HeightMapShape3D patch (SIZE m a
## side, 1 m apart) of WorldData.ground_at() around the player. Once the player
## strays RECENTRE m from its middle a new patch is sampled on a worker thread
## and swapped in. Positions are local (floating origin); `offset` is what
## local (0, 0) is in world metres, a whole number of metres.

const SIZE := 160              ## metres a side (even)
const RECENTRE := 40.0

var world: WorldData
var offset := Vector2i.ZERO
var _shape := HeightMapShape3D.new()
var _centre := Vector2i(1 << 30, 1 << 30)
var _task := -1
var _pending_centre: Vector2i
var _pending: PackedFloat32Array

func _init(data: WorldData) -> void:
	world = data
	name = "WorldCollision"
	var cs := CollisionShape3D.new()
	cs.shape = _shape
	add_child(cs)

## Builds the patch around `p` right away (spawning, warping, wrapping).
func build_now(p: Vector3) -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	var c := Vector2i(roundi(p.x), roundi(p.z))
	_apply(c, _sample(c + offset))

func follow(p: Vector3) -> void:
	if _task >= 0:
		if WorkerThreadPool.is_task_completed(_task):
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
			_apply(_pending_centre, _pending)
		return
	if absf(p.x - _centre.x) < RECENTRE and absf(p.z - _centre.y) < RECENTRE:
		return
	_pending_centre = Vector2i(roundi(p.x), roundi(p.z))
	var c := _pending_centre + offset
	_task = WorkerThreadPool.add_task(func(): _pending = _sample(c))

## The floating origin moved by `moved`: same ground, new local coordinates.
## A patch still being sampled lands in the right place too.
func shift(moved: Vector2i, new_offset: Vector2i) -> void:
	position -= Vector3(moved.x, 0.0, moved.y)
	_centre -= moved
	_pending_centre -= moved
	offset = new_offset

func _sample(c: Vector2i) -> PackedFloat32Array:
	var n := SIZE + 1
	var data := PackedFloat32Array()
	data.resize(n * n)
	var h := SIZE / 2
	for j in n:
		for i in n:
			data[j * n + i] = world.ground_at(c.x - h + i, c.y - h + j)
	return data

func _apply(c: Vector2i, data: PackedFloat32Array) -> void:
	_shape.map_width = SIZE + 1
	_shape.map_depth = SIZE + 1
	_shape.map_data = data
	position = Vector3(c.x, 0.0, c.y)
	_centre = c

func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
