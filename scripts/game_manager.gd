extends Node

var current_level: int = 1
var score: int = 0
var lives: int = 3
var gold_collected: int = 0
var gold_total: int = 0

signal gold_changed(collected: int, total: int)
signal level_complete
signal player_died

func reset_level() -> void:
	gold_collected = 0
	gold_total = 0

func collect_gold() -> void:
	gold_collected += 1
	gold_changed.emit(gold_collected, gold_total)
	if gold_collected >= gold_total:
		level_complete.emit()


func kill_player() -> void:
	lives -= 1
	player_died.emit()
