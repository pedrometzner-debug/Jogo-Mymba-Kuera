extends Node2D

## Fase 2: a notícia da barragem (1978-81). Fica no nó "Fase2" de cada mapa da vila, junto com
## a decoração (estacas, placas, caixas). Liga só o que existe no mapa: Marta, Alcides, Lucia,
## Carta, Panfleto e os marcos de cota listados em `marcos`.

const Interagivel := preload("res://sistema/interagivel.gd")
const AlagaOuNao := preload("res://sistema/alaga_nao_alaga.gd")
const CAMINHAO: Texture2D = preload("res://fase2/caminhao_mudanca.png")
const MARCOS_TOTAL := 6
const PROXIMA_CENA := "res://sh_porto.tscn"

## Estacas deste mapa que contam como marco de cota.
@export var marcos: Array[String] = []

var p: Dictionary
var linha: CanvasItem


func _ready() -> void:
	Historia.aplicar_teste()
	if Historia.fase != 2:
		queue_free()
		return
	p = Historia.progresso("fase2")
	if p.is_empty():
		p.merge({
			"etapa": "inicio", "marcos": [], "jogo_ok": false, "alcides": false,
			"carta": false, "panfleto": false,
		})
	linha = get_node_or_null("LinhaCota") as CanvasItem
	_ligar()
	_atualizar_linha(false)
	_atualizar_objetivos()


func _id_marco(nome: String) -> String:
	var mapa := owner.scene_file_path.get_file().get_basename() if owner else "mapa"
	return mapa + "/" + nome


func _ligar() -> void:
	var marta := get_node_or_null("Marta") as Node2D
	if marta:
		Interagivel.criar(marta, 22.0, 36.0).usado.connect(_falar_marta)
	var alcides := get_node_or_null("Alcides") as Node2D
	if alcides:
		Interagivel.criar(alcides, 22.0, 36.0).usado.connect(_falar_alcides)
	var lucia := get_node_or_null("Lucia") as Node2D
	if lucia:
		Interagivel.criar(lucia, 18.0, 30.0).usado.connect(_falar_lucia)
	var carta := get_node_or_null("Carta") as Node2D
	if carta:
		_brilhar(carta)
		Interagivel.criar(carta, 18.0, 20.0).usado.connect(_ler_carta)
	var panfleto := get_node_or_null("Panfleto") as Node2D
	if panfleto:
		Interagivel.criar(panfleto, 20.0, 40.0).usado.connect(_ler_panfleto)
	for nome in marcos:
		var e := get_node_or_null(nome) as Node2D
		if e == null:
			continue
		var id := _id_marco(nome)
		if not id in p["marcos"]:
			_brilhar(e)
		var a = Interagivel.criar(e, 14.0, 24.0)
		a.usado.connect(_achar_marco.bind(id, e))


func _brilhar(n: CanvasItem) -> void:
	var tw := n.create_tween().set_loops()
	tw.tween_property(n, "modulate", Color(1.6, 1.6, 1.3), 0.5)
	tw.tween_property(n, "modulate", Color.WHITE, 0.5)
	n.set_meta("brilho", tw)


func _apagar_brilho(n: CanvasItem) -> void:
	if n.has_meta("brilho"):
		(n.get_meta("brilho") as Tween).kill()
		n.remove_meta("brilho")
	n.modulate = Color.WHITE


## A linha tracejada do chão só aparece depois que um marco deste mapa é achado.
func _atualizar_linha(animar: bool) -> void:
	if linha == null:
		return
	var achou := false
	for nome in marcos:
		if _id_marco(nome) in p["marcos"]:
			achou = true
	if not achou:
		linha.visible = false
		return
	if not linha.visible and animar:
		linha.modulate.a = 0.0
		linha.visible = true
		create_tween().tween_property(linha, "modulate:a", 1.0, 1.2)
	linha.visible = true


# ---------- objetivos ----------

func _tudo_feito() -> bool:
	return p["marcos"].size() >= MARCOS_TOTAL and p["jogo_ok"] and p["alcides"]


