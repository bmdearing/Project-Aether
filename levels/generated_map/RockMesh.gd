extends RefCounted
class_name RockMesh
## Faceted rock meshes for heaps, ridges and boulders. Each is a sphere
## carved by random planes (flat faces and hard edges), roughened by noise
## and flat-shaded, in one of ten types. Meshes fill a unit sphere at most,
## so a caller scales them like the ellipsoid they replace and its collider
## still fits. Built once per type and variant, then shared.

enum Type { BOULDER, BLOCK, SLAB, SPIRE, SHARD, CRAGGY, LEDGE, WEATHERED, WEDGE, STACK }
const TYPE_COUNT := 10
const VARIANTS := 3
const RINGS := 12
const SEGMENTS := 20

## planes: carving planes; cut: their distance range from the centre (lower
## = deeper cuts); noise/freq: surface roughness; aspect: per-axis squash;
## size: visual scale within the collider (variety between rocks of one call).
const TYPES := {
	Type.BOULDER: {"planes": 9, "cut": Vector2(0.68, 0.91), "noise": 0.13, "freq": 1.6, "aspect": Vector3(1.0, 1.0, 1.0), "size": Vector2(0.9, 1.0)},
	Type.BLOCK: {"planes": 7, "cut": Vector2(0.56, 0.78), "noise": 0.07, "freq": 2.2, "aspect": Vector3(1.0, 1.0, 0.95), "size": Vector2(0.95, 1.0)},
	Type.SLAB: {"planes": 10, "cut": Vector2(0.66, 0.89), "noise": 0.09, "freq": 2.0, "aspect": Vector3(1.0, 0.8, 1.0), "size": Vector2(0.9, 1.0), "top": 0.6},
	Type.SPIRE: {"planes": 12, "cut": Vector2(0.48, 0.74), "noise": 0.14, "freq": 2.4, "aspect": Vector3(0.85, 1.0, 0.85), "size": Vector2(0.85, 1.0), "sides": true},
	Type.SHARD: {"planes": 8, "cut": Vector2(0.50, 0.89), "noise": 0.11, "freq": 2.0, "aspect": Vector3(0.9, 1.0, 0.85), "size": Vector2(0.85, 1.0), "lean": 0.28},
	Type.CRAGGY: {"planes": 14, "cut": Vector2(0.66, 0.94), "noise": 0.27, "freq": 3.2, "aspect": Vector3(1.0, 1.0, 1.0), "size": Vector2(0.9, 1.0)},
	Type.LEDGE: {"planes": 9, "cut": Vector2(0.63, 0.89), "noise": 0.11, "freq": 2.2, "aspect": Vector3(1.0, 0.85, 1.0), "size": Vector2(0.9, 1.0), "top": 0.55, "shelf": 0.15},
	Type.WEATHERED: {"planes": 18, "cut": Vector2(0.76, 0.93), "noise": 0.09, "freq": 1.4, "aspect": Vector3(1.0, 0.95, 1.0), "size": Vector2(0.92, 1.0)},
	Type.WEDGE: {"planes": 7, "cut": Vector2(0.60, 0.89), "noise": 0.09, "freq": 2.0, "aspect": Vector3(1.0, 1.0, 0.9), "size": Vector2(0.9, 1.0), "slope": 0.35},
	Type.STACK: {"planes": 11, "cut": Vector2(0.63, 0.89), "noise": 0.13, "freq": 2.6, "aspect": Vector3(1.0, 1.0, 1.0), "size": Vector2(0.9, 1.0), "shelf": 0.28},
}

static var _cache := {}  # key -> [mesh, hull points]

## A random rock: its mesh and the visual scale to give it. A low, wide
## footprint (height / width under 0.35) skips the flat-topped types, which
## would read as one huge slab.
static func pick(flatness: float = 1.0) -> Array:
	var type := randi() % TYPE_COUNT
	while flatness < 0.35 and (type == Type.SLAB or type == Type.LEDGE):
		type = randi() % TYPE_COUNT
	var variant := randi() % VARIANTS
	var data: Dictionary = TYPES[type]
	var size: Vector2 = data["size"]
	return [mesh(type, variant), randf_range(size.x, size.y), hull(type, variant)]

