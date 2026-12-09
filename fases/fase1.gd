extends Node2D

## Fase 1: Santa Helena Velha. O mesmo script fica num nó "Fase1" em cada mapa da vila;
## ele liga só os filhos que existem naquele mapa (Lucia, Alcides, Vera, MapaAntigo).
## O andamento é compartilhado entre os mapas por Historia.progresso("fase1").

const Interagivel := preload("res://sistema/interagivel.gd")
const MapaAgente := preload("res://sistema/mapa_agente.gd")
const PROXIMA_CENA := "res://sh_antescidade.tscn"

## objetos que eram memórias pra coletar (a coleta saiu da fase)
const NOS_ANTIGOS := ["Foto", "Sementes", "Remo"]


var p: Dictionary


func _ready() -> void:
	Historia.aplicar_teste()
	if Historia.fase != 1:
		queue_free()
		return
	p = Historia.progresso("fase1")
	if p.is_empty():
		p.merge({
			"etapa": "inicio", "lucia": false, "alcides": false, "vera": false,
			"mapa_ok": false,
		})
	_ligar()
	_atualizar_objetivos()


func _ligar() -> void:
	var lucia := get_node_or_null("Lucia") as Node2D
	if lucia:
		Interagivel.criar(lucia, 22.0, 34.0).usado.connect(_falar_lucia)
	var alcides := get_node_or_null("Alcides") as Node2D
	if alcides:
		Interagivel.criar(alcides, 22.0, 36.0).usado.connect(_falar_alcides)
	var vera := get_node_or_null("Vera") as Node2D
	if vera:
		Interagivel.criar(vera, 22.0, 36.0).usado.connect(_falar_vera)
	var mapa := get_node_or_null("MapaAntigo") as Node2D
	if mapa:
		Interagivel.criar(mapa, 22.0, 40.0).usado.connect(_ver_mapa)
	for nome in NOS_ANTIGOS:
		var n := get_node_or_null(nome)
		if n:
			n.queue_free()


# ---------- objetivos ----------

func _tudo_feito() -> bool:
	return p["lucia"] and p["alcides"] and p["vera"] and p["mapa_ok"]


func _atualizar_objetivos() -> void:
	if p["etapa"] == "fim":
		Objetivos.limpar()
		return
	Objetivos.definir("Fase 1 - Santa Helena, anos 70")
	if p["etapa"] == "inicio":
		Objetivos.adicionar("lucia", "Conversar com a Lúcia, perto da casa laranja")
		return
	Objetivos.adicionar("lucia", "Conversar com a Lúcia")
	Objetivos.concluir("lucia")
	Objetivos.adicionar("alcides", "Conversar com Seu Alcides na roça")
	if p["alcides"]:
		Objetivos.concluir("alcides")
	Objetivos.adicionar("vera", "Encontrar Seu Verá no porto")
	if p["vera"]:
		Objetivos.concluir("vera")
	Objetivos.adicionar("mapa", "Completar o Mapa do Agente, na escola")
	if p["mapa_ok"]:
		Objetivos.concluir("mapa")


func _antes_de_comecar() -> bool:
	if p["etapa"] == "inicio":
		Dialogo.falar(["Melhor falar com a Lúcia primeiro. Ela está perto da casa laranja, na entrada da vila."])
		return true
	return false


func _depois() -> void:
	_atualizar_objetivos()
	if _tudo_feito() and p["etapa"] != "fim":
		await _encerramento()


func _ver_mapa() -> void:
	if _antes_de_comecar():
		return
	if p["mapa_ok"]:
		await Dialogo.falar(["O mapa antigo da escola. Santa Helena, na beira do Rio Paraná."])
		return
	await Dialogo.falar([
		"Um mapa antigo na frente da escola. Alguém tirou os nomes dos lugares!",
		"Ajude a colocar cada nome no lugar certo.",
	])
	var m := MapaAgente.new()
	add_child(m)
	var erros: int = await m.concluido
	p["mapa_ok"] = true
	p["mapa_erros"] = erros
	await Dialogo.falar(["Santa Helena fica na beira do Rio Paraná, na fronteira com o Paraguai."])
	await _depois()


