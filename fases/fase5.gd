extends Node2D

## Fase 5: Operação Mymba Kuera, no sh_lago. Usa os bichos do nó "Bichos" do mapa,
## a canoa e o cais que já existem. Filho opcional: Ernesto (na base).
## O andamento fica em Historia.progresso("fase5").

const Interagivel := preload("res://sistema/interagivel.gd")
const Fauna := preload("res://sistema/fauna.gd")
const Precisao := preload("res://sistema/precisao.gd")
const Catalogo := preload("res://sistema/catalogo.gd")
const EMOJIS: Texture2D = preload("res://assets/UI/speech bubble, emojis, reaction.png")
const AGUA: Texture2D = preload("res://lago/agua.png")
const PROXIMA_CENA := "res://sh_triagem.tscn"

const META := 10
const CAPACIDADE := 3
const GASTO := 1.1
const RAIO_BASE := 80.0
const TAMANHO := Vector2(1312, 768)
const CENTRO_CANOA := Vector2(0, -6)

## lugares onde os bichos ficam (e para onde fogem)
const PONTOS := [
	[Vector2(240, 128), "numa ilhota a noroeste"],
	[Vector2(560, 92), "numa ilhota ao norte"],
	[Vector2(430, 245), "na ilha grande"],
	[Vector2(772, 152), "numa ilhota com um pinheiro"],
	[Vector2(1112, 296), "na ilha do leste"],
	[Vector2(620, 540), "numa ilhota perto da base"],
	[Vector2(985, 630), "numa ilhota ao sul"],
	[Vector2(1200, 618), "numa ilhota a sudeste"],
	[Vector2(776, 352), "no telhado de uma casa"],
	[Vector2(888, 400), "no telhado de uma casa"],
	[Vector2(820, 478), "no telhado de uma casa"],
]


class Minimapa extends Control:
	var dono
	var tamanho := Vector2(1312, 768)
	var agua: Texture2D

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var e := size.x / tamanho.x
		draw_rect(Rect2(Vector2.ZERO, size), Color8(70, 140, 90))
		draw_texture_rect(agua, Rect2(Vector2.ZERO, size), false)
		draw_rect(Rect2(Vector2.ZERO, size), Color8(74, 33, 35), false, 2.0)
		if dono.cais:
			var c: Vector2 = dono.cais.global_position * e
			draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), Color8(120, 230, 120))
		for t in dono.troncos:
			if is_instance_valid(t):
				draw_rect(Rect2(t.global_position * e - Vector2(1, 1), Vector2(2, 2)), Color8(60, 36, 20))
		for a in dono.animais:
			if is_instance_valid(a) and a.visible:
				var cor := Color8(255, 150, 40) if a.name == "Jaguatirica" else Color8(250, 230, 90)
				draw_circle(a.global_position * e, 2.5, cor)
		if dono.player:
			var pp: Vector2 = dono.player.global_position * e
			draw_circle(pp, 4.0, Color.BLACK)
			draw_circle(pp, 3.0, Color.WHITE)


var p: Dictionary
var player: CharacterBody2D
var cais: Node2D
var tempo_cor: CanvasModulate
var animais: Array = []
var troncos: Array = []
var vel_barco := 75.0
var invulneravel := 0.0
var na_base := false
var ocupado := false
var minijogo := false

var hud: CanvasLayer
var hud_comb: ColorRect
var hud_casco: Array = []
var hud_carga: Label
var hud_cat: Label
var minimapa: Minimapa


func _ready() -> void:
	Historia.aplicar_teste()
	if Historia.fase != 5:
		queue_free()
		return
	p = Historia.progresso("fase5")
	if p.is_empty():
		p.merge({
			"intro": false, "fim": false, "combustivel": 100.0, "casco": 3,
			"carga": [], "catalogados": [], "fugas": 0, "erros": 0, "avisou_baixo": false,
		})
	player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	vel_barco = float(player.get("velocidade_barco"))
	player.set("alcance_rede", 44.0)
	player.set("largura_rede", 26.0)
	var raiz := owner as Node
	cais = raiz.get_node_or_null("Cais") as Node2D
	tempo_cor = raiz.get_node_or_null("Tempo") as CanvasModulate
	var entulho := raiz.get_node_or_null("Entulho")
	if entulho:
		for t in entulho.get_children():
			if String(t.name).begins_with("Tronco"):
				troncos.append(t)
	var bichos := raiz.get_node_or_null("Bichos")
	if bichos:
		for a in bichos.get_children():
			_preparar_animal(a)
	var ernesto := get_node_or_null("Ernesto") as Node2D
	if ernesto:
		Interagivel.criar(ernesto, 22.0, 36.0).usado.connect(_falar_ernesto)
	_montar_hud()
	_atualizar_objetivos()
	_atualizar_hud()
	if not p["intro"] and ernesto == null:
		await get_tree().create_timer(0.6).timeout
		await _introducao()


