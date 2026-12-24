extends Node
## Picks the blade's roll at every GuardSwings key: natural wrists first, then
## an edge that leads the cut, then little turning between keys. Prints the
## edge vectors to paste into GuardSwings._chart. Headless, a few seconds.
const Swings := preload("res://entities/player/guarded/GuardSwings.gd")
const STEPS := 36
const CHAINS := [[&"pommel", &"diagonal", &"sweep"]]

func _ready() -> void:
	GameState.reset_to_defaults()
	var arena := preload("res://tests/combat/GuardedPractice.tscn").instantiate()
	add_child(arena)
	var player: Player = arena.get_node("Player")
	for i in 5:
		await get_tree().physics_frame
	var view := player.arm_rig._guarded
	var arms := player.arm_rig._arms
	for chain in CHAINS:
		var nodes := []
		var clips := []
		for clip in chain:
			for k in Swings._chart(clip):
				# A follow-up takes over at 2.4: later keys are recovery only.
				nodes.append(k)
				clips.append(clip)
		_solve(nodes, clips, view._grips, arms)
	get_tree().quit()

func _solve(nodes: Array, clips: Array, grips: Dictionary, arms: ViewmodelArms) -> void:
	var start := Basis(Vector3(-0.472617, -0.872902, -0.121144), Vector3(-0.86927, 0.484362, -0.098801), Vector3(0.144922, 0.058612, -0.987705)).orthonormalized()
	var cost := []
	var from := []
	var palms := []
	for i in nodes.size():
		var k: RefCounted = nodes[i]
		var row := []
		var back := []
		palms.append(_palms(k, grips, arms))
		for s in STEPS:
			var basis := _rolled(k, s)
			var c := _hold_cost(k, basis, grips, arms) + _edge_cost(nodes, clips, i, basis) + _show_cost(k, basis) + pow(minf(s, STEPS - s) * 360.0 / STEPS / 30.0, 2.0)
			var best := INF
			var pick := 0
			if i == 0:
				best = _turn_cost(start, basis) + pow(palms[0][s].x / 45.0, 2.0)
			else:
				for q in STEPS:
					# Recovery tails (past 2.4) hang off their own clip.
					var t: float = cost[i - 1][q] + _turn_cost(_rolled(nodes[i - 1], q), basis) + _palm_cost(palms[i - 1][q], palms[i][s], nodes[i].hold)
					if t < best:
						best = t
						pick = q
			row.append(best + c)
			back.append(pick)
		cost.append(row)
		from.append(back)
	# The last key settles into the guard.
	var last := nodes.size() - 1
	var at := 0
	var low := INF
	for s in STEPS:
		var t: float = cost[last][s] + _turn_cost(_rolled(nodes[last], s), start) * 3.0 + pow(palms[last][s].x / 45.0, 2.0)
		if t < low:
			low = t
			at = s
	var lines := []
	for i in range(last, -1, -1):
		var b := _rolled(nodes[i], at)
		lines.push_front("%s %.2f  Vector3(%.2f, %.2f, %.2f)  wrists %s edge %d" % [clips[i], nodes[i].t, b.x.x, b.x.y, b.x.z, _wrists(nodes[i], b, grips, arms), rad_to_deg(_edge_angle(nodes, clips, i, b))])
		at = from[i][at]
	for l in lines:
		print("ROLL ", l)

func _rolled(k: RefCounted, s: int) -> Basis:
	var b := Basis(k.turn as Quaternion)
	return b.rotated(b.y, TAU * s / STEPS)

func _turn_cost(a: Basis, b: Basis) -> float:
	# Roll beyond the shortest move of the blade itself.
	var carried := Basis(Quaternion(a.y, b.y)) * a
	return pow(rad_to_deg(carried.x.angle_to(b.x)) / 25.0, 2.0)

func _want(k: RefCounted, b: Basis, side: String, grips: Dictionary, arms: ViewmodelArms) -> Array:
	return Swings.hold(side, Transform3D(b, k.grip), k.yaw, grips[side], arms._arms[side], INF, k.lift)

func _hold_cost(k: RefCounted, b: Basis, grips: Dictionary, arms: ViewmodelArms) -> float:
	var c := 0.0
	for side in ["r", "l"]:
		if side == "l" and k.hold < 0.5:
			continue
		var h := _want(k, b, side, grips, arms)
		c += pow(maxf(0.0, _bend(h) - 35.0) / 20.0, 2.0) + pow(maxf(0.0, absf(rad_to_deg(h[2])) - 100.0) / 25.0, 2.0)
	return c

func _bend(h: Array) -> float:
	var hand: Transform3D = h[0]
	return rad_to_deg(hand.basis.y.angle_to(hand.origin - (h[1] as Vector3)))

func _wrists(k: RefCounted, b: Basis, grips: Dictionary, arms: ViewmodelArms) -> String:
	var out := ""
	for side in ["r", "l"]:
		var h := _want(k, b, side, grips, arms)
		out += "%s %d (roll %d) " % [side, _bend(h), rad_to_deg(h[2])]
	return out

## How far the nearer edge is from the way the blade moves (0 = clean cut).
func _edge_angle(nodes: Array, clips: Array, i: int, b: Basis) -> float:
	if i == 0 or i == nodes.size() - 1 or clips[i] == &"pommel" or nodes[i].t < 1.2 or nodes[i].t > 1.9:
		return 0.0
	var before: RefCounted = nodes[i - 1]
	var after: RefCounted = nodes[i + 1]
	var move := ((after.grip as Vector3) + Basis(after.turn as Quaternion).y * 0.8) - ((before.grip as Vector3) + Basis(before.turn as Quaternion).y * 0.8)
	var a := b.x.angle_to(move.slide(b.y))
	return minf(a, PI - a)

func _edge_cost(nodes: Array, clips: Array, i: int, b: Basis) -> float:
	return pow(rad_to_deg(_edge_angle(nodes, clips, i, b)) / 50.0, 2.0)

## Both palms' turn round the handle for each roll of the blade, in degrees.
func _palms(k: RefCounted, grips: Dictionary, arms: ViewmodelArms) -> Array:
	var out := []
	for s in STEPS:
		var b := _rolled(k, s)
		out.append(Vector2(rad_to_deg(_want(k, b, "r", grips, arms)[2]), rad_to_deg(_want(k, b, "l", grips, arms)[2])))
	return out

## Hands sliding round the handle between two keys look loose.
func _palm_cost(a: Vector2, b: Vector2, left: float) -> float:
	return pow((b.x - a.x) / 22.0, 2.0) + (pow((b.y - a.y) / 22.0, 2.0) if left > 0.5 else 0.0)

## Before and after the cut, show some of the flat: edge-on it is a thin line.
func _show_cost(k: RefCounted, b: Basis) -> float:
	if k.t > 1.2 and k.t < 2.0:
		return 0.0
	var seen := absf(b.z.dot(((k.grip as Vector3) + b.y * 0.4).normalized()))
	return pow(maxf(0.0, 0.75 - seen) * 3.0, 2.0)
