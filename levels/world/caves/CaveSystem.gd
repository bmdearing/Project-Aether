class_name CaveSystem
extends RefCounted
## One cave system under the Campaign world: a mouth in a hillside, then
## tunnels and chambers dug down under the hill, sometimes branching.
##
## The shape is a signed distance field (negative = open air in the cave): the
## union of tunnels (capsules) and chambers (flattened spheres), each with a
## flat floor, roughened by 3D noise. prepare() meshes it with surface nets on
## a VOXEL grid, on a worker thread; only bricks that can hold the surface are
## sampled. The noise fades out at the mouth so the first tunnel is an exact
## capsule: the terrain shader and WorldCollision cut the ground away inside
## it (hole()), and the cave's walls above the ground are dropped.
##
## Everything is relative to `origin` (the mouth, whole metres) and comes from
## the cell's hash, so the same cave is rebuilt each time it streams in.

const VOXEL := 1.0
const BRICK := 4
## A share of suitable cells get a cave.
const CHANCE := 0.3
## Rock left between the cave roof and the ground above.
const COVER := 7.0
const CHAMBER_SQUASH := 0.65
const NOISE_AMP := 1.5
const BLEND := 2.0
## Walls bulge or recede up to this much (all noise octaves together).
const NOISE_BOUND := NOISE_AMP + 0.5

enum { TUNNEL, CHAMBER }

var origin: Vector3
var seed_value: int
var material: Material
## Each: {"kind", "a", "b", "ra", "rb", "fa", "fb", "lo", "hi"}, origin-relative.
var prims: Array = []
var mouth := Vector3.ZERO          ## where the mouth meets the ground, origin-relative
var _world: WorldData
var _arrays: Array = []
var _faces := PackedVector3Array()

## Where a cell's cave opens in the hillside: {"at": world metres on the
## ground, "into": Vector2 into the hill}, or {} for no cave. Cheap: nothing is dug.
static func entrance(world: WorldData, cell: Vector2i, cell_size: float) -> Dictionary:
	return _entrance(_rng_for(cell), world, cell, cell_size)

static func _rng_for(cell: Vector2i) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector3i(cell.x, cell.y, 0x0CA7E))
	return rng

static func _entrance(rng: RandomNumberGenerator, world: WorldData, cell: Vector2i, cell_size: float) -> Dictionary:
	if rng.randf() > CHANCE:
		return {}
	var best := Vector3.INF
	var best_dir := Vector2.ZERO
	var best_score := -INF
	var half_h := world.size_m().y * 0.45
	for i in 14:
		var x := (cell.x + rng.randf_range(0.15, 0.85)) * cell_size
		var z := (cell.y + rng.randf_range(0.15, 0.85)) * cell_size
		if absf(z) > half_h:
			continue
		var g := world.ground_at(x, z)
		if g < 6.0 or world.water_at(x, z) > g - 3.0:
			continue
		var gx := (world.ground_at(x + 4.0, z) - world.ground_at(x - 4.0, z)) / 8.0
		var gz := (world.ground_at(x, z + 4.0) - world.ground_at(x, z - 4.0)) / 8.0
		var slope := Vector2(gx, gz).length()
		if slope < 0.35 or slope > 1.3:
			continue
		var d := Vector2(gx, gz) / slope
		# There has to be a hill to dig into.
		if world.ground_at(x + d.x * 24.0, z + d.y * 24.0) < g + 9.0:
			continue
		var score := -absf(slope - 0.7)
		if score > best_score:
			best_score = score
			best = Vector3(x, g, z)
			best_dir = d
	return {} if best == Vector3.INF else {"at": best, "into": best_dir}

## The whole cave of a cell, or null. Safe on worker threads.
static func plan_cell(world: WorldData, cell: Vector2i, cell_size: float, mat: Material) -> CaveSystem:
	var rng := _rng_for(cell)
	var door := _entrance(rng, world, cell, cell_size)
	if door.is_empty():
		return null
	var best: Vector3 = door.at
	var best_dir: Vector2 = door.into
	var cave := CaveSystem.new()
	cave._world = world
	cave.material = mat
	cave.seed_value = rng.randi()
	cave.origin = Vector3(roundf(best.x), 0.0, roundf(best.z))
	cave._layout(rng, best - cave.origin, best_dir)
	return cave

