extends SceneTree
## Lays the road or sea lane of every Connections link (data/world/roads.json)
## then bakes how the roads and bridges lie in the world (road_net.bin) and
## the World Map's ground mask (road_mask.bin).
## The node editor does this for changed links when it saves; run this after
## changing nodes.json by hand, or with "-- all" to lay every road again:
##   Godot --headless --path . --script res://tools/lay_roads.gd [-- all]

func _init() -> void:
	var t := Time.get_ticks_msec()
	var world := WorldData.get_world()
	var nodes := WorldNodes.load_file()
	var roads := WorldRoads.new() if OS.get_cmdline_user_args().has("all") else WorldRoads.load_file()
	var n := roads.update(nodes, world)
	var err := roads.save()
	var net := WorldRoadNet.build(roads, world)
	net.save()
	WorldRoads.save_mask(world, net)
	print("laid %d of %d roads, %d bridges in %.1f s: %s" % [n, nodes.links.size(), net.bridges.size(), (Time.get_ticks_msec() - t) / 1000.0, error_string(err)])
	quit(0 if err == OK else 1)
