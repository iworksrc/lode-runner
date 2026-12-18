extends Node

@onready var score_label: Label = $UI/ScoreLabel
@onready var lives_label: Label = $UI/LivesLabel

func _ready() -> void:
	GameManager.gold_changed.connect(_on_gold_changed)
	_update_lives()

func _on_gold_changed(collected: int, total: int) -> void:
	score_label.text = "Gold: %d / %d" % [collected, total]

func _update_lives() -> void:
	lives_label.text = "Lives: %d" % GameManager.lives
