extends CharacterBody2D

class_name EnemyBase

const FALL_OFF_Y: int = 200.0

@export var points: int = 1
@export var speed: float = 30.0
@export var knockback: Vector2 = Vector2(50, -130) 
@export var skid_mutiplier: float = 1.0

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var spawn_point: Marker2D = $SpawnPoint

var _gravity: float = 800.0
var _player_ref: Player

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	_player_ref = get_tree().get_first_node_in_group(Constants.PLAYER_GROUP)
	if _player_ref == null:
		queue_free()

func flip_me() -> void:
	animated_sprite_2d.flip_h = _player_ref.global_position.x > global_position.x

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	if global_position.y > FALL_OFF_Y:
		queue_free()

func die() -> void:
	set_physics_process(false)
	SignalHub.emit_on_create_object(global_position, Constants.ObjectType.EXPLOSION)
	SignalHub.emit_on_create_object(spawn_point.global_position, Constants.ObjectType.PICKUP)
	queue_free()
	SignalHub.on_scored.emit(points)
	
func _on_visible_on_screen_notifier_2d_screen_entered() -> void:
	pass # Replace with function body.


func _on_hot_box_area_entered(area: Area2D) -> void:
	die()
