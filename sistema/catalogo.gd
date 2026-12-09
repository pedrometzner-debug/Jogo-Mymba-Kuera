extends CanvasLayer

## Catalogação na base: uma ficha para cada animal entregue. O jogador escolhe
## nome, onde foi achado e a ferramenta usada, e confirma.

signal concluido(erros: int)

const Fauna := preload("res://sistema/fauna.gd")
const COR_TINTA := Color8(74, 33, 35)
const COR_LAPIS := Color8(153, 78, 74)
const COR_PAPEL := Color8(247, 219, 198)
const COR_CERTO := Color8(47, 125, 58)
const COR_ERRADO := Color8(190, 60, 50)

## cada ficha: {"especie": nome do nó, "onde": texto, "ferramenta": "rede"/"laco", "icone": Texture2D}
var fichas: Array = []
var lugares: Array = []

var i := 0
var erros := 0
var titulo: Label
var icone: TextureRect
var info: Label
var dica: Label
var botao: Button
var linhas := {}
var certo := {}
var confirmada := false


func _ready() -> void:
	layer = 58
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_montar()
	_mostrar()


func _estilo(cor: Color, borda: Color, largura := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(8)
	return s


func _rotulo(t: String, tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var papel := PanelContainer.new()
	var sp := _estilo(COR_PAPEL, COR_TINTA, 6)
	sp.set_content_margin_all(20)
	papel.add_theme_stylebox_override("panel", sp)
	fundo.add_child(papel)
	var tela := get_viewport().get_visible_rect().size
	papel.size = Vector2(900, 560)
	papel.position = ((tela - papel.size) / 2.0).floor()

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	papel.add_child(v)
	titulo = _rotulo("", 26, COR_TINTA)
	v.add_child(titulo)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	var moldura := PanelContainer.new()
	moldura.add_theme_stylebox_override("panel", _estilo(Color8(214, 232, 240), COR_LAPIS))
	moldura.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(moldura)
	icone = TextureRect.new()
	icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.custom_minimum_size = Vector2(160, 160)
	moldura.add_child(icone)

	var campos := VBoxContainer.new()
	campos.add_theme_constant_override("separation", 10)
	campos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(campos)
	for c in [["nome", "Nome:"], ["onde", "Onde foi achado:"], ["ferramenta", "Ferramenta usada:"]]:
		campos.add_child(_rotulo(c[1], 20, COR_LAPIS))
		var fila := HFlowContainer.new()
		fila.add_theme_constant_override("h_separation", 8)
		fila.add_theme_constant_override("v_separation", 6)
		campos.add_child(fila)
		linhas[c[0]] = fila

	info = _rotulo("", 18, COR_TINTA)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(840, 0)
	v.add_child(info)
	dica = _rotulo("", 18, COR_ERRADO)
	v.add_child(dica)
	botao = Button.new()
	botao.add_theme_font_size_override("font_size", 22)
	botao.size_flags_horizontal = Control.SIZE_SHRINK_END
	botao.pressed.connect(_apertou)
	v.add_child(botao)


func _opcoes(correta: String, todas: Array, n: int) -> Array:
	var outras: Array = []
	for t in todas:
		if t != correta and not t in outras:
			outras.append(t)
	outras.shuffle()
	var r: Array = [correta]
	r.append_array(outras.slice(0, n - 1))
	r.shuffle()
	return r


func _mostrar() -> void:
	confirmada = false
	var f: Dictionary = fichas[i]
	var dados: Dictionary = Fauna.ANIMAIS[f["especie"]]
	titulo.text = "Ficha de catalogação — Operação Mymba Kuera (%d de %d)" % [i + 1, fichas.size()]
	icone.texture = f.get("icone", null)
	info.text = ""
	dica.text = "Escolha uma opção em cada linha e confirme."
	dica.add_theme_color_override("font_color", COR_LAPIS)
	botao.text = "Confirmar"
	var nomes: Array = []
	for k in Fauna.ANIMAIS:
		nomes.append(Fauna.ANIMAIS[k]["nome"])
	certo = {
		"nome": dados["nome"],
		"onde": f["onde"],
		"ferramenta": Fauna.FERRAMENTAS[f["ferramenta"]],
	}
	var listas := {
		"nome": _opcoes(dados["nome"], nomes, 3),
		"onde": _opcoes(f["onde"], lugares, 3),
		"ferramenta": Fauna.FERRAMENTAS.values(),
	}
	for campo in linhas:
		var fila: HFlowContainer = linhas[campo]
		for c in fila.get_children():
			c.queue_free()
		var grupo := ButtonGroup.new()
		for t in listas[campo]:
			var b := Button.new()
			b.text = t
			b.toggle_mode = true
			b.button_group = grupo
			b.add_theme_font_size_override("font_size", 18)
			fila.add_child(b)


func _escolha(campo: String) -> String:
	for b in (linhas[campo] as HFlowContainer).get_children():
		if b is Button and not b.is_queued_for_deletion() and b.button_pressed:
			return b.text
	return ""


func _apertou() -> void:
	if confirmada:
		i += 1
		if i >= fichas.size():
			get_tree().paused = false
			concluido.emit(erros)
			queue_free()
			return
		_mostrar()
		return
	var tudo := true
	var falta := false
	for campo in linhas:
		var e := _escolha(campo)
		if e == "":
			falta = true
			continue
		var ok: bool = e == certo[campo]
		for b in (linhas[campo] as HFlowContainer).get_children():
			if b is Button and b.button_pressed:
				b.add_theme_color_override("font_color", COR_CERTO if ok else COR_ERRADO)
				b.add_theme_color_override("font_pressed_color", COR_CERTO if ok else COR_ERRADO)
		if not ok:
			tudo = false
	if falta:
		Audio.sfx("erro", -8.0)
		dica.text = "Falta escolher alguma linha."
		dica.add_theme_color_override("font_color", COR_ERRADO)
		return
	if not tudo:
		Audio.sfx("erro", -6.0)
		erros += 1
		dica.text = "Tem algo errado (em vermelho). Lembre do que aconteceu no resgate e tente de novo."
		dica.add_theme_color_override("font_color", COR_ERRADO)
		return
	Audio.sfx("acerto", -4.0)
	confirmada = true
	var dados: Dictionary = Fauna.ANIMAIS[fichas[i]["especie"]]
	info.text = "%s (%s). %s" % [dados["nome"], dados["cientifico"], dados["texto"]]
	dica.text = "Ficha completa!"
	dica.add_theme_color_override("font_color", COR_CERTO)
	botao.text = "Próxima ficha" if i + 1 < fichas.size() else "Concluir"
