extends Node2D

## Só existe no jogo quando a fase da história está na lista.
@export var fases: Array[int] = [2]


func _ready() -> void:
	if not Historia.fase in fases:
		queue_free()
