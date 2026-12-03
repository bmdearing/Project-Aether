extends Control
class_name SocketOverlay
## Sockets drawn on the item itself, Diablo II style: recessed holes laid out
## over the item's body (a column on narrow items; on wide ones 2x2, 2-1-2,
## 2x3), all the same size, and whatever is set in one shows in its own
## colour (Item.socket_color()). Shown always with Always Show Item Sockets
## (the default), else while the parent is hovered; never with Hide Item Sockets.

const HOLE := Color(0.03, 0.025, 0.03, 0.88)
const RIM := Color(0.42, 0.33, 0.2)
const RIM_LIGHT := Color(0.78, 0.64, 0.4, 0.9)
const RIM_SHADOW := Color(0.0, 0.0, 0.0, 0.75)
## Every socket is this size whatever the item's footprint; it only shrinks
## when the item is too small to hold its sockets at this size.
const RADIUS := 10.0
const MIN_RADIUS := 6.0
## Centre-to-centre distance between neighbouring holes, in radii.
const SPACING := 2.6

var item: Item:
	set(value):
		item = value
		_update()
var _hovered: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var host := get_parent() as Control
	if host:
		host.mouse_entered.connect(func():
			_hovered = true
			_update())
		host.mouse_exited.connect(func():
			_hovered = false
			_update())
	EventBus.settings_changed.connect(_update)
	_update()

func _update() -> void:
	visible = item != null and item.sockets > 0 and not GameState.hide_sockets and (_hovered or GameState.always_show_sockets)
	queue_redraw()

## Socket centres in grid units: [columns, rows, Array[Vector2] of cells].
static func layout(count: int, wide: bool) -> Array:
	if not wide or count <= 3:
		var column: Array[Vector2] = []
		for i in count:
			column.append(Vector2(0, i))
		return [1, maxi(count, 1), column]
	match count:
		4:
			return [2, 2, [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]]
		5:
			return [2, 3, [Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1), Vector2(0, 2), Vector2(1, 2)]]
	var cells: Array[Vector2] = []
	for i in count:
		cells.append(Vector2(i % 2, floori(i / 2.0)))
	return [2, ceili(count / 2.0), cells]

func _draw() -> void:
	if item == null:
		return
	var count := item.sockets
	var plan := layout(count, GridInventory.footprint_of(item).x >= 2)
	var cols: int = plan[0]
	var rows: int = plan[1]
	var cell := Vector2(size.x / cols, size.y / rows)
	var radius := clampf(minf(cell.x, cell.y) / SPACING, MIN_RADIUS, RADIUS)
	var step := Vector2.ONE * radius * SPACING
	var origin := size / 2.0 - Vector2(cols - 1, rows - 1) * step / 2.0
	var jewels := item.get_socketed_jewels()
	var cells: Array = plan[2]
	for i in count:
		var centre: Vector2 = origin + (cells[i] as Vector2) * step
		_hole(centre, radius)
		if i < jewels.size():
			_gem(centre, radius * 0.78, jewels[i].socket_color())

## A recessed hole: bronze rim, shadow on the upper-left inner edge, light
## catching the lower-right one.
func _hole(centre: Vector2, r: float) -> void:
	draw_circle(centre, r + 2.5, RIM_SHADOW)
	draw_circle(centre, r + 1.5, RIM)
	draw_circle(centre, r, HOLE)
	var w := maxf(1.5, r * 0.16)
	draw_arc(centre, r - w * 0.5, PI * 0.75, PI * 1.75, 20, RIM_SHADOW, w, true)
	draw_arc(centre, r + 0.8, -PI * 0.25, PI * 0.75, 20, RIM_LIGHT, 1.4, true)

## A round cut gem: dark body, brighter crown up-left, a glint.
func _gem(centre: Vector2, r: float, colour: Color) -> void:
	draw_circle(centre, r, colour.darkened(0.45))
	var facets := PackedVector2Array()
	for k in 8:
		facets.append(centre + Vector2.from_angle(TAU * k / 8.0 + PI / 8.0) * r * 0.78)
	draw_colored_polygon(facets, colour)
	draw_circle(centre + Vector2(-0.22, -0.22) * r, r * 0.38, colour.lightened(0.35))
	draw_circle(centre + Vector2(-0.32, -0.36) * r, maxf(r * 0.13, 1.2), Color(1, 1, 1, 0.85))
	draw_arc(centre, r, 0.0, TAU, 24, colour.darkened(0.65), 1.2, true)
