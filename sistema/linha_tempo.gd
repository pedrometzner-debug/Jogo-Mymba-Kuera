extends CanvasLayer

## Linha do tempo: arrastar os cartões para trocar de lugar e conferir a ordem.

signal concluido(de_primeira: bool)

const COR_TINTA := Color8(74, 33, 35)
const COR_LAPIS := Color8(153, 78, 74)
const COR_PAPEL := Color8(247, 219, 198)
const COR_CERTO := Color8(47, 125, 58)
const COR_ERRADO := Color8(190, 60, 50)
const TAM := Vector2(160, 250)
const Y := 190.0

## na ordem certa: [quando, o que aconteceu]
const CARTOES := [
	["Anos 1950-60", "Chegam colonos do Sul para abrir sítios e vilas na beira do rio."],
	["1973", "Brasil e Paraguai assinam o Tratado de Itaipu."],
	["1978-1981", "Desapropriações e protestos dos agricultores por um preço justo."],
	["1982", "A comunidade de Jacutinga é levada para o Ocoy."],
	["13/10/1982", "As comportas são fechadas e o lago começa a encher."],
	["Out.-nov. 1982", "A Operação Mymba Kuera resgata os animais ilhados."],
	["Hoje", "Lago, refúgio biológico e comunidades Avá-Guarani na região."],
]

var raiz: Control
var nos: Array = []
var ordem: Array = []
var dica: RichTextLabel
var botao: Button
var arrastando := -1
var desvio := Vector2.ZERO
var tentativas := 0
var pronto := false


func _ready() -> void:
	layer = 58
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	for i in CARTOES.size():
		ordem.append(i)
	while _tudo_certo():
		ordem.shuffle()
	_montar()
	_arrumar(false)


func _estilo(cor: Color, borda: Color, largura := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(6)
	return s


func _rotulo(t: String, tam: int, cor: Color, pos: Vector2, pai: Control, larg := 0.0) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if larg > 0.0:
		l.custom_minimum_size = Vector2(larg, 0)
		l.size = Vector2(larg, 0)
	pai.add_child(l)
	return l


func _texto(t: String, tam: int, cor: Color, pos: Vector2, pai: Control, larg: float) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("normal_font_size", tam)
	l.add_theme_color_override("default_color", cor)
	l.position = pos
	l.custom_minimum_size = Vector2(larg, 0)
	l.size = Vector2(larg, 0)
	l.text = t
	pai.add_child(l)
	return l



func _vaga(k: int) -> Vector2:
	return Vector2(44 + k * (TAM.x + 12), Y)


func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.7)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	raiz = Control.new()
	raiz.size = Vector2(1280, 720)
	raiz.position = ((get_viewport().get_visible_rect().size - raiz.size) / 2.0).floor()
	add_child(raiz)
	var papel := Panel.new()
	papel.position = Vector2(16, 40)
	papel.size = Vector2(1248, 620)
	papel.add_theme_stylebox_override("panel", _estilo(COR_PAPEL, COR_TINTA, 6))
	papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(papel)
	_rotulo("Diário do Agente - Linha do tempo", 28, COR_TINTA, Vector2(44, 64), raiz)
	_rotulo("Arraste os cartões para colocar os acontecimentos em ordem, do mais antigo ao mais recente.", 18, COR_LAPIS, Vector2(44, 106), raiz)
	_rotulo("mais antigo", 16, COR_LAPIS, Vector2(44, 150), raiz)
	var seta := _rotulo("mais recente  >", 16, COR_LAPIS, Vector2(1100, 150), raiz)
	seta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var traco := ColorRect.new()
	traco.color = COR_LAPIS
	traco.position = Vector2(150, 160)
	traco.size = Vector2(940, 2)
	raiz.add_child(traco)
	for k in CARTOES.size():
		var vaga := Panel.new()
		vaga.position = _vaga(k)
		vaga.size = TAM
		vaga.add_theme_stylebox_override("panel", _estilo(Color(0, 0, 0, 0.06), Color(0, 0, 0, 0.15), 2))
		vaga.mouse_filter = Control.MOUSE_FILTER_IGNORE
		raiz.add_child(vaga)
	for i in CARTOES.size():
		nos.append(_cartao(i))
	dica = _texto("", 20, COR_LAPIS, Vector2(44, 470), raiz, 1190)
	botao = Button.new()
	botao.text = "Conferir"
	botao.add_theme_font_size_override("font_size", 24)
	botao.position = Vector2(560, 570)
	botao.size = Vector2(160, 50)
	botao.pressed.connect(_conferir)
	raiz.add_child(botao)