func _preparar_animal(a: Node) -> void:
	if not Fauna.ANIMAIS.has(String(a.name)):
		return
	var esp := String(a.name)
	if esp in p["catalogados"] or _na_carga(esp):
		a.queue_free()
		return
	a.set("ao_tentar", _tentar)
	a.set("ao_resgatar", _resgatar)
	animais.append(a)


func _na_carga(esp: String) -> bool:
	for f in p["carga"]:
		if f["especie"] == esp:
			return true
	return false


func _lugar(pos: Vector2) -> String:
	var melhor := ""
	var d := INF
	for pt in PONTOS:
		var dd: float = pos.distance_to(pt[0])
		if dd < d:
			d = dd
			melhor = pt[1]
	return melhor


func _lugares() -> Array:
	var r: Array = []
	for pt in PONTOS:
		if not pt[1] in r:
			r.append(pt[1])
	return r


# ---------- resgate ----------

func _tentar(a: Node2D, ferramenta: String) -> bool:
	if minijogo or p["fim"]:
		return false
	if not p["intro"]:
		Dialogo.falar([["Agente", "Preciso falar com o Ernesto primeiro. Ele está na base, perto do cais."]])
		return false
	if p["carga"].size() >= CAPACIDADE:
		Dialogo.falar([["Agente", "A canoa está cheia! Preciso voltar ao cais da base pra descarregar."]])
		return false
	var dados: Dictionary = Fauna.ANIMAIS[String(a.name)]
	if ferramenta != dados["ferramenta"]:
		_fugir(a, true)
		return false
	a.set_meta("ferramenta", ferramenta)
	a.set_meta("onde", _lugar(a.global_position))
	return true


func _resgatar(a: Node2D) -> void:
	if minijogo:
		return
	minijogo = true
	a.call("prender")
	var ferramenta: String = a.get_meta("ferramenta", "rede")
	var raro := a.name == "Jaguatirica"
	var m := Precisao.new()
	m.titulo_texto = ("Rede" if ferramenta == "rede" else "Laço") + ": segure firme!"
	m.zona = 50.0 if raro else 80.0
	m.velocidade = 1.4 if raro else 1.0
	add_child(m)
	var ok: bool = await m.concluido
	minijogo = false
	if ok:
		_embarcar(a)
	else:
		_fugir(a, false)


func _embarcar(a: Node2D) -> void:
	var esp := String(a.name)
	var spr := a.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var icone: Texture2D = spr.sprite_frames.get_frame_texture("idle_side", 0)
	p["carga"].append({
		"especie": esp, "onde": a.get_meta("onde", _lugar(a.global_position)),
		"ferramenta": a.get_meta("ferramenta", "rede"), "icone": icone,
	})
	animais.erase(a)
	a.call("sumir_com_coracao")
	var dados: Dictionary = Fauna.ANIMAIS[esp]
	var n: int = p["carga"].size()
	if n >= CAPACIDADE:
		Objetivos.aviso("%s na canoa! Canoa cheia." % dados["nome"], "Volte ao cais da base para catalogar")
	else:
		Objetivos.aviso("%s na canoa!" % dados["nome"], "Canoa: %d de %d" % [n, CAPACIDADE])
	_atualizar_objetivos()


func _fugir(a: Node2D, ferramenta_errada: bool) -> void:
	p["fugas"] = int(p["fugas"]) + 1
	a.call("prender")
	var dados: Dictionary = Fauna.ANIMAIS[String(a.name)]
	if ferramenta_errada:
		Objetivos.aviso("%s se assustou e fugiu!" % dados["nome"],
			"Ferramenta errada. Dica do Ernesto: tente %s" % Fauna.FERRAMENTAS[dados["ferramenta"]])
	else:
		Objetivos.aviso("%s escapou!" % dados["nome"], "Fugiu para outro lugar. Tente de novo!")
	var destino := _ponto_fuga(a)
	var tw := a.create_tween()
	tw.tween_property(a, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func() -> void: a.global_position = destino)
	tw.tween_property(a, "modulate:a", 1.0, 0.35)
	tw.tween_callback(Callable(a, "soltar"))


