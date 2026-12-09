extends Control

## Área do professor: Habilidades BNCC, Resumo histórico, Fontes e Atividades em sala.

signal voltou

const UI := preload("res://menu/ui.gd")

const ABAS := [
	["▤", "Habilidades BNCC"],
	["⌁", "Resumo histórico"],
	["≡", "Fontes"],
	["✎", "Atividades em sala"],
]

## [fase do jogo, códigos, objetivo pedagógico] (Guia de Fases, seção 7)
const BNCC := [
	["Fase 0 · O refúgio", "EF06HI01",
		"Apresentar o tema e despertar a pergunta: o que aconteceu aqui em 1982? Introduz a ideia de passado e presente."],
	["Fase 1 · A vila", "EF05HI01 · EF05GE08",
		"Conhecer o lugar antes da transformação: quem morava ali, como vivia e onde Santa Helena fica no mapa."],
	["Fase 2 · A notícia", "EF05GE08 · EF05HI01 · EF06HI01",
		"Entender a cota de inundação e o impacto social: desapropriação, indenizações e a organização dos agricultores."],
	["Fase 3 · Jacutinga", "EF05HI01 · EF06HI01",
		"Reconhecer os Avá-Guarani como povo originário, o sentido de tekoha e a perda com a transferência para o Ocoy."],
	["Fase 4 · A água sobe", "EF05GE08 · EF05GE11 · EF06GE13",
		"Visualizar a formação do reservatório dia a dia e a transformação da paisagem: rio virando lago, Sete Quedas submersa."],
	["Fase 5 · Mymba Kuera", "EF05GE11 · EF06GE13",
		"Conhecer a Operação Mymba Kuera, a fauna da região e a importância (e os limites) do resgate de animais."],
	["Fase 6 · Triagem e plantio", "EF05GE11 · EF06GE13",
		"Entender o destino dos animais, o papel do Refúgio Biológico e da mata ciliar, e propor o replantio como solução."],
	["Fase 7 · A orla hoje", "EF05GE08 · EF06HI01",
		"Comparar passado e presente, organizar os acontecimentos no tempo e verificar a aprendizagem (revisão geral)."],
]

const HABILIDADES := [
	["EF05HI01", "Identificar os processos de formação das culturas e dos povos, relacionando-os com o espaço geográfico ocupado."],
	["EF05GE08", "Analisar transformações de paisagens, comparando imagens de épocas diferentes."],
	["EF05GE11", "Identificar e descrever problemas ambientais e propor soluções para esses problemas."],
	["EF06HI01", "Identificar diferentes formas de compreensão da noção de tempo e de periodização dos processos históricos (continuidades e rupturas)."],
	["EF06GE13", "Analisar consequências, vantagens e desvantagens das práticas humanas no ambiente."],
]

const RESUMO := [
	"A Usina Hidrelétrica de Itaipu foi construída no rio Paraná por Brasil e Paraguai. Em outubro de 1982, o fechamento das comportas iniciou a formação do reservatório.",
	"A transformação alterou paisagens, ecossistemas e modos de vida. Agricultores, moradores de vilas e comunidades Avá-Guarani vivenciaram deslocamentos e mudanças em seus territórios.",
	"A Operação Mymba Kuera — expressão associada a “pega-bicho” — mobilizou equipes para o resgate de animais silvestres alcançados pela subida das águas.",
	"O jogo apresenta uma narrativa educativa. Incentive a comparação entre diferentes fontes e perspectivas históricas.",
]

const FONTES := [
	"Acervo e publicações institucionais de Itaipu Binacional",
	"Instituto Socioambiental — Povos Indígenas no Brasil",
	"Museu da Imagem e do Som e acervos municipais da região",
	"Materiais didáticos sobre a bacia do rio Paraná",
	"Relatos orais e pesquisas acadêmicas sobre comunidades deslocadas",
]

const ATIVIDADES := [
	["Mapa de memórias", "Peça à turma que desenhe um mapa afetivo do bairro, marcando lugares importantes e mudanças percebidas."],
	["Entrevista com fontes", "Elabore perguntas e converse com familiares sobre transformações ocorridas na comunidade."],
	["Conselho ambiental", "Divida a turma em grupos para discutir diferentes perspectivas sobre uma grande obra."],
	["Catálogo da fauna", "Pesquise animais da região e crie fichas com habitat, alimentação e conservação."],
]