## Ground height at an origin-relative point.
func _ground(p: Vector3) -> float:
	return _world.ground_at(origin.x + p.x, origin.z + p.z)

## Lowest ground over a circle (the roof must stay under all of it).
func _ground_min(c: Vector3, r: float) -> float:
	var m := _ground(c)
	for k in 6:
		var a := TAU * k / 6.0
		m = minf(m, _ground(c + Vector3(cos(a), 0.0, sin(a)) * r))
	return m

func _layout(rng: RandomNumberGenerator, e: Vector3, d2: Vector2) -> void:
	var d := Vector3(d2.x, 0.0, d2.y)
	var r0 := rng.randf_range(2.8, 3.4)
	var fa := e.y - 0.2
	mouth = Vector3(e.x, fa, e.z)
	var a := e - d * 4.0
	var b := e + d * 16.0
	var fb := fa - 3.0
	a.y = fa + 0.5 * r0
	b.y = fb + 0.5 * r0
	_add_tunnel(a, b, r0, r0, fa, fb)
	var steps := rng.randi_range(4, 7)
	_dig(rng, Vector3(b.x, fb, b.z), atan2(d.z, d.x), r0, steps, true)

## Digs `steps` legs from `from` (a floor point), heading roughly `heading`.
func _dig(rng: RandomNumberGenerator, from: Vector3, heading: float, r_prev: float, steps: int, main: bool) -> void:
	var cur := from
	var rt_prev := r_prev
	for s in steps:
		heading += rng.randf_range(-0.9, 0.9)
		var length := rng.randf_range(18.0, 34.0)
		var node := cur + Vector3(cos(heading), 0.0, sin(heading)) * length
		if (node - mouth).length() > 230.0:
			break
		var last := s == steps - 1
		var chamber := last or rng.randf() < 0.5
		var rc := rng.randf_range(7.0, 13.0) if chamber else 0.0
		var rt := rng.randf_range(2.6, 3.6)
		var f := cur.y - rng.randf_range(2.0, 7.0)
		var roof := rc * (0.25 + CHAMBER_SQUASH) if chamber else rt * 1.5
		f = minf(f, _ground_min(node, maxf(rc, rt)) - COVER - roof)
		var mid := (cur + node) * 0.5
		f = minf(f, 2.0 * (_ground_min(mid, rt) - COVER - rt * 1.5) - cur.y)
		node.y = f
		_add_tunnel(Vector3(cur.x, cur.y + 0.5 * rt_prev, cur.z), Vector3(node.x, f + 0.5 * rt, node.z), rt_prev, rt, cur.y, f)
		if chamber:
			_add_chamber(Vector3(node.x, f + 0.25 * rc, node.z), rc, f)
		if main and s > 0 and not last and rng.randf() < 0.4:
			_dig(rng, node, heading + (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(1.0, 1.9), rt, rng.randi_range(1, 2), false)
		cur = node
		rt_prev = rt

func _add_tunnel(a: Vector3, b: Vector3, ra: float, rb: float, fa: float, fb: float) -> void:
	var r := maxf(ra, rb)
	prims.append({"kind": TUNNEL, "a": a, "b": b, "ra": ra, "rb": rb, "fa": fa, "fb": fb,
		"lo": a.min(b) - Vector3.ONE * r, "hi": a.max(b) + Vector3.ONE * r})

func _add_chamber(c: Vector3, r: float, f: float) -> void:
	var ext := Vector3(r, r * CHAMBER_SQUASH, r)
	prims.append({"kind": CHAMBER, "a": c, "b": c, "ra": r, "rb": r, "fa": f, "fb": f, "lo": c - ext, "hi": c + ext})

## The first tunnel, for cutting the ground: world metres.
func hole() -> Dictionary:
	var p: Dictionary = prims[0]
	return {"a": origin + p["a"], "b": origin + p["b"], "r": float(p["ra"]), "fa": float(p["fa"]), "fb": float(p["fb"])}

## True when a world point is in (or right at the edge of) this cave.
func contains(abs_p: Vector3, margin: float = 1.5) -> bool:
	var w := _world.size_m().x
	var p := abs_p - origin
	p.x = wrapf(p.x, -w * 0.5, w * 0.5)
	for prim: Dictionary in prims:
		var lo: Vector3 = prim["lo"]
		var hi: Vector3 = prim["hi"]
		if p.x < lo.x - margin or p.y < lo.y - margin or p.z < lo.z - margin or p.x > hi.x + margin or p.y > hi.y + margin or p.z > hi.z + margin:
			continue
		if _prim_d(prim, p).x < margin:
			return true
	return false

## (distance, floor height) to one primitive, without noise.
static func _prim_d(prim: Dictionary, p: Vector3) -> Vector2:
	var a: Vector3 = prim["a"]
	if int(prim["kind"]) == CHAMBER:
		var q := p - a
		q.y /= CHAMBER_SQUASH
		return Vector2((q.length() - float(prim["ra"])) * CHAMBER_SQUASH, float(prim["fa"]))
	var ab: Vector3 = prim["b"] - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	var r := lerpf(float(prim["ra"]), float(prim["rb"]), t)
	return Vector2(p.distance_to(a + ab * t) - r, lerpf(float(prim["fa"]), float(prim["fb"]), t))

static func _smin(a: float, b: float, k: float) -> float:
	var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
	return lerpf(b, a, h) - k * h * (1.0 - h)

func _hash3(x: int, y: int, z: int) -> float:
	var n := (x * 73856093) ^ (y * 19349663) ^ (z * 83492791) ^ seed_value
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xFFFFFF) / 16777215.0

