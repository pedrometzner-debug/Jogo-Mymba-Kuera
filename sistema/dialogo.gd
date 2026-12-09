extends CanvasLayer

## Caixa de diálogo. Uso: await Dialogo.falar([["Seu Verá", "Olá!"], ["", "Narração..."]])
## Z, Espaço ou Enter avança. Palavras em [g]...[/g] aparecem destacadas.

signal terminou
signal _avancou
signal _escolheu(i: int)

const COR_PAPEL := Color8(247, 219, 198)
const COR_TINTA := Color8(74, 33, 35)
const COR_BORDA := Color8(138, 84, 48)
const COR_GUARANI := "#2f7d3a"
const VELOCIDADE := 45.0

var aberto := false
var _digitando := false
var _vis := 0.0
var _fechou_frame := -100

var caixa: Control
var nome_caixa: PanelContainer
var nome: Label
var texto: RichTextLabel
var seta: Label
var opcoes: PanelContainer
var lista_opcoes: VBoxContainer
var _botoes: Array[Button] = []
var _sel := -1
var _mostrou_ms := 0


func _ready() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	_montar()
	caixa.visible = false


func _estilo(fundo: Color, borda: Color, largura: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_content_margin_all(16)
	return s


func _montar() -> void:
	caixa = Control.new()
	caixa.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	caixa.offset_left = 140
	caixa.offset_right = -140
	caixa.offset_top = -170
	caixa.offset_bottom = -24
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caixa)

	var painel := PanelContainer.new()
	painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	painel.add_theme_stylebox_override("panel", _estilo(COR_PAPEL, COR_TINTA, 4))
	caixa.add_child(painel)

	texto = RichTextLabel.new()
	texto.bbcode_enabled = true
	texto.scroll_active = false
	texto.add_theme_font_size_override("normal_font_size", 24)
	texto.add_theme_color_override("default_color", COR_TINTA)
	painel.add_child(texto)

	nome_caixa = PanelContainer.new()
	var s := _estilo(COR_BORDA, COR_TINTA, 3)
	s.set_content_margin_all(6)
	s.content_margin_left = 14
	s.content_margin_right = 14
	nome_caixa.add_theme_stylebox_override("panel", s)
	nome_caixa.position = Vector2(16, -38)
	caixa.add_child(nome_caixa)
	nome = Label.new()
	nome.add_theme_font_size_override("font_size", 20)
	nome.add_theme_color_override("font_color", COR_PAPEL)
	nome_caixa.add_child(nome)

	seta = Label.new()
	seta.text = "Z"
	seta.add_theme_font_size_override("font_size", 18)
	seta.add_theme_color_override("font_color", COR_BORDA)
	seta.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	seta.offset_left = -34
	seta.offset_top = -34
	seta.offset_right = -14
	seta.offset_bottom = -10
	caixa.add_child(seta)

	opcoes = PanelContainer.new()
	var so := _estilo(COR_PAPEL, COR_TINTA, 4)
	so.set_content_margin_all(10)
	opcoes.add_theme_stylebox_override("panel", so)
	opcoes.visible = false
	caixa.add_child(opcoes)
	lista_opcoes = VBoxContainer.new()
	lista_opcoes.add_theme_constant_override("separation", 6)
	opcoes.add_child(lista_opcoes)


## Pode receber Array de [quem, texto] ou só textos (narração).
func falar(falas: Array) -> void:
	while aberto:
		await terminou
	aberto = true
	var estava_pausado := get_tree().paused
	get_tree().paused = true
	caixa.visible = true
	for f in falas:
		if f is Array:
			_mostrar(f[0], f[1])
		else:
			_mostrar("", str(f))
		await _avancou
	caixa.visible = false
	aberto = false
	_fechou_frame = Engine.get_process_frames()
	get_tree().paused = estava_pausado
	terminou.emit()


## Mostra uma pergunta com opções. Devolve o índice escolhido (W/S ou setas + Z, ou mouse).
func escolher(quem: String, pergunta: String, alternativas: Array) -> int:
	while aberto:
		await terminou
	aberto = true
	var estava_pausado := get_tree().paused
	get_tree().paused = true
	caixa.visible = true
	_mostrar(quem, pergunta)
	_terminar_linha()
	for b in _botoes:
		b.queue_free()
	_botoes.clear()
	for i in alternativas.size():
		var b := Button.new()
		b.text = str(alternativas[i])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func() -> void: _escolheu.emit(i))
		b.mouse_entered.connect(_selecionar.bind(i))
		lista_opcoes.add_child(b)
		_botoes.append(b)
	opcoes.visible = true
	_selecionar(0)
	await get_tree().process_frame
	opcoes.reset_size()
	opcoes.position = Vector2(caixa.size.x - opcoes.size.x, -opcoes.size.y - 14)
	var escolha: int = await _escolheu
	opcoes.visible = false
	_sel = -1
	caixa.visible = false
	aberto = false
	_fechou_frame = Engine.get_process_frames()
	get_tree().paused = estava_pausado
	terminou.emit()
	return escolha


func _selecionar(i: int) -> void:
	if _sel >= 0 and _sel != i:
		Audio.sfx("mover", -10.0)
	_sel = i
	for j in _botoes.size():
		var b := _botoes[j]
		var cor := COR_BORDA if j == i else COR_PAPEL
		var st := _estilo(cor, COR_TINTA, 2)
		st.set_content_margin_all(8)
		for estado in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(estado, st)
		var fonte := COR_PAPEL if j == i else COR_TINTA
		for c in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, fonte)


## Evita que o mesmo Z que fechou a caixa abra outra conversa.
func livre() -> bool:
	return not aberto and Engine.get_process_frames() - _fechou_frame > 2


func _mostrar(quem: String, t: String) -> void:
	nome_caixa.visible = quem != ""
	nome.text = quem
	Historia.conhecer(quem)
	texto.text = t.replace("[g]", "[color=%s]" % COR_GUARANI).replace("[/g]", "[/color]")
	texto.visible_characters = 0
	_mostrou_ms = Time.get_ticks_msec()
	_vis = 0.0
	_digitando = true
	seta.visible = false


func _process(delta: float) -> void:
	if not aberto:
		return
	if _digitando:
		var antes := texto.visible_characters
		_vis += delta * VELOCIDADE
		texto.visible_characters = int(_vis)
		if texto.visible_characters > antes and texto.visible_characters % 3 == 0:
			Audio.sfx("texto", -18.0, 0.12)
		if texto.visible_characters >= texto.get_total_character_count():
			_terminar_linha()
	else:
		seta.visible = fmod(Time.get_ticks_msec() / 400.0, 2.0) < 1.0


func _terminar_linha() -> void:
	_digitando = false
	texto.visible_characters = -1


func _input(event: InputEvent) -> void:
	if not aberto or event.is_echo():
		return
	if _sel >= 0:
		if event.is_action_pressed("ui_up") or event.is_action_pressed("mover_cima"):
			_selecionar(wrapi(_sel - 1, 0, _botoes.size()))
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("ui_down") or event.is_action_pressed("mover_baixo"):
			_selecionar(wrapi(_sel + 1, 0, _botoes.size()))
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("entrar") or event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			Audio.sfx("confirmar", -8.0)
			_escolheu.emit(_sel)
		return
	var apertou: bool = event.is_action_pressed("entrar") or event.is_action_pressed("ui_accept")
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and Time.get_ticks_msec() - _mostrou_ms > 250:
		apertou = true
	if not apertou:
		return
	get_viewport().set_input_as_handled()
	if _digitando:
		_terminar_linha()
	else:
		Audio.sfx("avancar", -12.0)
		_avancou.emit()
