extends Control
class_name ProcessStage
## The drawn scene in a processing station's screen (ProcessView): idle
## until `play_ms` is set, then it animates the batch and floats the yield.
## TanneryRack, SmelterFurnace and RefineryStill extend it.

const HEIGHT := 240.0

var output_color := Color.WHITE
var output_text := ""
## msec of the last batch (0 = none).
var play_ms := 0

func _init() -> void:
	custom_minimum_size = Vector2(0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
	queue_redraw()

## Seconds since the last batch, or a large number when idle.
func age() -> float:
	return (Time.get_ticks_msec() - play_ms) * 0.001 if play_ms != 0 else 99.0

## The yield rising from `at`, from `start` seconds for `hold` seconds.
func rise_text(at: Vector2, start: float, hold: float) -> void:
	var t := age() - start
	if t < 0.0 or t > hold or output_text == "":
		return
	var fade := clampf((hold - t) / 0.6, 0.0, 1.0)
	var w := AetherStyle.title().get_string_size(output_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	AetherStyle.text_outlined(self, AetherStyle.title(), Vector2(at.x - w * 0.5, at.y - t * 18.0), output_text, 22, Color(AetherStyle.GOLD_BRIGHT, fade))
