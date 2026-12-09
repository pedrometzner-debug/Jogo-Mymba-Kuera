extends Sprite2D

@export var quadros_por_segundo := 4.0
@export var balanco := 1.0

var t := 0.0


func _ready() -> void:
	t = randf() * 10.0


func _process(delta: float) -> void:
	t += delta
	if hframes > 1:
		frame = int(t * quadros_por_segundo) % hframes
	offset.y = round(sin(t * 1.8) * balanco)
