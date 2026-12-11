extends SceneTree
## Counts map pixels the height data calls land that map.png paints as water.

func _init() -> void:
	var w := WorldData.get_world()
	var img := (load("res://data/world/map.png") as Texture2D).get_image()
	img.decompress()
	var sx := float(img.get_width()) / w.width
	var land := 0
	var bad := 0
	var samples := []
	var cols := PackedInt32Array()
	cols.resize(20)
	for y in range(0, w.height, 2):
		for x in range(0, w.width, 2):
			var g := w.coarse_ground_px(Vector2(x + 0.5, y + 0.5))
			var wt := w.coarse_water_px(Vector2(x + 0.5, y + 0.5))
			if g > 1.0 and g > wt + 0.5:
				land += 1
				var c := img.get_pixel(int(x * sx), int(y * sx))
				if c.b > c.r + 0.25 and c.b > c.g + 0.05:
					bad += 1
					cols[x * 20 / w.width] += 1
					if samples.size() < 12 and randf() < 0.02:
						samples.append([x, y, roundi(g), c.to_html(false)])
	print("land px sampled ", land, "  painted as water ", bad, " (", snappedf(100.0 * bad / maxf(land, 1), 0.01), "%)")
	print("by x twentieth: ", cols)
	print(samples)
	quit()