func _atualizar_objetivos() -> void:
	if p["etapa"] == "fim":
		Objetivos.limpar()
		return
	Objetivos.definir("Fase 2 - A notícia da barragem")
	if p["etapa"] == "inicio":
		Objetivos.adicionar("marta", "Ouvir a Engenheira Marta, no centro da cidade")
		return
	Objetivos.adicionar("marta", "Ouvir a explicação da Engenheira Marta")
	Objetivos.concluir("marta")
	var n: int = p["marcos"].size()
	Objetivos.adicionar("marcos", "Encontrar os marcos de cota (%d/%d)" % [mini(n, MARCOS_TOTAL), MARCOS_TOTAL])
	if n >= MARCOS_TOTAL:
		Objetivos.concluir("marcos")
		if not p["jogo_ok"]:
			Objetivos.adicionar("jogo", "Voltar à Engenheira Marta: \"Alaga ou não alaga?\"")
	if p["jogo_ok"]:
		Objetivos.adicionar("jogo", "Completar \"Alaga ou não alaga?\"")
		Objetivos.concluir("jogo")
	Objetivos.adicionar("alcides", "Conversar com Seu Alcides sobre a mudança")
	if p["alcides"]:
		Objetivos.concluir("alcides")


func _antes_de_comecar() -> bool:
	if p["etapa"] == "inicio":
		Dialogo.falar(["Tem uma engenheira da Itaipu no centro da cidade, seguindo a rua. Melhor ouvir o que ela tem a dizer primeiro."])
		return true
	return false


func _depois() -> void:
	_atualizar_objetivos()
	if _tudo_feito() and p["etapa"] != "fim":
		await _encerramento()


# ---------- Engenheira Marta ----------

func _falar_marta() -> void:
	if p["etapa"] == "inicio":
		await Dialogo.falar([
			["Engenheira Marta", "Bom dia! Eu sou a Marta, engenheira da Itaipu. Vim explicar o que vai acontecer aqui."],
			["Engenheira Marta", "A barragem vai fechar o Rio Paraná. A água vai subir até chegar numa certa altura: a cota de inundação."],
			["Engenheira Marta", "A água sobe até chegar nesta altura aqui, marcada nas estacas. Tudo o que estiver mais baixo vai ficar debaixo do lago."],
			["Engenheira Marta", "Os técnicos fincaram marcos de cota pela vila, pela roça e no porto. Procure as estacas vermelhas e brancas."],
			["Engenheira Marta", "Encontre seis marcos e depois volte aqui."],
		])
		p["etapa"] = "marcos"
		_atualizar_objetivos()
		return
	if p["marcos"].size() < MARCOS_TOTAL:
		await Dialogo.falar([["Engenheira Marta", "Ainda faltam marcos. Tem estacas aqui na vila, na roça do Seu Alcides e no porto."]])
		return
	if not p["jogo_ok"]:
		await Dialogo.falar([
			["Engenheira Marta", "Você achou os marcos! Agora olhe este corte do terreno."],
			["Engenheira Marta", "Me ajude a separar o que vai ficar debaixo d'água e o que fica acima."],
		])
		var m := AlagaOuNao.new()
		add_child(m)
		var erros: int = await m.concluido
		p["jogo_ok"] = true
		p["jogo_erros"] = erros
		await Dialogo.falar([["Engenheira Marta", "Isso. Muitas casas, a igreja, a escola e o porto vão ficar debaixo do lago."]])
		await _depois()
		return
	await Dialogo.falar([["Engenheira Marta", "É uma obra enorme. Vai gerar energia para milhões de pessoas... mas muita gente vai ter que sair daqui."]])


func _achar_marco(id: String, e: Node2D) -> void:
	if _antes_de_comecar():
		return
	if id in p["marcos"]:
		await Dialogo.falar(["Esse marco você já anotou."])
		return
	p["marcos"].append(id)
	_apagar_brilho(e)
	var n: int = p["marcos"].size()
	var frases := [
		"Um marco de cota. A água do lago vai chegar até esta altura.",
		"Outro marco. Tudo o que está mais baixo que ele vai ficar debaixo d'água.",
		"Mais um marco. A linha da água passa por aqui.",
	]
	await Dialogo.falar([frases[(n - 1) % frases.size()]])
	_atualizar_linha(true)
	Objetivos.aviso("Marco de cota %d/%d" % [mini(n, MARCOS_TOTAL), MARCOS_TOTAL])
	await _depois()


# ---------- Seu Alcides e Lúcia ----------

