extends CanvasLayer

## Minijogo "Palavras do Tekoha": clicar numa palavra em guarani e depois na imagem certa.

signal concluido

const LIVRO: Texture2D = preload("res://caderno/livro.png")
const ESCALA := 4.0
const TAMANHO_LIVRO := Vector2(240, 145) * ESCALA
const COR_TINTA := Color8(74, 33, 35)
const COR_LAPIS := Color8(153, 78, 74)
const COR_PAPEL := Color8(247, 219, 198)
const COR_CERTO := Color8(150, 210, 140)
const COR_ERRADO := Color8(230, 120, 110)
const COR_ESCOLHIDA := Color8(250, 220, 120)

## palavra -> [textura, região]
const IMAGENS := {
	"avati": ["res://assets/Crops/Fall/Corn.png", Rect2(144, 16, 16, 16)],
	"y": ["res://assets/Objects/Exterior/Wooden Buckets.png", Rect2(0, 16, 16, 16)],
	"ka'aguy": ["res://assets/Objects/Tree/Common/Shadow/Mahogany Tree.png", Rect2(96, 0, 32, 48)],
	"mymba": ["res://animais/sprites/veado_idle.png", Rect2(0, 64, 32, 32)],
	"tekoha": ["res://assets/Objects/Exterior/Mine and Dungeon/bonfire.png", Rect2(0, 0, 16, 32)],
}

## Versão curta do significado, pra caber embaixo da imagem.
const LEGENDA := {
	"avati": "milho",
	"y": "água",
	"ka'aguy": "mata",
	"mymba": "animal",
	"tekoha": "lugar do modo de ser guarani",
}

var livro: Control
var titulo: Label
var palavra_escolhida := ""
var botoes_palavra := {}
var botoes_imagem := {}
var legendas := {}
var acertos := 0


func _ready() -> void:
	layer = 58
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_montar()


func _estilo(cor: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = COR_LAPIS
	s.set_border_width_all(3)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(6)
	return s


func _pintar(b: Button, cor: Color) -> void:
	for estado in ["normal", "hover", "pressed", "focus", "disabled"]:
		var c := cor
		if estado == "hover" and not b.disabled:
			c = cor.lightened(0.15)
		b.add_theme_stylebox_override(estado, _estilo(c))


func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	livro = Control.new()
	fundo.add_child(livro)
	livro.size = TAMANHO_LIVRO
	livro.position = ((get_viewport().get_visible_rect().size - TAMANHO_LIVRO) / 2.0).floor()

	var capa := TextureRect.new()
	var at := AtlasTexture.new()
	at.atlas = LIVRO
	at.region = Rect2(0, 0, 240, 145)
	capa.texture = at
	capa.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	capa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	capa.stretch_mode = TextureRect.STRETCH_SCALE
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	livro.add_child(capa)
	capa.position = Vector2.ZERO
	capa.size = TAMANHO_LIVRO

	# página da esquerda: título, instrução e palavras
	var esq := VBoxContainer.new()
	esq.position = Vector2(24, 10) * ESCALA
	esq.size = Vector2(88, 108) * ESCALA
	esq.add_theme_constant_override("separation", 10)
	livro.add_child(esq)
	titulo = Label.new()
	titulo.text = "Palavras do Tekoha"
	titulo.add_theme_font_size_override("font_size", 30)
	titulo.add_theme_color_override("font_color", COR_TINTA)
	esq.add_child(titulo)
	var instr := Label.new()
	instr.text = "Clique numa palavra e depois na imagem que ela representa."
	instr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instr.add_theme_font_size_override("font_size", 18)
	instr.add_theme_color_override("font_color", COR_LAPIS)
	esq.add_child(instr)

	var palavras: Array = IMAGENS.keys()
	palavras.shuffle()
	for p in palavras:
		var b := Button.new()
		b.text = p
		b.custom_minimum_size = Vector2(0, 50)
		b.add_theme_font_size_override("font_size", 24)
		b.add_theme_color_override("font_color", COR_TINTA)
		b.add_theme_color_override("font_hover_color", COR_TINTA)
		b.add_theme_color_override("font_pressed_color", COR_TINTA)
		b.add_theme_color_override("font_focus_color", COR_TINTA)
		b.add_theme_color_override("font_disabled_color", COR_TINTA)
		_pintar(b, COR_PAPEL)
		b.pressed.connect(_escolher_palavra.bind(p))
		esq.add_child(b)
		botoes_palavra[p] = b

	# página da direita: imagens em grade
	var grade := GridContainer.new()
	grade.columns = 2
	grade.position = Vector2(130, 12) * ESCALA
	grade.size = Vector2(88, 104) * ESCALA
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 8)
	livro.add_child(grade)
	var imagens: Array = IMAGENS.keys()
	imagens.shuffle()
	for p in imagens:
		var caixa := VBoxContainer.new()
		caixa.add_theme_constant_override("separation", 2)
		caixa.custom_minimum_size = Vector2(170, 0)
		grade.add_child(caixa)
		var b := Button.new()
		var tex := AtlasTexture.new()
		tex.atlas = load(IMAGENS[p][0])
		tex.region = IMAGENS[p][1]
		b.icon = tex
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.custom_minimum_size = Vector2(170, 84)
		b.add_theme_color_override("icon_disabled_color", Color.WHITE)
		_pintar(b, COR_PAPEL)
		b.pressed.connect(_escolher_imagem.bind(p, b))
		caixa.add_child(b)
		var leg := Label.new()
		leg.text = "?"
		leg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		leg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		leg.custom_minimum_size = Vector2(170, 0)
		leg.add_theme_font_size_override("font_size", 15)
		leg.add_theme_color_override("font_color", COR_LAPIS)
		caixa.add_child(leg)
		botoes_imagem[p] = b
		legendas[p] = leg


func _escolher_palavra(p: String) -> void:
	if botoes_palavra[p].disabled:
		return
	if palavra_escolhida != "" and not botoes_palavra[palavra_escolhida].disabled:
		_pintar(botoes_palavra[palavra_escolhida], COR_PAPEL)
	palavra_escolhida = p
	_pintar(botoes_palavra[p], COR_ESCOLHIDA)


func _escolher_imagem(p: String, b: Button) -> void:
	if b.disabled:
		return
	if palavra_escolhida == "":
		_piscar(b, COR_ESCOLHIDA)
		return
	if p == palavra_escolhida:
		acertos += 1
		var pb: Button = botoes_palavra[p]
		pb.disabled = true
		b.disabled = true
		_pintar(pb, COR_CERTO)
		_pintar(b, COR_CERTO)
		legendas[p].text = p + " = " + LEGENDA.get(p, "")
		legendas[p].add_theme_color_override("font_color", COR_TINTA)
		palavra_escolhida = ""
		if acertos == IMAGENS.size():
			_terminar()
	else:
		_piscar(b, COR_ERRADO)


func _piscar(b: Button, cor: Color) -> void:
	_pintar(b, cor)
	await get_tree().create_timer(0.35, true).timeout
	if not b.disabled:
		_pintar(b, COR_PAPEL)


func _terminar() -> void:
	titulo.text = "Muito bem!"
	titulo.add_theme_color_override("font_color", Color8(47, 125, 58))
	await get_tree().create_timer(1.8, true).timeout
	get_tree().paused = false
	concluido.emit()
	queue_free()
