extends Node2D

## Fase 3: Tekoha Jacutinga, contada no porto com Seu Verá.
## Tarefas: milho (avati), água (y), ervas (ka'aguy), animal (mymba), história no fogo (tekoha)
## e o minijogo Palavras do Tekoha.

const Interagivel := preload("res://sistema/interagivel.gd")
const Minijogo := preload("res://sistema/palavras_tekoha.gd")
const MILHO_PRECISA := 3
const ERVAS_PRECISA := 3
const MILHO_COLHIDO := Rect2(64, 0, 16, 32)
const BALDE_VAZIO := Rect2(0, 0, 16, 16)
const BALDE_CHEIO := Rect2(0, 16, 16, 16)
const PROXIMA_CENA := "res://sh_antescidade_alagada.tscn"


var p: Dictionary
var milhos: Array[Sprite2D] = []
var areas_milho: Array = []
var ervas: Array[Sprite2D] = []
var areas_erva: Array = []
var area_balde
var area_agua
var area_veado
var balde_player: Sprite2D
var _t_fogo := 0.0

@onready var vera: Node2D = $Vera
@onready var fogo: Sprite2D = $Fogueira/Sprite
@onready var balde: Sprite2D = $Balde
@onready var veado: Node2D = $Veado
@onready var ponto_agua: Marker2D = $PontoAgua


func _ready() -> void:
	Historia.aplicar_teste()
	if Historia.fase != 3:
		queue_free()
		return
	p = Historia.progresso("fase3")
	if p.is_empty():
		p.merge({
			"etapa": "inicio", "milho": [], "ervas": [], "balde": "chao",
			"viu_mymba": false, "entregou_milho": false, "entregou_ervas": false,
		})
	_ligar()
	_restaurar.call_deferred()
	_atualizar_objetivos()


func _process(delta: float) -> void:
	_t_fogo += delta * 8.0
	fogo.frame = int(_t_fogo) % fogo.hframes


func _ligar() -> void:
	Interagivel.criar(vera, 22.0, 34.0).usado.connect(_falar_vera)
	for n in get_children():
		if n.name.begins_with("Milho"):
			var i := milhos.size()
			milhos.append(n as Sprite2D)
			var a = Interagivel.criar(n as Node2D, 12.0, 36.0)
			a.position = Vector2(0, -6)
			a.usado.connect(_colher_milho.bind(i))
			areas_milho.append(a)
		elif n.name.begins_with("Erva"):
			var i := ervas.size()
			ervas.append(n as Sprite2D)
			var a = Interagivel.criar(n as Node2D, 14.0, 20.0)
			a.usado.connect(_colher_erva.bind(i))
			areas_erva.append(a)
			_brilhar(n as CanvasItem)
	area_balde = Interagivel.criar(balde, 14.0, 22.0)
	area_balde.usado.connect(_pegar_balde)
	area_agua = Interagivel.criar(ponto_agua, 24.0, 24.0)
	area_agua.usado.connect(_encher_balde)
	area_veado = Interagivel.criar(veado, 30.0, 30.0)
	area_veado.usado.connect(_ver_mymba)


func _brilhar(n: CanvasItem) -> void:
	var tw := n.create_tween().set_loops()
	tw.tween_property(n, "modulate", Color(1.5, 1.5, 1.2), 0.6)
	tw.tween_property(n, "modulate", Color.WHITE, 0.6)


func _restaurar() -> void:
	for i in p["milho"]:
		milhos[i].region_rect = MILHO_COLHIDO
		areas_milho[i].ativo = false
	if p["milho"].size() >= MILHO_PRECISA:
		for a in areas_milho:
			a.ativo = false
	for i in p["ervas"]:
		ervas[i].visible = false
		areas_erva[i].ativo = false
	match p["balde"]:
		"vazio", "cheio":
			balde.visible = false
			area_balde.ativo = false
			_balde_na_mao(BALDE_VAZIO if p["balde"] == "vazio" else BALDE_CHEIO)
		"entregue":
			balde.region_rect = BALDE_CHEIO
			area_balde.ativo = false
	area_veado.ativo = not p["viu_mymba"]
	area_agua.ativo = p["balde"] != "entregue"


