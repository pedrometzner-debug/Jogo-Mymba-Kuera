extends Control

## "Como jogar": cartões com as teclas do jogo, Anterior / Próximo / Pular tutorial.

signal terminou

const UI := preload("res://menu/ui.gd")
const PASTA := "res://player/skins/%s/%s.png"

## [tecla, título, texto, folha do personagem ("" = outra imagem), quadro]
const CARTOES := [
	["W A S D  ou  SETAS", "Mover", "Use as setas ou W, A, S, D para caminhar e explorar cada cenário.", "Walk", 1],
	["SHIFT", "Correr", "Segure Shift enquanto anda para correr. Na Fase 4, a água não espera!", "Run", 2],
	["Z", "Interagir", "Chegue perto de pessoas, objetos e portas e aperte Z para conversar, pegar, entrar e passar as falas.", "Idle", 0],
	["E", "Rede", "No resgate, a rede pega os animais pequenos que estão bem na sua frente.", "Catching Insect", 3],
	["C", "Laço", "O laço alcança mais longe: use nos animais grandes. Acerte a barra verde na hora certa!", "Throwing items", 2],
	["N", "Diário de Campo", "Abra o caderno: anotações, memórias, pessoas, animais, palavras em guarani e seu progresso. Clique nas abas.", "", 0],
	["ESC", "Pausa", "Pare o jogo, ajuste o volume ou volte ao menu quando precisar.", "", 0],
]

var i := 0
var imagem: TextureRect
var tecla: Label
var titulo: Label
var texto: Label
var pontos: Array[Panel] = []
var anterior: Button
var proximo: Button
## Texto do último botão (no Novo jogo é "Começar a jornada").
var texto_final := "Fechar"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI.fundo(self)
	var volta := UI.cabecalho(self, "Como jogar", "Prepare-se para a jornada")
	volta.pressed.connect(func() -> void: terminou.emit())
	var pular := UI.botao("Pular tutorial")
	pular.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pular.offset_left = -250
	pular.offset_right = -48
	pular.offset_top = 40
	pular.pressed.connect(func() -> void: terminou.emit())
	add_child(pular)

	var cartao := UI.cartao()
	cartao.set_anchors_preset(Control.PRESET_CENTER)
	cartao.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cartao.grow_vertical = Control.GROW_DIRECTION_BOTH
	cartao.offset_top = -30
	cartao.offset_bottom = -30
	add_child(cartao)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 32)
	cartao.add_child(h)
	var quadro := PanelContainer.new()
	quadro.add_theme_stylebox_override("panel", UI.estilo(UI.FUNDO, UI.FUNDO, 0, 0))
	quadro.custom_minimum_size = Vector2(340, 300)
	h.add_child(quadro)
	imagem = TextureRect.new()
	imagem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	quadro.add_child(imagem)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	v.custom_minimum_size = Vector2(440, 300)
	h.add_child(v)
	tecla = UI.rotulo("", 22, UI.PAPEL)
	var st := UI.estilo(UI.LARANJA, UI.TINTA, 3, 4)
	st.set_content_margin_all(10)
	tecla.add_theme_stylebox_override("normal", st)
	tecla.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(tecla)
	titulo = UI.rotulo("", 38)
	v.add_child(titulo)
	texto = UI.rotulo("", 20, UI.TINTA.lightened(0.2))
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(440, 0)
	v.add_child(texto)

	var barra := HBoxContainer.new()
	barra.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	barra.offset_top = -74
	barra.offset_bottom = -62
	barra.offset_left = -100
	barra.offset_right = 100
	barra.alignment = BoxContainer.ALIGNMENT_CENTER
	barra.add_theme_constant_override("separation", 8)
	add_child(barra)
	for k in CARTOES.size():
		var pt := Panel.new()
		pt.custom_minimum_size = Vector2(16, 12)
		barra.add_child(pt)
		pontos.append(pt)

	anterior = UI.botao("← Anterior")
	anterior.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	anterior.offset_left = 44
	anterior.offset_top = -96
	anterior.offset_bottom = -40
	anterior.pressed.connect(func() -> void: _ir(i - 1))
	add_child(anterior)
	proximo = UI.botao("Próximo  →", UI.LARANJA, UI.PAPEL)
	proximo.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	proximo.offset_left = -300
	proximo.offset_right = -44
	proximo.offset_top = -96
	proximo.offset_bottom = -40
	proximo.pressed.connect(_proximo)
	add_child(proximo)
	_ir(0)
	proximo.grab_focus()


func _proximo() -> void:
	if i + 1 < CARTOES.size():
		_ir(i + 1)
	else:
		terminou.emit()


func _ir(n: int) -> void:
	i = clampi(n, 0, CARTOES.size() - 1)
	var c: Array = CARTOES[i]
	tecla.text = String(c[0])
	titulo.text = String(c[1])
	texto.text = String(c[2])
	imagem.texture = _imagem(String(c[3]), int(c[4]), String(c[1]))
	anterior.disabled = i == 0
	proximo.text = "Próximo  →" if i + 1 < CARTOES.size() else texto_final + "  →"
	for k in pontos.size():
		var s := StyleBoxFlat.new()
		s.bg_color = UI.LARANJA if k == i else UI.CINZA
		pontos[k].add_theme_stylebox_override("panel", s)
		pontos[k].custom_minimum_size = Vector2(32 if k == i else 14, 12)


func _imagem(folha: String, quadro: int, nome: String) -> Texture2D:
	if folha == "":
		if nome == "Pausa":
			return null
		return load("res://caderno/livro.png") as Texture2D
	var a := AtlasTexture.new()
	a.atlas = load(PASTA % ["ara" if Historia.agente == "ara" else "sol", folha])
	a.region = Rect2(quadro * 32, 0, 32, 32)
	return a


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		terminou.emit()
	elif event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		_ir(i + 1)
	elif event.is_action_pressed("ui_left"):
		get_viewport().set_input_as_handled()
		_ir(i - 1)
