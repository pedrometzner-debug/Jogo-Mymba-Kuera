extends Area2D

## Saída pela borda do mapa: troca de cena quando o player encosta.

@export_file("*.tscn") var cena_destino := ""
@export var ponto_chegada := ""
@export_enum("down", "up", "left", "right") var olhar_ao_chegar := "right"
@export var tamanho := Vector2(12, 64):
	set(v):
		tamanho = v
		if is_node_ready():
			_aplicar_tamanho()

@onready var forma: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_aplicar_tamanho()
	body_entered.connect(_on_body_entered)


func _aplicar_tamanho() -> void:
	var r := RectangleShape2D.new()
	r.size = tamanho
	forma.shape = r


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		Transicao.ir_para(cena_destino, ponto_chegada, olhar_ao_chegar)
