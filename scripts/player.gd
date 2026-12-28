extends CharacterBody2D

@export var move_speed := 80.0
@export var climb_speed := 60.0
@export var gravity := 500.0
@export var max_fall_speed := 300.0
@export var tile_size := 16


@onready var level: Level = get_tree().current_scene.get_node("Level")
@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var facing := 1
var rope_cooldown := 0.0
var is_climbing := false
var is_digging := false
var is_on_rope := false

func _ready() -> void:
	add_to_group("player")

func _physics_process(delta: float) -> void:
	var input_x := Input.get_axis("ui_left", "ui_right")
	var input_y := Input.get_axis("ui_up", "ui_down")
	
	if input_x != 0:
		facing = sign(input_x)

	rope_cooldown = max(0.0, rope_cooldown - delta)

	if input_x != 0:
		velocity.x = input_x * move_speed
	else:
		velocity.x = 0

	var current_tile := _get_current_tile()
	var head_tile := _get_head_tile()
	
	var on_ladder := _on_ladder()
	var ladder_above := _is_ladder_at(current_tile + Vector2i(0, -1))
	var ladder_below := _is_ladder_at(current_tile + Vector2i(0, 1))

	var on_rope := _is_rope_at(head_tile)
	var rope_left := _is_rope_at(current_tile + Vector2i(-1, 0))
	var rope_right := _is_rope_at(current_tile + Vector2i(1, 0))

	# Сброс висения, если персонаж больше не на верёвке
	#if is_on_rope and not on_rope and not rope_left and not rope_right:
	#	is_on_rope = false

	if is_on_rope and _is_on_solid_ground() or _is_hanging_without_rope():
		is_on_rope = false
	## Сброс висения, если персонаж встал на твёрдую поверхность
	#if is_on_rope and _on_solid_ground():
	#	is_on_rope = false
	
		
	# Отпускание верёвки — первым
	if is_on_rope and input_y > 0:
		is_on_rope = false
		is_climbing = false
		rope_cooldown = 0.5

	# Вход в висение: падение на верёвку или вход сбоку
	if not is_on_rope and rope_cooldown <= 0.0:
		var falling_onto_rope := velocity.y > 50.0 and on_rope
		var walking_onto_rope := (rope_left and input_x < 0) or (rope_right and input_x > 0)
		if falling_onto_rope or walking_onto_rope:
			is_on_rope = true
			velocity.y = 0

	var can_climb := on_ladder or (input_y < 0 and ladder_above) or (input_y > 0 and ladder_below)

	if is_on_rope:
		velocity.y = 0
		is_climbing = false
	elif input_y != 0 and on_ladder:
		velocity.y = input_y * climb_speed
		is_climbing = true
	elif can_climb and input_y != 0:
		velocity.y = input_y * climb_speed
		is_climbing = true
	elif on_ladder and input_y == 0:
		velocity.y = 0
		is_climbing = false
	else:
		velocity.y += gravity * delta
		velocity.y = min(velocity.y, max_fall_speed)
		is_climbing = false

	#print("feet_tile: ", feet_tile,
	#	  " on_rope: ", on_rope,
	#	  " rope_left: ", rope_left,
	#	  " rope_right: ", rope_right,
	#	  " vel_y: ", velocity.y,
	#	  " input_x: ", input_x,
	#	  " cooldown: ", rope_cooldown)

	move_and_slide()
	_update_animation()
	_check_enemy_collision()
	_check_gold()
	_clamp_to_level()

func _is_rope_at(tile: Vector2i) -> bool:
	return level.get_tile(tile.x, tile.y) == level.TileType.ROPE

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
	if is_digging:
		return
	
	var tile_pos := _get_dig_tile()
	if level.dig(tile_pos.x, tile_pos.y, facing):
		is_digging = true
		anim.flip_h = facing < 0
		anim.play("dig")
		# Ждём окончания анимации, затем сбрасываем флаг
		await anim.animation_finished
		is_digging = false
		anim.flip_h = false
		# можно добавить звук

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

func _get_head_tile() -> Vector2i:
	var head_y := global_position.y - tile_size / 2.0
	return Vector2i(int(global_position.x / tile_size), int(head_y / tile_size))

func _get_dig_tile() -> Vector2i:
	return _get_current_tile() + Vector2i(facing, 1)

func _on_ladder() -> bool:
	#var tile := _get_current_tile()
	#return level.get_tile(tile.x, tile.y) == level.TileType.LADDER
	return _is_ladder_at(_get_feet_tile())
	

func _on_solid_ground() -> bool:
	var feet := _get_feet_tile()
	var t := level.get_tile(feet.x, feet.y)
	return t == level.TileType.BRICK or t == level.TileType.STEEL or t == level.TileType.LADDER

func _is_on_solid_ground() -> bool:
	var feet_tile := _get_feet_tile()
	var feet_type := level.get_tile(feet_tile.x, feet_tile.y)
	
	# Под ногами твёрдая поверхность
	if feet_type == level.TileType.BRICK \
		or feet_type == level.TileType.STEEL \
		or feet_type == level.TileType.LADDER:
		return true
	
	# Игрок в клетке лестницы (текущая клетка)
	var current_tile := _get_current_tile()
	if _is_ladder_at(current_tile):
		return true
	
	return false
	
func _is_hanging_without_rope() -> bool:
	var head_tile := _get_head_tile()
	var feet_tile := _get_feet_tile()
	
	# Голова не в верёвке и по бокам её нет
	var no_rope_at_head := not _is_rope_at(head_tile) \
		and not _is_rope_at(head_tile + Vector2i(-1, 0)) \
		and not _is_rope_at(head_tile + Vector2i(1, 0))
	
	# Под ногами пустота (не кирпич, не сталь, не лестница)
	var feet_type := level.get_tile(feet_tile.x, feet_tile.y)
	var empty_below := feet_type == level.TileType.EMPTY \
		or feet_type == level.TileType.ROPE \
		or feet_type == level.TileType.GOLD
	
	return no_rope_at_head and empty_below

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
	if is_digging:
		return
	var target_anim := ""
	
	if is_climbing:
		target_anim = "climb"
	elif velocity.y > 50:
		target_anim = "fall"
	elif abs(velocity.x) > 1:
		if is_on_rope:
			target_anim = "rope_walk"
		else:
			target_anim = "walk"
		
		if facing > 0:
			anim.flip_h = false
		else:
			anim.flip_h = facing < 0
	else:
		if is_on_rope:
			target_anim = "fall"
		else:
			target_anim = "idle"

	if anim.animation != target_anim or not anim.is_playing():
		anim.play(target_anim)