# ---------- objetivos ----------

func _tarefas_ok() -> bool:
	return p["entregou_milho"] and p["entregou_ervas"] and p["balde"] == "entregue" and p["viu_mymba"]


func _atualizar_objetivos() -> void:
	Objetivos.definir("Fase 3 - Tekoha Jacutinga")
	if p["etapa"] == "inicio":
		Objetivos.adicionar("falar", "Falar com Seu Verá perto da fogueira")
		return
	var nm: int = p["milho"].size()
	if p["entregou_milho"]:
		Objetivos.adicionar("milho", "Ajudar na roça de milho")
		Objetivos.concluir("milho")
	elif nm >= MILHO_PRECISA:
		Objetivos.adicionar("milho", "Levar o milho para Seu Verá")
	else:
		Objetivos.adicionar("milho", "Colher milho na roça (%d/%d)" % [nm, MILHO_PRECISA])

	match p["balde"]:
		"chao": Objetivos.adicionar("agua", "Pegar o balde perto da fogueira")
		"vazio": Objetivos.adicionar("agua", "Encher o balde na ponta do trapiche")
		"cheio": Objetivos.adicionar("agua", "Levar a água para Seu Verá")
		"entregue":
			Objetivos.adicionar("agua", "Buscar água no rio")
			Objetivos.concluir("agua")

	var ne: int = p["ervas"].size()
	if p["entregou_ervas"]:
		Objetivos.adicionar("ervas", "Encontrar ervas na mata")
		Objetivos.concluir("ervas")
	elif ne >= ERVAS_PRECISA:
		Objetivos.adicionar("ervas", "Levar as ervas para Seu Verá")
	else:
		Objetivos.adicionar("ervas", "Encontrar ervas na mata (%d/%d)" % [ne, ERVAS_PRECISA])

	Objetivos.adicionar("mymba", "Observar um animal na mata")
	if p["viu_mymba"]:
		Objetivos.concluir("mymba")

	if p["etapa"] == "tarefas":
		if _tarefas_ok():
			Objetivos.adicionar("historia", "Ouvir a história de Seu Verá")
	elif p["etapa"] == "historia":
		Objetivos.adicionar("historia", "Ouvir a história de Seu Verá junto ao fogo")
	else:
		Objetivos.adicionar("historia", "Ouvir a história de Seu Verá")
		Objetivos.concluir("historia")
		Objetivos.adicionar("palavras", "Completar \"Palavras do Tekoha\"")
		if p["etapa"] == "fim":
			Objetivos.concluir("palavras")


func _antes_de_comecar() -> bool:
	if p["etapa"] == "inicio":
		Dialogo.falar(["Melhor falar com Seu Verá primeiro. Ele está perto da fogueira."])
		return true
	return false


# ---------- tarefas ----------

func _colher_milho(i: int) -> void:
	if _antes_de_comecar() or i in p["milho"]:
		return
	p["milho"].append(i)
	milhos[i].region_rect = MILHO_COLHIDO
	areas_milho[i].ativo = false
	if p["milho"].size() >= MILHO_PRECISA:
		for a in areas_milho:
			a.ativo = false
		Objetivos.aviso("Milho colhido!", "Leve para Seu Verá")
	_atualizar_objetivos()


func _colher_erva(i: int) -> void:
	if _antes_de_comecar() or i in p["ervas"]:
		return
	p["ervas"].append(i)
	ervas[i].visible = false
	areas_erva[i].ativo = false
	if p["ervas"].size() >= ERVAS_PRECISA:
		Objetivos.aviso("Ervas encontradas!", "Leve para Seu Verá")
	_atualizar_objetivos()


