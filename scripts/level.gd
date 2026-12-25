class_name Level
extends TileMapLayer

enum TileType { EMPTY, BRICK, STEEL, LADDER, ROPE, GOLD, EXIT }

var hole_timers: Dictionary = {}  # {Vector2i: float}

const GRID_WIDTH := 32
const GRID_HEIGHT := 22
const HOLE_DURATION := 6.0

@export var enemy_scene: PackedScene
@export var enemy_spawns: Array[Vector2i] = []
@export var dig_effect_scene: PackedScene

func _ready() -> void:
	_count_gold()

func _spawn_enemies() -> void:
	var container := get_node_or_null("../Enemies")
	if container == null:
		container = Node2D.new()
		container.name = "Enemies"
		get_parent().add_child(container)
	for cell in enemy_spawns:
		var enemy := enemy_scene.instantiate()
		var ts: int = tile_set.tile_size.x
		enemy.position = Vector2(cell.x * ts + ts / 2.0, cell.y * ts + ts / 2.0)
		container.add_child(enemy)

func get_tile(x: int, y: int) -> int:
	if x < 0 or x >= GRID_WIDTH or y < 0 or y >= GRID_HEIGHT:
		return TileType.STEEL
	var data := get_cell_tile_data(Vector2i(x, y))
	if data == null:
		return TileType.EMPTY
	return data.get_custom_data("type")  # или другой способ

func set_tile(x: int, y: int, type: int) -> void:
	if type == TileType.EMPTY:
		erase_cell(Vector2i(x, y))
	else:
		set_cell(Vector2i(x, y), 0, Vector2i(type, 0))

func dig(x: int, y: int, facing: int = 1) -> bool:
	if get_tile(x, y) != TileType.BRICK:
		return false
	set_tile(x, y, TileType.EMPTY)
	hole_timers[Vector2i(x, y)] = HOLE_DURATION
	_spawn_effect(x, y, "dig_brick", facing)
	return true

func _process(delta: float) -> void:
	var to_restore: Array = []
	for pos in hole_timers:
		hole_timers[pos] -= delta
		if hole_timers[pos] <= 0:
			to_restore.append(pos)
	for pos in to_restore:
		hole_timers.erase(pos)
		_restore_brick(pos)

func _restore_brick(pos: Vector2i) -> void:
	await _spawn_effect_async(pos.x, pos.y, "restore_brick")
	set_tile(pos.x, pos.y, TileType.BRICK)

func _spawn_effect(x: int, y: int, anim_name: String, facing: int = 1) -> void:
	if dig_effect_scene == null:
		return
	var effect := dig_effect_scene.instantiate()
	var ts: int = tile_set.tile_size.x
	effect.position = Vector2(x * ts + ts / 2.0, y * ts + ts / 2.0)
	add_child(effect)
	var anim: AnimatedSprite2D = effect.get_node("AnimatedSprite2D")
	anim.flip_h = facing < 0
	anim.play(anim_name)
	anim.animation_finished.connect(effect.queue_free)

func _spawn_effect_async(x: int, y: int, anim_name: String) -> void:
	if dig_effect_scene == null:
		return
	var effect := dig_effect_scene.instantiate()
	var ts: int = tile_set.tile_size.x
	effect.position = Vector2(x * ts + ts / 2.0, y * ts + ts / 2.0)
	add_child(effect)
	var anim: AnimatedSprite2D = effect.get_node("AnimatedSprite2D")
	anim.play(anim_name)
	await anim.animation_finished
	effect.queue_free()

func _count_gold() -> void:
	GameManager.gold_total = 0
	for cell in get_used_cells():
		if get_tile(cell.x, cell.y) == TileType.GOLD:
			GameManager.gold_total += 1
	GameManager.gold_collected = 0
	GameManager.gold_changed.emit(0, GameManager.gold_total)

func collect_gold(x: int, y: int) -> bool:
	if get_tile(x, y) != TileType.GOLD:
		return false
	set_tile(x, y, TileType.EMPTY)
	GameManager.collect_gold()
	return true
