extends Node2D

## Fase 6: triagem e plantio, no sh_triagem. Filho: Ernesto.
## Usa os animais catalogados na Fase 5 (Historia.progresso("fase5")["catalogados"]).
## As árvores de mogno da margem viram as covas/mudas e depois a mata crescida.

const Interagivel := preload("res://sistema/interagivel.gd")
const Fauna := preload("res://sistema/fauna.gd")
const TriagemUI := preload("res://sistema/triagem_ui.gd")
const PROXIMA_CENA := "res://sh_praia.tscn"

const META := 12
const MOGNO := "Mahogany Tree.png"
const POS_GALPAO := Vector2(452, 244)
const POS_RAMPA := Vector2(700, 290)
const POS_VIVEIRO := Vector2(848, 240)
const PONTO_SOLTURA := Vector2(656, 300)
const PONTO_VIVEIRO := Vector2(900, 222)

## sprout, muda, árvore jovem, árvore grande (regiões do Mahogany Tree.png)
const ESTAGIOS := [
	[Rect2(8, 40, 16, 8), Vector2(0, -4)],
	[Rect2(36, 32, 20, 16), Vector2(0, -8)],
	[Rect2(64, 12, 32, 36), Vector2(0, -18)],
	[Rect2(96, 0, 32, 48), Vector2(0, -24)],
]

const PADRAO := ["Capivara", "Veado", "Raposa", "Coelho", "Tartaruga", "Sapo", "Cachorro", "Gato", "Corvo", "Porco"]
const DOMESTICOS := ["Cachorro", "Gato", "Porco"]
const FERIDOS := {
	"Veado": "Machucou a pata tentando fugir da água.",
	"Corvo": "Está com uma asa machucada e não consegue voar.",
	"Capivara": "Tem um corte na perna, feito por um galho.",
	"Porco": "Está mancando de uma pata.",
}
const SAUDAVEL := "Assustado e com fome, mas sem nenhum ferimento."
const DE_CASA := "Bicho de casa que ficou para trás quando a família saiu."
const SOLTURA_PREFERE := ["Tartaruga", "Sapo", "Capivara", "Raposa", "Coelho"]
const NOMES_CAIXA := {"Tartaruga": "do cágado", "Sapo": "do sapo-cururu", "Capivara": "da capivara", "Raposa": "do graxaim", "Coelho": "do tapiti"}

const NATIVAS := {
	"Ipê-amarelo": "Floresce no inverno e alimenta abelhas e beija-flores.",
	"Canafístula": "Árvore grande daqui, de flores amarelas. Cresce rápido e segura o solo.",
	"Ingá": "Adora beira de rio. Peixes, aves e macacos comem os frutos.",
	"Pitangueira": "As aves comem as pitangas e espalham as sementes pela mata.",
	"Angico": "Árvore nativa da região que deixa o solo mais fértil.",
}
const EXOTICAS := {
	"Eucalipto": "O eucalipto veio da Austrália. Cresce rápido, mas bebe muita água, e quase nenhum bicho daqui come ou faz ninho nele.",
	"Pinus": "O pinus veio da América do Norte. Ele se espalha sozinho e abafa as plantas nativas.",
	"Leucena": "A leucena veio da América Central e vira praga: toma conta e não deixa a mata nativa crescer.",
	"Uva-do-japão": "A uva-do-japão veio da Ásia e invade as matas daqui, tomando o lugar das árvores nativas.",
}

const BICHOS_MATA := [
	["capivara", Vector2(1214, 256), true],
	["veado", Vector2(1148, 252), false],
	["coelho", Vector2(1262, 272), true],
	["corvo", Vector2(1300, 214), true],
	["raposa", Vector2(1236, 230), true],
]


class Cova extends Node2D:
	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
		draw_circle(Vector2.ZERO, 6.5, Color8(110, 64, 36))
		draw_circle(Vector2(0, 1), 4.5, Color8(46, 24, 14))


var p: Dictionary
var player: CharacterBody2D
var ernesto: Node2D
var arvores: Array = []
var covas: Array = []
var i_soltura
var i_viveiro
var ocupado := false

var hud: CanvasLayer
var hud_mao: Label
var hud_conta: Label