func _cartao(i: int) -> Panel:
	var c: Array = CARTOES[i]
	var b := Panel.new()
	b.size = TAM
	b.pivot_offset = TAM / 2.0
	b.add_theme_stylebox_override("panel", _estilo(Color8(255, 246, 232), COR_TINTA, 3))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	raiz.add_child(b)
	var q := _rotulo(c[0], 20, COR_TINTA, Vector2(8, 12), b, TAM.x - 16)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto("[center]%s[/center]" % c[1], 16, COR_TINTA, Vector2(8, 62), b, TAM.x - 16)
	b.gui_input.connect(_clique.bind(i))
	return b


func _arrumar(animar: bool) -> void:
	for k in ordem.size():
		var b: Panel = nos[ordem[k]]
		if animar:
			var tw := create_tween()
			tw.tween_property(b, "position", _vaga(k), 0.2)
		else:
			b.position = _vaga(k)


func _clique(ev: InputEvent, i: int) -> void:
	var mb := ev as InputEventMouseButton
	if mb == null or pronto or arrastando >= 0:
		return
	if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
		arrastando = i
		var b: Panel = nos[i]
		desvio = b.position - raiz.get_local_mouse_position()
		b.move_to_front()
		b.scale = Vector2(1.06, 1.06)
		_cor(b, Color8(255, 246, 232), COR_TINTA)


func _input(event: InputEvent) -> void:
	if arrastando < 0:
		return
	var b: Panel = nos[arrastando]
	if event is InputEventMouseMotion:
		b.position = raiz.get_local_mouse_position() + desvio
	var mb := event as InputEventMouseButton
	if mb and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
		var i := arrastando
		arrastando = -1
		b.scale = Vector2.ONE
		var cx := b.position.x + TAM.x / 2.0
		var alvo := clampi(roundi((cx - 44.0 - TAM.x / 2.0) / (TAM.x + 12.0)), 0, ordem.size() - 1)
		var de := ordem.find(i)
		ordem[de] = ordem[alvo]
		ordem[alvo] = i
		_arrumar(true)


func _cor(b: Panel, fundo: Color, borda: Color) -> void:
	b.add_theme_stylebox_override("panel", _estilo(fundo, borda, 3))


func _tudo_certo() -> bool:
	for k in ordem.size():
		if ordem[k] != k:
			return false
	return true


func _conferir() -> void:
	if pronto:
		get_tree().paused = false
		concluido.emit(tentativas == 1)
		queue_free()
		return
	tentativas += 1
	var certos := 0
	for k in ordem.size():
		var b: Panel = nos[ordem[k]]
		if ordem[k] == k:
			certos += 1
			_cor(b, Color8(220, 245, 220), COR_CERTO)
		else:
			_cor(b, Color8(255, 225, 220), COR_ERRADO)
	if certos == ordem.size():
		Audio.sfx("acerto", -4.0)
		pronto = true
		dica.text = "Linha do tempo completa! Os acontecimentos têm uma ordem: um leva ao outro."
		dica.add_theme_color_override("default_color", COR_CERTO)
		botao.text = "Continuar"
	else:
		Audio.sfx("erro", -6.0)
		dica.text = "%d de %d no lugar certo. Os vermelhos estão fora de ordem: olhe as datas e troque de lugar." % [certos, ordem.size()]
		dica.add_theme_color_override("default_color", COR_ERRADO)
