extends Node
## Windowed look check of the World Map's node editor: places a few nodes in
## memory (never saved to data/world/nodes.json), checks the save/load round
## trip through user://, links and undo, and saves a screenshot to the folder
## given after "--", then quits.

var _out := "user://"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	call_deferred("_run")

func _shot(file: String) -> void:
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(file))
	print("saved ", file)

func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["PASS" if ok else "FAIL", what])

func _run() -> void:
	GameState.game_started = false
	Dev.enabled = true
	for i in 90:
		await get_tree().process_frame
	var screen := get_tree().get_first_node_in_group("map_screen") as WorldMapScreen
	screen.open()
	var layer: WorldMapNodeLayer = screen._nodes
	var data := WorldNodes.new()
	layer.data = data
	screen._panel.data = data
	screen.set_editing(true)
	var v := screen.view()
	var mpp := v.world.mpp
	var centre := Vector2(1850, 640)
	var city := data.add_node("settlement", centre, mpp)
	city.name = "Test City"
	city.size = "city"
	city.flags.append("port")
	var hold := data.add_node("holding", centre + Vector2(14, 6), mpp)
	hold.name = "Test Holding"
	hold.level = 2
	hold.sites.append({"flag": "ore", "yields": ["iron_ore"]})
	var post := data.add_node("outpost", centre + Vector2(-10, 12), mpp)
	var hunt := data.add_node("hunting_ground", centre + Vector2(4, -14), mpp)
	hunt.family = "hollowed"
	data.toggle_link(city.id, hold.id, false)
	data.toggle_link(city.id, post.id, false)
	data.toggle_link(post.id, hunt.id, true)
	_check(data.links.size() == 3, "three links")
	data.toggle_link(hold.id, city.id, false)
	_check(data.links.size() == 2, "toggling an existing link removes it")
	_check(data.undo() and data.links.size() == 3, "undo restores the link")
	_check(data.rename_id(city.id, "test_city") and data.links_of("test_city").size() == 2, "renaming an id keeps its links")
	var tmp := "user://test_nodes.json"
	_check(data.save(tmp) == OK, "save to user://")
	var back := WorldNodes.load_file(tmp)
	_check(back.nodes.size() == 4 and back.links.size() == 3, "load round trip")
	var bh := back.node_by_id(hold.id)
	_check(bh.sites.size() == 2 and bh.sites[1].yields == ["iron_ore"], "holding sites survive")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(tmp))
	var raw_city: Dictionary = (raw.nodes as Array).filter(func(n: Dictionary) -> bool: return n.id == "test_city")[0]
	_check(not raw_city.has("sites") and raw_city.size == "city", "file drops fields that don't apply")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	v.look_at_pixel(centre, 160.0)
	layer.select("test_city")
	await _shot("node_editor_1.png")
	v.look_at_pixel(centre, 1400.0)
	layer.select("")
	await _shot("node_editor_2_far.png")
	data.dirty = false
	get_tree().quit()
