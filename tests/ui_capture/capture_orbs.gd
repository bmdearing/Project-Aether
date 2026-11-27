extends Control
## Life/Mana globes large at several fill levels, and an enemy bar mid-hit.
## Run windowed: Godot --path . res://tests/ui_capture/capture_orbs.tscn --resolution 1600x500 -- <out.png> [seconds]

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://orbs.png"
	var wait: float = float(args[1]) if args.size() > 1 else 2.0
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var specs := [[1.0, Color(0.85, 0.12, 0.12), "LIFE"], [0.6, Color(0.85, 0.12, 0.12), "LIFE"], [0.25, Color(0.85, 0.12, 0.12), "LIFE"],
		[0.0, Color(0.85, 0.12, 0.12), "LIFE"], [0.7, Color(0.15, 0.35, 0.95), "MANA"]]
	for i in specs.size():
		var orb := StatOrb.new()
		orb.radius = 130.0
		orb.fill_color = specs[i][1]
		orb.label_prefix = specs[i][2]
		orb.position = Vector2(10 + i * 318, 40)
		add_child(orb)
		orb.set_value(specs[i][0] * 200.0, 200.0)
	# An enemy bar just hit for 40% (the white chunk), scaled up.
	var bar := EnemyHealthBar.new()
	bar.position = Vector2(1100, 300)
	bar.scale = Vector2(3, 3)
	add_child(bar)
	bar.set_enemy_name("Rattlecage Skeleton")
	bar.set_level(3)
	bar.set_health(100.0, 100.0)
	# The same plates at their real size: a Rare with Ward, and a green ally.
	var plates: Array[EnemyHealthBar] = []
	for i in 3:
		var p := EnemyHealthBar.new()
		p.position = Vector2(80 + i * 190, 400)
		add_child(p)
		plates.append(p)
	plates[0].set_enemy_name("Rattlecage Skeleton")
	plates[0].set_level(3)
	plates[0].set_health(10.0, 71.0)
	plates[1].set_enemy_name("Gorehowl Brute")
	plates[1].set_name_color(Color(1.0, 0.85, 0.3))
	plates[1].set_affix_text("Swift  ·  Searing")
	plates[1].set_level(68)
	plates[1].set_health(184300.0, 260000.0)
	plates[1].set_ward(40.0, 100.0)
	plates[2].fill_color = EnemyHealthBar.ALLY_FILL
	plates[2].set_name_color(UndeadAlly.NAME_COLOR)
	plates[2].set_enemy_name("Risen Hollowed Ghoul")
	plates[2].set_level(41)
	plates[2].set_health(5200.0, 6100.0)
	# The three boss dresses, stacked down the right side.
	var dresses := [[BossHealthBar.Style.ASCENDANT, "Synod Vindicator", 62, Color(1.0, 0.55, 0.2)],
		[BossHealthBar.Style.FIGMENT, "The Drowned Abbot", 74, AetherStyle.GOLD_BRIGHT],
		[BossHealthBar.Style.PINNACLE, "Herald of the Maw", 83, AetherStyle.GOLD_BRIGHT]]
	var bosses: Array[BossHealthBar] = []
	for i in dresses.size():
		var holder := Control.new()
		holder.position = Vector2(500, 470 + i * 150)
		holder.size = Vector2(1000, 150)
		add_child(holder)
		var b := BossHealthBar.new()
		holder.add_child(b)
		b.set_style(dresses[i][0])
		b.set_boss_name(dresses[i][1])
		b.set_level(dresses[i][2])
		b.set_name_color(dresses[i][3])
		b.set_health(4.2e6, 4.2e6)
		bosses.append(b)
	bosses[0].set_subtitle("Swift  ·  Searing  ·  Vampiric")
	bosses[2].set_phase_marks([0.66, 0.33] as Array[float])
	var boss := bosses[2]
	await get_tree().create_timer(wait).timeout
	bar.set_health(60.0, 100.0)
	for b in bosses:
		b.set_health(2.9e6, 4.2e6)
	boss.set_ward(30.0, 100.0)
	boss.track_damage(1, 4.2e6)
	boss.track_damage(1, 2.9e6)
	await get_tree().create_timer(0.1).timeout
	await RenderingServer.frame_post_draw
	var shot := get_viewport().get_texture().get_image()
	shot.save_png(out)
	# Close-ups of the real-size plates and the boss bar, 3x nearest.
	var k := float(shot.get_width()) / get_viewport().get_visible_rect().size.x
	for crop in [[Rect2(60, 380, 600, 80), "_plates"], [Rect2(580, 460, 840, 470), "_boss"]]:
		var r: Rect2 = crop[0]
		var part := shot.get_region(Rect2i(Vector2i(r.position * k), Vector2i(r.size * k)))
		if part.get_height() < 300:
			part.resize(part.get_width() * 2, part.get_height() * 2, Image.INTERPOLATE_NEAREST)
		part.save_png(out.get_basename() + String(crop[1]) + ".png")
	get_tree().quit()