# ---------- personagens ----------

func _falar_lucia() -> void:
	if p["etapa"] == "inicio":
		await Dialogo.falar([
			["Lúcia", "Oi! Você é novo aqui? Eu sou a Lúcia."],
			["Lúcia", "Bem-vindo a Santa Helena! Aquela casa laranja é a nossa."],
			["Lúcia", "Meu pai, o Seu Alcides, tá na roça. É só seguir a estrada, passando a igreja e o cemitério."],
			["Lúcia", "E lá no fim da estrada tem o porto, no Rio Paraná. Dá pra ver o Paraguai do outro lado!"],
					])
		p["etapa"] = "explorando"
		p["lucia"] = true
		_atualizar_objetivos()
		return
	await Dialogo.falar([["Lúcia", _dica_lucia()]])


func _dica_lucia() -> String:
	if not p["alcides"]:
		return "Já falou com o meu pai? Ele tá na roça, depois do cemitério."
	if not p["vera"]:
		return "O Seu Verá pesca lá no porto, no fim da estrada. Ele sabe muita coisa do rio."
	if not p["mapa_ok"]:
		return "Na frente da escola tem um mapa antigo. A professora sempre mostra onde fica o Paraguai nele."
	return "Que bom que você conheceu tudo! Santa Helena é bonita, né?"


func _falar_alcides() -> void:
	if _antes_de_comecar():
		return
	if p["alcides"]:
		await Dialogo.falar([["Seu Alcides", "O milho tá bonito esse ano. Se Deus quiser, a colheita vai ser boa."]])
		return
	await Dialogo.falar([
		["Seu Alcides", "Bom dia! Você é amigo da Lúcia? Seja bem-vindo."],
		["Seu Alcides", "Eu vim do Rio Grande do Sul faz uns vinte anos, com a família. Quando cheguei aqui, era só mato."],
		["Seu Alcides", "Foi muito suor pra abrir essa roça. Aqui é a nossa vida."],
		["Seu Alcides", "A gente vive do que planta: milho, feijão... o sustento vem da terra."],
	])
	p["alcides"] = true
	await _depois()


func _falar_vera() -> void:
	if _antes_de_comecar():
		return
	if p["vera"]:
		await Dialogo.falar([["Seu Verá", "O rio está calmo hoje. Bom pra pescar."]])
		return
	await Dialogo.falar([
		["Seu Verá", "Boa tarde. O peixe está bom hoje."],
		["Seu Verá", "Meu povo, os Avá-Guarani, vive na beira deste rio há muito tempo, antes de existir estrada."],
		["Seu Verá", "Lá em Jacutinga, rio abaixo, é o nosso [g]tekoha[/g]: o lugar onde a gente vive do nosso jeito."],
		["Seu Verá", "O rio é caminho, alimento e trabalho pra todo mundo aqui."],
	])
	p["vera"] = true
	await _depois()


# ---------- fim da fase ----------

func _encerramento() -> void:
	p["etapa"] = "fim"
	await get_tree().create_timer(0.8).timeout
	await Dialogo.falar([
		["Rádio", "Atenção, ouvintes: as obras da usina de Itaipu seguem a todo vapor em Foz do Iguaçu..."],
		["Rádio", "Quando estiver pronta, a barragem vai fechar o Rio Paraná."],
	])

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
	for frase in ["Fase 1 concluída", "Insígnia: Explorador do Paraná", "1978 — chega a notícia"]:
		t.text = frase
		Audio.frase_final(frase)
		tw = tela.create_tween()
		tw.tween_property(t, "modulate:a", 1.0, 0.8)
		tw.tween_interval(3.0)
		tw.tween_property(t, "modulate:a", 0.0, 0.6)
		await tw.finished

	ir_para_fase_2()


func ir_para_fase_2() -> void:
	var e := int(p.get("mapa_erros", 0))
	Historia.registrar(1, 3 if e == 0 else (2 if e <= 2 else 1))
	Historia.fase = 2
	Historia.salvar()
	Transicao.ir_para(PROXIMA_CENA, "", "down")