func _noise3(p: Vector3) -> float:
	var ix := floori(p.x)
	var iy := floori(p.y)
	var iz := floori(p.z)
	var fx := p.x - ix
	var fy := p.y - iy
	var fz := p.z - iz
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	fz = fz * fz * (3.0 - 2.0 * fz)
	var x0 := lerpf(lerpf(_hash3(ix, iy, iz), _hash3(ix + 1, iy, iz), fx), lerpf(_hash3(ix, iy + 1, iz), _hash3(ix + 1, iy + 1, iz), fx), fy)
	var x1 := lerpf(lerpf(_hash3(ix, iy, iz + 1), _hash3(ix + 1, iy, iz + 1), fx), lerpf(_hash3(ix, iy + 1, iz + 1), _hash3(ix + 1, iy + 1, iz + 1), fx), fy)
	return lerpf(x0, x1, fz) * 2.0 - 1.0

## The field without noise, and which primitives are near enough to matter.
func _plain(p: Vector3, near: Array) -> float:
	var d := 1e9
	for prim: Dictionary in near:
		d = _smin(d, _prim_d(prim, p).x, BLEND)
	return d

func _sdf(p: Vector3, near: Array) -> float:
	var walls := 1e9
	var fsum := 0.0
	var wsum := 0.0
	for prim: Dictionary in near:
		var df := _prim_d(prim, p)
		walls = _smin(walls, df.x, BLEND)
		var wt := 1.0 / pow(0.5 + maxf(df.x, 0.0), 2.0)
		fsum += df.y * wt
		wsum += wt
	var flr := fsum / wsum
	# Rough walls everywhere but the mouth, which stays the capsule the ground is cut by.
	var nw := smoothstep(4.0, 14.0, p.distance_to(mouth))
	if nw > 0.0:
		walls += (_noise3(p * 0.21) * NOISE_AMP + _noise3(p * 0.63) * 0.5) * nw
		flr += _noise3(p * 0.33 + Vector3(7.1, 0.0, 3.3)) * 0.3 * nw
	if nw < 1.0:
		# Near the mouth the floor never stands above the ground (no ledge to climb onto).
		flr = minf(flr, _ground(p) - 0.3)
	return maxf(walls, flr - p.y)

