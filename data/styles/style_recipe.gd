extends Item
class_name StyleRecipe
## A found style: right-click it to learn the style (CraftingProgress).

@export var style_id: StringName

func _init() -> void:
	item_type = &"style_recipe"
	is_craftable = false

static func make(id: StringName) -> StyleRecipe:
	var recipe := StyleRecipe.new()
	recipe.style_id = id
	recipe.item_id = "style_recipe_%s" % id
	recipe.display_name = StyleText.get_instance().recipe_item % StyleText.style_name(id)
	recipe.flavor_text = StyleText.get_instance().recipe_hint
	return recipe
