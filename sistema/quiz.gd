extends CanvasLayer

## Quiz final: sorteia 10 de 12 perguntas e embaralha as alternativas.
## Errou: mostra a resposta certa e a explicação.

signal concluido(acertos: int, total: int)

const COR_TINTA := Color8(74, 33, 35)
const COR_LAPIS := Color8(153, 78, 74)
const COR_PAPEL := Color8(247, 219, 198)
const COR_CERTO := Color8(47, 125, 58)
const COR_ERRADO := Color8(190, 60, 50)
const QUANTAS := 10

## [pergunta, [alternativas, a primeira é a certa], explicação]
const PERGUNTAS := [
	["O que existia no lugar do lago de Itaipu antes de 1982?",
		["O Rio Paraná, com casas, roças, matas e comunidades", "Um deserto sem ninguém", "Uma cidade grande cheia de prédios", "O mar"],
		"Antes do lago, ali corria o Rio Paraná, e havia vilas, sítios, matas e a aldeia de Jacutinga."],
	["Com qual país Santa Helena faz fronteira pelo lago?",
		["Paraguai", "Argentina", "Uruguai", "Bolívia"],
		"Do outro lado do lago fica o Paraguai, que é sócio do Brasil na usina de Itaipu."],
	["Por que algumas terras ficaram debaixo d'água e outras não?",
		["A água subiu até uma altura (a cota) e cobriu tudo o que estava abaixo dela", "Choveu só em alguns lugares", "Algumas terras afundaram sozinhas", "As casas foram escolhidas por sorteio"],
		"O marco de cota mostrava até onde a água ia chegar. Tudo o que estava abaixo dessa altura foi coberto."],
	["O que os agricultores desapropriados reivindicavam?",
		["Indenizações justas pelas terras", "Mais chuva para as plantações", "Morar dentro da usina", "Que o rio secasse"],
		"Muitos acharam que o valor pago pelas terras era baixo e protestaram por um pagamento justo."],
	["O que significa tekoha para os Guarani?",
		["O lugar onde se vive o modo de ser guarani, com a comunidade", "Um tipo de peixe do rio", "Uma ferramenta de pesca", "O nome da usina"],
		"Tekoha não é só um pedaço de terra: é o lugar onde a comunidade vive do seu jeito."],
	["Para onde foi transferida a comunidade de Jacutinga?",
		["Para a reserva do Ocoy, em São Miguel do Iguaçu", "Para Curitiba, a capital", "Para o Paraguai", "Para uma ilha no meio do lago"],
		"Os Avá-Guarani de Jacutinga foram levados para o Ocoy, uma área bem menor que a deles."],
	["Em quanto tempo o lago encheu depois que as comportas foram fechadas?",
		["Cerca de 14 dias", "Uma hora", "Dez anos", "Um dia"],
		"Em cerca de 14 dias a água subiu e formou o lago, em outubro de 1982."],
	["Que cachoeira famosa desapareceu com a formação do lago?",
		["Sete Quedas, em Guaíra", "Cataratas do Iguaçu", "Cachoeira do Caracol", "Salto do Itiquira"],
		"As Sete Quedas, em Guaíra, ficaram debaixo d'água. As Cataratas do Iguaçu continuam lá."],
	["O que foi a Operação Mymba Kuera?",
		["O resgate dos animais ilhados pela formação do lago", "A construção da usina", "Uma festa da cidade", "A mudança das famílias para outra cidade"],
		"Mymba quer dizer animal em guarani. A operação tirou da água milhares de bichos ilhados."],
	["Por que plantar árvores nativas na beira do lago?",
		["Para formar a mata ciliar, que protege a margem, a água e os animais", "Porque crescem mais rápido que todas as outras", "Para fazer sombra para os barcos", "Para vender a madeira"],
		"A mata ciliar segura a terra, deixa a água limpa e é casa e comida para os bichos."],
	["No resgate, qual ferramenta servia para pegar um bicho grande, como a capivara, de longe?",
		["O laço", "A rede", "A vara de pescar", "O balde"],
		"O laço alcança de longe e segura bicho grande. A rede é para bicho pequeno, de perto."],
	["Qual destas coisas continua igual (é uma permanência) em Santa Helena desde 1982?",
		["Os Avá-Guarani continuam vivendo na região", "O rio continua do mesmo tamanho", "As casas da vila baixa continuam de pé", "A estrada de terra continua igual"],
		"Muita coisa mudou, mas os Avá-Guarani continuam na região e lutando por suas terras."],
]

