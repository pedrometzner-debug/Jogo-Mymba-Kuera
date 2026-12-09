extends Area2D
## Porta (ou qualquer passagem). Quando o player está dentro desta área


## Cena pra onde a porta leva.
@export_file("*.tscn") var cena_destino := ""

@export var ponto_chegada := ""
## Pra onde o player fica virado quando chega.
@export_enum("down", "up", "side", "left", "right") var olhar_ao_chegar := "down"

## Mostra um "Z" quando o player está perto da porta.
@export var mostrar_dica := true
## Altura (em pixels) do "Z" acima do centro da porta. Negativo = abaixo.
@export var altura_dica := 24.0

var player_perto := false

@onready var dica: Label = $Dica


func _ready() -> void:
	dica.visible = false
	dica.position = Vector2(-dica.size.x / 2.0, -altura_dica)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_perto = true
		dica.visible = mostrar_dica


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player_perto = false
		dica.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if player_perto and event.is_action_pressed("entrar") and not event.is_echo():
		get_viewport().set_input_as_handled()
		Audio.sfx("porta_abrir", -6.0)
		Transicao.ir_para(cena_destino, ponto_chegada, olhar_ao_chegar)
