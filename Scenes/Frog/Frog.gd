extends EnemyBase

var _seen_player: bool = false
var _can_jump: bool = true

const JUMP_VELOCITY_R: Vector2 = Vector2(100, -150)
const JUMP_VELOCITY_L: Vector2 = Vector2(-100, -150)

@onready var jump_timer: Timer = $JumpTimer
@onready var shape_cast_2d: ShapeCast2D = $ShapeCast2D


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	velocity.y += _gravity * delta		
	check_for_player()
	apply_jump()
	move_and_slide()
	if is_on_floor():
		velocity.x = 0
		animated_sprite_2d.play("Idle")
	flip_me()


func flip_me() -> void:
	animated_sprite_2d.flip_h = _player_ref.global_position.x > global_position.x

func apply_jump() -> void:
	if is_on_floor() == false or _can_jump == false:
		return
		
	if _seen_player == false:
		return
	
	velocity = JUMP_VELOCITY_R if animated_sprite_2d.flip_h else JUMP_VELOCITY_L
	_can_jump = false
	start_timer()
	animated_sprite_2d.play("Jump")
	
func start_timer() -> void:
	jump_timer.wait_time = randf_range(2.0, 3.0)
	jump_timer.start()
	
func _on_jump_timer_timeout() -> void:
	_can_jump = true

func check_for_player() -> void:
	if shape_cast_2d.is_colliding() == true:
		print("player seen")
		if _seen_player == false:
			_seen_player = true
			start_timer()
	else:
		_seen_player = false
		print("player lost")

#func _on_visible_on_screen_notifier_2d_screen_entered() -> void:
	#if _seen_player == false:
		#_seen_player = true
		#start_timer()
	
