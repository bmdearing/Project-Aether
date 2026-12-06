extends Resource
class_name AnimationSet
## Maps this project's standard enemy animation slots to actual clip names in
## an imported model's AnimationPlayer. Names must match the clip exactly -
## the defaults below are UAL1_Standard.glb's own names (Universal Animation
## Library), not generic placeholders. An empty string means "this slot has no
## clip"; EnemyAnimationController falls back to the idle clip for that state.

@export var idle: String = "Idle"
@export var walk: String = "Walk"
@export var run: String = "Jog_Fwd"
@export var attack_light: String = "Punch_Jab"
@export var attack_heavy: String = "Punch_Cross"
@export var attack_special: String = ""
## Point in attack_light (0-1) where the blow lands; EnemyAnimationController
## times the clip so this frame meets the end of the wind-up.
@export_range(0.05, 0.95) var attack_hit_fraction: float = 0.45
## Ground speed (m/s at scale 1) the walk/run clips are authored for, so
## playback can be matched to actual movement. 0 = take it from the model
## (MdxModel.clip_move_speeds); still 0 there = play at 1x.
@export var walk_clip_speed: float = 0.0
@export var run_clip_speed: float = 0.0
@export var hit_reaction: String = "Hit_Chest"
@export var stagger: String = "Hit_Head"
@export var death: String = "Death01"
@export var death_alt: String = ""
@export var ability_cast: String = ""

## Played when the enemy dodges a hit (on top of the body sway) and when
## the player parries its blow. Empty = no clip (the sway alone / nothing).
@export var evade: String = ""
@export var parried: String = ""