func _pegar_balde() -> void:
	if _antes_de_comecar() or p["balde"] != "chao":
		return
	p["balde"] = "vazio"
	balde.visible = false
	area_balde.ativo = false
	_balde_na_mao(BALDE_VAZIO)
	_atualizar_objetivos()


func _encher_balde() -> void:
	if _antes_de_comecar():
		return
	match p["balde"]:
		"chao":
			Dialogo.falar(["Você precisa de um balde. Tem um perto da fogueira."])
		"vazio":
			p["balde"] = "cheio"
			balde_player.region_rect = BALDE_CHEIO
			Objetivos.aviso("Balde cheio!", "Leve a água para Seu Verá")
			_atualizar_objetivos()


func _ver_mymba() -> void:
	if _antes_de_comecar() or p["viu_mymba"]:
		return
	p["viu_mymba"] = true
	area_veado.ativo = false
	await Dialogo.falar([
		"Um veado bebe água na beira da mata. Você observa em silêncio, sem assustar.",
		"Esse é um [g]mymba[/g]: em guarani, animal é [g]mymba[/g]. A mata é a casa dele.",
	])
	Historia.aprender("mymba")
	_atualizar_objetivos()


func _balde_na_mao(regiao: Rect2) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	if balde_player == null:
		balde_player = Sprite2D.new()
		balde_player.texture = balde.texture
		balde_player.region_enabled = true
		balde_player.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		balde_player.position = Vector2(0, -34)
		balde_player.z_index = 5
		player.add_child(balde_player)
	balde_player.region_rect = regiao


# ---------- Seu Verá ----------

func _falar_vera() -> void:
	match p["etapa"]:
		"inicio":
			await _intro()
		"tarefas":
			await _entregas()
		"historia":
			await _historia()
		"minijogo":
			_abrir_minijogo()
		"fim":
			await Dialogo.falar([["Seu Verá", "Lembre das palavras, Agente. Elas são um pedaço do tekoha."]])


func _intro() -> void:
	await Dialogo.falar([
		["Seu Verá", "Que bom que você veio, Agente. Seja bem-vindo à beira do nosso rio."],
		["Seu Verá", "Meu povo, os Avá-Guarani, vive na beira deste rio há muito tempo, antes de existir estrada. Lá em Jacutinga é a nossa aldeia."],
		["Seu Verá", "Hoje tem bastante trabalho. Me ajuda? Cada tarefa vai te ensinar uma palavra na nossa língua, o guarani."],
		["Seu Verá", "Colha o milho da roça, traga água do rio e procure ervas na mata."],
		["Seu Verá", "Na mata, observe também algum animal. Com calma, sem assustar."],
		["Seu Verá", "Depois volte aqui, pra perto do fogo."],
	])
	p["etapa"] = "tarefas"
	_atualizar_objetivos()


func _entregas() -> void:
	var falas: Array = []
	var aprendeu: Array[String] = []
	if p["milho"].size() >= MILHO_PRECISA and not p["entregou_milho"]:
		falas.append(["Seu Verá", "Que milho bonito! Na nossa língua, milho é [g]avati[/g]."])
		falas.append(["Seu Verá", "A roça de [g]avati[/g] garante o alimento de todo mundo da aldeia."])
		p["entregou_milho"] = true
		aprendeu.append("avati")
	if p["balde"] == "cheio":
		falas.append(["Seu Verá", "Obrigado. Água, em guarani, é [g]y[/g]."])
		falas.append(["Seu Verá", "O rio é o centro da nossa vida: dá água pra beber, dá peixe e é o caminho das canoas."])
		p["balde"] = "entregue"
		aprendeu.append("y")
	if p["ervas"].size() >= ERVAS_PRECISA and not p["entregou_ervas"]:
		falas.append(["Seu Verá", "Essas ervas viram remédio. Elas vêm da [g]ka'aguy[/g], a mata."])
		falas.append(["Seu Verá", "A [g]ka'aguy[/g] dá alimento, remédio e é a casa dos animais."])
		p["entregou_ervas"] = true
		aprendeu.append("ka'aguy")

	if falas.is_empty():
		falas.append(["Seu Verá", "Ainda falta: " + ", ".join(PackedStringArray(_pendentes())) + "."])
	elif _tarefas_ok():
		falas.append(["Seu Verá", "Você trabalhou bem hoje. Agora fale comigo de novo: quero te contar uma história junto ao fogo."])

	await Dialogo.falar(falas)
	if p["balde"] == "entregue" and balde_player:
		balde_player.queue_free()
		balde_player = null
		balde.region_rect = BALDE_CHEIO
		balde.visible = true
		area_agua.ativo = false
	for w in aprendeu:
		Historia.aprender(w)
	if _tarefas_ok():
		p["etapa"] = "historia"
	_atualizar_objetivos()


