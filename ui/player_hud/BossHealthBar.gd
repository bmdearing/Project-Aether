extends Control
class_name BossHealthBar
## Fixed top-centre health bar for bosses and lone Ascendants, in three
## clearly different dresses (set_style()):
## - ASCENDANT: narrow, ember-orange corner brackets, "ASCENDANT" tag, the
##   affixes under the bar.
## - FIGMENT: a Figment's boss. Gold corner brackets, diamond end caps and a
##   centre crest, "FIGMENT BOSS" tag.
## - PINNACLE: the widest and tallest. A full double gold frame with curled
##   corner flourishes, blade wings off both ends, pulsing gems, a light that
##   runs along the frame, a slow sheen across the fill, and a "PINNACLE" tag
##   between ornamental rules.
## All three write Life and percent inside the bar and the level in gold
## above its right end (as the mob plates, EnemyHealthBar). The fill is a
## shader; lost Life shows as white chunks (ChunkLayer).

enum Style { ASCENDANT, FIGMENT, PINNACLE }

## Per style: bar width and height, name size, tag text, accent colour.
const STYLES := {
	Style.ASCENDANT: {"width": 440.0, "height": 14.0, "name_size": 19, "tag": "ASCENDANT", "accent": Color(1.0, 0.58, 0.25)},
	Style.FIGMENT: {"width": 540.0, "height": 18.0, "name_size": 22, "tag": "FIGMENT BOSS", "accent": Color(0.86, 0.71, 0.42)},
	Style.PINNACLE: {"width": 680.0, "height": 22.0, "name_size": 28, "tag": "PINNACLE", "accent": Color(1.0, 0.86, 0.55)},
}
const TAG_HEIGHT := 15.0
const TOP := 46.0  # under the Compass
const WARD_HEIGHT := 3.0
const LIFE_TEXT_SIZE := 14
const LEVEL_TEXT_SIZE := 15
## Seconds without damage before the running total clears.
const DAMAGE_HOLD := 4.0

const SHADER_CODE := """
shader_type canvas_item;

uniform float fill_fraction : hint_range(0.0, 1.0) = 1.0;
uniform float grey : hint_range(0.0, 1.0) = 0.0;
uniform vec3 fill_col = vec3(0.55, 0.06, 0.05);
uniform float sheen = 0.0;

void fragment() {
	vec2 uv = UV;
	vec3 bg = vec3(0.03, 0.012, 0.012);
	float pulse = 0.5 + 0.5 * sin(TIME * 2.2);
	float edge_glow = smoothstep(fill_fraction - 0.015, fill_fraction, uv.x)
		- smoothstep(fill_fraction, fill_fraction + 0.02, uv.x);
	vec3 col = bg;
	if (uv.x < fill_fraction) {
		float shade = mix(1.2, 0.78, uv.y);
		col = fill_col * shade;
		col += vec3(0.45, 0.08, 0.03) * edge_glow * (0.6 + 0.5 * pulse);
		// Pinnacle: a slow diagonal band of light drifts across the fill.
		float band = fract(uv.x * 0.6 - uv.y * 0.15 - TIME * 0.12);
		col += vec3(1.0, 0.55, 0.35) * sheen * smoothstep(0.0, 0.06, band) * smoothstep(0.14, 0.06, band) * 0.35;
	}
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, vec3(lum * 1.6), grey);
	COLOR = vec4(col, uv.x < fill_fraction ? 1.0 : 0.82);
}
"""