func _ponto_fuga(a: Node2D) -> Vector2:
	var opcoes: Array = []
	for pt in PONTOS:
		var q: Vector2 = pt[0]
		if q.distance_to(a.global_position) < 120.0 or q.distance_to(player.global_position) < 120.0:
			continue
		var livre := true
		for b in animais:
			if b != a and is_instance_valid(b) and b.global_position.distance_to(q) < 24.0:
				livre = false
				break
		if livre:
			opcoes.append(q)
	if opcoes.is_empty():
		return a.global_position
	return opcoes.pick_random() + Vector2(randf_range(-6, 6), randf_range(-4, 4))


# ---------- canoa: combustível, casco e base ----------

func _physics_process(delta: float) -> void:
	if p.is_empty() or ocupado or not p["intro"] or p["fim"]:
		return
	var no_barco: bool = player.get("no_barco")
	var dist_base := player.global_position.distance_to(cais.global_position) if cais else 0.0
	if no_barco:
		var v := clampf(player.velocity.length() / vel_barco, 0.0, 1.0)
		p["combustivel"] = maxf(0.0, float(p["combustivel"]) - (0.15 + 0.85 * v) * GASTO * delta)
		var fator := 1.0
		if float(p["combustivel"]) <= 0.0:
			if dist_base > RAIO_BASE * 2.0:
				_falhar("O combustível acabou longe da base.", "Fique de olho na barra de combustível!")
				return
			fator = 0.35
		player.set("velocidade_barco", vel_barco * fator)
		if float(p["combustivel"]) < 25.0 and not p["avisou_baixo"]:
			p["avisou_baixo"] = true
			Objetivos.aviso("Combustível baixo!", "Volte para a base antes que acabe")
		_checar_troncos(delta)
	if dist_base < RAIO_BASE:
		if not na_base:
			na_base = true
			_chegou_na_base(no_barco)
		elif no_barco:
			p["combustivel"] = 100.0
	else:
		na_base = false
	_atualizar_hud()


func _checar_troncos(delta: float) -> void:
	invulneravel -= delta
	if invulneravel > 0.0:
		return
	var centro := player.global_position + CENTRO_CANOA
	for t in troncos:
		if not is_instance_valid(t):
			continue
		var tp: Vector2 = t.global_position + Vector2(0, -4)
		if centro.distance_to(tp) < 13.0:
			_bater(tp)
			return


func _bater(tp: Vector2) -> void:
	invulneravel = 1.5
	p["casco"] = int(p["casco"]) - 1
	var dir := (player.global_position + CENTRO_CANOA - tp).normalized()
	player.velocity = dir * 60.0
	player.global_position += dir * 6.0
	var tw := player.create_tween()
	tw.tween_property(player, "modulate", Color(1, 0.4, 0.4), 0.1)
	tw.tween_property(player, "modulate", Color.WHITE, 0.4)
	_atualizar_hud()
	if int(p["casco"]) <= 0:
		_falhar("O casco da canoa quebrou.", "Desvie dos troncos boiando!")
		return
	Objetivos.aviso("Bateu num tronco!", "Casco: %d de 3" % int(p["casco"]))


func _chegou_na_base(no_barco: bool) -> void:
	if not no_barco and p["carga"].is_empty():
		return
	if float(p["combustivel"]) < 99.0:
		p["combustivel"] = 100.0
		p["avisou_baixo"] = false
		Objetivos.aviso("Combustível cheio", "A canoa foi abastecida na base")
	if p["carga"].is_empty():
		return
	ocupado = true
	var c := Catalogo.new()
	c.fichas = p["carga"].duplicate()
	c.lugares = _lugares()
	add_child(c)
	var erros: int = await c.concluido
	p["erros"] = int(p["erros"]) + erros
	for f in p["carga"]:
		p["catalogados"].append(f["especie"])
		Historia.catalogar(String(f["especie"]))
	p["carga"].clear()
	ocupado = false
	var n: int = p["catalogados"].size()
	Objetivos.aviso("Animais catalogados: %d de %d" % [n, META], "Eles vão receber cuidados na base")
	_atualizar_objetivos()
	if n >= META:
		_encerramento()


