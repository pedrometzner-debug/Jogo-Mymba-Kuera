extends CanvasLayer

## Diário de Campo: N abre, Esc fecha. O texto é salvo em user://caderno.txt.

const ARQUIVO := "user://caderno.txt"
const LIVRO: Texture2D = preload("res://caderno/livro.png")
const ICONES: Texture2D = preload("res://assets/Icons/RPG icons/Extras/Books.png")
const ESCALA := 4.0
const TAMANHO_LIVRO := Vector2(240, 145) * ESCALA
const COR_TINTA := Color8(74, 33, 35)
const COR_LAPIS := Color8(153, 78, 74)
const COR_VERDE := Color8(47, 125, 58)
const COR_PAPEL_ESCURO := Color8(247, 219, 198)
const Fauna := preload("res://sistema/fauna.gd")

const ABAS := ["Anotações", "Memórias", "Pessoas", "Mymba", "Palavras", "Progresso"]

## [nome, texto]: os documentos da Fase 2 e os objetos das casas da Fase 4.
const MEMORIAS := [
	["Carta de desapropriação", "Um aviso oficial: a família vai receber uma indenização e precisa deixar a terra antes de a água subir."],
	["Panfleto da assembleia", "Os agricultores atingidos pela barragem se organizaram para reivindicar indenizações justas pelas suas terras."],
	["Chapéu de palha", "O chapéu do agricultor que plantou milho nesse sítio por vinte anos. A indenização não deu pra comprar outra terra igual."],
	["Enxada gasta", "A enxada que abriu esta roça quando a família chegou do Sul, nos anos 60. O cabo está liso de tanto uso."],
	["Rádio de pilha", "Era por este rádio que a família ouvia as notícias da usina e da água que ia subir."],
	["Ferradura do ferreiro", "O ferreiro da vila pendurava esta ferradura na porta pra dar sorte. Na pressa da mudança, ela ficou pra trás."],
	["Retrato de casamento", "Um retrato de casamento de 1958. A família levou os móveis no caminhão, mas o quadro ficou esquecido na parede."],
]

## [nome nos diálogos, papel, texto]
const PESSOAS := [
	["Ernesto", "Biólogo do Refúgio Biológico", "Guia o agente pela história de Santa Helena e coordena o resgate dos animais."],
	["Lúcia", "Moradora da vila", "Filha do Seu Alcides. Mostra a vila, a igreja e o caminho até o porto no Rio Paraná."],
	["Seu Alcides", "Agricultor", "Veio do Rio Grande do Sul com a família e abriu a roça no meio da mata. A terra é a vida dele."],
	["Engenheira Marta", "Engenheira da Itaipu", "Explica a barragem e a cota de inundação: até onde a água do lago vai subir."],
	["Seu Verá", "Avá-Guarani de Jacutinga", "Pescador. Ensina que a beira do rio é o tekoha do seu povo, o lugar onde vivem do seu jeito."],
	["Jovem Avá-Guarani", "Neto de moradores de Jacutinga", "Conta que, quando a água veio, a comunidade foi levada para o Ocoy, uma terra bem menor."],
]

const NOME_FASE := {
	0: "Hoje - Refúgio Biológico",
	1: "Anos 70 - a vila",
	2: "1978-81 - a notícia",
	3: "1981-82 - Jacutinga",
	4: "1982 - a água sobe",
	5: "1982 - Operação Mymba Kuera",
	6: "1982 - base de triagem",
	7: "Hoje - a orla",
}

## Desligue pra esconder o caderno até o Ernesto entregar.
var liberado := true

var aberto := false
var fundo: ColorRect
var livro: Control
var texto: TextEdit
var rotulo_fase: Label
var icone: Control
var esq: VBoxContainer
var abas: Array[Button] = []
var aba := 0
var pagina: VBoxContainer
var pagina_sobre: Label
var pagina_titulo: Label
var pagina_conta: Label
var conteudo: VBoxContainer
var ficha: VBoxContainer
var ficha_imagem: TextureRect
var ficha_letra: Label
var ficha_nome: Label
var ficha_cientifico: Label
var ficha_texto: Label
var ficha_ferramenta: Label
var _icones := {}


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_criar_tecla()
	_montar()
	texto.text = _carregar()
	_fechar_visual()


func _criar_tecla() -> void:
	if InputMap.has_action("caderno"):
		return
	InputMap.add_action("caderno")
	var e := InputEventKey.new()
	e.physical_keycode = KEY_N
	InputMap.action_add_event("caderno", e)