static func mesh(type: int, variant: int) -> ArrayMesh:
	return _built(type, variant)[0]

## A coarse point set (every other ring and segment) of the same rock, in the
## same unit space, for a convex-hull collider that follows its shape while
## staying cheap to collide with.
static func hull(type: int, variant: int) -> PackedVector3Array:
	return _built(type, variant)[1]

static func _built(type: int, variant: int) -> Array:
	var key := type * 100 + variant
	if not _cache.has(key):
		_cache[key] = _build(type, 7919 * (type + 1) + 131 * variant)
	return _cache[key]

static func _build(type: int, rock_seed: int) -> Array:
	var data: Dictionary = TYPES[type]
	var rng := RandomNumberGenerator.new()
	rng.seed = rock_seed
	var noise := FastNoiseLite.new()
	noise.seed = rock_seed
	noise.fractal_octaves = 3
	noise.frequency = float(data["freq"]) * 0.5
	var cut: Vector2 = data["cut"]
	var planes: Array[Vector4] = []
	for i in int(data["planes"]):
		var n := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 1.0), rng.randf_range(-1, 1))
		if data.get("sides", false):
			n.y *= 0.3  # side cuts narrow a spire without capping it
		planes.append(_plane(n, rng.randf_range(cut.x, cut.y)))
	# Chips: shallow cuts that break up the silhouette and the crown.
	for i in 6:
		planes.append(_plane(Vector3(rng.randf_range(-1, 1), rng.randf_range(0.2, 1.0), rng.randf_range(-1, 1)), rng.randf_range(0.6, 0.8)))
	if data.has("top"):
		planes.append(_plane(Vector3(rng.randf_range(-0.15, 0.15), 1.0, rng.randf_range(-0.15, 0.15)), float(data["top"]) + rng.randf_range(0.0, 0.15)))
	if data.has("slope"):
		planes.append(_plane(Vector3(0.75, 1.0, rng.randf_range(-0.2, 0.2)), float(data["slope"]) + 0.3))
	var aspect: Vector3 = data["aspect"]
	var amp := float(data["noise"])
	var shelf := float(data.get("shelf", 0.0))
	var lean := float(data.get("lean", 0.0))

	var grid: Array[PackedVector3Array] = []
	for ring in RINGS + 1:
		var row := PackedVector3Array()
		var phi := PI * float(ring) / RINGS
		for s in SEGMENTS:
			var theta := TAU * float(s) / SEGMENTS
			var d := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
			var r := 1.0
			for p in planes:
				var facing := d.dot(Vector3(p.x, p.y, p.z))
				if facing > 0.05:
					r = minf(r, p.w / facing)
			r *= 1.0 + noise.get_noise_3dv(d * 2.0) * amp * 2.0
			if shelf > 0.0 and d.y > 0.25:
				r *= 1.0 - shelf * smoothstep(0.25, 0.45, d.y)
			var v := d * clampf(r, 0.25, 1.0) * aspect
			v.x += v.y * lean
			v.y = maxf(v.y, -0.75)  # buried base, kept shallow
			row.append(v)
		grid.append(row)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)  # flat faces
	for ring in RINGS:
		for s in SEGMENTS:
			var s2 := (s + 1) % SEGMENTS
			var a := grid[ring][s]
			var b := grid[ring][s2]
			var c := grid[ring + 1][s]
			var e := grid[ring + 1][s2]
			if ring > 0:
				st.add_vertex(a)  # clockwise from outside (Godot front faces)
				st.add_vertex(c)
				st.add_vertex(b)
			if ring < RINGS - 1:
				st.add_vertex(b)
				st.add_vertex(c)
				st.add_vertex(e)
	st.generate_normals()
	var points := PackedVector3Array()
	for ring in range(0, RINGS + 1, 2):
		for s in range(0, SEGMENTS, 2):
			points.append(grid[ring][s])
			if ring == 0 or ring == RINGS:
				break  # a pole is one point
	return [st.commit(), points]

static func _plane(n: Vector3, offset: float) -> Vector4:
	var u := n.normalized()
	return Vector4(u.x, u.y, u.z, offset)