var raiz: Control
var sorteio: Array = []
var n := 0
var acertos := 0
var certa := 0
var respondida := false
var titulo: Label
var pergunta: RichTextLabel
var botoes: Array = []
var explicacao: RichTextLabel
var proxima: Button


func _ready() -> void:
	layer = 58
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	for i in PERGUNTAS.size():
		sorteio.append(i)
	sorteio.shuffle()
	sorteio = sorteio.slice(0, QUANTAS)
	_montar()
	_mostrar()


func _estilo(cor: Color, borda: Color, largura := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(10)
	return s


func _rotulo(tam: int, cor: Color, pos: Vector2, larg: float) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.position = pos
	l.custom_minimum_size = Vector2(larg, 0)
	l.size = Vector2(larg, 0)
	raiz.add_child(l)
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
	papel.position = Vector2(140, 30)
	papel.size = Vector2(1000, 660)
	papel.add_theme_stylebox_override("panel", _estilo(COR_PAPEL, COR_TINTA, 6))
	raiz.add_child(papel)
	titulo = _rotulo(20, COR_LAPIS, Vector2(180, 56), 920)
	pergunta = _texto("", 28, COR_TINTA, Vector2(180, 92), raiz, 920)
	for i in 4:
		var b := Button.new()
		b.position = Vector2(180, 210 + i * 76)
		b.size = Vector2(920, 64)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 21)
		b.pressed.connect(_responder.bind(i))
		raiz.add_child(b)
		botoes.append(b)
	explicacao = _texto("", 20, COR_TINTA, Vector2(180, 522), raiz, 920)
	proxima = Button.new()
	proxima.add_theme_font_size_override("font_size", 22)
	proxima.position = Vector2(900, 620)
	proxima.size = Vector2(200, 50)
	proxima.pressed.connect(_proxima)
	raiz.add_child(proxima)


func _mostrar() -> void:
	respondida = false
	var q: Array = PERGUNTAS[sorteio[n]]
	titulo.text = "Quiz final - pergunta %d de %d" % [n + 1, sorteio.size()]
	pergunta.text = q[0]
	var alts: Array = (q[1] as Array).duplicate()
	var texto_certo: String = alts[0]
	alts.shuffle()
	certa = alts.find(texto_certo)
	for i in 4:
		var b: Button = botoes[i]
		b.text = "%s)  %s" % [["A", "B", "C", "D"][i], alts[i]]
		b.disabled = false
		b.remove_theme_stylebox_override("disabled")
		b.remove_theme_color_override("font_disabled_color")
	explicacao.text = ""
	proxima.visible = false


func _pintar(b: Button, cor: Color) -> void:
	var s := _estilo(cor.lightened(0.75), cor, 4)
	b.add_theme_stylebox_override("disabled", s)
	b.add_theme_color_override("font_disabled_color", COR_TINTA)


func _responder(i: int) -> void:
	if respondida:
		return
	respondida = true
	var q: Array = PERGUNTAS[sorteio[n]]
	for b in botoes:
		(b as Button).disabled = true
	_pintar(botoes[certa], COR_CERTO)
	if i == certa:
		Audio.sfx("acerto", -4.0)
		acertos += 1
		explicacao.text = "Certo! " + String(q[2])
		explicacao.add_theme_color_override("default_color", COR_CERTO)
	else:
		Audio.sfx("erro", -6.0)
		_pintar(botoes[i], COR_ERRADO)
		explicacao.text = "Não foi dessa vez. " + String(q[2])
		explicacao.add_theme_color_override("default_color", COR_ERRADO)
	proxima.text = "Próxima" if n + 1 < sorteio.size() else "Ver resultado"
	proxima.visible = true
	proxima.grab_focus()


func _proxima() -> void:
	n += 1
	if n >= sorteio.size():
		get_tree().paused = false
		concluido.emit(acertos, sorteio.size())
		queue_free()
		return
	_mostrar()
