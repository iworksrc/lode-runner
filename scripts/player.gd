extends CharacterBody2D

@export var move_speed := 80.0
@export var climb_speed := 60.0
@export var gravity := 500.0
@export var max_fall_speed := 300.0
@export var tile_size := 16

@onready var level: Level = get_tree().current_scene.get_node("Level")
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var facing := 1
var is_climbing := false

func _ready() -> void:
	add_to_group("player")

func _physics_process(delta: float) -> void:
	var input_x := Input.get_axis("ui_left", "ui_right")
	var input_y := Input.get_axis("ui_up", "ui_down")

	if input_x != 0:
		facing = sign(input_x)

	# --- Горизонтальное движение ---
	if input_x != 0:
		velocity.x = input_x * move_speed
	else:
		velocity.x = 0

	# --- Вертикальное движение ---
	var on_ladder := _on_ladder()
	var ladder_above := _is_ladder_at(_get_current_tile() + Vector2i(0, -1))
	var ladder_below := _is_ladder_at(_get_current_tile() + Vector2i(0, 1))

	# Вход в лазание: на лестнице, или нажимаем вверх и над нами лестница
	var can_climb := on_ladder or (input_y < 0 and ladder_above) or (input_y > 0 and ladder_below)

	if can_climb and input_y != 0:
		velocity.y = input_y * climb_speed
		is_climbing = true
	elif on_ladder and input_y == 0:
		# На лестнице, но не нажимаем вверх/вниз — стоим на месте
		velocity.y = 0
		is_climbing = false
	else:
		# Гравитация
		velocity.y += gravity * delta
		velocity.y = min(velocity.y, max_fall_speed)
		is_climbing = false

	move_and_slide()
	_update_animation()
	_check_enemy_collision()
	_check_gold()
	_clamp_to_level()
	
	#var tile := _get_current_tile()
	#print("tile: ", tile, " type: ", level.get_tile(tile.x, tile.y), " on_ladder: ", _on_ladder())

func _check_gold() -> void:
	var tile := _get_current_tile()
	level.collect_gold(tile.x, tile.y)

	# Сброс вертикальной скорости при приземлении
	if is_on_floor() and velocity.y > 0:
		velocity.y = 0

	# Проверка ловушки: если игрок в яме, которая вот-вот восстановится
	_check_pit_trap()

func _is_ladder_at(tile: Vector2i) -> bool:
	return level.get_tile(tile.x, tile.y) == level.TileType.LADDER

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("dig"):
		_dig()

func _dig() -> void:
	var tile_pos := _get_dig_tile()
	if level.dig(tile_pos.x, tile_pos.y):
		pass  # можно добавить звук

# --- Вспомогательные функции ---

func _get_current_tile() -> Vector2i:
	return Vector2i(
		int(global_position.x / tile_size),
		int(global_position.y / tile_size)
	)

func _get_facing_tile() -> Vector2i:
	return _get_current_tile() + Vector2i(facing, 0)

func _get_feet_tile() -> Vector2i:
	var feet_y := global_position.y + tile_size / 2.0
	return Vector2i(int(global_position.x / tile_size), int(feet_y / tile_size))

func _get_dig_tile() -> Vector2i:
	return _get_current_tile() + Vector2i(facing, 1)

func _on_ladder() -> bool:
	#var tile := _get_current_tile()
	#return level.get_tile(tile.x, tile.y) == level.TileType.LADDER
	return _is_ladder_at(_get_feet_tile())

func _clamp_to_level() -> void:
	var max_x := level.GRID_WIDTH * tile_size - (tile_size)
	var max_y := level.GRID_HEIGHT * tile_size - (tile_size)

	if global_position.y > max_y:
		global_position.y = max_y
		velocity.y = 0

	global_position.x = clamp(global_position.x, 0, max_x)
	global_position.y = clamp(global_position.y, 0, max_y)

func _check_pit_trap() -> void:
	# Если игрок стоит в клетке, которая была выкопана и скоро восстановится
	var tile := _get_current_tile()
	if level.hole_timers.has(tile):
		# Игрок в яме — если таймер почти истёк, он погибает
		if level.hole_timers[tile] <= 0.5:
			_die()

func _die() -> void:
	GameManager.lives -= 1
	GameManager.player_died.emit()
	# Перезагрузка уровня или респавн
	get_tree().reload_current_scene()

func _check_enemy_collision() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy.is_dead:
			continue
		if global_position.distance_to(enemy.global_position) < tile_size * 0.8:
			# Если игрок падает на врага сверху — враг умирает
			if velocity.y > 50 and global_position.y < enemy.global_position.y - 4:
				enemy._die()
			else:
				_die()

func _update_animation() -> void:
	if is_climbing:
		anim.play("climb")
	elif velocity.y > 50:
		anim.play("fall")
	elif abs(velocity.x) > 1:
		if facing > 0:
			anim.flip_h = false
			anim.play("walk")
		else:
			anim.flip_h = facing < 0
			anim.play("walk")
	else:
		anim.play("idle")
