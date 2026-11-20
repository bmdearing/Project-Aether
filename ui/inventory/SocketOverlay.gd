extends Control
class_name SocketOverlay
## Drawn over an item's art: its sockets in a row along the top edge (wrapping
## to more rows when they don't fit), shown while the parent is hovered or
## always with the Always Show Item Sockets setting, and never with Hide Item
## Sockets. A filled socket shows its jewel's rarity.

const SOCKET_BG := Color(0.02, 0.02, 0.04, 0.85)
const MAX_STEP := 34.0
const RADIUS := Vector2(6.0, 12.5)
const TOP_MARGIN := 3.0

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

func _draw() -> void:
	if item == null:
		return
	var count := item.sockets
	# As many per row as fit at full size, the rows centred across the top.
	var step := minf(MAX_STEP, size.x / maxf(count, 1))
	var cols := clampi(floori(size.x / maxf(step, 1.0)), 1, count)
	if step < RADIUS.y * 2.4 and count > 1:
		cols = clampi(ceili(count / 2.0), 1, count)
		step = minf(MAX_STEP, size.x / cols)
	var radius := clampf(step * 0.4, RADIUS.x, RADIUS.y)
	var jewels := item.get_socketed_jewels()
	for i in count:
		var row := floori(float(i) / cols)
		var in_row := mini(cols, count - row * cols)
		var col := i % cols
		if row % 2 == 1:
			col = in_row - 1 - col  # snake order, like linked sockets
		var left := size.x / 2.0 - (in_row - 1) * step / 2.0
		var centre := Vector2(left + col * step, TOP_MARGIN + radius + 1.5 + row * step)
		draw_circle(centre, radius + 1.5, SOCKET_BG)
		draw_arc(centre, radius, 0.0, TAU, 28, AetherStyle.GOLD, 2.0, true)
		if i < jewels.size():
			var colour: Color = Constants.ITEM_RARITY_COLOR.get(jewels[i].rarity, Color.WHITE)
			AetherStyle.diamond(self, centre, radius * 0.75, colour.darkened(0.25), colour.lightened(0.3))