func _ready() -> void:
	Historia.aplicar_teste()
	if Historia.fase != 6:
		queue_free()
		return
	p = Historia.progresso("fase6")
	if p.is_empty():
		p.merge({
			"intro": false, "triagem": false, "soltura": false, "plantio": false, "mata": false, "fim": false,
			"de_primeira": 0, "total": 0, "erros": 0, "soltar": "Tartaruga",
			"muda": "", "plantadas": [], "exoticas": 0, "pontos": 0,
		})
	player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	var raiz := owner as Node
	var coisas := raiz.get_node_or_null("Coisas")
	if coisas:
		for n in ["TartarugaSoltura", "SapoSoltura"]:
			var b := coisas.get_node_or_null(n)
			if b:
				b.queue_free()
		for c in coisas.get_children():
			_pegar_arvore(c)
	var extra := raiz.get_node_or_null("Rampa")
	if extra:
		_pegar_arvore(extra)

	ernesto = get_node_or_null("Ernesto") as Node2D
	if ernesto:
		Interagivel.criar(ernesto, 22.0, 36.0).usado.connect(_falar_ernesto)
		if p["soltura"]:
			_por_ernesto(POS_VIVEIRO, false)
		elif p["triagem"]:
			_por_ernesto(POS_RAMPA, true)
		else:
			_por_ernesto(POS_GALPAO, true)

	var s := Node2D.new()
	s.position = PONTO_SOLTURA
	add_child(s)
	i_soltura = Interagivel.criar(s, 22.0, 30.0)
	i_soltura.usado.connect(_soltar_animal)
	var v := Node2D.new()
	v.position = PONTO_VIVEIRO
	add_child(v)
	i_viveiro = Interagivel.criar(v, 26.0, 40.0)
	i_viveiro.usado.connect(_viveiro)

	_preparar_covas()
	if p["mata"]:
		_crescer_tudo()
		_soltar_bichos_mata(false)
	_montar_hud()
	_atualizar()


# ---------- árvores e covas ----------

func _pegar_arvore(n: Node) -> void:
	var no := n as Node2D
	if no == null or no.position.x < 880.0 or no.position.y < 200.0:
		return
	var spr: Sprite2D = no as Sprite2D
	if spr == null:
		spr = no.get_node_or_null("Sprite") as Sprite2D
	if spr == null or spr.texture == null or not spr.texture.resource_path.ends_with(MOGNO):
		return
	var forma := no.get_node_or_null("Forma") as CollisionShape2D
	arvores.append({"no": no, "spr": spr, "forma": forma, "final": 3 if forma else 2})


func _estagio(a: Dictionary, e: int) -> void:
	var spr: Sprite2D = a["spr"]
	var est: Array = ESTAGIOS[e]
	spr.region_rect = est[0]
	spr.offset = est[1]


func _preparar_covas() -> void:
	for a in arvores:
		var no: Node2D = a["no"]
		no.visible = false
		var forma: CollisionShape2D = a["forma"]
		if forma:
			forma.set_deferred("disabled", true)
	var k := 0
	for a in arvores:
		var no: Node2D = a["no"]
		if a["forma"] != null or no.position.x > 1130.0:
			continue
		var c := Cova.new()
		c.position = no.position
		c.z_index = -1
		add_child(c)
		var it = Interagivel.criar(c, 9.0, 20.0)
		it.usado.connect(_plantar.bind(k))
		covas.append({"cova": c, "it": it, "arv": a})
		if k in p["plantadas"]:
			_mostrar_muda(k, false)
		k += 1