## Surface nets over the bricks that can hold the surface. Worker thread.
func prepare() -> void:
	var lo := Vector3.ONE * 1e9
	var hi := -Vector3.ONE * 1e9
	for prim: Dictionary in prims:
		lo = lo.min(prim["lo"])
		hi = hi.max(prim["hi"])
	var pad := NOISE_BOUND + BLEND + 2.0
	var g0 := ((lo - Vector3.ONE * pad) / VOXEL).floor()
	var span := ((hi - lo + Vector3.ONE * pad * 2.0) / VOXEL).ceil()
	var nb := Vector3i(ceili(span.x / BRICK), ceili(span.y / BRICK), ceili(span.z / BRICK))
	var bsize := BRICK * VOXEL
	var half_diag := bsize * sqrt(3.0) * 0.5
	var n1 := BRICK + 1
	# 1. Which bricks can hold the surface, and their samples.
	var bricks := {}
	for prim: Dictionary in prims:
		var plo := ((prim["lo"] as Vector3) - Vector3.ONE * pad) / VOXEL - g0
		var phi := ((prim["hi"] as Vector3) + Vector3.ONE * pad) / VOXEL - g0
		for bz in range(maxi(0, floori(plo.z / BRICK)), mini(nb.z, floori(phi.z / BRICK) + 1)):
			for by in range(maxi(0, floori(plo.y / BRICK)), mini(nb.y, floori(phi.y / BRICK) + 1)):
				for bx in range(maxi(0, floori(plo.x / BRICK)), mini(nb.x, floori(phi.x / BRICK) + 1)):
					bricks[Vector3i(bx, by, bz)] = true
	var samples := {}
	for bk: Vector3i in bricks:
		var base := (g0 + Vector3(bk) * BRICK) * VOXEL
		var centre := base + Vector3.ONE * bsize * 0.5
		var near: Array = []
		for prim: Dictionary in prims:
			var plo: Vector3 = prim["lo"]
			var phi: Vector3 = prim["hi"]
			var m := half_diag + pad
			if centre.x > plo.x - m and centre.y > plo.y - m and centre.z > plo.z - m and centre.x < phi.x + m and centre.y < phi.y + m and centre.z < phi.z + m:
				near.append(prim)
		if near.is_empty():
			continue
		# Wholly rock: no surface. (Air bricks stay: a floor may cross them.)
		if _plain(centre, near) > half_diag + NOISE_BOUND + 0.5:
			continue
		var vals := PackedFloat32Array()
		vals.resize(n1 * n1 * n1)
		for k in n1:
			for j in n1:
				for i in n1:
					vals[(k * n1 + j) * n1 + i] = _sdf(base + Vector3(i, j, k) * VOXEL, near)
		samples[bk] = vals
	# 2. A vertex in each cell the surface crosses.
	var verts := PackedVector3Array()
	var cell_vert := {}
	var corners: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 1, 0),
		Vector3i(0, 0, 1), Vector3i(1, 0, 1), Vector3i(0, 1, 1), Vector3i(1, 1, 1)]
	var edges: Array[Vector2i] = [Vector2i(0, 1), Vector2i(2, 3), Vector2i(4, 5), Vector2i(6, 7), Vector2i(0, 2), Vector2i(1, 3),
		Vector2i(4, 6), Vector2i(5, 7), Vector2i(0, 4), Vector2i(1, 5), Vector2i(2, 6), Vector2i(3, 7)]
	var cv := PackedFloat32Array()
	cv.resize(8)
	for bk: Vector3i in samples:
		var vals: PackedFloat32Array = samples[bk]
		for k in BRICK:
			for j in BRICK:
				for i in BRICK:
					var neg := 0
					for c in 8:
						var o := corners[c]
						cv[c] = vals[((k + o.z) * n1 + j + o.y) * n1 + i + o.x]
						if cv[c] < 0.0:
							neg += 1
					if neg == 0 or neg == 8:
						continue
					var sum := Vector3.ZERO
					var cnt := 0
					for e in edges:
						var va := cv[e.x]
						var vb := cv[e.y]
						if (va < 0.0) != (vb < 0.0):
							var t := va / (va - vb)
							sum += Vector3(corners[e.x]).lerp(Vector3(corners[e.y]), t)
							cnt += 1
					var gi := bk * BRICK + Vector3i(i, j, k)
					cell_vert[gi] = verts.size()
					verts.append((g0 + Vector3(gi) + sum / cnt) * VOXEL)
	# 3. A quad across each crossed grid edge, facing the air.
	var idx := PackedInt32Array()
	var axes: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, 0, 1)]
	for bk: Vector3i in samples:
		var vals: PackedFloat32Array = samples[bk]
		for k in BRICK:
			for j in BRICK:
				for i in BRICK:
					var v0 := vals[(k * n1 + j) * n1 + i]
					var gi := bk * BRICK + Vector3i(i, j, k)
					for ax in 3:
						var o := axes[ax]
						var v1 := vals[((k + o.z) * n1 + j + o.y) * n1 + i + o.x]
						if (v0 < 0.0) == (v1 < 0.0):
							continue
						# The four cells around this edge.
						var u := axes[(ax + 1) % 3]
						var w := axes[(ax + 2) % 3]
						var c0: Variant = cell_vert.get(gi - u - w)
						var c1: Variant = cell_vert.get(gi - w)
						var c2: Variant = cell_vert.get(gi)
						var c3: Variant = cell_vert.get(gi - u)
						if c0 == null or c1 == null or c2 == null or c3 == null:
							continue
						# Air at the far end: the quad faces +axis, else -axis.
						if v1 < 0.0:
							idx.append_array(PackedInt32Array([c0, c2, c1, c0, c3, c2]))
						else:
							idx.append_array(PackedInt32Array([c0, c1, c2, c0, c2, c3]))
	_build_arrays(verts, idx)

