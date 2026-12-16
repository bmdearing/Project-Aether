class_name FactionTerritory
extends RefCounted
## Faction territory worked out from who owns the Connections nodes (never
## painted or stored). Each owned node spreads influence over a disc that
## fades to nothing at its edge; a land cell belongs to the faction with the
## most influence there. Every node always holds its own core (CORE_KM), so a
## node inside a stronger neighbour's reach shows as an enclave. Sea cells are
## left unowned.

## Map pixels per territory cell (256 m at 32 m per pixel).
const CELL := 8
const CORE_KM := 1.5
## Influence inside a core: beats any pile-up of other nodes' reach.
const CORE_WEIGHT := 1000.0

## Reach in km and strength of a node's influence. Settlements by size,
## then a bonus per level; an Outpost's level widens its raid coverage.
static func reach(n: Dictionary) -> Vector2:
	var lv := float(n.level)
	match n.type:
		"settlement":
			var base: Vector2 = {"capital": Vector2(15.0, 4.0), "city": Vector2(11.0, 3.0), "town": Vector2(7.0, 2.0),
				"camp": Vector2(2.5, 0.6)}.get(n.size, Vector2(4.0, 1.0))
			return base + Vector2(0.5, 0.25) * lv
		"outpost":
			return Vector2(3.0 + 0.6 * lv, 1.0)
		"holding":
			return Vector2(2.0 + 0.2 * lv, 0.6)
		_:
			return Vector2(2.0, 0.4)

## Index into WorldNodes.OWNERS per cell (0 = nobody), w * h bytes.
## `wet` is one byte per cell, 1 = water (or empty to ignore water).
static func compute(data: WorldNodes, w: int, h: int, mpp: float, wet: PackedByteArray) -> PackedByteArray:
	var factions := WorldNodes.OWNERS.size()
	var sums: Array[PackedFloat32Array] = []
	for f in factions:
		var a := PackedFloat32Array()
		if f > 0:
			a.resize(w * h)
		sums.append(a)
	var used := PackedByteArray()
	used.resize(factions)
	var km_cells := 1000.0 / mpp / CELL
	for n in data.nodes:
		var f := WorldNodes.OWNERS.find(str(n.owner))
		if f <= 0:
			continue
		used[f] = 1
		var rw := reach(n)
		var r := maxf(rw.x, CORE_KM) * km_cells
		var r2 := r * r
		var core2 := CORE_KM * km_cells * CORE_KM * km_cells
		var sum := sums[f]
		var cx := float(n.x) / mpp / CELL
		var cy := float(n.z) / mpp / CELL
		for y in range(maxi(0, floori(cy - r)), mini(h - 1, ceili(cy + r)) + 1):
			var dy := y + 0.5 - cy
			if dy * dy > r2:
				continue
			var half := sqrt(r2 - dy * dy)
			var row := y * w
			for x in range(floori(cx - half), ceili(cx + half) + 1):
				var dx := x + 0.5 - cx
				var d2 := dx * dx + dy * dy
				if d2 > r2:
					continue
				var c := row + posmod(x, w)
				sum[c] += rw.y * (1.0 - sqrt(d2) / r) + (CORE_WEIGHT * (1.0 - d2 / core2) if d2 < core2 else 0.0)
		sums[f] = sum
	var out := PackedByteArray()
	out.resize(w * h)
	var check_wet := wet.size() == w * h
	for c in w * h:
		if check_wet and wet[c] == 1:
			continue
		var best := 0
		var best_v := 0.0
		for f in range(1, factions):
			if used[f] == 1 and sums[f][c] > best_v:
				best_v = sums[f][c]
				best = f
		out[c] = best
	return out

## Cells held by each faction, by OWNERS index.
static func counts(cells: PackedByteArray) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(WorldNodes.OWNERS.size())
	for c in cells:
		out[c] += 1
	return out

## 256 x 1 colours by OWNERS index, for the map shader.
static func palette_image() -> Image:
	var img := Image.create(256, 1, false, Image.FORMAT_RGBA8)
	for i in WorldNodes.OWNERS.size():
		img.set_pixel(i, 0, WorldNodes.OWNER_COLORS.get(WorldNodes.OWNERS[i], Color(0, 0, 0, 0)))
	return img

## A string that changes whenever anything territory depends on changes.
static func signature(data: WorldNodes) -> String:
	var parts := PackedStringArray()
	for n in data.nodes:
		if str(n.owner) != "":
			parts.append("%s|%s|%s|%s|%d|%d|%d" % [n.owner, n.type, n.size, n.id, n.level, int(n.x), int(n.z)])
	return ",".join(parts)