var style := Style.FIGMENT
var _width := 540.0
var _height := 18.0
var _name_height := 30.0
var _label: Label
var _tag: Label
var _bar: ColorRect
var _shader_mat: ShaderMaterial
var _fraction: float = 1.0
var _chunks: ChunkLayer
var _ward_back: ColorRect
var _ward_fill: ColorRect
var _frame: BarFrame
var _icons: StatusIconRow
var _shatter: BarShatter
var _subtitle: Label
var _damage_label: Label
var _damage_boss_id: int = 0
var _damage_last_pool: float = 0.0
var _damage_total: float = 0.0
var _damage_timer: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.0
	anchor_bottom = 0.0
	grow_horizontal = 2

	_tag = _make_label(AetherStyle.title(), 11, HORIZONTAL_ALIGNMENT_CENTER, 3)
	_label = _make_label(AetherStyle.title(), 22, HORIZONTAL_ALIGNMENT_CENTER, 5)
	_ward_back = ColorRect.new()
	_ward_back.color = Color(AetherStyle.AETHER, 0.18)
	_ward_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ward_back.visible = false
	add_child(_ward_back)
	_ward_fill = ColorRect.new()
	_ward_fill.color = AetherStyle.AETHER
	_ward_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ward_back.add_child(_ward_fill)

	_bar = ColorRect.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = SHADER_CODE
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = shader
	_shader_mat.set_shader_parameter("fill_fraction", 1.0)
	_bar.material = _shader_mat
	_bar.color = Color.WHITE
	add_child(_bar)
	_chunks = ChunkLayer.new()
	_chunks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_chunks)
	_frame = BarFrame.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_shatter = BarShatter.new()
	add_child(_shatter)
	_icons = StatusIconRow.new()
	_icons.icon_size = 22.0
	_icons.gap = 4.0
	add_child(_icons)
	_subtitle = _make_label(AetherStyle.serif_italic(), 17, HORIZONTAL_ALIGNMENT_CENTER, 4)
	_subtitle.add_theme_color_override("font_color", Color(1.0, 0.72, 0.45))
	_subtitle.visible = false
	# The running damage total sits left of the name; the level is on the right.
	_damage_label = _make_label(AetherStyle.numbers(), 16, HORIZONTAL_ALIGNMENT_LEFT, 4)
	_damage_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.8))
	_damage_label.visible = false
	_apply_style()