## Cuts the walls off at the ground around the mouth (clipping the triangles that
## cross it, so no ragged slabs stand above the ground), then normals, daylight
## and collision. Collision is cut lower, under the ground: the terrain carries you
## there, and any sliver of cave poking up would stop you like a wall.
func _build_arrays(verts: PackedVector3Array, idx: PackedInt32Array) -> void:
	var tris := _clip(verts, idx, 0.1)
	var col_tris := _clip(verts, idx, -0.15)
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for t in range(0, tris.size(), 3):
		var a := verts[tris[t]]
		var b := verts[tris[t + 1]]
		var c := verts[tris[t + 2]]
		var n := (c - a).cross(b - a)
		normals[tris[t]] += n
		normals[tris[t + 1]] += n
		normals[tris[t + 2]] += n
	var colors := PackedColorArray()
	colors.resize(verts.size())
	for vi in verts.size():
		normals[vi] = normals[vi].normalized()
		# How much daylight reaches here: full at the mouth, none a few dozen metres in.
		var open := 1.0 - smoothstep(4.0, 26.0, verts[vi].distance_to(mouth))
		colors[vi] = Color(open, 0.0, 0.0)
	_arrays.resize(Mesh.ARRAY_MAX)
	_arrays[Mesh.ARRAY_VERTEX] = verts
	_arrays[Mesh.ARRAY_NORMAL] = normals
	_arrays[Mesh.ARRAY_COLOR] = colors
	_arrays[Mesh.ARRAY_INDEX] = tris
	_faces.resize(col_tris.size())
	for t in col_tris.size():
		_faces[t] = verts[col_tris[t]]

## Triangles kept below `lift` metres over the ground near the mouth; crossing ones
## are cut at that height (new vertices appended to verts).
func _clip(verts: PackedVector3Array, idx: PackedInt32Array, lift: float) -> PackedInt32Array:
	var over := PackedFloat32Array()
	over.resize(verts.size())
	for vi in verts.size():
		var v := verts[vi]
		over[vi] = v.y - _ground(v) - lift if Vector2(v.x - mouth.x, v.z - mouth.z).length() < 30.0 else -1.0
	var tris := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var ids := [idx[t], idx[t + 1], idx[t + 2]]
		var n_over := 0
		for k in 3:
			if over[ids[k]] > 0.0:
				n_over += 1
		if n_over == 0:
			tris.append_array(PackedInt32Array(ids))
			continue
		if n_over == 3:
			continue
		var poly: Array[int] = []
		for k in 3:
			var ia: int = ids[k]
			var ib: int = ids[(k + 1) % 3]
			var da := over[ia]
			var db := over[ib]
			if da <= 0.0:
				poly.append(ia)
			if (da <= 0.0) != (db <= 0.0):
				verts.append(verts[ia].lerp(verts[ib], da / (da - db)))
				over.append(0.0)
				poly.append(verts.size() - 1)
		for k in range(1, poly.size() - 1):
			tris.append_array(PackedInt32Array([poly[0], poly[k], poly[k + 1]]))
	return tris

func triangle_count() -> int:
	return _faces.size() / 3

## Main thread: the mesh and its collision.
func instantiate() -> Node3D:
	var root := Node3D.new()
	root.name = "Cave"
	if _faces.is_empty():
		return root
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	mi.set_instance_shader_parameter("tex_origin", Vector3(fposmod(origin.x, 64.0), 0.0, fposmod(origin.z, 64.0)))
	root.add_child(mi)
	var body := StaticBody3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(_faces)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	root.add_child(body)
	return root