var abas: Array[Button] = []
var conteudo: VBoxContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI.fundo(self)

	var topo := ColorRect.new()
	topo.color = UI.TINTA
	topo.anchor_right = 1.0
	topo.offset_left = 20
	topo.offset_right = -20
	topo.offset_top = 20
	topo.offset_bottom = 130
	add_child(topo)
	var volta := UI.botao("←", UI.PAPEL, UI.TINTA, 24)
	volta.position = Vector2(48, 46)
	volta.custom_minimum_size = Vector2(56, 50)
	volta.pressed.connect(func() -> void: voltou.emit())
	add_child(volta)
	var cab := VBoxContainer.new()
	cab.position = Vector2(124, 32)
	cab.add_theme_constant_override("separation", 0)
	add_child(cab)
	cab.add_child(UI.rotulo("APOIO PEDAGÓGICO", 14, UI.AMARELO))
	cab.add_child(UI.rotulo("Área do professor", 38, UI.PAPEL))
	cab.add_child(UI.rotulo("Materiais para aprofundar a experiência em sala de aula.", 16, UI.PAPEL.darkened(0.15)))
	var selo := UI.rotulo("JOGO OFFLINE · SEM SENHA", 14, UI.AMARELO)
	var ss := StyleBoxFlat.new()
	ss.draw_center = false
	ss.border_color = UI.AMARELO.darkened(0.2)
	ss.set_border_width_all(2)
	ss.set_corner_radius_all(16)
	ss.set_content_margin_all(10)
	selo.add_theme_stylebox_override("normal", ss)
	selo.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	selo.offset_left = -300
	selo.offset_right = -48
	selo.offset_top = 56
	selo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(selo)

	var lado := VBoxContainer.new()
	lado.position = Vector2(36, 156)
	lado.add_theme_constant_override("separation", 14)
	add_child(lado)
	for k in ABAS.size():
		var b := UI.botao("%s   %s" % [ABAS[k][0], ABAS[k][1]], UI.PAPEL, UI.TINTA, 18)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(250, 50)
		b.pressed.connect(_aba.bind(k))
		lado.add_child(b)
		abas.append(b)

	var rolagem := ScrollContainer.new()
	rolagem.anchor_right = 1.0
	rolagem.anchor_bottom = 1.0
	rolagem.offset_left = 320
	rolagem.offset_top = 150
	rolagem.offset_right = -40
	rolagem.offset_bottom = -36
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(rolagem)
	conteudo = VBoxContainer.new()
	conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conteudo.add_theme_constant_override("separation", 14)
	rolagem.add_child(conteudo)
	_aba(0)
	abas[0].grab_focus()


func _aba(k: int) -> void:
	for j in abas.size():
		var cor := UI.LARANJA if j == k else UI.PAPEL
		abas[j].add_theme_stylebox_override("normal", UI.estilo(cor))
		abas[j].add_theme_stylebox_override("hover", UI.estilo(cor.lightened(0.15)))
		var f := UI.PAPEL if j == k else UI.TINTA
		for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			abas[j].add_theme_color_override(c, f)
	for c in conteudo.get_children():
		c.queue_free()
	match k:
		0:
			_titulo("ALINHAMENTO CURRICULAR", "Habilidades BNCC por fase", "Habilidades do Guia de Fases para o 5º e o 6º ano do Ensino Fundamental.")
			var g := GridContainer.new()
			g.columns = 2
			g.add_theme_constant_override("h_separation", 18)
			g.add_theme_constant_override("v_separation", 18)
			conteudo.add_child(g)
			for b in BNCC:
				var c := UI.cartao()
				c.custom_minimum_size = Vector2(400, 0)
				g.add_child(c)
				var v := VBoxContainer.new()
				c.add_child(v)
				v.add_child(UI.rotulo("✓  " + String(b[0]), 21, UI.VERDE))
				var cod := UI.rotulo(String(b[1]), 14, UI.LARANJA)
				var sc := UI.estilo(UI.LARANJA.lightened(0.7), UI.LARANJA.lightened(0.7), 0, 0)
				sc.set_content_margin_all(4)
				cod.add_theme_stylebox_override("normal", sc)
				cod.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				v.add_child(cod)
				v.add_child(UI.texto(String(b[2]), 16, 360, UI.TINTA.lightened(0.2)))
			conteudo.add_child(UI.rotulo("O que diz cada habilidade", 24))
			var ch := UI.cartao()
			conteudo.add_child(ch)
			var vh := VBoxContainer.new()
			vh.add_theme_constant_override("separation", 10)
			ch.add_child(vh)
			for hb in HABILIDADES:
				vh.add_child(UI.texto("[b]%s[/b]  %s" % [hb[0], hb[1]], 16, 800, UI.TINTA.lightened(0.2)))
		1:
			_titulo("CONTEXTO PARA MEDIAÇÃO", "Resumo histórico")
			var c := UI.cartao()
			conteudo.add_child(c)
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 14)
			c.add_child(v)
			for t in RESUMO:
				v.add_child(UI.texto(String(t), 19, 820))
		2:
			_titulo("PARA SABER MAIS", "Fontes de pesquisa")
			for k2 in FONTES.size():
				_item("%02d" % (k2 + 1), String(FONTES[k2]), "")
		3:
			_titulo("DEPOIS DE JOGAR", "Sugestões de atividade")
			for k2 in ATIVIDADES.size():
				_item("%02d" % (k2 + 1), String(ATIVIDADES[k2][0]), String(ATIVIDADES[k2][1]))


func _titulo(sobre: String, t: String, sub := "") -> void:
	conteudo.add_child(UI.rotulo(sobre, 14, UI.LARANJA))
	conteudo.add_child(UI.rotulo(t, 34))
	if sub != "":
		conteudo.add_child(UI.rotulo(sub, 17, UI.TINTA.lightened(0.25)))


func _item(num: String, titulo: String, texto: String) -> void:
	var c := UI.cartao()
	conteudo.add_child(c)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	c.add_child(h)
	var n := UI.rotulo(num, 26, UI.LARANJA)
	h.add_child(n)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(UI.rotulo(titulo, 21))
	if texto != "":
		v.add_child(UI.texto(texto, 17, 780, UI.TINTA.lightened(0.2)))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		voltou.emit()
