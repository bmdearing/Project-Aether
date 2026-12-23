class_name WorldMapRegionLayer
extends Control
## The World Map editor's Regions mode (Dev mode): tints the terrain by
## painted region (WorldRegions), writes region names at their middles and
## paints with the mouse through WorldMapView.input_hook:
##   left-drag paints the brush region, Shift+left-drag erases,
##   Ctrl+click fills the joined land (or water) of one region,
##   Alt+click picks the region under the cursor as the brush.
## Wheel zoom, right-drag turn and WASD pan still move the map.
## The Factions view (`factions`) instead tints faction territory worked out
## from node owners (FactionTerritory), redone whenever the nodes change.
## Outside the editor too, `levels` tints regions by Area Level and writes it
## under their names.

signal data_changed
signal brush_changed
signal territory_changed

const TINT := 0.45
## How visible the nodes stay behind Area Levels.
const NODE_FADE := 0.4
const MIN_KM := 0.5
const MAX_KM := 20.0

var view: WorldMapView
var data: WorldRegions
var active := false
## Region index the brush paints (0 erases).
var brush := 0
var brush_km := 4.0
## Show faction territory instead of regions (no painting).
var factions := false
## Show Area Levels (the map's "Area levels" button). Painting and the
## Factions view come before it.
var levels := false
## Read for the Factions view.
var nodes: WorldNodes
var node_layer: WorldMapNodeLayer
## Faction territory cells held, by WorldNodes.OWNERS index.
var faction_counts := PackedInt32Array()

var _mask_tex: ImageTexture
var _pal_tex: ImageTexture
var _centres := {}
var _stroke := false
var _stroke_index := 0
## Surface the stroke paints: 0 land, 1 water (where it started), -1 any (erasing).
var _stroke_surface := -1
var _wet := PackedByteArray()
var _last_px := Vector2.INF
var _fac_tex: ImageTexture
var _fac_pal: ImageTexture
var _fac_sig := "-"
var _fac_wait := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if is_visible_in_tree() and (active or levels):
		queue_redraw()
	# Levels read over the nodes, which fade back.
	var on_top := levels and not active and not factions
	z_index = 1 if on_top else 0
	if node_layer != null:
		node_layer.modulate.a = NODE_FADE if on_top and not node_layer.editing else 1.0
	if is_visible_in_tree() and factions and nodes != null:
		_fac_wait -= delta
		# Not mid-drag: a node being moved updates the territory when dropped.
		if _fac_wait <= 0.0 and (node_layer == null or not node_layer.dragging()):
			_fac_wait = 0.25
			var sig := FactionTerritory.signature(nodes)
			if sig != _fac_sig:
				_fac_sig = sig
				_upload_factions()

## Shows or hides faction territory.
func set_factions(on: bool) -> void:
	factions = on
	_fac_sig = "-"
	_fac_wait = 0.0
	sync()

## Shows or hides Area Levels.
func set_levels(on: bool) -> void:
	levels = on
	sync(true)
	queue_redraw()

## Works out the territory now and puts it on the map.
func _upload_factions() -> void:
	var fw := ceili(view.world.width / float(FactionTerritory.CELL))
	var fh := ceili(view.world.height / float(FactionTerritory.CELL))
	var cells := FactionTerritory.compute(nodes, fw, fh, view.world.mpp, view.wet_cells(FactionTerritory.CELL, fw, fh))
	faction_counts = FactionTerritory.counts(cells)
	var img := Image.create_from_data(fw, fh, false, Image.FORMAT_R8, cells)
	if _fac_tex == null:
		_fac_tex = ImageTexture.create_from_image(img)
		_fac_pal = ImageTexture.create_from_image(FactionTerritory.palette_image())
	else:
		_fac_tex.update(img)
	if factions:
		view.set_regions(_fac_tex, _fac_pal, TINT)
	territory_changed.emit()

## Shows or hides the tint and the painting tools.
func set_active(on: bool) -> void:
	active = on
	if on and view != null and data != null:
		view.wet_cells(WorldRegions.CELL, data.w, data.h)  # built now, not on the first stroke
	sync(true)
	queue_redraw()

## Uploads the mask and palette to the map; `centres` also re-finds where to
## write each region's name.
func sync(centres := false) -> void:
	if view == null or data == null:
		return
	if factions:
		if _fac_tex != null:
			view.set_regions(_fac_tex, _fac_pal, TINT)
		return
	var img := data.image()
	if _mask_tex == null or _mask_tex.get_width() != img.get_width():
		_mask_tex = ImageTexture.create_from_image(img)
	else:
		_mask_tex.update(img)
	var show_levels := levels and not active
	var pal := data.level_palette_image() if show_levels else data.palette_image()
	if _pal_tex == null:
		_pal_tex = ImageTexture.create_from_image(pal)
	else:
		_pal_tex.update(pal)
	view.set_regions(_mask_tex, _pal_tex, TINT if active or show_levels else 0.0)
	if centres:
		_centres = data.centres()

func brush_radius_px() -> float:
	return brush_km * 1000.0 / view.world.mpp

# --- Drawing ---------------------------------------------------------------

