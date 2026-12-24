extends Resource
class_name MeleeStance
## What holding RMB does with a moveset (overhaul section P, V4): a defence
## (block or readied parry) and its own LMB chain.

enum Defence { BLOCK, PARRY }

@export var stance_name: String = ""
## BLOCK stops hits in front for Composure; PARRY catches the next hit from
## the front while held (Dark Messiah style) and opens the attacker.
@export var defence: Defence = Defence.BLOCK
@export var chain: Array[MeleeMove] = []
@export var move_speed: float = 0.7
## BLOCK: Composure per blocked hit, times ShieldBlock.WEAPON_BLOCK_COST.
@export var block_cost: float = 1.0
