extends CharacterBody2D

class_name Player

const JUMP = preload("res://assets/sound/jump.wav")
const DAMAGE = preload("res://assets/sound/damage.wav")

@export var enable_knockback: bool = true
@export var fell_off_y: float = 880.0
@export var knockback: Vector2 = Vector2(50, -130)

const GRAVITY: float  = 690.0
const MAXFALL: float = 350.0
const JUMPSPEED: float = -270.0
const RUNSPEED: float = 120.0

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var debug_label: Label = $DebugLabel
@onready var shooter: Shooter = $Shooter
@onready var sound: AudioStreamPlayer2D = $Sound
@onready var hurt_timer: Timer = $HurtTimer
@onready var invincible_timer: Timer = $InvincibleTimer
@onready var hit_box: Area2D = $HitBox
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var _overlapping_enemies: Array = []

#Hurt & Skid variable
var _is_hurt: bool = false
var _is_skidding: bool = false
var _invincible: bool = false
var _skid_min_time: float = 0.3
var _skid_time_left: float = 0.0
var _skid_amount: float = 300
var _current_skid_multiplier: float = 1.0
var _was_on_floor: bool = false
var _initial_hurt_x: float = 0.0 #Track initial knockback

var HURT_JUMP_VELOCITY: Vector2 = Vector2(50, -130.0)


func _enter_tree() -> void:
	add_to_group(Constants.PLAYER_GROUP)

func _ready() -> void:
	pass # Replace with function body.

func _unhandled_input(event: InputEvent) -> void:
	if Input.is_action_pressed("shoot"):
		var dir: Vector2 = Vector2.LEFT if sprite_2d.flip_h else Vector2.RIGHT
		shooter.shoot(dir)
		
	if Input.is_action_just_pressed("Test"):
		enable_knockback = !enable_knockback

func _physics_process(delta: float) -> void:
	velocity.y += GRAVITY * delta
	
	if !_is_hurt:
		get_input()
		
	velocity.y = clampf(velocity.y, JUMPSPEED, MAXFALL)
	
	#Hurt code
	if _is_hurt:
		if enable_knockback:
			# Detect landing whilst hurt
			if !_was_on_floor and is_on_floor():
				_is_skidding = true
				_skid_time_left = clamp((_initial_hurt_x / 100.0) * _current_skid_multiplier, _skid_min_time, 1.5)
			
				
			if is_on_floor() and !_is_skidding and abs(velocity.x) > 5:
				_is_skidding = true
				_skid_time_left = clamp((_initial_hurt_x / 100.0) * _current_skid_multiplier, _skid_min_time, 1.5)
					#_skid_time_left = max(_skid_time_left, _skid_min_time)
					#_skid_time_left = max(_skid_time_left, clamp(_initial_hurt_x / 100.0, _skid_min_time, 1.0))
					
			if is_on_floor() and _is_skidding:
				var skid_strength = lerp(200.0, 600.0, clamp(_initial_hurt_x / 200.0, 0.0, 1.0))
				velocity.x = move_toward(velocity.x, 0, skid_strength * _current_skid_multiplier * delta)

				_skid_time_left -= delta
					
				if _skid_time_left <= 0.0 or abs(velocity.x) < 1.0:
					velocity.x = 0
					_is_skidding = false
					
			else:
				#Airbourne hurt
				_is_skidding = false
		else:
			velocity.x = 0	
	move_and_slide()
	update_debug_label()
	fallen_off()
	
	_was_on_floor = is_on_floor()
	
func play_effect(effect: AudioStream) -> void:
	sound.stop()
	sound.stream = effect
	sound.play()
	
func get_input() -> void:
	
	if _is_hurt == true:
		return
		
	if is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y = JUMPSPEED
		play_effect(JUMP)
	
	velocity.x = RUNSPEED * Input.get_axis("left","right")
	if not is_equal_approx(velocity.x, 0.0):
		sprite_2d.flip_h = velocity.x < 0


func update_debug_label() -> void:
	var ds: String = ""
	ds += "Invincible:%s\n" % [_invincible]
	ds += "Invincible Time:%.1f\n" % [invincible_timer.time_left]
	ds += "Is Skidding:%s\n" % [_is_skidding]
	ds += "Skid Time:%.1f\n" % [_skid_time_left]
	ds += "Hurt:%s\n" % [_is_hurt]
	ds += "Enable Knockback:%s\n" % [enable_knockback]
	ds += "V:%.1f,%.1f\n" % [velocity.x, velocity.y]
	debug_label.text = ds

func fallen_off() -> void:
	if global_position.y > fell_off_y:
		queue_free()
	
func go_invincible() -> void:
	if _invincible:
		return
	_invincible = true
	invincible_timer.start()

	var tween: Tween = create_tween()
	tween.set_loops()
		
	tween.tween_property(sprite_2d, "modulate", Color(1, 0, 0,0.5), 0.05)
	tween.tween_property(sprite_2d, "modulate", Color(1, 1, 1, 1), 0.05)
	
	invincible_timer.timeout.connect(func():
		tween.kill()
		sprite_2d.modulate = Color(1, 1, 1, 1)
	)
	
func apply_hurt_jump() -> void:
	_is_hurt = true
	hurt_timer.start()
	if enable_knockback:
		velocity = HURT_JUMP_VELOCITY
	play_effect(DAMAGE)
	
func apply_hit() -> void:
	if _invincible:
		return
	go_invincible()
	apply_hurt_jump()
	
func _on_hit_box_area_entered(area: Area2D) -> void:
	if _invincible:
		return
		
	var enemy = area.get_parent()
	if enemy is Enemy:
		var kb: Vector2 = enemy.knockback
		var skid_mult: float = enemy.skid_mutiplier
	
		if (area.global_position.x < global_position.x):
			HURT_JUMP_VELOCITY = Vector2(kb.x, kb.y)
		else:
			HURT_JUMP_VELOCITY = Vector2(-kb.x, kb.y)
		
		if hurt_timer.is_stopped():
			call_deferred("apply_hit") 
		
		_initial_hurt_x = abs(HURT_JUMP_VELOCITY.x) * skid_mult
		_current_skid_multiplier = skid_mult

func _on_hurt_timer_timeout() -> void:
	_is_hurt = false

func _on_invincible_timer_timeout() -> void:
	_invincible = false
	var overlapping = hit_box.get_overlapping_areas()
	for area in overlapping:
		if area.is_in_group("Enemy"):
			apply_hit()
			break
	