func _falar_alcides() -> void:
	if _antes_de_comecar():
		return
	if p["alcides"]:
		await Dialogo.falar([["Seu Alcides", "Vamos lutar pelo que é justo. Mas uma coisa é certa: vamos ter que sair daqui."]])
		return
	await Dialogo.falar([
		["Seu Alcides", "Você viu as estacas? A minha casa fica bem abaixo delas..."],
		["Seu Alcides", "Vão pagar o quê, por uma vida inteira de trabalho?"],
		["Lúcia", "Pai, a gente vai ter que se mudar? E a minha escola?"],
	])
	var i: int = await Dialogo.escolher("Seu Alcides", "Agente, o que você acha que seria uma indenização justa?", [
		"Um valor que dê pra comprar outra terra boa, do mesmo tamanho.",
		"Pagar também pelo trabalho: a casa, a roça, as plantações.",
		"Ouvir as famílias antes de decidir o valor.",
	])
	var respostas := [
		"É isso. Tem gente recebendo tão pouco que não dá pra comprar terra nem perto daqui.",
		"Isso mesmo. Cada cerca, cada pé de milho, foi a gente que fez.",
		"Pois é. Por isso os agricultores estão se juntando: vamos fazer assembleia pra pedir um preço justo.",
	]
	await Dialogo.falar([
		["Seu Alcides", respostas[i]],
		["Seu Alcides", "Vamos lutar pelo que é justo. Mas uma coisa é certa: vamos ter que sair daqui."],
		["Lúcia", "Eu não quero ir embora..."],
	])
	p["alcides"] = true
	await _depois()


func _falar_lucia() -> void:
	if _antes_de_comecar():
		return
	if p["alcides"]:
		await Dialogo.falar([["Lúcia", "O pai disse que a gente vai morar longe do rio. Vou sentir falta daqui."]])
	else:
		await Dialogo.falar([["Lúcia", "O pai tá preocupado. Fala com ele?"]])


# ---------- documentos ----------

func _ler_carta() -> void:
	if _antes_de_comecar():
		return
	await Dialogo.falar([
		"Uma carta oficial em cima da mesa: \"Aviso de desapropriação\".",
		"A família vai receber uma indenização e precisa deixar a terra antes de a água subir.",
	])
	if not p["carta"]:
		p["carta"] = true
		var c := get_node_or_null("Carta") as CanvasItem
		if c:
			_apagar_brilho(c)
		Historia.guardar_memoria("Carta de desapropriação")
		Objetivos.aviso("Documento: Carta de desapropriação", "Guardado no caderno")


func _ler_panfleto() -> void:
	if _antes_de_comecar():
		return
	await Dialogo.falar([
		"Um panfleto pregado no quadro da igreja: \"Assembleia dos agricultores atingidos pela barragem\".",
		"Os agricultores se organizaram para reivindicar indenizações justas pelas suas terras.",
	])
	if not p["panfleto"]:
		p["panfleto"] = true
		Historia.guardar_memoria("Panfleto da assembleia")
		Objetivos.aviso("Documento: Panfleto da assembleia", "Guardado no caderno")


# ---------- fim da fase ----------

func _encerramento() -> void:
	p["etapa"] = "fim"
	await get_tree().create_timer(0.8).timeout
	await Dialogo.falar([
		["Rádio", "Agricultores atingidos pela formação do lago de Itaipu realizam acampamento e pedem indenizações justas..."],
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
	t.offset_top = 220
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_font_size_override("font_size", 30)
	t.modulate.a = 0.0
	preto.add_child(t)
	var cam := Sprite2D.new()
	cam.texture = CAMINHAO
	cam.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cam.scale = Vector2(4, 4)
	cam.modulate.a = 0.0
	tela.add_child(cam)
	var tam := get_viewport().get_visible_rect().size
	cam.position = Vector2(-220, tam.y / 2.0 - 90)
	get_tree().paused = true
	Objetivos.limpar()

	var tw := tela.create_tween()
	tw.tween_property(preto, "modulate:a", 1.0, 1.0)
	await tw.finished
	t.text = "Seu Alcides fecha a porteira pela última vez. A família parte num caminhão de mudança."
	cam.modulate.a = 1.0
	tw = tela.create_tween().set_parallel()
	tw.tween_property(t, "modulate:a", 1.0, 0.8)
	tw.tween_property(cam, "position:x", tam.x + 220, 6.0)
	await tw.finished
	tw = tela.create_tween()
	tw.tween_property(t, "modulate:a", 0.0, 0.6)
	await tw.finished
	for frase in ["Mais de 40 mil pessoas tiveram de deixar suas terras.", "Fase 2 concluída", "Insígnia: Leitor de Mapas"]:
		t.text = frase
		Audio.frase_final(frase)
		tw = tela.create_tween()
		tw.tween_property(t, "modulate:a", 1.0, 0.8)
		tw.tween_interval(3.0)
		tw.tween_property(t, "modulate:a", 0.0, 0.6)
		await tw.finished

	ir_para_fase_3()


func ir_para_fase_3() -> void:
	var e := int(p.get("jogo_erros", 0))
	Historia.registrar(2, 3 if e == 0 else (2 if e <= 2 else 1))
	Historia.fase = 3
	Historia.salvar()
	Transicao.ir_para(PROXIMA_CENA, "chegada_oeste", "right")