func _atlas(tex: Texture2D, r: Rect2) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = tex
	a.region = r
	return a


func _rotulo(t: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _montar() -> void:
	fundo = ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.55)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fundo)

	# livro centralizado, escalado 4x a partir do pixel art
	livro = Control.new()
	livro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.add_child(livro)
	livro.size = TAMANHO_LIVRO
	_centralizar()
	get_viewport().size_changed.connect(_centralizar)

	var capa := TextureRect.new()
	capa.texture = _atlas(LIVRO, Rect2(0, 0, 240, 145))
	capa.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	capa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	capa.stretch_mode = TextureRect.STRETCH_SCALE
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	livro.add_child(capa)
	capa.position = Vector2.ZERO
	capa.size = TAMANHO_LIVRO

	var fita := TextureRect.new()
	fita.texture = _atlas(LIVRO, Rect2(221, 201, 25, 29))
	fita.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fita.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fita.size = Vector2(25, 29) * 3.0
	fita.position = Vector2(196, 128) * ESCALA
	livro.add_child(fita)

	# página da esquerda: título e dicas
	esq = VBoxContainer.new()
	esq.position = Vector2(24, 12) * ESCALA
	esq.size = Vector2(88, 104) * ESCALA
	esq.add_theme_constant_override("separation", 14)
	livro.add_child(esq)
	esq.add_child(_rotulo("Diário de Campo", 34, COR_TINTA))
	esq.add_child(_rotulo("Santa Helena - PR", 20, COR_LAPIS))
	rotulo_fase = _rotulo("", 20, COR_LAPIS)
	esq.add_child(rotulo_fase)
	var vao := Control.new()
	vao.size_flags_vertical = Control.SIZE_EXPAND_FILL
	esq.add_child(vao)
	esq.add_child(_rotulo("Anote aqui o que achar importante.", 18, COR_LAPIS))
	esq.add_child(_rotulo("Esc - fechar", 18, COR_TINTA))

	# página da direita: onde o jogador escreve
	texto = TextEdit.new()
	texto.position = Vector2(128, 10) * ESCALA
	texto.size = Vector2(92, 108) * ESCALA
	texto.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	texto.placeholder_text = "Escreva aqui..."
	texto.add_theme_font_size_override("font_size", 20)
	texto.add_theme_color_override("font_color", COR_TINTA)
	texto.add_theme_color_override("font_placeholder_color", Color(COR_LAPIS, 0.6))
	texto.add_theme_color_override("caret_color", COR_TINTA)
	texto.add_theme_color_override("selection_color", Color(COR_LAPIS, 0.35))
	texto.add_theme_color_override("font_selected_color", COR_TINTA)
	var vazio := StyleBoxEmpty.new()
	for estilo in ["normal", "focus", "read_only"]:
		texto.add_theme_stylebox_override(estilo, vazio)
	texto.text_changed.connect(_salvar)
	livro.add_child(texto)

	_montar_abas()
	_montar_paginas()

	# ícone no canto da tela
	icone = HBoxContainer.new()
	icone.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	icone.offset_left = -92
	icone.offset_right = -8
	icone.offset_top = 8
	icone.offset_bottom = 56
	icone.add_theme_constant_override("separation", 6)
	add_child(icone)
	var livrinho := TextureRect.new()
	livrinho.texture = _atlas(ICONES, Rect2(208, 16, 16, 16))
	livrinho.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	livrinho.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	livrinho.custom_minimum_size = Vector2(48, 48)
	icone.add_child(livrinho)
	var tecla := _rotulo("N", 22, Color.WHITE)
	tecla.add_theme_constant_override("outline_size", 6)
	tecla.add_theme_color_override("font_outline_color", Color.BLACK)
	tecla.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tecla.autowrap_mode = TextServer.AUTOWRAP_OFF
	icone.add_child(tecla)


func _centralizar() -> void:
	var tela := get_viewport().get_visible_rect().size
	livro.position = ((tela - TAMANHO_LIVRO) / 2.0).floor()


func _input(event: InputEvent) -> void:
	if aberto:
		if event.is_action_pressed("ui_cancel"):
			fechar()
			get_viewport().set_input_as_handled()
	elif liberado and event.is_action_pressed("caderno") and not event.is_echo():
		# não abre por cima de uma troca de cena
		if not get_tree().paused:
			abrir()
			get_viewport().set_input_as_handled()


