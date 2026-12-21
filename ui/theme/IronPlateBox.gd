@tool
extends StyleBox
## The large-panel background: a blackened-steel plate with the Dispatch
## Terminal frame (stepped border, brass corner brackets, rivets; see
## TerminalStyle.frame_rid). With `parchment` the plate is aged paper with
## burnt edges instead (record screens: the Wiki), in the same frame.

## Plate colour; leave clear for TerminalStyle.STEEL.
@export var tint := Color(0, 0, 0, 0)
@export var parchment := false

func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var rs := RenderingServer
	var inner := rect.grow(-3.0)
	if inner.size.x <= 0.0 or inner.size.y <= 0.0:
		return
	if parchment:
		_tile(to_canvas_item, inner, AetherStyle.parchment_grain(), Color(AetherStyle.PARCHMENT, 1.0))
		_tile(to_canvas_item, inner, AetherStyle.pitting(), Color(0.3, 0.2, 0.1, 0.1))
		rs.canvas_item_add_texture_rect(to_canvas_item, inner, AetherStyle.parchment_burn().get_rid(), false)
	else:
		rs.canvas_item_add_rect(to_canvas_item, rect, tint if tint.a > 0.0 else TerminalStyle.STEEL)
		# A faint lighter band along the top edge, like light on rolled plate.
		rs.canvas_item_add_rect(to_canvas_item, Rect2(inner.position, Vector2(inner.size.x, minf(2.0, inner.size.y))), Color(1, 1, 1, 0.03))
	TerminalStyle.frame_rid(to_canvas_item, rect)

## Tiles via a zero-margin nine-patch: the nine-patch shader repeats its
## centre without needing texture repeat on the canvas item.
static func _tile(item: RID, rect: Rect2, tex: Texture2D, modulate: Color) -> void:
	RenderingServer.canvas_item_add_nine_patch(item, rect, Rect2(Vector2.ZERO, tex.get_size()), tex.get_rid(),
		Vector2.ZERO, Vector2.ZERO, RenderingServer.NINE_PATCH_TILE, RenderingServer.NINE_PATCH_TILE, true, modulate)
