@tool
extends StyleBox
## The large-panel background, drawn in layers so nothing stretches: grain
## and a faint tooled lattice tile at 1:1, a warm light falls from the top
## centre and darkens toward the edges, and the bevelled bronze frame goes on
## top. With `parchment` the plate is aged vellum with burnt edges instead
## (record screens: the Wiki). Textures are made once by AetherStyle.

## Grain colour; leave clear for the shared AetherStyle.IRON_GRAIN_TINT.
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
		_tile(to_canvas_item, inner, AetherStyle.iron_grain(), Color(tint if tint.a > 0.0 else AetherStyle.IRON_GRAIN_TINT, 0.97))
		_tile(to_canvas_item, inner, AetherStyle.pitting(), Color(0.55, 0.45, 0.35, 0.07))
		_tile(to_canvas_item, inner, AetherStyle.tooling(), Color.WHITE)
		rs.canvas_item_add_texture_rect(to_canvas_item, inner, AetherStyle.plate_light().get_rid(), false)
	var frame := AetherStyle.plate_frame()
	rs.canvas_item_add_nine_patch(to_canvas_item, rect, Rect2(Vector2.ZERO, frame.get_size()), frame.get_rid(),
		Vector2(12, 12), Vector2(12, 12), RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true)

## Tiles via a zero-margin nine-patch: the nine-patch shader repeats its
## centre without needing texture repeat on the canvas item.
static func _tile(item: RID, rect: Rect2, tex: Texture2D, modulate: Color) -> void:
	RenderingServer.canvas_item_add_nine_patch(item, rect, Rect2(Vector2.ZERO, tex.get_size()), tex.get_rid(),
		Vector2.ZERO, Vector2.ZERO, RenderingServer.NINE_PATCH_TILE, RenderingServer.NINE_PATCH_TILE, true, modulate)