# ---------- Ernesto e objetivos ----------

func _falar_ernesto() -> void:
	if p["intro"]:
		var n: int = p["catalogados"].size()
		await Dialogo.falar([["Ernesto", "Já catalogamos %d. Faltam %d! Rede pra bicho pequeno, laço pra bicho grande." % [n, maxi(0, META - n)]]])
		return
	await _introducao()


func _introducao() -> void:
	await Dialogo.falar([
		["Ernesto", "Agente! Que bom que você veio. [g]Mymba[/g] quer dizer animal em guarani."],
		["Ernesto", "Esta é a Operação Mymba Kuera: tirar da água os bichos ilhados em ilhas, árvores e telhados."],
		["Ernesto", "Pegue a canoa no cais (Z perto dela). A rede (E) é pra bicho pequeno, de perto. O laço (C) é pra bicho grande, de longe."],
		["Ernesto", "Ferramenta errada assusta o bicho e ele foge. Com a certa, puxe na hora certa!"],
		["Ernesto", "A canoa leva só 3 bichos. Traga eles aqui no cais pra gente catalogar, e aproveite pra abastecer."],
		["Ernesto", "Cuidado com os troncos boiando: três batidas e o casco não aguenta. E fique de olho no combustível!"],
		["Ernesto", "Precisamos catalogar 10 animais. Dizem que tem até uma jaguatirica por aí..."],
	])
	Historia.aprender("mymba")
	p["intro"] = true
	_atualizar_objetivos()
	_atualizar_hud()


func _atualizar_objetivos() -> void:
	if p["fim"]:
		Objetivos.limpar()
		return
	Objetivos.definir("Fase 5 - Operação Mymba Kuera")
	if not p["intro"]:
		Objetivos.adicionar("ernesto", "Falar com o Ernesto, na base")
		return
	var n: int = p["catalogados"].size()
	Objetivos.adicionar("animais", "Resgatar e catalogar animais (%d/%d)" % [n, META])
	if n >= META:
		Objetivos.concluir("animais")
	Objetivos.adicionar("raro", "Encontrar o animal raro: jaguatirica (opcional)")
	if "Jaguatirica" in p["catalogados"] or _na_carga("Jaguatirica"):
		Objetivos.concluir("raro")
	Objetivos.adicionar("base", "Voltar ao cais para descarregar e abastecer")


# ---------- HUD ----------