func abrir() -> void:
	aberto = true
	Audio.sfx("caderno_abrir", -4.0)
	get_tree().paused = true
	rotulo_fase.text = NOME_FASE.get(Historia.fase, "")
	if Historia.nome_jogador != "":
		rotulo_fase.text = "Agente %s  ·  %s" % [Historia.nome_jogador, rotulo_fase.text]
	fundo.visible = true
	icone.visible = false
	_mostrar_aba(0)


func fechar() -> void:
	aberto = false
	Audio.sfx("caderno_fechar", -4.0)
	_salvar()
	texto.release_focus()
	_fechar_visual()
	get_tree().paused = false


func _fechar_visual() -> void:
	fundo.visible = false
	icone.visible = liberado


func _salvar() -> void:
	var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if f:
		f.store_string(texto.text)


func _carregar() -> String:
	if not FileAccess.file_exists(ARQUIVO):
		return ""
	return FileAccess.get_file_as_string(ARQUIVO)


## Jogo novo: o caderno volta em branco.
func apagar_texto() -> void:
	texto.text = ""
	_salvar()


## --- Abas do Diário de Campo ---

func _estilo_aba(cor: Color, borda := COR_TINTA, largura := 3) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = cor
	st.border_color = borda
	st.set_border_width_all(largura)
	st.set_corner_radius_all(6)
	st.set_content_margin_all(6)
	return st


func _pintar(b: Button, cor: Color, fonte: Color) -> void:
	b.add_theme_stylebox_override("normal", _estilo_aba(cor))
	b.add_theme_stylebox_override("hover", _estilo_aba(cor.lightened(0.12)))
	b.add_theme_stylebox_override("pressed", _estilo_aba(cor))
	b.add_theme_stylebox_override("focus", _estilo_aba(cor, COR_VERDE, 5))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fonte)


func _montar_abas() -> void:
	for k in ABAS.size():
		var b := Button.new()
		b.text = ABAS[k]
		b.position = Vector2(4 + k * 160, -50)
		b.custom_minimum_size = Vector2(152, 44)
		b.add_theme_font_size_override("font_size", 19)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_mostrar_aba.bind(k))
		livro.add_child(b)
		abas.append(b)


func _montar_paginas() -> void:
	# página da esquerda das abas: cabeçalho + conteúdo
	pagina = VBoxContainer.new()
	pagina.position = Vector2(24, 12) * ESCALA
	pagina.size = Vector2(88, 104) * ESCALA
	pagina.add_theme_constant_override("separation", 8)
	livro.add_child(pagina)
	pagina_sobre = _rotulo("", 15, COR_LAPIS)
	pagina.add_child(pagina_sobre)
	var linha := HBoxContainer.new()
	pagina.add_child(linha)
	pagina_titulo = _rotulo("", 30, COR_TINTA)
	pagina_titulo.autowrap_mode = TextServer.AUTOWRAP_OFF
	pagina_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(pagina_titulo)
	pagina_conta = _rotulo("", 22, COR_VERDE)
	pagina_conta.autowrap_mode = TextServer.AUTOWRAP_OFF
	linha.add_child(pagina_conta)
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pagina.add_child(rolagem)
	conteudo = VBoxContainer.new()
	conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conteudo.add_theme_constant_override("separation", 6)
	rolagem.add_child(conteudo)

	# página da direita: ficha do item escolhido
	ficha = VBoxContainer.new()
	ficha.position = Vector2(128, 12) * ESCALA
	ficha.size = Vector2(92, 104) * ESCALA
	ficha.add_theme_constant_override("separation", 8)
	livro.add_child(ficha)
	ficha_imagem = TextureRect.new()
	ficha_imagem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ficha_imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ficha_imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ficha_imagem.custom_minimum_size = Vector2(0, 140)
	ficha.add_child(ficha_imagem)
	ficha_letra = _rotulo("", 64, COR_PAPEL_ESCURO)
	ficha_letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ficha_letra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ficha_letra.custom_minimum_size = Vector2(0, 120)
	ficha_letra.add_theme_stylebox_override("normal", _estilo_aba(COR_LAPIS))
	ficha.add_child(ficha_letra)
	ficha_nome = _rotulo("", 28, COR_TINTA)
	ficha.add_child(ficha_nome)
	ficha_cientifico = _rotulo("", 17, COR_LAPIS)
	ficha.add_child(ficha_cientifico)
	ficha_texto = _rotulo("", 19, COR_TINTA)
	ficha.add_child(ficha_texto)
	ficha_ferramenta = _rotulo("", 17, COR_VERDE)
	ficha.add_child(ficha_ferramenta)


