extends Node
## Godot-side import check for the model pipeline (see .claude/skills/aether-models).
## Instantiates each .glb given after `--` (or every model in the default list),
## reports bounds, clip names and material flags, and fails on anything that
## would break in game: no meshes, a skinned model without an AnimationPlayer,
## worn vertex-colour materials that lost their vertex colour.
## Run: Godot --headless --path . res://tests/models/check_models.tscn --quit-after 200 -- res://a.glb res://b.glb

const DEFAULT := [
	"res://assets/models/weapons/maul.glb",
	"res://assets/models/equipment/body_plate.glb",
	"res://assets/models/equipment/body_brigandine.glb",
	"res://assets/models/equipment/body_padded.glb",
	"res://assets/models/enemies/aether/directorate_trooper.glb",
	"res://assets/models/enemies/aether/hollowed_shambler.glb",
]

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	var paths: Array = Array(OS.get_cmdline_user_args())
	if paths.is_empty():
		paths = DEFAULT
	var failed := 0
	for path: String in paths:
		var errors := _check(path)
		failed += int(not errors.is_empty())
		for e in errors:
			print("  ERROR ", e)
	print("MODELCHECK DONE %d checked, %d failed" % [paths.size(), failed])
	get_tree().quit(1 if failed else 0)

func _check(path: String) -> Array[String]:
	var errors: Array[String] = []
	var scene := load(path) as PackedScene
	if scene == null:
		return ["%s: does not load" % path]
	var root := scene.instantiate() as Node3D
	add_child(root)
	var meshes := root.find_children("*", "MeshInstance3D", true, false)
	var bounds := AABB()
	var worn := 0
	var worn_without_colour := 0
	for i in meshes.size():
		var mi := meshes[i] as MeshInstance3D
		var box := mi.global_transform * mi.get_aabb()
		bounds = box if i == 0 else bounds.merge(box)
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if mat and mat.resource_name.ends_with("_w"):
				worn += 1
				var has_colour: bool = (mi.mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_COLOR) != 0
				if not has_colour or not mat.vertex_color_use_as_albedo:
					worn_without_colour += 1
	var player := root.find_children("*", "AnimationPlayer", true, false)
	var skeleton := root.find_children("*", "Skeleton3D", true, false)
	var clips: PackedStringArray = []
	if not player.is_empty():
		clips = (player[0] as AnimationPlayer).get_animation_list()
	print("%s: %d meshes, size %s, bottom %.3f, worn surfaces %d, clips %s" % [path, meshes.size(), bounds.size, bounds.position.y, worn, ", ".join(clips)])
	if meshes.is_empty():
		errors.append("no MeshInstance3D")
	if not skeleton.is_empty() and player.is_empty():
		errors.append("skinned but no AnimationPlayer")
	if worn_without_colour > 0:
		errors.append("%d worn surfaces lost their vertex colour (wear will not show)" % worn_without_colour)
	root.queue_free()
	return errors
