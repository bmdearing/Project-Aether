extends Node
## Item cards of weapon recipes, crafted at level 40, side by side.
## Run windowed: Godot --path . res://tests/ui_capture/capture_recipes.tscn --resolution 1920x1080 -- <out.png> <style,style,...>

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.reset_to_defaults()
	var x := 20.0
	for id in args[1].split(","):
		var plan := CraftPlan.make(StyleCatalog.get_def(StringName(id)), 40, {&"main": &"steel", &"secondary": &"hardened_leather", &"trim": &"silver"})
		var card: ItemCard = load("res://ui/item_card/ItemCard.tscn").instantiate()
		card.display_item(CraftResolver.build_item(plan))
		add_child(card)
		card.position = Vector2(x, 20)
		await get_tree().process_frame
		await get_tree().process_frame
		x += card.size.x + 20.0
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