func _mostrar_muda(k: int, animar: bool) -> void:
	var cv: Dictionary = covas[k]
	var a: Dictionary = cv["arv"]
	var no: Node2D = a["no"]
	(cv["cova"] as Node2D).visible = false
	cv["it"].ativo = false
	_estagio(a, 1)
	no.visible = true
	if animar:
		no.scale = Vector2(0.2, 0.2)
		var tw := no.create_tween()
		tw.tween_property(no, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _crescer_tudo() -> void:
	for cv in covas:
		(cv["cova"] as Node2D).visible = false
		cv["it"].ativo = false
	for a in arvores:
		var no: Node2D = a["no"]
		no.visible = true
		no.scale = Vector2.ONE
		_estagio(a, int(a["final"]))
		_ligar_colisao(a)


func _ligar_colisao(a: Dictionary) -> void:
	var forma: CollisionShape2D = a["forma"]
	if forma == null:
		return
	var no: Node2D = a["no"]
	if player and player.global_position.distance_to(no.global_position) < 14.0:
		return
	forma.set_deferred("disabled", false)


# ---------- Ernesto ----------

func _por_ernesto(pos: Vector2, esquerda: bool) -> void:
	ernesto.position = pos
	ernesto.call("virar", "side", esquerda)


func _mover_ernesto(pos: Vector2, esquerda: bool) -> void:
	var tw := ernesto.create_tween()
	tw.tween_property(ernesto, "modulate:a", 0.0, 0.4)
	tw.tween_callback(_por_ernesto.bind(pos, esquerda))
	tw.tween_property(ernesto, "modulate:a", 1.0, 0.4)


func _falar_ernesto() -> void:
	if ocupado:
		return
	if not p["intro"]:
		await _introducao()
		await _abrir_triagem()
	elif not p["triagem"]:
		await Dialogo.falar([["Ernesto", "Vamos terminar a triagem? Cada bicho no caminhão certo."]])
		await _abrir_triagem()
	elif not p["soltura"]:
		await Dialogo.falar([["Ernesto", "Traga a caixa %s até a rampa de soltura, aqui na beira do lago." % _nome_soltura()]])
	elif not p["plantio"]:
		await _intro_plantio()
	elif not p["mata"]:
		var n: int = p["plantadas"].size()
		await Dialogo.falar([["Ernesto", "Já são %d nativas. Faltam %d! Pegue a muda no viveiro e plante numa cova (Z)." % [n, maxi(0, META - n)]]])
	else:
		await Dialogo.falar([["Ernesto", "Olha só quanta vida voltou pra beira do lago."]])


func _introducao() -> void:
	await Dialogo.falar([
		["Ernesto", "Agente! Os bichos que você resgatou estão aqui na base, nas caixas."],
		["Ernesto", "Bicho resgatado não é bicho salvo ainda. Cada um precisa do lugar certo."],
		["Ernesto", "Bicho silvestre e saudável vai pro Refúgio Biológico: uma mata protegida que a Itaipu criou aqui em Santa Helena."],
		["Ernesto", "Bicho ferido vai pro veterinário. Bicho de casa também: ele examina e depois procura a família."],
		["Ernesto", "E animal peçonhento, como cobra venenosa, vai pro Instituto Butantan. Lá ele ajuda até a produzir soro contra picadas."],
		["Ernesto", "Leia a ficha de cada caixa e arraste até o caminhão certo, com o mouse."],
	])
	p["intro"] = true
	_atualizar()


func _caixas() -> Array:
	var cat: Array = []
	var f5: Dictionary = Historia.progresso("fase5")
	if f5.has("catalogados"):
		cat = (f5["catalogados"] as Array).duplicate()
	if cat.is_empty():
		cat = PADRAO.duplicate()
	var lista: Array = []
	for esp in cat:
		if not Fauna.ANIMAIS.has(esp):
			continue
		var dados: Dictionary = Fauna.ANIMAIS[esp]
		var ferido := FERIDOS.has(esp)
		var domestico: bool = esp in DOMESTICOS
		var obs: String = FERIDOS[esp] if ferido else SAUDAVEL
		if domestico:
			obs = DE_CASA + " " + obs
		lista.append({
			"especie": esp, "nome": dados["nome"], "cientifico": dados["cientifico"],
			"ferido": ferido, "obs": obs, "tipo": "domestico" if domestico else "silvestre",
			"destino": "veterinario" if ferido or domestico else "refugio",
			"icone": _icone(esp),
		})
	lista.append({
		"especie": "Jararaca", "nome": "Jararaca", "cientifico": "Bothrops jararaca",
		"ferido": false, "tipo": "peconhento", "destino": "butantan",
		"obs": "Chegou no barco de outra equipe. Cobra peçonhenta (venenosa): só especialista pode pegar.",
		"icone": load("res://fase6/jararaca.png") as Texture2D,
	})
	lista.shuffle()
	return lista


func _icone(esp: String) -> Texture2D:
	var cena := load("res://animais/%s.tscn" % esp.to_lower()) as PackedScene
	if cena == null:
		return null
	var a := cena.instantiate()
	var spr := a.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	var t: Texture2D = null
	if spr and spr.sprite_frames:
		t = spr.sprite_frames.get_frame_texture("idle_side", 0)
	a.free()
	return t


func _abrir_triagem() -> void:
	ocupado = true
	var lista := _caixas()
	var ui := TriagemUI.new()
	ui.caixas = lista
	add_child(ui)
	await ui.concluido
	ocupado = false
	p["de_primeira"] = ui.de_primeira
	p["erros"] = ui.erros
	p["total"] = lista.size()
	p["pontos"] = int(p["pontos"]) + 15 * ui.de_primeira
	p["triagem"] = true
	var soltar := ""
	for esp in SOLTURA_PREFERE:
		for c in lista:
			if soltar == "" and c["especie"] == esp and c["destino"] == "refugio":
				soltar = esp
	p["soltar"] = soltar if soltar != "" else "Tartaruga"
	_atualizar()
	await Dialogo.falar([
		["Ernesto", "Muito bem! Cada um vai receber o cuidado que precisa."],
		["Ernesto", "Agora vem a parte boa: soltar o primeiro no refúgio. Vou separar a caixa %s." % _nome_soltura()],
		["Ernesto", "Leve até a rampa de soltura, ali na beira do lago. Te encontro lá!"],
	])
	_mover_ernesto(POS_RAMPA, true)
	Objetivos.aviso("Você pegou a caixa %s" % _nome_soltura(), "Leve até a rampa de soltura")
	_atualizar()


func _nome_soltura() -> String:
	return String(NOMES_CAIXA.get(p["soltar"], "do cágado"))


# ---------- soltura ----------

func _soltar_animal() -> void:
	if ocupado or not p["triagem"] or p["soltura"]:
		return
	ocupado = true
	i_soltura.ativo = false
	var esp: String = p["soltar"]
	var cena := load("res://animais/%s.tscn" % esp.to_lower()) as PackedScene
	var a := cena.instantiate() as CharacterBody2D
	a.set("resgatavel", false)
	a.set("olhar", "down")
	a.position = PONTO_SOLTURA + Vector2(0, -6)
	a.modulate.a = 0.0
	add_child(a)
	a.call("prender")
	var anim := a.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var tw := a.create_tween()
	tw.tween_property(a, "modulate:a", 1.0, 0.4)
	tw.tween_callback(anim.play.bind("walk_down"))
	tw.tween_property(a, "position", PONTO_SOLTURA + Vector2(0, 44), 2.4)
	await tw.finished
	a.call("sumir_com_coracao")
	await get_tree().create_timer(1.0).timeout
	p["soltura"] = true
	p["pontos"] = int(p["pontos"]) + 20
	_atualizar()
	await Dialogo.falar([
		["Ernesto", "Olha ele indo! Esse é o melhor momento de todo o trabalho."],
		["Ernesto", "O Refúgio Biológico de Santa Helena foi criado em terras desapropriadas, e começou a ser reflorestado em 1981."],
		["Ernesto", "Mas um refúgio só funciona se tiver mata. E a beira do lago ficou pelada..."],
		["Ernesto", "Me encontre no viveiro de mudas, ali na margem."],
	])
	_mover_ernesto(POS_VIVEIRO, false)
	ocupado = false
	_atualizar()


# ---------- plantio ----------

func _intro_plantio() -> void:
	await Dialogo.falar([
		["Ernesto", "Sem mata na beira, a margem desmorona e a água fica turva."],
		["Ernesto", "Essa mata da beira do rio se chama mata ciliar: ela protege a água como os cílios protegem os olhos."],
		["Ernesto", "Em guarani, mata é [g]ka'aguy[/g]."],
		["Ernesto", "Pegue uma muda no viveiro (Z) e plante numa das covas da margem (Z perto dela)."],
		["Ernesto", "Mas atenção: no viveiro tem mudas de fora também. Vamos plantar árvores daqui mesmo, que os bichos conhecem."],
		["Ernesto", "Com 12 árvores nativas, a mata começa a se formar!"],
	])
	Historia.aprender("ka'aguy")
	p["plantio"] = true
	_atualizar()


func _viveiro() -> void:
	if ocupado or not p["soltura"] or p["mata"]:
		return
	if not p["plantio"]:
		await Dialogo.falar([["Agente", "Um viveiro cheio de mudas. Melhor falar com o Ernesto primeiro."]])
		return
	if p["muda"] != "":
		await Dialogo.falar([["Agente", "Já estou com uma muda de %s. Primeiro vou plantar." % p["muda"]]])
		return
	var nat: Array = NATIVAS.keys()
	var exo: Array = EXOTICAS.keys()
	nat.shuffle()
	exo.shuffle()
	var n_nat := randi_range(1, 2)
	var opcoes: Array = nat.slice(0, n_nat)
	opcoes.append_array(exo.slice(0, 3 - n_nat))
	opcoes.shuffle()
	var i := await Dialogo.escolher("Viveiro", "Qual muda você vai levar?", opcoes)
	p["muda"] = opcoes[i]
	Objetivos.aviso("Muda de " + String(opcoes[i]), "Plante numa cova da margem")
	_atualizar_hud()


func _plantar(k: int) -> void:
	if ocupado or not p["plantio"] or p["mata"]:
		return
	if p["muda"] == "":
		Dialogo.falar([["Agente", "Não tenho muda. Preciso pegar uma no viveiro."]])
		return
	var muda: String = p["muda"]
	p["muda"] = ""
	Audio.sfx("plantar", -4.0, 0.1)
	if NATIVAS.has(muda):
		p["plantadas"].append(k)
		p["pontos"] = int(p["pontos"]) + 10
		_mostrar_muda(k, true)
		var n: int = p["plantadas"].size()
		Objetivos.aviso("Muda de %s plantada! (%d de %d)" % [muda, n, META], NATIVAS[muda])
		_atualizar()
		if n >= META:
			await _mata_cresce()
		return
	ocupado = true
	p["exoticas"] = int(p["exoticas"]) + 1
	p["pontos"] = int(p["pontos"]) - 5
	_mostrar_muda(k, true)
	var a: Dictionary = covas[k]["arv"]
	var no: Node2D = a["no"]
	no.modulate = Color(0.75, 0.8, 1.0)
	_atualizar_hud()
	await Dialogo.falar([
		["Ernesto", "Opa, espera! Essa muda é de %s." % muda],
		["Ernesto", EXOTICAS[muda]],
		["Ernesto", "Árvore exótica é a que vem de outro lugar. Na beira do lago, a gente planta as nativas, que os bichos daqui conhecem."],
		["Ernesto", "Vou tirar essa daqui. Pegue outra no viveiro."],
	])
	var tw := no.create_tween()
	tw.tween_property(no, "modulate:a", 0.0, 0.5)
	await tw.finished
	no.visible = false
	no.modulate = Color.WHITE
	var cv: Dictionary = covas[k]
	(cv["cova"] as Node2D).visible = true
	cv["it"].ativo = true
	ocupado = false
	_atualizar()


func _mata_cresce() -> void:
	ocupado = true
	p["mata"] = true
	p["pontos"] = int(p["pontos"]) + 50
	_atualizar()
	await get_tree().create_timer(0.8).timeout
	Objetivos.aviso("A mata ciliar está crescendo!", "Os anos passam...")
	for cv in covas:
		(cv["cova"] as Node2D).visible = false
		cv["it"].ativo = false
	for a in arvores:
		var no: Node2D = a["no"]
		if not no.visible:
			_estagio(a, 0)
			no.visible = true
	for e in range(1, 4):
		await get_tree().create_timer(1.1).timeout
		for a in arvores:
			var no: Node2D = a["no"]
			if e <= int(a["final"]):
				_estagio(a, e)
				no.scale = Vector2(0.85, 0.85)
				var tw := no.create_tween()
				tw.tween_property(no, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for a in arvores:
		_ligar_colisao(a)
	await get_tree().create_timer(0.8).timeout
	_soltar_bichos_mata(true)
	await get_tree().create_timer(1.6).timeout
	await Dialogo.falar([
		["Ernesto", "Olha só! Com a mata, os bichos voltam."],
		["Ernesto", "A mata ciliar segura a terra, deixa a água limpa e dá casa e comida pros animais."],
		["Ernesto", "Plantar não desfaz o que a água cobriu. Mas ajuda a vida a voltar."],
		["Ernesto", "Obrigado, Agente. Você foi um plantador de futuro."],
	])
	await _encerramento()


func _soltar_bichos_mata(animar: bool) -> void:
	for b in BICHOS_MATA:
		var cena := load("res://animais/%s.tscn" % b[0]) as PackedScene
		if cena == null:
			continue
		var a := cena.instantiate() as CharacterBody2D
		a.set("resgatavel", false)
		a.set("olhar", "side")
		a.set("olhar_esquerda", b[2])
		a.position = b[1]
		add_child(a)
		if animar:
			a.modulate.a = 0.0
			var tw := a.create_tween()
			tw.tween_interval(randf_range(0.0, 1.2))
			tw.tween_property(a, "modulate:a", 1.0, 0.8)


# ---------- objetivos e HUD ----------

func _atualizar() -> void:
	_atualizar_objetivos()
	_atualizar_hud()
	if i_soltura != null:
		i_soltura.ativo = p["triagem"] and not p["soltura"]
	if i_viveiro != null:
		i_viveiro.ativo = p["soltura"] and not p["mata"]


func _atualizar_objetivos() -> void:
	if p["fim"]:
		Objetivos.limpar()
		return
	Objetivos.definir("Fase 6 - Triagem e plantio")
	if not p["intro"]:
		Objetivos.adicionar("ernesto", "Falar com o Ernesto, em frente ao galpão")
		return
	Objetivos.adicionar("triagem", "Fazer a triagem dos animais resgatados")
	if not p["triagem"]:
		return
	Objetivos.concluir("triagem")
	Objetivos.adicionar("soltura", "Soltar o primeiro animal na rampa de soltura")
	if not p["soltura"]:
		return
	Objetivos.concluir("soltura")
	if not p["plantio"]:
		Objetivos.adicionar("viveiro", "Encontrar o Ernesto no viveiro de mudas")
		return
	var n: int = p["plantadas"].size()
	Objetivos.adicionar("plantio", "Plantar mudas nativas na margem (%d/%d)" % [mini(n, META), META])
	if p["mata"]:
		Objetivos.concluir("plantio")


func _montar_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 44
	add_child(hud)
	var painel := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0.45)
	s.set_content_margin_all(10)
	s.set_corner_radius_all(4)
	painel.add_theme_stylebox_override("panel", s)
	painel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	painel.offset_left = -262
	painel.offset_right = -12
	painel.offset_top = 64
	painel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hud.add_child(painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	painel.add_child(v)
	hud_mao = _rotulo(16, Color.WHITE)
	v.add_child(hud_mao)
	hud_conta = _rotulo(16, Color8(250, 220, 120))
	v.add_child(hud_conta)


func _rotulo(tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	return l


func _atualizar_hud() -> void:
	if hud == null:
		return
	var carregando: bool = p["triagem"] and not p["soltura"]
	var plantando: bool = p["plantio"] and not p["mata"]
	hud.visible = (carregando or plantando) and not p["fim"]
	if carregando:
		hud_mao.text = "Na mão: caixa " + _nome_soltura()
		hud_conta.text = "Leve até a rampa de soltura"
	elif plantando:
		hud_mao.text = "Na mão: " + ("muda de " + String(p["muda"]) if p["muda"] != "" else "nada (pegue no viveiro)")
		hud_conta.text = "Nativas plantadas: %d de %d" % [p["plantadas"].size(), META]


# ---------- fim da fase ----------

func _encerramento() -> void:
	p["fim"] = true
	ocupado = true
	_atualizar()
	Objetivos.limpar()

	var tela := CanvasLayer.new()
	tela.layer = 70
	tela.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(tela)
	var preto := ColorRect.new()
	preto.color = Color.BLACK
	preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	preto.modulate.a = 0.0
	tela.add_child(preto)
	var t := Label.new()
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.offset_left = 160
	t.offset_right = -160
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_font_size_override("font_size", 30)
	t.modulate.a = 0.0
	preto.add_child(t)
	get_tree().paused = true

	var tw := tela.create_tween()
	tw.tween_property(preto, "modulate:a", 1.0, 1.0)
	await tw.finished
	var frases := [
		"Os animais resgatados foram para o Refúgio Biológico, para o atendimento veterinário e para o Instituto Butantan.",
		"As mudas nativas plantadas na beira do lago viraram mata, e hoje protegem a água e os bichos.",
		"Triagem certa de primeira: %d de %d\nMudas nativas: %d    Exóticas: %d\nPontos: %d\nInsígnia: Plantador de Futuro" % [
			int(p["de_primeira"]), int(p["total"]), p["plantadas"].size(), int(p["exoticas"]), maxi(0, int(p["pontos"]))],
		"Fase 6 concluída",
	]
	for frase in frases:
		t.text = frase
		Audio.frase_final(frase)
		tw = tela.create_tween()
		tw.tween_property(t, "modulate:a", 1.0, 0.8)
		tw.tween_interval(3.2)
		tw.tween_property(t, "modulate:a", 0.0, 0.6)
		await tw.finished

	ir_para_fase_7()


func ir_para_fase_7() -> void:
	Historia.registrar(6, 1 + int(int(p["de_primeira"]) >= int(p["total"])) + int(int(p["exoticas"]) == 0), maxi(0, int(p["pontos"])))
	Historia.fase = 7
	Historia.salvar()
	Transicao.ir_para(PROXIMA_CENA, "", "down")