func _pendentes() -> Array[String]:
	var l: Array[String] = []
	if not p["entregou_milho"]:
		l.append("colher o milho" if p["milho"].size() < MILHO_PRECISA else "me trazer o milho")
	match p["balde"]:
		"chao", "vazio": l.append("buscar água no rio")
		"cheio": l.append("me dar a água")
	if not p["entregou_ervas"]:
		l.append("procurar as ervas na mata" if p["ervas"].size() < ERVAS_PRECISA else "me trazer as ervas")
	if not p["viu_mymba"]:
		l.append("observar um animal na mata")
	return l


func _historia() -> void:
	await Dialogo.falar([
		["Seu Verá", "Senta aqui perto do fogo."],
		["Seu Verá", "Aqui é o nosso [g]tekoha[/g]. Não é só terra para plantar: é onde vivemos do nosso jeito, com os nossos parentes."],
		["Agente", "E o que vai acontecer com a aldeia quando a água subir?"],
		["Seu Verá", "Disseram que vamos para um lugar chamado Ocoy. Pedimos muito mais terra do que vão dar."],
		["Seu Verá", "Mas o rio... o rio não vai com a gente."],
		["Seu Verá", "Lembre destas palavras, Agente. Vamos ver se você aprendeu?"],
	])
	Historia.aprender("tekoha")
	p["etapa"] = "minijogo"
	_atualizar_objetivos()
	await get_tree().create_timer(1.0).timeout
	_abrir_minijogo()


func _abrir_minijogo() -> void:
	var m := Minijogo.new()
	add_child(m)
	await m.concluido
	p["etapa"] = "fim"
	_atualizar_objetivos()
	await Dialogo.falar([["Seu Verá", "Isso. Uma palavra lembrada é um pedaço do tekoha que não se perde."]])
	await _encerramento()


func _encerramento() -> void:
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
	Objetivos.limpar()

	var tw := tela.create_tween()
	tw.tween_property(preto, "modulate:a", 1.0, 1.0)
	await tw.finished
	for frase in [
		"Em 1982, as famílias de Jacutinga foram transferidas para a reserva do Ocoy, em São Miguel do Iguaçu.",
		"A terra era bem menor do que a comunidade pedia. E o rio ficou para trás.",
		"Os Avá-Guarani continuam vivendo no oeste do Paraná e lutando pelo seu território.",
		"Fase 3 concluída",
		"Insígnia: Guardião das Palavras",
	]:
		t.text = frase
		Audio.frase_final(frase)
		tw = tela.create_tween()
		tw.tween_property(t, "modulate:a", 1.0, 0.8)
		tw.tween_interval(3.5)
		tw.tween_property(t, "modulate:a", 0.0, 0.6)
		await tw.finished

	ir_para_fase_4()


func ir_para_fase_4() -> void:
	Historia.registrar(3, 3)
	Historia.fase = 4
	Historia.salvar()
	Transicao.ir_para(PROXIMA_CENA, "", "down")
