extends CharacterBody2D

@export var move_speed := 50.0
var target: Node2D
var level: TileMapLayer

func _physics_process(delta: float) -> void:
	if not target:
		return
	
	var dir := (target.global_position - global_position).normalized()
	velocity = dir * move_speed
	
	# Ограничение: враг не может проходить сквозь кирпич/сталь
	# (упрощённо — move_and_slide с коллизией)
	move_and_slide()
