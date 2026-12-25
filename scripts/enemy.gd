extends CharacterBody2D

@export var move_speed := 50.0
@export var climb_speed := 40.0
@export var gravity := 500.0
@export var max_fall_speed := 300.0
@export var tile_size := 16

@onready var level: Level = get_tree().current_scene.get_node("Level")
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var facing := 1
var target: Node2D
var is_climbing := false
var is_dead := false

func _ready() -> void:
	add_to_group("enemies")
	target = get_tree().get_first_node_in_group("player")

func _physics_process(delta: float) -> void:
	if is_dead or target == null:
		return
	
	var player_tile := _get_tile_of(target.global_position)
	var my_tile := _get_current_tile()
	var dx := player_tile.x - my_tile.x
	var dy := player_tile.y - my_tile.y
	
	# Горизонтальное движение к игроку
	if abs(dx) > 0:
		facing = sign(dx)
		velocity.x = facing * move_speed
	else:
		velocity.x = 0
	
	# Вертикальное: лестница или гравитация
	var on_ladder := _on_ladder()
	var ladder_above := _is_ladder_at(my_tile + Vector2i(0, -1))
	var ladder_below := _is_ladder_at(my_tile + Vector2i(0, 1))
	
	if on_ladder and dy != 0:
		velocity.y = sign(dy) * climb_speed
		is_climbing = true
	elif not on_ladder and dy < 0 and ladder_above:
		velocity.y = -climb_speed
		is_climbing = true
	elif not on_ladder and dy > 0 and ladder_below:
		velocity.y = climb_speed
		is_climbing = true
	else:
		velocity.y += gravity * delta
		velocity.y = min(velocity.y, max_fall_speed)
		is_climbing = false
	
	move_and_slide()
	_check_pit_death()
	_update_animation()

func _check_pit_death() -> void:
	var tile := _get_current_tile()
	if level.hole_timers.has(tile) and level.hole_timers[tile] <= 0.5:
		_die()

func _die() -> void:
	is_dead = true
	velocity = Vector2.ZERO
	anim.play("die")
	await anim.animation_finished
	queue_free()

func _update_animation() -> void:
	if is_climbing:
		anim.play("climb")
	elif velocity.y > 50:
		anim.play("fall")
	elif abs(velocity.x) > 1:
		anim.play("walk")
		anim.flip_h = facing < 0
	else:
		anim.play("idle")

func _get_current_tile() -> Vector2i:
	return _get_tile_of(global_position)

func _get_tile_of(pos: Vector2) -> Vector2i:
	return Vector2i(int(pos.x / tile_size), int(pos.y / tile_size))

func _on_ladder() -> bool:
	return _is_ladder_at(_get_current_tile())

func _is_ladder_at(tile: Vector2i) -> bool:
	return level.get_tile(tile.x, tile.y) == level.TileType.LADDER