func _mostrar_aba(k: int) -> void:
	aba = k
	for j in abas.size():
		_pintar(abas[j], Color8(247, 219, 198) if j == k else Color8(190, 150, 130), COR_TINTA)
	var notas := k == 0
	esq.visible = notas
	texto.visible = notas
	pagina.visible = not notas
	ficha.visible = not notas
	for c in conteudo.get_children():
		conteudo.remove_child(c)
		c.queue_free()
	if notas:
		texto.grab_focus()
		texto.set_caret_line(texto.get_line_count() - 1)
		texto.set_caret_column(texto.get_line(texto.get_line_count() - 1).length())
		return
	texto.release_focus()
	match k:
		1: _aba_memorias()
		2: _aba_pessoas()
		3: _aba_mymba()
		4: _aba_palavras()
		5: _aba_progresso()


func _cabecalho(sobre: String, titulo: String, conta: String) -> void:
	pagina_sobre.text = sobre
	pagina_titulo.text = titulo
	pagina_conta.text = conta


func _ficha(imagem: Texture2D, letra: String, nome: String, sub: String, t: String, extra := "") -> void:
	ficha_imagem.texture = imagem
	ficha_imagem.visible = letra == ""
	ficha_letra.visible = letra != ""
	ficha_letra.text = letra
	ficha_nome.text = nome
	ficha_cientifico.text = sub
	ficha_texto.text = t
	ficha_ferramenta.text = extra


## Botão de uma linha na lista da esquerda; escolher mostra a ficha.
func _item(t: String, achado: bool, ao_ver: Callable) -> Button:
	var b := Button.new()
	b.text = t if achado else "? ? ?"
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_size_override("font_size", 17)
	_pintar(b, Color8(250, 236, 214) if achado else Color8(214, 186, 168), COR_TINTA if achado else COR_LAPIS)
	b.pressed.connect(ao_ver)
	b.focus_entered.connect(ao_ver)
	conteudo.add_child(b)
	return b


func _focar_primeiro() -> void:
	if conteudo.get_child_count() > 0:
		var b := conteudo.get_child(0) as Control
		if b is GridContainer and b.get_child_count() > 0:
			b = b.get_child(0) as Control
		if b.focus_mode != Control.FOCUS_NONE:
			b.grab_focus()


func _aba_memorias() -> void:
	var n := 0
	for m in MEMORIAS:
		var achou := String(m[0]) in Historia.memorias
		n += int(achou)
		_item(String(m[0]), achou, _ver_memoria.bind(m, achou))
	_cabecalho("OBJETOS E DOCUMENTOS", "Memórias", "%d/%d" % [n, MEMORIAS.size()])
	_ficha(null, "?", "Memórias da vila", "", "Objetos e documentos guardados na Fase 2 e nas casas da Fase 4. Escolha um na lista.")
	_focar_primeiro()


func _ver_memoria(m: Array, achou: bool) -> void:
	if achou:
		_ficha(_atlas(ICONES, Rect2(208, 16, 16, 16)), "", String(m[0]), "Memória guardada", String(m[1]))
	else:
		_ficha(null, "?", "Ainda não achada", "", "Procure nos documentos da Fase 2 e, na Fase 4, na casa do ferreiro, no sobrado e no celeiro.")


func _aba_pessoas() -> void:
	var n := 0
	for pe in PESSOAS:
		var conheceu := String(pe[0]) in Historia.pessoas
		n += int(conheceu)
		_item(String(pe[0]), conheceu, _ver_pessoa.bind(pe, conheceu))
	_cabecalho("ENCONTROS DA JORNADA", "Pessoas", "%d/%d" % [n, PESSOAS.size()])
	_focar_primeiro()


func _ver_pessoa(pe: Array, conheceu: bool) -> void:
	if conheceu:
		_ficha(null, String(pe[0]).trim_prefix("Seu ").trim_prefix("Engenheira ").left(1), String(pe[0]), String(pe[1]), String(pe[2]))
	else:
		_ficha(null, "?", "Ainda não encontrada", "", "Continue a jornada e converse com as pessoas para conhecer esta história.")