func _make_label(font: Font, size_px: int, align: HorizontalAlignment, outline: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = align
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", outline)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label

## Ascendant, Figment boss or Pinnacle boss dress.
func set_style(value: Style) -> void:
	if value != style:
		style = value
		_apply_style()

func _apply_style() -> void:
	var s: Dictionary = STYLES[style]
	_width = s["width"]
	_height = s["height"]
	var accent: Color = s["accent"]
	var name_size: int = s["name_size"]
	_name_height = TAG_HEIGHT + name_size + 8.0
	offset_left = -_width / 2.0
	offset_right = _width / 2.0
	offset_top = TOP
	offset_bottom = TOP + _name_height + _height

	_tag.text = AetherStyle.spaced(s["tag"])
	_tag.add_theme_color_override("font_color", Color(accent, 0.9))
	_tag.add_theme_font_size_override("font_size", 12 if style == Style.PINNACLE else 11)
	_tag.position = Vector2(0, 0)
	_tag.size = Vector2(_width, TAG_HEIGHT)
	_label.add_theme_font_size_override("font_size", name_size)
	_label.add_theme_font_override("font", AetherStyle.serif_text() if style == Style.ASCENDANT else AetherStyle.title())
	_label.position = Vector2(0, TAG_HEIGHT - 2.0)
	_label.size = Vector2(_width, name_size + 8.0)

	var bar_pos := Vector2(0, _name_height)
	for node: Control in [_bar, _chunks, _frame, _shatter]:
		node.position = bar_pos
		node.size = Vector2(_width, _height)
	_frame.style = style
	_frame.name_height = _name_height
	_frame.accent = accent
	_frame.set_process(style == Style.PINNACLE)
	_frame.queue_redraw()
	_shader_mat.set_shader_parameter("sheen", 1.0 if style == Style.PINNACLE else 0.0)
	_shader_mat.set_shader_parameter("fill_col", Vector3(0.62, 0.05, 0.08) if style == Style.PINNACLE else Vector3(0.55, 0.06, 0.05))
	_ward_back.position = Vector2(0, _name_height - WARD_HEIGHT - 2.0)
	_ward_back.size = Vector2(_width, WARD_HEIGHT)
	_ward_fill.size.y = WARD_HEIGHT
	var below := _name_height + _height + (14.0 if style == Style.PINNACLE else 6.0)
	_subtitle.position = Vector2(0, below - 2.0)
	_subtitle.size = Vector2(_width, 20)
	_icons.position = Vector2(0, below + (22.0 if _subtitle.visible else 0.0))
	_icons.size = Vector2(_width, 26.0)
	_damage_label.position = Vector2(0, TAG_HEIGHT - 1.0)
	_damage_label.size = Vector2(_width * 0.3, 20.0)

## Adds up the Life and Ward the boss loses; the total clears after
## DAMAGE_HOLD seconds without damage, or when a different boss takes the bar.
func track_damage(boss_id: int, pool: float) -> void:
	if boss_id != _damage_boss_id:
		_damage_boss_id = boss_id
		_damage_last_pool = pool
		_clear_damage()
		return
	if pool < _damage_last_pool:
		_damage_total += _damage_last_pool - pool
		_damage_timer = DAMAGE_HOLD
		_damage_label.text = _with_commas(roundi(_damage_total))
		_damage_label.visible = true
	_damage_last_pool = pool

func _process(delta: float) -> void:
	if _damage_timer > 0.0:
		_damage_timer -= delta
		if _damage_timer <= 0.0:
			_clear_damage()

func _clear_damage() -> void:
	_damage_total = 0.0
	_damage_timer = 0.0
	_damage_label.visible = false

static func _with_commas(n: int) -> String:
	var digits := str(n)
	var out := ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return digits + out

## The statuses to show under the bar.
func set_status_source(source: StatusEffectComponent) -> void:
	_icons.source = source

## Greyed out while hits can't hurt the boss (phase transitions, Earth Wheel).
func set_unhittable(unhittable: bool) -> void:
	_shader_mat.set_shader_parameter("grey", 1.0 if unhittable else 0.0)
	_ward_fill.color = Color(0.6, 0.6, 0.62) if unhittable else AetherStyle.AETHER

## The bar shatters while the boss can be riposted.
func set_riposte_ready(can_riposte: bool) -> void:
	_shatter.set_broken(can_riposte)

func set_boss_name(text: String) -> void:
	_label.text = text

func set_level(level: int) -> void:
	if _frame.level != level:
		_frame.level = level
		_frame.queue_redraw()

## Orange for an Ascendant, gold for a boss.
func set_name_color(color: Color) -> void:
	_label.add_theme_color_override("font_color", color)

## An Ascendant's affixes, under the bar.
func set_subtitle(text: String) -> void:
	var shown := text != ""
	_subtitle.text = text
	if shown != _subtitle.visible:
		_subtitle.visible = shown
		_apply_style()

## Diamonds on the frame where the boss changes phase (health fractions).
func set_phase_marks(marks: Array[float]) -> void:
	if _frame.marks != marks:
		_frame.marks = marks
		_frame.queue_redraw()

func set_ward(current: float, max_value: float) -> void:
	_ward_back.visible = max_value > 0.0
	if max_value > 0.0:
		_ward_fill.size.x = _width * clampf(current / max_value, 0.0, 1.0)

func set_health(current: float, max_value: float) -> void:
	var new_fraction: float = clamp(current / max_value, 0.0, 1.0) if max_value > 0.0 else 0.0
	if new_fraction < _fraction:
		_chunks.add(new_fraction, _fraction)
	elif new_fraction > _fraction:
		_chunks.heal_to(new_fraction)
	_fraction = new_fraction
	_shader_mat.set_shader_parameter("fill_fraction", _fraction)
	_shatter.fraction = _fraction
	var text := EnemyHealthBar.life_text(current, _fraction)
	if text != _frame.life_text:
		_frame.life_text = text
		_frame.queue_redraw()

## Each hit's lost slice: white, held for EnemyHealthBar.CHUNK_HOLD, then
## thinning and fading over CHUNK_FADE.
class ChunkLayer extends Control:
	var _chunks: Array[Dictionary] = []  # {"from", "to", "age"}

	func add(from: float, to: float) -> void:
		_chunks.append({"from": from, "to": to, "age": 0.0})
		queue_redraw()

	func heal_to(fraction: float) -> void:
		_chunks = _chunks.filter(func(c: Dictionary) -> bool: return c["from"] >= fraction)
		queue_redraw()

	func _process(delta: float) -> void:
		if _chunks.is_empty():
			return
		for c in _chunks:
			c["age"] += delta
		_chunks = _chunks.filter(func(c: Dictionary) -> bool: return c["age"] < EnemyHealthBar.CHUNK_HOLD + EnemyHealthBar.CHUNK_FADE)
		queue_redraw()

	func _draw() -> void:
		for c in _chunks:
			var k := clampf((float(c["age"]) - EnemyHealthBar.CHUNK_HOLD) / EnemyHealthBar.CHUNK_FADE, 0.0, 1.0)
			var h := size.y * (1.0 - 0.75 * k)
			var x0: float = size.x * c["from"]
			draw_rect(Rect2(x0, (size.y - h) / 2.0, size.x * c["to"] - x0, h), Color(1.0, 1.0, 1.0, 0.85 * (1.0 - k)))

## The frame and its ornaments for each style, phase ticks, the Life text
## inside the bar and the level above its right end. Draws past its own rect
## (wings, flourishes, tag rules).
class BarFrame extends Control:
	var style := Style.FIGMENT
	var accent := AetherStyle.GOLD
	## Tag and name rows above the bar, for the tag's ornamental rules.
	var name_height := 40.0
	var marks: Array[float] = []
	var life_text := ""
	var level := 0
	var _time := 0.0

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		match style:
			Style.ASCENDANT:
				AetherStyle.corner_frame(self, rect, accent, 0.2, 1.5)
			Style.FIGMENT:
				AetherStyle.corner_frame(self, rect, accent, 0.2, 1.5)
				AetherStyle.diamond(self, Vector2(0, size.y / 2.0), 6.0, AetherStyle.GLASS_SOLID, accent)
				AetherStyle.diamond(self, Vector2(size.x, size.y / 2.0), 6.0, AetherStyle.GLASS_SOLID, accent)
				_crest(Vector2(size.x / 2.0, size.y + 1.0), 5.0)
			Style.PINNACLE:
				_pinnacle(rect)
		for mark in marks:
			var x := roundf(size.x * mark)
			draw_line(Vector2(x, 3), Vector2(x, size.y - 3), Color(accent, 0.8), 1.0)
			AetherStyle.diamond(self, Vector2(x, 0), 3.5 if style == Style.PINNACLE else 3.0, AetherStyle.GOLD_BRIGHT, accent)
		var font := AetherStyle.numbers()
		if life_text != "":
			var size_px := BossHealthBar.LIFE_TEXT_SIZE + (2 if style == Style.PINNACLE else 0)
			var w := font.get_string_size(life_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
			var baseline := (size.y + font.get_ascent(size_px) - font.get_descent(size_px)) / 2.0
			AetherStyle.text_outlined(self, font, Vector2((size.x - w) / 2.0, baseline), life_text, size_px, Color(0.98, 0.96, 0.92), 3, Color(0, 0, 0, 0.7))
		if level > 0:
			var lt := str(level)
			var lw := font.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, BossHealthBar.LEVEL_TEXT_SIZE).x
			AetherStyle.text_outlined(self, font, Vector2(size.x - lw, -5.0), lt, BossHealthBar.LEVEL_TEXT_SIZE, EnemyHealthBar.LEVEL_COLOR, 4)

	## A small crest hanging under the bar's middle.
	func _crest(at: Vector2, r: float) -> void:
		draw_line(at + Vector2(-r * 4.0, 0), at + Vector2(r * 4.0, 0), Color(accent, 0.5), 1.0)
		AetherStyle.diamond(self, at + Vector2(0, r * 0.6), r, AetherStyle.GLASS_SOLID, accent)
		AetherStyle.diamond(self, at + Vector2(0, r * 0.6), r * 0.4, accent, Color(0, 0, 0, 0))

	func _pinnacle(rect: Rect2) -> void:
		var gold := accent
		var dim := AetherStyle.GOLD_DIM
		var h := size.y
		var pulse := 0.5 + 0.5 * sin(_time * 2.4)
		# Blade wings off both ends.
		for side: float in [-1.0, 1.0]:
			var root_x := 0.0 if side < 0.0 else size.x
			var tip := Vector2(root_x + side * 58.0, h / 2.0)
			var blade := PackedVector2Array([Vector2(root_x, -4.0), Vector2(root_x + side * 22.0, h * 0.2), tip, Vector2(root_x + side * 22.0, h * 0.8), Vector2(root_x, h + 4.0)])
			draw_colored_polygon(blade, AetherStyle.GLASS_SOLID)
			var outline := blade.duplicate()
			outline.append(blade[0])
			draw_polyline(outline, gold, 1.5, true)
			draw_line(Vector2(root_x + side * 6.0, h / 2.0), tip - Vector2(side * 8.0, 0), Color(gold, 0.6), 1.0, true)
			# A second, smaller feather above and below.
			for dy: float in [-1.0, 1.0]:
				var base := Vector2(root_x + side * 10.0, h / 2.0 + dy * (h / 2.0 + 3.0))
				draw_polyline(PackedVector2Array([base, base + Vector2(side * 30.0, dy * 7.0), base + Vector2(side * 44.0, dy * 4.0)]), Color(gold, 0.75), 1.2, true)
			# The gem at the root of each wing.
			var gem := Vector2(root_x, h / 2.0)
			AetherStyle.diamond(self, gem, 11.0, AetherStyle.GLASS_SOLID, gold)
			AetherStyle.diamond(self, gem, 6.0, Color(0.85, 0.12, 0.2).lerp(Color(1.0, 0.45, 0.4), pulse * 0.6), Color(1.0, 0.8, 0.7, 0.8))
			draw_circle(gem + Vector2(-1.5, -2.0), 1.4, Color(1, 1, 1, 0.7))
		# Double frame: a bright outer line and a faint inner one.
		draw_rect(rect.grow(2.0), gold, false, 2.0)
		draw_rect(rect.grow(-2.0), Color(dim, 0.55), false, 1.0)
		# Curled flourishes at each corner.
		for corner: Array in [[Vector2(0, 0), 1.0, -1.0], [Vector2(size.x, 0), -1.0, -1.0], [Vector2(0, h), 1.0, 1.0], [Vector2(size.x, h), -1.0, 1.0]]:
			var p: Vector2 = corner[0]
			var sx: float = corner[1]
			var sy: float = corner[2]
			var start := p + Vector2(sx * 16.0, sy * 5.0)
			var curl := start + Vector2(sx * 30.0, sy * 4.0)
			draw_polyline(PackedVector2Array([start, start + Vector2(sx * 18.0, sy * 6.0), curl]), gold, 1.5, true)
			var a0 := 0.0 if sx > 0.0 else PI
			draw_arc(curl + Vector2(0, -sy * 3.5), 3.5, a0 - PI * 0.5 * sy, a0 + PI * 1.2 * sy, 10, gold, 1.3, true)
			draw_circle(curl + Vector2(sx * 6.0, sy * 1.0), 1.6, gold)
		# A light runs along the outer frame.
		var run := fmod(_time * 0.22, 1.0)
		var x := lerpf(-30.0, size.x + 30.0, run)
		for i in 8:
			var seg_x := x - i * 5.0
			if seg_x > -2.0 and seg_x < size.x + 2.0:
				var a := (1.0 - i / 8.0) * 0.8
				draw_line(Vector2(seg_x, -2.0), Vector2(minf(seg_x + 5.0, size.x + 2.0), -2.0), Color(1.0, 0.97, 0.85, a), 2.0)
				draw_line(Vector2(size.x - seg_x, h + 2.0), Vector2(maxf(size.x - seg_x - 5.0, -2.0), h + 2.0), Color(1.0, 0.97, 0.85, a), 2.0)
		# Ornamental rules either side of the "PINNACLE" tag, above the name.
		var tag_y := -name_height + BossHealthBar.TAG_HEIGHT / 2.0
		for side: float in [-1.0, 1.0]:
			var inner := size.x / 2.0 + side * 62.0
			var outer := size.x / 2.0 + side * 200.0
			draw_line(Vector2(inner, tag_y), Vector2(outer, tag_y), Color(gold, 0.55), 1.0, true)
			AetherStyle.diamond(self, Vector2(inner, tag_y), 3.0, gold, Color(0, 0, 0, 0))
			draw_circle(Vector2(outer, tag_y), 1.5, Color(gold, 0.55))
		_crest(Vector2(size.x / 2.0, h + 3.0), 7.0)
