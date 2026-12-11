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
## Cave mouths (CaveSystem.hole(), world metres): no ground inside them.
var _holes: Array = []
var _holes_stale := false   # the holes changed while a patch was being sampled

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
	_apply(c, _sample(c + offset, _holes))

func follow(p: Vector3) -> void:
	if _task >= 0:
		if WorkerThreadPool.is_task_completed(_task):
			WorkerThreadPool.wait_for_task_completion(_task)
			_task = -1
			_apply(_pending_centre, _pending)
			if _holes_stale:
				_holes_stale = false
				_centre = Vector2i(1 << 30, 1 << 30)
		return
	if absf(p.x - _centre.x) < RECENTRE and absf(p.z - _centre.y) < RECENTRE:
		return
	_pending_centre = Vector2i(roundi(p.x), roundi(p.z))
	var c := _pending_centre + offset
	var holes := _holes
	_task = WorkerThreadPool.add_task(func(): _pending = _sample(c, holes))

## The floating origin moved by `moved`: same ground, new local coordinates.
## A patch still being sampled lands in the right place too.
func shift(moved: Vector2i, new_offset: Vector2i) -> void:
	position -= Vector3(moved.x, 0.0, moved.y)
	_centre -= moved
	_pending_centre -= moved
	offset = new_offset

## New cave mouths: the patch is resampled (on the worker) on the next follow().
func set_holes(holes: Array) -> void:
	_holes = holes
	_centre = Vector2i(1 << 30, 1 << 30)
	_holes_stale = _task >= 0

func _sample(c: Vector2i, holes: Array) -> PackedFloat32Array:
	var n := SIZE + 1
	var data := PackedFloat32Array()
	data.resize(n * n)
	var h := SIZE / 2
	for j in n:
		for i in n:
			data[j * n + i] = world.ground_at(c.x - h + i, c.y - h + j)
	var w := world.size_m().x
	for hole: Dictionary in holes:
		var a: Vector3 = hole["a"]
		var b: Vector3 = hole["b"]
		var r: float = hole["r"]
		# Patch-relative, the short way round east-west.
		var ax := wrapf(a.x - (c.x - h), -w * 0.5, w * 0.5)
		var bx := ax + (b.x - a.x)
		var az := a.z - (c.y - h)
		var bz := az + (b.z - a.z)
		var i0 := maxi(0, floori(minf(ax, bx) - r))
		var i1 := mini(n - 1, ceili(maxf(ax, bx) + r))
		var j0 := maxi(0, floori(minf(az, bz) - r))
		var j1 := mini(n - 1, ceili(maxf(az, bz) + r))
		var pa := Vector3(ax, a.y, az)
		var ab := Vector3(bx, b.y, bz) - pa
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var y := data[j * n + i]
				var p := Vector3(i, y, j)
				var t := clampf((p - pa).dot(ab) / ab.length_squared(), 0.0, 1.0)
				if p.distance_to(pa + ab * t) < r and y > lerpf(hole["fa"], hole["fb"], t) + 0.05:
					data[j * n + i] = y - 40.0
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
