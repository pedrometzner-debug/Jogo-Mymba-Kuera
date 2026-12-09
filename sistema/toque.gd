extends CanvasLayer

## Controles de toque pro celular: direcional à esquerda e botões à direita.
## Cada botão aperta a mesma ação do teclado (Z, E, C, Shift, N, Esc).

## true mostra os controles também no computador (pra testar no editor)
const FORCAR := false

const COR := Color(1, 1, 1, 0.22)
const COR_BORDA := Color(1, 1, 1, 0.55)
const COR_APERTADO := Color(1, 0.85, 0.4, 0.5)

var ativo := false
var tela: Control
var modo := ""

# toques em andamento: índice do dedo -> nome do botão ("dir" = direcional)
var _dedos := {}
var _centro_dir := Vector2.ZERO
var _vetor := Vector2.ZERO


func _ready() -> void:
	layer = 64
	process_mode = Node.PROCESS_MODE_ALWAYS
	ativo = FORCAR or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	if not ativo:
		set_process(false)
		set_process_input(false)
		return
	tela = Control.new()
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.draw.connect(_desenhar)
	add_child(tela)


func _botoes() -> Dictionary:
	var t := tela.size
	var b := {}
	match modo:
		"jogo":
			b["dir"] = [Vector2(180, t.y - 180), 120.0, ""]
			b["entrar"] = [Vector2(t.x - 150, t.y - 160), 70.0, "Z"]
			b["correr"] = [Vector2(t.x - 320, t.y - 100), 50.0, "Correr"]
			b["rede"] = [Vector2(t.x - 300, t.y - 250), 46.0, "Rede"]
			b["laco"] = [Vector2(t.x - 150, t.y - 320), 46.0, "Laço"]
			b["ui_cancel"] = [Vector2(t.x - 150, 36), 28.0, "II"]
			b["caderno"] = [Vector2(t.x - 50, 32), 34.0, ""]
		"caderno":
			b["ui_cancel"] = [Vector2(t.x - 50, 36), 32.0, "X"]
		"pausado":
			b["entrar"] = [Vector2(t.x - 150, t.y - 160), 70.0, "Z"]
	return b


func _modo_atual() -> String:
	var cena := get_tree().current_scene
	if cena == null or cena.scene_file_path.begins_with("res://menu/") or Transicao.trocando:
		return ""
	if Dialogo.aberto or Pausa.aberta:
		return ""
	if Caderno.aberto:
		return "caderno"
	if get_tree().paused:
		return "pausado"
	return "jogo"


func _process(_delta: float) -> void:
	var m := _modo_atual()
	if m != modo:
		_soltar_tudo()
		modo = m
	tela.queue_redraw()


func _input(event: InputEvent) -> void:
	if modo == "":
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			var nome := _botao_em(e.position)
			if nome == "":
				return
			_dedos[e.index] = nome
			get_viewport().set_input_as_handled()
			if nome == "dir":
				_centro_dir = _botoes()["dir"][0]
				_mover(e.position)
			else:
				_apertar(nome, true)
		elif _dedos.has(e.index):
			var nome: String = _dedos[e.index]
			_dedos.erase(e.index)
			get_viewport().set_input_as_handled()
			if nome == "dir":
				_mover(_centro_dir)
			else:
				_apertar(nome, false)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if _dedos.get(d.index, "") == "dir":
			get_viewport().set_input_as_handled()
			_mover(d.position)


func _botao_em(p: Vector2) -> String:
	var b := _botoes()
	for nome in b:
		var folga := 1.6 if nome == "dir" else 1.25
		if p.distance_to(b[nome][0]) <= float(b[nome][1]) * folga:
			return nome
	return ""


func _apertar(acao: String, apertado: bool) -> void:
	if acao == "correr":
		if apertado:
			Input.action_press("correr")
		else:
			Input.action_release("correr")
		return
	var ev := InputEventAction.new()
	ev.action = acao
	ev.pressed = apertado
	Input.parse_input_event(ev)


func _mover(p: Vector2) -> void:
	var raio: float = _botoes().get("dir", [Vector2.ZERO, 120.0])[1]
	var v := (p - _centro_dir) / raio
	if v.length() > 1.0:
		v = v.normalized()
	if v.length() < 0.2:
		v = Vector2.ZERO
	_vetor = v
	_eixo("mover_direita", maxf(v.x, 0.0))
	_eixo("mover_esquerda", maxf(-v.x, 0.0))
	_eixo("mover_baixo", maxf(v.y, 0.0))
	_eixo("mover_cima", maxf(-v.y, 0.0))


func _eixo(acao: String, forca: float) -> void:
	if forca > 0.0:
		Input.action_press(acao, forca)
	else:
		Input.action_release(acao)


func _soltar_tudo() -> void:
	for i in _dedos:
		var nome: String = _dedos[i]
		if nome != "dir":
			_apertar(nome, false)
	_dedos.clear()
	_centro_dir = Vector2.ZERO
	_mover(Vector2.ZERO)


func _desenhar() -> void:
	var fonte := tela.get_theme_default_font()
	var apertados := _dedos.values()
	var b := _botoes()
	for nome in b:
		var c: Vector2 = b[nome][0]
		var r: float = b[nome][1]
		if nome == "caderno":
			continue
		if nome == "dir":
			tela.draw_circle(c, r, COR)
			tela.draw_arc(c, r, 0, TAU, 48, COR_BORDA, 3.0)
			tela.draw_circle(c + _vetor * r * 0.6, r * 0.4, COR_BORDA)
			continue
		tela.draw_circle(c, r, COR_APERTADO if nome in apertados else COR)
		tela.draw_arc(c, r, 0, TAU, 40, COR_BORDA, 3.0)
		var texto := String(b[nome][2])
		var tam := 30 if texto.length() <= 2 else 20
		var largura := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		tela.draw_string_outline(fonte, c + Vector2(-largura / 2.0, tam * 0.35), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color.BLACK)
		tela.draw_string(fonte, c + Vector2(-largura / 2.0, tam * 0.35), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color.WHITE)
