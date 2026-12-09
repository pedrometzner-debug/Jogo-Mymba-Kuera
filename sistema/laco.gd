extends Node2D

signal terminou

const COR_CORDA := Color8(150, 96, 48)
const COR_SOMBRA := Color8(70, 40, 20)

var dono: Node2D
var direcao := Vector2.DOWN
var alcance := 72.0
var velocidade_ida := 200.0
var velocidade_volta := 110.0

var distancia := 0.0
var estado := "indo"
var preso = null
var forma := CircleShape2D.new()


func _ready() -> void:
	top_level = true
	z_index = 5
	forma.radius = 6.0


func _mao() -> Vector2:
	return dono.global_position + Vector2(0, -8) + direcao * 6.0


func _ponta() -> Vector2:
	return _mao() + direcao * distancia


func _physics_process(delta: float) -> void:
	match estado:
		"indo":
			distancia += velocidade_ida * delta
			var bicho = _procurar_bicho()
			if bicho and bicho.has_method("tentar") and not bicho.tentar("laco"):
				estado = "voltando"
			elif bicho:
				preso = bicho
				preso.prender()
				estado = "puxando"
			elif distancia >= alcance:
				distancia = alcance
				estado = "voltando"
		"puxando":
			distancia -= velocidade_volta * delta
			if is_instance_valid(preso):
				preso.global_position = _ponta() + Vector2(0, 8)
			if distancia <= 8.0:
				if is_instance_valid(preso):
					preso.resgatar()
				_acabar()
				return
		"voltando":
			distancia -= velocidade_ida * delta
			if distancia <= 0.0:
				_acabar()
				return
	queue_redraw()


func _procurar_bicho() -> Node2D:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = forma
	q.transform = Transform2D(0, _ponta())
	q.exclude = [dono.get_rid()]
	q.collision_mask = 1  # ignora a terra do barco (camada 2)
	for r in get_world_2d().direct_space_state.intersect_shape(q, 8):
		var corpo = r.collider
		if corpo is Node and corpo.is_in_group("resgatavel"):
			return corpo
	return null


func _acabar() -> void:
	terminou.emit()
	queue_free()


func _draw() -> void:
	var a := _mao()
	var b := _ponta()
	draw_line(a + Vector2(0, 1), b + Vector2(0, 1), COR_SOMBRA, 1.0)
	draw_line(a, b, COR_CORDA, 1.0)
	if estado != "puxando":
		draw_arc(b + direcao * 3.0, 3.5, 0, TAU, 12, COR_SOMBRA, 2.0)
		draw_arc(b + direcao * 3.0, 3.5, 0, TAU, 12, COR_CORDA, 1.0)
