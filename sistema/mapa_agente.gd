extends CanvasLayer

## Minijogo "Mapa do Agente": arrastar cada nome para o lugar certo no mapa da região.

signal concluido(erros: int)

const LIVRO: Texture2D = preload("res://caderno/livro.png")
const MAPA: Texture2D = preload("res://fase1/mapa_regiao.png")
const ESCALA := 4.0
const TAMANHO_LIVRO := Vector2(240, 145) * ESCALA
const COR_TINTA := Color8(74, 33, 35)
const COR_LAPIS := Color8(153, 78, 74)
const COR_PAPEL := Color8(247, 219, 198)
const COR_CERTO := Color8(150, 210, 140)
const COR_ERRADO := Color8(230, 120, 110)

## nome -> posição no mapa (pixels do mapa_regiao.png, 92x104)
const LUGARES := {
	"Guaíra / Sete Quedas": Vector2(61, 12),
	"Santa Helena": Vector2(54, 56),
	"Foz do Iguaçu": Vector2(49, 98),
	"Rio Paraná": Vector2(46, 78),
	"Paraguai": Vector2(20, 44),
}

var titulo: Label
var erros := 0
var acertos := 0


class Etiqueta extends PanelContainer:
	var nome := ""
	var dono

	func _get_drag_data(_pos: Vector2) -> Variant:
		if dono.colocadas.has(nome):
			return null
		var p := Label.new()
		p.text = nome
		p.add_theme_font_size_override("font_size", 20)
		p.add_theme_color_override("font_color", Color8(74, 33, 35))
		var fundo := PanelContainer.new()
		fundo.add_theme_stylebox_override("panel", dono.estilo(Color8(250, 220, 120)))
		fundo.add_child(p)
		set_drag_preview(fundo)
		return {"etiqueta": nome}


class Alvo extends Control:
	var nome := ""
	var dono

	func _can_drop_data(_pos: Vector2, data: Variant) -> bool:
		return data is Dictionary and data.has("etiqueta") and not dono.colocadas.has(nome)

	func _drop_data(_pos: Vector2, data: Variant) -> void:
		dono.soltou(data["etiqueta"], self)

	func _draw() -> void:
		var c := size / 2.0
		if dono.colocadas.has(nome):
			draw_circle(c, 12, Color8(47, 125, 58))
		else:
			draw_arc(c, 14, 0, TAU, 24, Color8(74, 33, 35), 3.0)
			draw_string(ThemeDB.fallback_font, c + Vector2(-5, 7), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color8(74, 33, 35))


var colocadas := {}
var etiquetas := {}
var alvos := {}
var nomes_no_mapa := {}
var mapa_rect: TextureRect


func _ready() -> void:
	layer = 58
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_montar()


func estilo(cor: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = COR_LAPIS
	s.set_border_width_all(3)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(8)
	return s


func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var livro := Control.new()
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

	var esq := VBoxContainer.new()
	esq.position = Vector2(24, 10) * ESCALA
	esq.size = Vector2(88, 108) * ESCALA
	esq.add_theme_constant_override("separation", 10)
	livro.add_child(esq)
	titulo = Label.new()
	titulo.text = "Mapa do Agente"
	titulo.add_theme_font_size_override("font_size", 30)
	titulo.add_theme_color_override("font_color", COR_TINTA)
	esq.add_child(titulo)
	var instr := Label.new()
	instr.text = "Arraste cada nome com o mouse até o lugar certo no mapa."
	instr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	instr.add_theme_font_size_override("font_size", 18)
	instr.add_theme_color_override("font_color", COR_LAPIS)
	esq.add_child(instr)

	var nomes: Array = LUGARES.keys()
	nomes.shuffle()
	for n in nomes:
		var e := Etiqueta.new()
		e.nome = n
		e.dono = self
		e.mouse_default_cursor_shape = Control.CURSOR_DRAG
		e.add_theme_stylebox_override("panel", estilo(COR_PAPEL))
		var l := Label.new()
		l.text = n
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 22)
		l.add_theme_color_override("font_color", COR_TINTA)
		e.add_child(l)
		esq.add_child(e)
		etiquetas[n] = e

	# página da direita: o mapa
	mapa_rect = TextureRect.new()
	mapa_rect.texture = MAPA
	mapa_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mapa_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mapa_rect.stretch_mode = TextureRect.STRETCH_SCALE
	livro.add_child(mapa_rect)
	mapa_rect.position = Vector2(128, 10) * ESCALA
	mapa_rect.size = Vector2(92, 104) * ESCALA

	var brasil := Label.new()
	brasil.text = "BRASIL"
	brasil.add_theme_font_size_override("font_size", 20)
	brasil.add_theme_color_override("font_color", Color8(90, 110, 60))
	brasil.position = Vector2(66, 34) * ESCALA
	mapa_rect.add_child(brasil)
	var norte := Label.new()
	norte.text = "N"
	norte.add_theme_font_size_override("font_size", 18)
	norte.add_theme_color_override("font_color", Color8(110, 80, 48))
	norte.position = Vector2(80, 14) * ESCALA
	mapa_rect.add_child(norte)

	for n in LUGARES:
		var a := Alvo.new()
		a.nome = n
		a.dono = self
		a.size = Vector2(40, 40)
		a.position = LUGARES[n] * ESCALA - a.size / 2.0
		mapa_rect.add_child(a)
		alvos[n] = a
		var nome_mapa := Label.new()
		nome_mapa.text = n
		nome_mapa.visible = false
		nome_mapa.add_theme_font_size_override("font_size", 16)
		nome_mapa.add_theme_color_override("font_color", COR_TINTA)
		nome_mapa.add_theme_color_override("font_outline_color", COR_PAPEL)
		nome_mapa.add_theme_constant_override("outline_size", 6)
		var pos: Vector2 = LUGARES[n] * ESCALA + Vector2(16, -12)
		if pos.x > 250:
			pos.x = LUGARES[n].x * ESCALA - 16 - 150
			nome_mapa.size = Vector2(150, 24)
			nome_mapa.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		nome_mapa.position = pos
		mapa_rect.add_child(nome_mapa)
		nomes_no_mapa[n] = nome_mapa


func soltou(etiqueta: String, alvo: Control) -> void:
	var lugar: String = alvo.get("nome")
	if etiqueta == lugar:
		colocadas[lugar] = true
		Audio.sfx("acerto", -6.0)
		acertos += 1
		var e: PanelContainer = etiquetas[etiqueta]
		e.add_theme_stylebox_override("panel", estilo(COR_CERTO))
		e.mouse_default_cursor_shape = Control.CURSOR_ARROW
		nomes_no_mapa[lugar].visible = true
		alvo.queue_redraw()
		if acertos == LUGARES.size():
			_terminar()
	else:
		erros += 1
		Audio.sfx("erro", -6.0)
		var e: PanelContainer = etiquetas[etiqueta]
		e.add_theme_stylebox_override("panel", estilo(COR_ERRADO))
		await get_tree().create_timer(0.4, true).timeout
		if not colocadas.has(etiqueta):
			e.add_theme_stylebox_override("panel", estilo(COR_PAPEL))


func _terminar() -> void:
	titulo.text = "Muito bem!"
	titulo.add_theme_color_override("font_color", Color8(47, 125, 58))
	await get_tree().create_timer(1.8, true).timeout
	get_tree().paused = false
	concluido.emit(erros)
	queue_free()
