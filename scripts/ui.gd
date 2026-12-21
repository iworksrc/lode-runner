extends Node

@onready var score_label: Label = $ScoreLabel
@onready var lives_label: Label = $LivesLabel

func _ready() -> void:
	GameManager.gold_changed.connect(_on_gold_changed)
	GameManager.player_died.connect(_on_player_died)
	_update_lives()
	_update_gold(GameManager.gold_collected, GameManager.gold_total)

func _on_gold_changed(collected: int, total: int) -> void:
	_update_gold(collected, total)

func _update_gold(collected: int, total: int) -> void:
	score_label.text = "Gold: %d / %d" % [collected, total]

func _on_player_died() -> void:
	_update_lives()

func _update_lives() -> void:
	lives_label.text = "Lives: %d" % GameManager.lives
