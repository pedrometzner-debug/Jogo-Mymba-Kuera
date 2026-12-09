extends Control

## Tela de título: Continuar, Novo jogo, Linha do tempo, Jogo salvo, Como jogar, Área do professor, Opções, Créditos e Sair.

const LAGO: Texture2D = preload("res://menu/lago_faixa.png")
const AREIA: Texture2D = preload("res://menu/areia_faixa.png")
const CAPIVARA: Texture2D = preload("res://animais/sprites/capivara_walk.png")
const COR_TINTA := Color8(74, 33, 35)

var capivara: Sprite2D
var passo := 0.0
var botoes: Array[Button] = []
var menu: VBoxContainer
var painel: PanelContainer
var b_continuar: Button
var b_novo: Button
var b_salvo: Button
var b_apagar: Button
var b_voltar: Button
var b_opcoes: Button


func _ready() -> void:
	get_tree().paused = false
	Objetivos.limpar()
	Caderno.liberado = false
	Caderno.icone.visible = false
	Resgate.texto.visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo()
	_menu()


func _faixa(tex: Texture2D, y: float, altura: float) -> void:
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_TILE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.anchor_right = 1.0
	r.offset_top = y
	r.offset_bottom = y + altura
	add_child(r)


func _fundo() -> void:
	var g := Gradient.new()
	g.set_color(0, Color8(42, 50, 92))
	g.set_color(1, Color8(240, 168, 116))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var ceu := TextureRect.new()
	ceu.texture = gt
	ceu.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ceu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(ceu)
	var mata := ColorRect.new()
	mata.color = Color8(46, 84, 60)
	mata.anchor_right = 1.0
	mata.offset_top = 380
	mata.offset_bottom = 420
	add_child(mata)
	_faixa(LAGO, 400, 160)
	var chao := ColorRect.new()
	chao.color = Color8(255, 217, 179)
	chao.anchor_right = 1.0
	chao.anchor_bottom = 1.0
	chao.offset_top = 600
	add_child(chao)
	_faixa(AREIA, 540, 106)
	capivara = Sprite2D.new()
	capivara.texture = CAPIVARA
	capivara.hframes = 4
	capivara.vframes = 3
	capivara.frame = 8
	capivara.scale = Vector2(3, 3)
	capivara.position = Vector2(-60, 640)
	add_child(capivara)


func _botao(t: String, pai: Control) -> Button:
	var b := Button.new()
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pai.add_child(b)
	b.text = t
	b.custom_minimum_size = Vector2(300, 48)
	b.add_theme_font_size_override("font_size", 22)
	for estado in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color8(250, 236, 205) if estado != "disabled" else Color8(200, 190, 170)
		if estado in ["hover", "focus"]:
			s.bg_color = Color8(255, 248, 225)
		s.border_color = COR_TINTA if estado != "focus" else Color8(196, 86, 50)
		s.set_border_width_all(3 if estado != "focus" else 5)
		s.set_corner_radius_all(6)
		b.add_theme_stylebox_override(estado, s)
	b.pressed.connect(Audio.sfx.bind("avancar", -8.0))
	b.add_theme_color_override("font_color", COR_TINTA)
	b.add_theme_color_override("font_hover_color", COR_TINTA)
	b.add_theme_color_override("font_focus_color", COR_TINTA)
	b.add_theme_color_override("font_pressed_color", COR_TINTA)
	b.add_theme_color_override("font_disabled_color", Color8(140, 120, 110))
	botoes.append(b)
	return b


func _rotulo(t: String, tam: int, cor: Color, contorno := 8) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", COR_TINTA)
	l.add_theme_constant_override("outline_size", contorno)
	return l


func _menu() -> void:
	menu = VBoxContainer.new()
	menu.add_theme_constant_override("separation", 10)
	menu.set_anchors_preset(Control.PRESET_CENTER_TOP)
	menu.offset_left = -330
	menu.offset_right = 330
	menu.offset_top = 30
	add_child(menu)
	menu.add_child(_rotulo("MYMBA KUERA", 72, Color8(255, 236, 190), 14))
	menu.add_child(_rotulo("Santa Helena - PR, 1982: a água sobe e os bichos precisam de ajuda", 20, Color.WHITE, 6))
	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 8)
	menu.add_child(espaco)

	var info := Historia.info_salvo()
	var grade := GridContainer.new()
	grade.columns = 2
	grade.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grade.add_theme_constant_override("h_separation", 16)
	grade.add_theme_constant_override("v_separation", 10)
	menu.add_child(grade)
	b_continuar = _botao("Continuar", grade)
	b_continuar.disabled = info.is_empty()
	b_continuar.pressed.connect(_continuar)
	_botao("Como jogar", grade).pressed.connect(_abrir_tela.bind(preload("res://menu/tela_tutorial.gd")))
	b_novo = _botao("Novo jogo", grade)
	b_novo.pressed.connect(_novo)
	_botao("Área do professor", grade).pressed.connect(_abrir_tela.bind(preload("res://menu/tela_professor.gd")))
	var b_linha := _botao("Linha do tempo", grade)
	b_linha.disabled = info.is_empty()
	b_linha.pressed.connect(_linha)
	b_opcoes = _botao("Opções", grade)
	b_opcoes.pressed.connect(_abrir_tela.bind(preload("res://menu/tela_opcoes.gd")))
	b_salvo = _botao("Jogo salvo", grade)
	b_salvo.disabled = info.is_empty()
	b_salvo.pressed.connect(_abrir_salvo)
	_botao("Créditos", grade).pressed.connect(_abrir_tela.bind(preload("res://menu/tela_creditos.gd")))
	var sair := _botao("Sair", menu)
	sair.pressed.connect(func() -> void: get_tree().quit())
	if not info.is_empty():
		var quem := ("Agente %s  ·  " % String(info["nome"])) if String(info["nome"]) != "" else ""
		menu.add_child(_rotulo("Jogo salvo: %s%s" % [quem, _nome_fase(int(info["fase"]))], 18, Color.WHITE, 5))

	if info.is_empty():
		b_novo.grab_focus()
	else:
		b_continuar.grab_focus()
		_montar_salvo(info)


