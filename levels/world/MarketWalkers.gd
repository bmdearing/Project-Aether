extends Node3D
## One short errand per resident. Each sector has its own counter and
## frontage, keeping pedestrians apart without physics or navigation agents.
const Traveller := preload("res://levels/world/TravellerBody.gd")
# Counter and destination bearings in degrees, clockwise from east.
const ROUTES := {
	"settlement_018": [[-56, -24], [46.5, 72], [112.5, 93], [164.5, 197], [253.5, 225]],
	"settlement_047": [[148, 115], [297, 264], [57, 25]],
	"settlement_068": [[132, 106], [172, 198], [273, 246], [314, 335]]
}
const ROLES := ["merchant", "courier", "wanderer", "pilgrim", "scout"]

class Resident:
	var body: Traveller
	var path: PackedVector2Array
	var next := 1
	var step := 1
	var speed: float
	var wait := 0.0

var people: Array[Resident] = []
var town: TownGround
var delay := 0.0

func _init(ground: TownGround) -> void:
	town = ground
	name = "MarketWalkers"

## How many residents a town has. Towns baked with errands of their own need no ROUTES.
static func errands(ground: TownGround) -> int:
	return ground.walks.size() if not ground.walks.is_empty() else ROUTES.get(ground.id, []).size()

func _path(i: int) -> PackedVector2Array:
	if not town.walks.is_empty():
		return town.walks[i]
	var route: Array = ROUTES[town.id][i]
	var a := Vector2.from_angle(deg_to_rad(route[0]))
	var b := Vector2.from_angle(deg_to_rad(route[1]))
	return PackedVector2Array([a * 19.5, a * 22.0, b * 22.0, b * 25.0])

func _spawn() -> void:
	var i := people.size()
	var r := Resident.new()
	r.path = _path(i)
	r.body = Traveller.new(hash(town.id) + i, ROLES[i])
	add_child(r.body)
	r.speed = 1.05 + 0.48 * float(r.body.look.phase)
	var start := i % 4
	if start >= 2:
		r.step = -1
	r.next = start + r.step
	var p := r.path[start]
	var local := town.centre - town.origin + p
	r.body.position = Vector3(p.x, town.level(local.x, local.y, 0.0), p.y)
	var d := r.path[r.next] - p
	r.body.rotation.y = atan2(-d.x, -d.y)
	people.append(r)

func _process(delta: float) -> void:
	if people.size() < errands(town):
		delay -= delta
		if delay <= 0:
			_spawn()
			delay = 0.35
	for r in people:
		var pos := r.body.position
		var p := Vector2(pos.x, pos.z)
		var dir := r.path[r.next] - p
		if r.wait > 0:
			r.wait -= delta
			dir = p if r.next == 2 else -p
			r.body.gait(false, r.speed)
		else:
			p = p.move_toward(r.path[r.next], r.speed * delta)
			var local := town.centre - town.origin + p
			r.body.position = Vector3(p.x, town.level(local.x, local.y, pos.y), p.y)
			r.body.gait(true, r.speed)
			if p == r.path[r.next]:
				if r.next == 0 or r.next == 3:
					r.step *= -1
					r.wait = 3.0 + 6.0 * float(r.body.look.phase)
				r.next += r.step
		r.body.rotation.y = lerp_angle(r.body.rotation.y, atan2(-dir.x, -dir.y), minf(1.0, delta * 6.0))