func _draw() -> void:
	if not (active or (levels and not factions)) or view == null or view.camera == null or data == null:
		return
	var serif := AetherStyle.serif()
	if not active:
		_draw_levels(serif)
		return
	for index in _centres:
		var r := data.by_index(index)
		if r.is_empty():
			continue
		var at := view.screen_of(_centres[index])
		if at == Vector2.INF or not Rect2(Vector2.ZERO, size).has_point(at):
			continue
		var label: String = r.name if r.name != "" else r.id
		var wpx := AetherStyle.text_width(serif, label, 20)
		AetherStyle.text_outlined(self, serif, at - Vector2(wpx * 0.5, 0.0), label, 20, (r.color as Color).lightened(0.55))
		if data.kind == "region":
			var lv := "Level %d" % WorldRegions.level_of(r)
			AetherStyle.text_outlined(self, serif, at + Vector2(-AetherStyle.text_width(serif, lv, 24) * 0.5, 26.0), lv, 24, WorldRegions.level_color(WorldRegions.level_of(r)).lightened(0.45))
	var mouse := get_local_mouse_position()
	if not Rect2(Vector2.ZERO, size).has_point(mouse):
		return
	var px := view.pick(mouse)
	if px == Vector2.INF:
		return
	var rad := brush_radius_px()
	var pts := PackedVector2Array()
	for i in 41:
		var a := TAU * i / 40.0
		var s := view.screen_of(px + Vector2(cos(a), sin(a)) * rad)
		if s == Vector2.INF:
			return
		pts.append(s)
	var c := Color(1, 1, 1, 0.9)
	if brush > 0 and not Input.is_key_pressed(KEY_SHIFT):
		c = (data.by_index(brush).get("color", Color.WHITE) as Color).lightened(0.4)
	draw_polyline(pts, Color(0, 0, 0, 0.6), 4.0, true)
	draw_polyline(pts, c, 2.0, true)

## Each region's name and Area Level on a dark plate, moved down off any
## plate already there.
func _draw_levels(font: Font) -> void:
	var taken: Array[Rect2] = []
	for index in _centres:
		var r := data.by_index(index)
		if r.is_empty():
			continue
		var at := view.screen_of(_centres[index])
		if at == Vector2.INF or not Rect2(Vector2.ZERO, size).has_point(at):
			continue
		var title: String = r.name if r.name != "" else r.id
		var level := WorldRegions.level_of(r)
		var lv := "Level %d" % level
		var name_w := AetherStyle.text_width(font, title, 17)
		var lv_w := AetherStyle.text_width(font, lv, 22)
		var plate := Rect2(at - Vector2(maxf(name_w, lv_w) * 0.5 + 9.0, 25.0), Vector2(maxf(name_w, lv_w) + 18.0, 51.0))
		plate.position.x = clampf(plate.position.x, 0.0, maxf(size.x - plate.size.x, 0.0))
		var moved := true
		while moved:
			moved = false
			for other in taken:
				if plate.intersects(other):
					plate.position.y = other.end.y + 3.0
					moved = true
		taken.append(plate)
		var c := WorldRegions.level_color(level)
		draw_rect(plate, Color(0.05, 0.045, 0.04, 0.82))
		draw_rect(plate, c, false, 1.5)
		var mid := plate.get_center().x
		AetherStyle.text_outlined(self, font, Vector2(mid - name_w * 0.5, plate.position.y + 19.0), title, 17, AetherStyle.TEXT)
		AetherStyle.text_outlined(self, font, Vector2(mid - lv_w * 0.5, plate.position.y + 43.0), lv, 22, c.lightened(0.35))

# --- Painting --------------------------------------------------------------

## WorldMapView.input_hook while this mode is on: true when it used the event.
func handle_input(event: InputEvent) -> bool:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		get_viewport().gui_release_focus()
	if not active or data == null:
		return false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return false
		if not mb.pressed:
			if _stroke:
				_stroke = false
				sync(true)
				data_changed.emit()
			return true
		var px := _pick(mb.position)
		if px == Vector2.INF:
			return true
		if mb.alt_pressed:
			brush = data.index_at(px)
			brush_changed.emit()
			return true
		if mb.ctrl_pressed:
			if brush == 0 and data.index_at(px) == 0:
				return true
			data.checkpoint()
			data.fill(px, 0 if mb.shift_pressed else brush, view.wet_cells(WorldRegions.CELL, data.w, data.h))
			sync(true)
			data_changed.emit()
			return true
		data.checkpoint()
		_stroke = true
		_stroke_index = 0 if mb.shift_pressed else brush
		_wet = view.wet_cells(WorldRegions.CELL, data.w, data.h)
		_stroke_surface = -1 if _stroke_index == 0 else int(_wet[_cell_of(px)])
		_last_px = px
		if data.paint(px, brush_radius_px(), _stroke_index, _wet, _stroke_surface):
			sync()
		return true
	if event is InputEventMouseMotion and _stroke:
		var px := _pick((event as InputEventMouseMotion).position)
		if px == Vector2.INF:
			return true
		# Dabs along the move, a third of the brush apart, the short way across the seam.
		var wpx := float(view.world.width)
		var from := _last_px
		from.x += roundf((px.x - from.x) / wpx) * wpx
		var step := maxf(brush_radius_px() / 3.0, 1.0)
		var n := maxi(1, ceili(from.distance_to(px) / step))
		var changed := false
		for i in range(1, n + 1):
			if data.paint(from.lerp(px, float(i) / n), brush_radius_px(), _stroke_index, _wet, _stroke_surface):
				changed = true
		_last_px = px
		if changed:
			sync()
		return true
	return false

func _cell_of(px: Vector2) -> int:
	var x := posmod(floori(px.x / WorldRegions.CELL), data.w)
	var y := clampi(floori(px.y / WorldRegions.CELL), 0, data.h - 1)
	return y * data.w + x

func _pick(local: Vector2) -> Vector2:
	var px := view.pick(local)
	if px == Vector2.INF or px.y < 0.0 or px.y >= view.world.height:
		return Vector2.INF
	px.x = fposmod(px.x, view.world.width)
	return px
