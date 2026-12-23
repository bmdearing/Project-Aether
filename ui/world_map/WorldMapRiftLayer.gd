class_name WorldMapRiftLayer
extends Control
## Aether Rifts (WorldRifts) on the World Map: "?" until one has opened, a
## violet tear after, grey once closed. While the map editor is on, Alt+click
## adds a rift or removes the one under the mouse, saved at once.

const HIT_RADIUS := 16.0
const SIZE := 13.0
const VIOLET := Color("#b79bff")
const GREY := Color("#77727f")
const TEAR: Array[Vector2] = [Vector2(0.05, -1.0), Vector2(0.3, -0.4), Vector2(0.18, -0.25), Vector2(0.45, 0.1), Vector2(0.2, 0.3), Vector2(0.0, 0.95), Vector2(-0.22, 0.4), Vector2(-0.12, 0.2), Vector2(-0.42, -0.1), Vector2(-0.18, -0.35)]

var view: WorldMapView
var rifts: WorldRifts
var editing := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()

func _screen(s: Dictionary) -> Vector2:
	return view.screen_of(Vector2(s.x, s.z) / view.world.mpp)

func site_at(local: Vector2) -> Dictionary:
	for s in rifts.sites:
		var at := _screen(s)
		if at != Vector2.INF and at.distance_to(local) < HIT_RADIUS:
			return s
	return {}

## WorldMapView.input_hook: true when the editor used the event.
func handle_input(event: InputEvent) -> bool:
	var mb := event as InputEventMouseButton
	if not editing or rifts == null or mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT or not mb.alt_pressed:
		return false
	var hit := site_at(mb.position)
	if not hit.is_empty():
		rifts.sites.erase(hit)
	else:
		var px := view.pick(mb.position)
		if px == Vector2.INF or px.y < 0.0 or px.y >= view.world.height or view.painted_water(px):
			return true
		px.x = fposmod(px.x, view.world.width)
		WorldRifts.add_site(rifts.sites, px * view.world.mpp)
	var err := WorldRifts.save_sites(rifts.sites)
	if err != OK:
		push_warning("WorldMapRiftLayer: couldn't save %s (%s)" % [WorldRifts.PATH, error_string(err)])
	return true

func _draw() -> void:
	if view == null or rifts == null or view.world == null:
		return
	for s in rifts.sites:
		var at := _screen(s)
		if at == Vector2.INF or not Rect2(Vector2.ZERO, size).has_point(at):
			continue
		if not editing and WorldRifts.is_unknown(str(s.id)):
			AetherStyle.text_outlined(self, AetherStyle.serif(), at + Vector2(-5, 8), "?", 24, VIOLET)
			continue
		_tear(at, SIZE + 3.0, Color(0, 0, 0, 0.8))
		_tear(at, SIZE, GREY if WorldRifts.is_closed(str(s.id)) else VIOLET)

func _tear(at: Vector2, g: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for p in TEAR:
		pts.append(at + Vector2(p.x * 1.4, p.y) * g)
	draw_colored_polygon(pts, c)