## Abre uma tela por cima do menu; ela avisa quando fecha (voltou / terminou).
func _abrir_tela(script: GDScript) -> Control:
	var tela := script.new() as Control
	_mostrar_tela(tela)
	return tela


func _mostrar_tela(tela: Control) -> void:
	var foco := get_viewport().gui_get_focus_owner()
	menu.visible = false
	add_child(tela)
	for sinal in ["voltou", "terminou"]:
		if tela.has_signal(sinal):
			tela.connect(sinal, _fechar_tela.bind(tela, foco))


func _fechar_tela(tela: Control, foco: Control) -> void:
	if not is_instance_valid(tela) or tela.is_queued_for_deletion():
		return
	tela.queue_free()
	menu.visible = true
	if is_instance_valid(foco):
		foco.grab_focus()


func _linha() -> void:
	if not Historia.carregar():
		return
	var tela := preload("res://menu/tela_linha.gd").new() as Control
	_mostrar_tela(tela)
	tela.connect("escolheu", _jogar_fase)


func _jogar_fase(n: int) -> void:
	_travar()
	Historia.jogar_fase(n)


func _nome_fase(n: int) -> String:
	return "Fase %d - %s" % [n, Caderno.NOME_FASE.get(n, "")]


func _painel() -> PanelContainer:
	var pc := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color8(250, 236, 205)
	s.border_color = COR_TINTA
	s.set_border_width_all(4)
	s.set_corner_radius_all(8)
	s.set_content_margin_all(28)
	pc.add_theme_stylebox_override("panel", s)
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pc.grow_vertical = Control.GROW_DIRECTION_BOTH
	pc.visible = false
	add_child(pc)
	return pc


func _montar_salvo(info: Dictionary) -> void:
	painel = _painel()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	painel.add_child(v)
	v.add_child(_rotulo("JOGO SALVO", 34, COR_TINTA, 0))
	v.add_child(_rotulo(_nome_fase(int(info["fase"])), 22, Color8(153, 78, 74), 0))
	var d: Dictionary = info["data"]
	if not d.is_empty():
		v.add_child(_rotulo("Salvo em %02d/%02d/%d às %02d:%02d" % [int(d["day"]), int(d["month"]), int(d["year"]),
			int(d["hour"]), int(d["minute"])], 18, COR_TINTA, 0))
	v.add_child(_rotulo("Palavras em guarani aprendidas: %d" % int(info["palavras"]), 18, COR_TINTA, 0))
	v.add_child(_rotulo("Memórias guardadas no caderno: %d" % int(info["memorias"]), 18, COR_TINTA, 0))
	if int(info["animais"]) > 0:
		v.add_child(_rotulo("Animais catalogados no resgate: %d" % int(info["animais"]), 18, COR_TINTA, 0))
	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 8)
	v.add_child(espaco)
	b_apagar = _botao("Apagar jogo salvo", v)
	b_apagar.pressed.connect(_apagar)
	b_voltar = _botao("Voltar", v)
	b_voltar.pressed.connect(_fechar_salvo)


func _abrir_salvo() -> void:
	menu.visible = false
	painel.visible = true
	b_voltar.grab_focus()


func _fechar_salvo() -> void:
	painel.visible = false
	menu.visible = true
	b_salvo.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if painel and painel.visible:
		_fechar_salvo()
		get_viewport().set_input_as_handled()


func _apagar() -> void:
	var r: int = await Dialogo.escolher("", "Apagar o jogo salvo e o que foi escrito no caderno? Não dá pra desfazer.",
		["Sim, apagar", "Não"])
	if r != 0:
		b_voltar.grab_focus()
		return
	Historia.apagar_salvo()
	Caderno.apagar_texto()
	get_tree().reload_current_scene()


func _process(delta: float) -> void:
	passo += delta
	capivara.position.x += 50.0 * delta
	capivara.frame = 8 + int(passo * 6.0) % 4
	if capivara.position.x > size.x + 60:
		capivara.position.x = -60


func _travar() -> void:
	for b in botoes:
		b.disabled = true


func _continuar() -> void:
	if not Historia.carregar():
		return
	_travar()
	Historia.comecar_fase()


func _novo() -> void:
	if Historia.tem_jogo_salvo():
		var r: int = await Dialogo.escolher("", "Começar um jogo novo apaga o jogo salvo e o que foi escrito no caderno. Tem certeza?",
			["Sim, começar de novo", "Não"])
		if r != 0:
			b_novo.grab_focus()
			return
	var tela := preload("res://menu/tela_agente.gd").new() as Control
	_mostrar_tela(tela)
	tela.connect("confirmado", _agente_escolhido.bind(tela))


func _agente_escolhido(agente: String, nome: String, tela: Control) -> void:
	tela.queue_free()
	Historia.novo_jogo()
	Historia.agente = agente
	Historia.nome_jogador = nome
	Caderno.apagar_texto()
	Resgate.ja_resgatados.clear()
	Resgate.total = 0
	Historia.salvar()
	var tut := preload("res://menu/tela_tutorial.gd").new()
	tut.texto_final = "Começar a jornada"
	add_child(tut)
	tut.terminou.connect(_comecar_jornada.bind(tut))


func _comecar_jornada(tut: Control) -> void:
	if tut.is_queued_for_deletion():
		return
	tut.queue_free()
	_travar()
	Historia.comecar_fase()
