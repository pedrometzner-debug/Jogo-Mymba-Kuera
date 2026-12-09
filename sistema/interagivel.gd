extends Area2D

## Área de interação: mostra um "Z" quando o player chega perto e emite `usado` ao apertar Z.
## Criada por código: Interagivel.criar(no_pai, raio, altura_dica)

signal usado

var ativo := true:
	set(v):
		ativo = v
		_atualizar_dica()
var raio := 20.0
var altura_dica := 26.0

var _perto := false
var _dica: Label


static func criar(pai: Node2D, r := 20.0, altura := 26.0):
	var a = load("res://sistema/interagivel.gd").new()
	a.raio = r
	a.altura_dica = altura
	pai.add_child(a)
	return a


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitorable = false
	var forma := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = raio
	forma.shape = c
	add_child(forma)

	_dica = Label.new()
	_dica.text = "Z"
	_dica.z_index = 20
	_dica.add_theme_font_size_override("font_size", 8)
	_dica.add_theme_color_override("font_outline_color", Color.BLACK)
	_dica.add_theme_constant_override("outline_size", 4)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.size = Vector2(16, 12)
	_dica.position = Vector2(-8, -altura_dica)
	add_child(_dica)
	_dica.visible = false

	body_entered.connect(func(b: Node2D) -> void:
		if b.is_in_group("player"):
			_perto = true
			_atualizar_dica())
	body_exited.connect(func(b: Node2D) -> void:
		if b.is_in_group("player"):
			_perto = false
			_atualizar_dica())


func _atualizar_dica() -> void:
	if _dica:
		_dica.visible = ativo and _perto


func _unhandled_input(event: InputEvent) -> void:
	if not (ativo and _perto) or event.is_echo():
		return
	if event.is_action_pressed("entrar") and Dialogo.livre():
		get_viewport().set_input_as_handled()
		usado.emit()
