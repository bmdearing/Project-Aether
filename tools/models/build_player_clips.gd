extends Node
## Copies the player body's clips out of the Universal Animation Library into
## assets/animations/player_body.res. avatar_base.glb has the same skeleton
## and rest pose, so only the track paths change. Prints when the
## left foot lands in each clip, for PlayerBody.LANDING.
## Run: Godot --headless --path . res://tools/models/build_player_clips.tscn

const SOURCE := "res://assets/animations/Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb"
const OUT := "res://assets/animations/player_body.res"
const CLIPS := ["Idle", "Walk", "Jog_Fwd", "Sprint", "Crouch_Idle", "Crouch_Fwd", "Jump"]

func _ready() -> void:
	var source: Node = load(SOURCE).instantiate()
	add_child(source)
	var from := source.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var skeleton := source.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var library := AnimationLibrary.new()
	for clip in CLIPS:
		var animation := from.get_animation(clip).duplicate(true) as Animation
		for track in animation.get_track_count():
			var bone := animation.track_get_path(track).get_concatenated_subnames()
			animation.track_set_path(track, NodePath("Avatar_Rig/Skeleton3D:" + bone))
		animation.loop_mode = Animation.LOOP_LINEAR
		library.add_animation(clip, animation)
		print("%s length %.2f, left foot lands at %.2f of the cycle" % [clip, animation.length, _left_landing(from, skeleton, clip)])
	print("saved: ", error_string(ResourceSaver.save(library, OUT, ResourceSaver.FLAG_COMPRESS)))
	get_tree().quit()

## Share of the clip at which the left foot is furthest forward, just before it plants.
func _left_landing(from: AnimationPlayer, skeleton: Skeleton3D, clip: String) -> float:
	const STEPS := 100
	var foot := skeleton.find_bone("ball_l")
	var best := 0.0
	var furthest := -INF
	from.play(clip)
	for i in STEPS:
		from.seek(from.get_animation(clip).length * i / STEPS, true)
		var z := skeleton.get_bone_global_pose(foot).origin.z
		if z > furthest:
			furthest = z
			best = float(i) / STEPS
	return best
