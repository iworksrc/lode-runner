class_name Level
extends TileMapLayer

enum TileType { EMPTY, BRICK, STEEL, LADDER, ROPE, GOLD, EXIT }

var grid: Array = []  # grid[y][x] = TileType
var hole_timers: Dictionary = {}  # {Vector2i: float}

const GRID_WIDTH := 32
const GRID_HEIGHT := 22
const HOLE_DURATION := 6.0

func _ready() -> void:
	_init_empty_grid()
	_load_demo_level()
	_render_all()

func _init_empty_grid() -> void:
	grid.clear()
	for y in GRID_HEIGHT:
		var row: Array = []
		row.resize(GRID_WIDTH)
		row.fill(TileType.EMPTY)
		grid.append(row)

func get_tile(x: int, y: int) -> int:
	if x < 0 or x >= GRID_WIDTH or y < 0 or y >= GRID_HEIGHT:
		return TileType.STEEL
	return grid[y][x]

func set_tile(x: int, y: int, type: int) -> void:
	grid[y][x] = type
	_update_visual(x, y)

func dig(x: int, y: int) -> bool:
	if get_tile(x, y) != TileType.BRICK:
		return false
	set_tile(x, y, TileType.EMPTY)
	hole_timers[Vector2i(x, y)] = HOLE_DURATION
	return true

func _process(delta: float) -> void:
	var to_restore: Array = []
	for pos in hole_timers:
		hole_timers[pos] -= delta
		if hole_timers[pos] <= 0:
			to_restore.append(pos)
	for pos in to_restore:
		hole_timers.erase(pos)
		set_tile(pos.x, pos.y, TileType.BRICK)

func _update_visual(x: int, y: int) -> void:
	var type: int = grid[y][x]
	if type == TileType.EMPTY:
		erase_cell(Vector2i(x, y))
	else:
		set_cell(Vector2i(x, y), 0, Vector2i(type, 0))


func _load_demo_level() -> void:
	# Пол по низу
	for x in GRID_WIDTH:
		set_tile(x, GRID_HEIGHT - 1, TileType.BRICK)
	# Пара платформ
	for x in range(4, 12):
		set_tile(x, 10, TileType.BRICK)
	for x in range(18, 26):
		set_tile(x, 8, TileType.BRICK)
	# Лестница
	for y in range(10, GRID_HEIGHT - 1):
		set_tile(6, y, TileType.LADDER)
	# Золото
	set_tile(10, 9, TileType.GOLD)
	set_tile(22, 7, TileType.GOLD)
	
	_count_gold()

func _count_gold() -> void:
	GameManager.gold_total = 0
	for y in GRID_HEIGHT:
		for x in GRID_WIDTH:
			if grid[y][x] == TileType.GOLD:
				GameManager.gold_total += 1
	GameManager.gold_collected = 0
	GameManager.gold_changed.emit(0, GameManager.gold_total)

func collect_gold(x: int, y: int) -> bool:
	if get_tile(x, y) != TileType.GOLD:
		return false
	set_tile(x, y, TileType.EMPTY)
	GameManager.collect_gold()
	return true

func _render_all() -> void:
	for y in GRID_HEIGHT:
		for x in GRID_WIDTH:
			_update_visual(x, y)