func _rotulo(tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	return l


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
	painel.offset_left = -232
	painel.offset_right = -12
	painel.offset_top = 64
	painel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hud.add_child(painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	painel.add_child(v)

	var l1 := _rotulo(16, Color.WHITE)
	l1.text = "Combustível"
	v.add_child(l1)
	var fundo := ColorRect.new()
	fundo.color = Color(0.15, 0.12, 0.1, 0.9)
	fundo.custom_minimum_size = Vector2(196, 14)
	v.add_child(fundo)
	hud_comb = ColorRect.new()
	hud_comb.size = Vector2(196, 14)
	fundo.add_child(hud_comb)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 6)
	v.add_child(linha)
	var l2 := _rotulo(16, Color.WHITE)
	l2.text = "Casco"
	linha.add_child(l2)
	for i in 3:
		var c := ColorRect.new()
		c.custom_minimum_size = Vector2(26, 14)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linha.add_child(c)
		hud_casco.append(c)

	hud_carga = _rotulo(16, Color.WHITE)
	v.add_child(hud_carga)
	hud_cat = _rotulo(16, Color8(250, 220, 120))
	v.add_child(hud_cat)

	minimapa = Minimapa.new()
	minimapa.dono = self
	minimapa.tamanho = TAMANHO
	minimapa.agua = AGUA
	minimapa.custom_minimum_size = Vector2(196, 115)
	v.add_child(minimapa)


func _atualizar_hud() -> void:
	if hud == null:
		return
	hud.visible = p["intro"] and not p["fim"]
	var c := float(p["combustivel"]) / 100.0
	hud_comb.size.x = 196.0 * c
	hud_comb.color = Color8(110, 200, 100) if c > 0.5 else (Color8(240, 190, 60) if c > 0.25 else Color8(230, 80, 60))
	for i in hud_casco.size():
		var r: ColorRect = hud_casco[i]
		r.color = Color8(170, 110, 60) if i < int(p["casco"]) else Color(0.2, 0.2, 0.2, 0.6)
	hud_carga.text = "Canoa: %d de %d bichos" % [p["carga"].size(), CAPACIDADE]
	hud_cat.text = "Catalogados: %d de %d" % [p["catalogados"].size(), META]


# ---------- falha ----------

func _falhar(motivo: String, dica_texto: String) -> void:
	Audio.sfx("falha", -2.0)
	if ocupado:
		return
	ocupado = true
	get_tree().paused = true
	var tela := CanvasLayer.new()
	tela.layer = 70
	tela.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(tela)
	var preto := ColorRect.new()
	preto.color = Color(0, 0, 0, 0.82)
	preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.add_child(preto)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 22)
	preto.add_child(v)
	var t := _rotulo(32, Color.WHITE)
	t.text = motivo
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var d := _rotulo(24, Color8(250, 220, 120))
	d.text = "Dica: " + dica_texto
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(d)
	var s := _rotulo(20, Color.WHITE)
	s.text = "Os animais já catalogados continuam salvos. Os que estavam na canoa voltam pro lugar."
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var b := Button.new()
	b.text = "Tentar de novo a partir do último descarregamento  (Z)"
	b.add_theme_font_size_override("font_size", 22)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	b.grab_focus()
	var apertou := [false]
	b.pressed.connect(func() -> void: apertou[0] = true)
	await get_tree().create_timer(0.6, true).timeout
	while not apertou[0]:
		await get_tree().process_frame
		if Input.is_action_just_pressed("entrar"):
			apertou[0] = true
	p["casco"] = 3
	p["combustivel"] = 100.0
	p["avisou_baixo"] = false
	p["carga"] = []
	player.set("velocidade_barco", vel_barco)
	Transicao.ir_para("res://sh_lago.tscn", "chegada_base", "down")


# ---------- fim da fase ----------

func _encerramento() -> void:
	p["fim"] = true
	ocupado = true
	_atualizar_hud()
	Objetivos.limpar()
	if tempo_cor:
		var tc := create_tween()
		tc.tween_property(tempo_cor, "color", Color(1.0, 0.7, 0.52), 3.0)
		await tc.finished
	await Dialogo.falar([
		["Ernesto", "O sol está se pondo. Bom trabalho, Agente."],
		["Ernesto", "Fizemos o que podíamos. Mas muitos animais não conseguimos alcançar."],
		["Ernesto", "Por isso é tão importante pensar no ambiente antes de uma grande obra."],
		["Ernesto", "Agora começa a outra metade do trabalho: cuidar deles."],
	])

	var cat: Array = p["catalogados"]
	var pontos := 0
	for esp in cat:
		pontos += int(Fauna.ANIMAIS[esp]["pontos"])
	pontos += 10 * maxi(0, cat.size() - int(p["erros"]))
	if "Jaguatirica" in cat:
		pontos += 50
	pontos += int(p["combustivel"])
	var estrelas := 1
	if int(p["fugas"]) == 0:
		estrelas = 2
	if cat.size() >= Fauna.ANIMAIS.size() and int(p["casco"]) == 3:
		estrelas = 3
	Historia.registrar(5, estrelas, pontos)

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
		"A Operação Mymba Kuera resgatou milhares de animais no lago que se formava.",
		"Muitos foram soltos em áreas protegidas da região.",
		"Animais catalogados: %d    Fugas: %d\nPontos: %d    Estrelas: %d de 3\nInsígnia: Pega-Bicho" % [cat.size(), int(p["fugas"]), pontos, estrelas],
		"Fase 5 concluída",
	]
	for frase in frases:
		t.text = frase
		Audio.frase_final(frase)
		tw = tela.create_tween()
		tw.tween_property(t, "modulate:a", 1.0, 0.8)
		tw.tween_interval(3.2)
		tw.tween_property(t, "modulate:a", 0.0, 0.6)
		await tw.finished

	ir_para_fase_6()


func ir_para_fase_6() -> void:
	Historia.fase = 6
	Historia.salvar()
	Transicao.ir_para(PROXIMA_CENA, "", "down")
