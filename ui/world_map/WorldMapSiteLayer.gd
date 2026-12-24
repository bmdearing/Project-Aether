class_name WorldMapSiteLayer
extends Control
## Quest areas (WorldQuestSites) on the World Map: a brass marker with the name
## once visited, grey when cleared. While the map editor is on all of them show;
## Ctrl+Alt+click adds one of the picked kind or removes the one under the
## mouse (saved at once), Ctrl+Alt+wheel picks the kind.

const HIT_RADIUS := 16.0
const BRASS := Color("#d8a857")
const GREY := Color("#77727f")

var view: WorldMapView
var quest_sites: WorldQuestSites
var editing := false
var kind := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()

func _screen(s: Dictionary) -> Vector2:
	return view.screen_of(Vector2(s.x, s.z) / view.world.mpp)

func site_at(local: Vector2) -> Dictionary:
	for s in quest_sites.sites:
		var at := _screen(s)
		if at != Vector2.INF and at.distance_to(local) < HIT_RADIUS:
			return s
	return {}

func kind_name() -> String:
	return QuestSiteKinds.KINDS.keys()[kind]

## WorldMapView.input_hook: true when the editor used the event.
func handle_input(event: InputEvent) -> bool:
	var mb := event as InputEventMouseButton
	if not editing or quest_sites == null or mb == null or not mb.pressed or not mb.alt_pressed or not mb.ctrl_pressed:
		return false
	if mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		kind = posmod(kind + (1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), QuestSiteKinds.KINDS.size())
		return true
	if mb.button_index != MOUSE_BUTTON_LEFT:
		return false
	var hit := site_at(mb.position)
	if not hit.is_empty():
		quest_sites.sites.erase(hit)
	else:
		var px := view.pick(mb.position)
		if px == Vector2.INF or px.y < 0.0 or px.y >= view.world.height or view.painted_water(px):
			return true
		px.x = fposmod(px.x, view.world.width)
		WorldQuestSites.add_site(quest_sites.sites, kind_name(), px * view.world.mpp)
	var err := WorldQuestSites.save_sites(quest_sites.sites)
	if err != OK:
		push_warning("WorldMapSiteLayer: couldn't save %s (%s)" % [WorldQuestSites.PATH, error_string(err)])
	return true

func _draw() -> void:
	if view == null or quest_sites == null or view.world == null:
		return
	_draw_shrines()
	for s in quest_sites.sites:
		var id := str(s.id)
		if not editing and not WorldQuestSites.is_known(id):
			continue
		var at := _screen(s)
		if at == Vector2.INF or not Rect2(Vector2.ZERO, size).has_point(at):
			continue
		var c := GREY if WorldQuestSites.is_cleared(id) else BRASS
		for spec: Array in [[9.0, Color(0, 0, 0, 0.8)], [6.5, c]]:
			var r: float = spec[0]
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)]), spec[1])
		if editing or at.distance_to(get_local_mouse_position()) < HIT_RADIUS:
			AetherStyle.text_outlined(self, AetherStyle.serif(), at + Vector2(12, 5), WorldQuestSites.title(s) + "  ·  Level %d" % quest_sites.level_of(s) + _last_of(id), 15, c)

## Star shrines (WorldShrines) you have been to: a small star, in its constellation's
## colour once found.
func _draw_shrines() -> void:
	if quest_sites.host.shrines == null:
		return
	for s in quest_sites.host.shrines.sites:
		var id := str(s.id)
		if not editing and not WorldShrines.is_known(id):
			continue
		var at := _screen(s)
		if at == Vector2.INF or not Rect2(Vector2.ZERO, size).has_point(at):
			continue
		var found := editing or Constellations.is_found(id)
		var c: Color = Constellations.ALL[id].color if found else GREY.lightened(0.3)
		for spec: Array in [[12.0, Color(0, 0, 0, 0.8)], [9.0, c]]:
			var star := PackedVector2Array()
			for i in 8:
				star.append(at + Vector2.from_angle(TAU * i / 8.0) * float(spec[0]) * (1.0 if i % 2 == 0 else 0.36))
			draw_colored_polygon(star, spec[1])
		if editing or at.distance_to(get_local_mouse_position()) < HIT_RADIUS:
			var text := "Star Shrine"
			if found:
				text += "  ·  " + str(Constellations.ALL[id].name) + ("  ·  Attuned" if Constellations.attuned() == id else "")
			AetherStyle.text_outlined(self, AetherStyle.serif(), at + Vector2(14, 5), text, 15, c)

## " · 52 of 100 Abyssium left" for a place with one of the last materials.
func _last_of(id: String) -> String:
	var source := LastOf.at_site(id)
	return "" if source.is_empty() else " · %d of %d %s left" % [LastOf.left(source), int(source.amount), MaterialText.name_of(StringName(str(source.material)))]
