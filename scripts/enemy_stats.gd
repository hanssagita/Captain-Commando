class_name EnemyStats
extends Resource
## Per-type numbers for Enemy; one .tres per monster in res://scripts/stats/.

@export var display_name: String = "Enemy"
@export var max_health: int = 60
@export var move_speed: float = 2.0
@export var stun_time: float = 0.35
## Melee swing: starts when the hero is within attack_range on X (metres); times in seconds.
@export var attack_range: float = 1.5
@export var windup: float = 0.45
@export var active: float = 0.15
@export var recovery: float = 0.5
@export var cooldown: float = 1.0
@export var damage: int = 10
@export var knockback: float = 4.0
@export var reach: float = 1.6
@export var lunge_speed: float = 0.0
## Bobs the model up and down while walking (Karakasa).
@export var hop: bool = false