func _aba_mymba() -> void:
	var grade := GridContainer.new()
	grade.columns = 4
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 8)
	conteudo.add_child(grade)
	for esp in Fauna.ANIMAIS:
		var visto := String(esp) in Historia.fauna
		var b := Button.new()
		b.custom_minimum_size = Vector2(80, 80)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.add_theme_font_size_override("font_size", 34)
		b.icon = _icone(String(esp)) if visto else null
		b.text = "" if visto else "?"
		_pintar(b, Color8(250, 236, 214) if visto else Color8(214, 186, 168), COR_LAPIS)
		b.pressed.connect(_ver_bicho.bind(String(esp)))
		b.focus_entered.connect(_ver_bicho.bind(String(esp)))
		grade.add_child(b)
	_cabecalho("CATÁLOGO DE ANIMAIS", "Mymba Kuera", "%d/%d" % [Historia.fauna.size(), Fauna.ANIMAIS.size()])
	_focar_primeiro()


func _ver_bicho(esp: String) -> void:
	var d: Dictionary = Fauna.ANIMAIS[esp]
	if esp in Historia.fauna:
		_ficha(_icone(esp), "", String(d["nome"]), String(d["cientifico"]), String(d["texto"]),
			"Resgatado com: " + String(Fauna.FERRAMENTAS.get(d["ferramenta"], "")))
	else:
		_ficha(null, "?", "Ainda não visto", "", "Continue o resgate na Operação Mymba Kuera para descobrir este animal.")


func _aba_palavras() -> void:
	for w in Historia.GLOSSARIO:
		_item(String(w), String(w) in Historia.palavras, _ver_palavra.bind(String(w)))
	_cabecalho("GLOSSÁRIO GUARANI", "Palavras", "%d/%d" % [Historia.palavras.size(), Historia.GLOSSARIO.size()])
	_focar_primeiro()


func _ver_palavra(w: String) -> void:
	if w in Historia.palavras:
		_ficha(null, w, w, "em guarani", "Quer dizer: " + String(Historia.GLOSSARIO[w]) + ".")
	else:
		_ficha(null, "?", "Ainda não aprendida", "", "Converse com as pessoas pelo caminho para aprender esta palavra.")


func _aba_progresso() -> void:
	var pontos := 0
	for n in Historia.NOME_CAPITULO:
		var cap: Array = Historia.NOME_CAPITULO[n]
		var r: Array = Historia.resultados.get(n, [0, 0])
		pontos += int(r[1])
		var h := HBoxContainer.new()
		conteudo.add_child(h)
		var nome := _rotulo("%d · %s" % [n, cap[1]], 17, COR_TINTA if int(r[0]) > 0 else COR_LAPIS)
		nome.autowrap_mode = TextServer.AUTOWRAP_OFF
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nome)
		var est := _rotulo("★".repeat(int(r[0])) + "☆".repeat(3 - int(r[0])), 20, Color8(200, 140, 20))
		est.autowrap_mode = TextServer.AUTOWRAP_OFF
		h.add_child(est)
	_cabecalho("PONTOS POR FASE", "Progresso", "")
	_ficha(null, "★", "%d de 24 estrelas" % Historia.estrelas_total(), "Pontos somados: %d" % pontos,
		"Memórias: %d/%d\nPessoas: %d/%d\nAnimais: %d/%d\nPalavras: %d/%d" % [
			Historia.memorias.size(), MEMORIAS.size(), Historia.pessoas.filter(_e_pessoa).size(), PESSOAS.size(),
			Historia.fauna.size(), Fauna.ANIMAIS.size(), Historia.palavras.size(), Historia.GLOSSARIO.size()],
		"Jogue de novo pela Linha do tempo para ganhar mais estrelas.")


func _e_pessoa(quem: String) -> bool:
	for pe in PESSOAS:
		if pe[0] == quem:
			return true
	return false


## Primeiro quadro (de lado) do bicho, tirado da cena dele.
func _icone(esp: String) -> Texture2D:
	if _icones.has(esp):
		return _icones[esp]
	var tex: Texture2D = null
	var caminho := "res://animais/%s.tscn" % esp.to_lower()
	if ResourceLoader.exists(caminho):
		var a := (load(caminho) as PackedScene).instantiate()
		var spr := a.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if spr and spr.sprite_frames and spr.sprite_frames.has_animation("idle_side"):
			tex = spr.sprite_frames.get_frame_texture("idle_side", 0)
		a.free()
	_icones[esp] = tex
	return tex
