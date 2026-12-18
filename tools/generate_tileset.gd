@tool
extends EditorScript

const TILE := 16
const COLS := 8
const ROWS := 1

# Цвета в стиле ZX Spectrum
const COL_BG := Color(0, 0, 0, 0)          # прозрачный фон
const COL_BRICK := Color(0.8, 0.2, 0.2)    # кирпич — красный
const COL_STEEL := Color(0.7, 0.7, 0.7)    # сталь — серый
const COL_LADDER := Color(0.9, 0.7, 0.2)   # лестница — жёлтый
const COL_ROPE := Color(0.6, 0.4, 0.2)     # канат — коричневый
const COL_GOLD := Color(1.0, 0.9, 0.1)     # золото — ярко-жёлтый
const COL_EXIT := Color(0.2, 0.9, 0.9)     # выход — голубой
const COL_PLAYER := Color(0.2, 0.9, 0.2)   # игрок — зелёный

func _init() -> void:
	var img := Image.create(COLS * TILE, ROWS * TILE, false, Image.FORMAT_RGBA8)
	img.fill(COL_BG)
	
	# Индекс 0: пусто (прозрачный)
	# Индекс 1: кирпич
	_draw_brick(img, 1)
	# Индекс 2: сталь
	_draw_steel(img, 2)
	# Индекс 3: лестница
	_draw_ladder(img, 3)
	# Индекс 4: канат
	_draw_rope(img, 4)
	# Индекс 5: золото
	_draw_gold(img, 5)
	# Индекс 6: выход
	_draw_exit(img, 6)
	# Индекс 7: игрок
	_draw_player(img, 7)
	
	var err := img.save_png("res://assets/tileset.png")
	if err == OK:
		print("tileset.png сохранён")
	else:
		print("Ошибка сохранения: ", err)

func _draw_brick(img: Image, col: int) -> void:
	var ox := col * TILE
	for y in TILE:
		for x in TILE:
			var is_mortar := (y % 4 == 0) or ((x + (y / 4) * 8) % 8 == 0)
			img.set_pixel(ox + x, y, COL_BG if is_mortar else COL_BRICK)

func _draw_steel(img: Image, col: int) -> void:
	var ox := col * TILE
	for y in TILE:
		for x in TILE:
			var border := x == 0 or y == 0 or x == TILE - 1 or y == TILE - 1
			img.set_pixel(ox + x, y, COL_STEEL if border else COL_STEEL.darkened(0.2))

func _draw_ladder(img: Image, col: int) -> void:
	var ox := col * TILE
	for y in TILE:
		for x in TILE:
			var rail := x == 3 or x == TILE - 4
			var rung := y % 4 == 0
			if rail or rung:
				img.set_pixel(ox + x, y, COL_LADDER)

func _draw_rope(img: Image, col: int) -> void:
	var ox := col * TILE
	for y in TILE:
		for x in TILE:
			if abs(x - TILE / 2) <= 1 and y % 2 == 0:
				img.set_pixel(ox + x, y, COL_ROPE)

func _draw_gold(img: Image, col: int) -> void:
	var ox := col * TILE
	var cx := TILE / 2
	var cy := TILE / 2
	for y in TILE:
		for x in TILE:
			var dx := x - cx
			var dy := y - cy
			if dx * dx + dy * dy <= 25:
				img.set_pixel(ox + x, y, COL_GOLD)

func _draw_exit(img: Image, col: int) -> void:
	var ox := col * TILE
	for y in TILE:
		for x in TILE:
			var border := x == 0 or y == 0 or x == TILE - 1 or y == TILE - 1
			if border:
				img.set_pixel(ox + x, y, COL_EXIT)

func _draw_player(img: Image, col: int) -> void:
	var ox := col * TILE
	var cx := TILE / 2
	var cy := TILE / 2
	for y in TILE:
		for x in TILE:
			var dx := x - cx
			var dy := y - cy
			if dx * dx + dy * dy <= 36:
				img.set_pixel(ox + x, y, COL_PLAYER)
