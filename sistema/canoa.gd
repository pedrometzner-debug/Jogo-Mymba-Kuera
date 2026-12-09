extends "res://alagamento/boiando.gd"
## Canoa que o player pode usar (Z perto dela). A posição é o centro da canoa.


func _ready() -> void:
	super()
	add_to_group("canoa")
