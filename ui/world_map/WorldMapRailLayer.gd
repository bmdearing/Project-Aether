class_name WorldMapRailLayer
extends Control
## The aqueduct railway (WorldRailNet) on the World Map: each line as a brass
## track with a pip at every station, which gives its name under the mouse.

const HIT_RADIUS := 14.0
const BRASS := Color("#ffc861")
const DARK := Color(0.05, 0.04, 0.03, 0.85)
## Joints between two drawn points.
const STRIDE := 24
## Pixels between the sleepers.
const TIE := 9.0

var view: WorldMapView
var _paths: Array[PackedVector2Array] = []     ## map pixels
var _stations: Array[Dictionary] = []          ## {px, text}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()

func _collect() -> void:
	for line in WorldRailNet.get_net().lines:
		var pts := PackedVector2Array()
		for i in line.joints.size():
			if i % STRIDE == 0 or i == line.joints.size() - 1:
				pts.append(view.world.to_pixel(line.joints[i]))
		_paths.append(pts)
		for i in line.stations.size():
			_stations.append({"px": view.world.to_pixel(line.station_at(i)), "text": "%s Station  ·  %s" % [line.stations[i].name, line.name]})

func _draw() -> void:
	if view == null or view.world == null:
		return
	if _paths.is_empty():
		_collect()
	var frame := Rect2(Vector2.ZERO, size).grow(60.0)
	for path in _paths:
		var last := Vector2.INF
		var since := 0.0
		for px in path:
			var at := view.screen_of(px)
			if at != Vector2.INF and last != Vector2.INF and frame.has_point(at) and at.distance_to(last) < 400.0:
				draw_line(last, at, DARK, 5.0, true)
				draw_line(last, at, BRASS, 2.2, true)
				# Sleepers across the line tell it from a road.
				var way := last.direction_to(at)
				var run := last.distance_to(at)
				var t := TIE - since
				while t < run:
					var c := last + way * t
					draw_line(c - way.orthogonal() * 4.5, c + way.orthogonal() * 4.5, BRASS, 1.8, true)
					t += TIE
				since = fposmod(since + run, TIE)
			last = at
	var mouse := get_local_mouse_position()
	for s in _stations:
		var at := view.screen_of(s.px)
		if at == Vector2.INF or not frame.has_point(at):
			continue
		draw_circle(at, 6.5, DARK)
		draw_circle(at, 4.5, BRASS)
		draw_circle(at, 2.0, DARK)
		if at.distance_to(mouse) < HIT_RADIUS:
			AetherStyle.text_outlined(self, AetherStyle.serif(), at + Vector2(12, -8), s.text, 15, BRASS)
