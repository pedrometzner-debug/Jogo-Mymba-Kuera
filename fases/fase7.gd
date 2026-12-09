extends Node2D

## Fase 7: a orla hoje (sh_praia e sh_orla). Filhos opcionais: ErnestoIdoso, LuciaAvo, Jovem.
## O andamento fica em Historia.progresso("fase7").

const Interagivel := preload("res://sistema/interagivel.gd")
const LinhaTempo := preload("res://sistema/linha_tempo.gd")
const Quiz := preload("res://sistema/quiz.gd")

var p: Dictionary
var ocupado := false


func _ready() -> void:
	Historia.aplicar_teste()
	if Historia.fase != 7:
		queue_free()
		return
	p = Historia.progresso("fase7")
	if p.is_empty():
		p.merge({
			"intro": false, "lucia": false, "jovem": false,
			"linha": false, "linha_primeira": false, "quiz": false, "acertos": 0, "perguntas": 10, "fim": false,
		})
	for c in get_children():
		var no := c as Node2D
		if no == null:
			continue
		var nome := String(no.name)
		if nome == "ErnestoIdoso":
			Interagivel.criar(no, 22.0, 36.0).usado.connect(_falar_ernesto)
		elif nome == "LuciaAvo":
			Interagivel.criar(no, 22.0, 36.0).usado.connect(_falar_lucia)
		elif nome == "Jovem":
			Interagivel.criar(no, 22.0, 36.0).usado.connect(_falar_jovem)
	_atualizar_objetivos()
	if not p["intro"] and get_node_or_null("ErnestoIdoso") == null:
		await get_tree().create_timer(0.6).timeout
		await _introducao()


# ---------- conversas ----------

func _introducao() -> void:
	await Dialogo.falar([
		["Ernesto", "Agente! Quanto tempo... Olha só pra mim: cabelo branco!"],
		["Ernesto", "Estamos em Santa Helena, em 2026. Aquele rio de antes virou o lago de Itaipu."],
		["Ernesto", "Hoje a orla é lugar de passeio: tem praia, quiosque, píer..."],
		["Ernesto", "Vamos caminhar um pouco. A Lúcia está lá no píer, na orla. E tem um rapaz Avá-Guarani ali no mirante."],
		["Ernesto", "Depois me encontre pra gente fechar o diário."],
	])
	p["intro"] = true
	_atualizar_objetivos()


func _falar_ernesto() -> void:
	if ocupado:
		return
	if not p["intro"]:
		await _introducao()
		return
	if p["fim"]:
		await Dialogo.falar([["Ernesto", "Obrigado pelo passeio, Agente. Cuide bem deste lago."]])
		return
	var faltam := _pendencias()
	if not faltam.is_empty():
		await Dialogo.falar([["Ernesto", "Ainda falta: " + ", ".join(PackedStringArray(faltam)) + "."]])
		return
	await _diario()


func _pendencias() -> Array:
	var f: Array = []
	if not p["lucia"]:
		f.append("conversar com a Lúcia, no píer da orla")
	if not p["jovem"]:
		f.append("conversar com o rapaz no mirante da praia")
	return f


func _falar_lucia() -> void:
	if ocupado:
		return
	if p["lucia"]:
		await Dialogo.falar([["Lúcia", "Pode ir, Agente. Eu fico mais um pouco olhando a água."]])
		return
	ocupado = true
	var boia := (owner as Node).get_node_or_null("Coisas/Boia") as Node2D
	var tw: Tween = null
	if boia:
		tw = boia.create_tween().set_loops()
		tw.tween_property(boia, "scale", Vector2(1.6, 1.6), 0.4)
		tw.tween_property(boia, "scale", Vector2.ONE, 0.4)
	await Dialogo.falar([
		["Lúcia", "Você! Eu era menina quando a gente se conheceu. Agora sou avó, acredita?"],
		["Lúcia", "Está vendo aquela boia? Mais ou menos ali era a minha casa."],
		["Lúcia", "Tinha o quintal, o pé de laranja, o caminho até o rio..."],
		["Agente", "E a senhora sente falta?"],
		["Lúcia", "Às vezes eu ainda sonho com o rio. Mas a vida seguiu: meus netos nadam nesta praia."],
		["Lúcia", "Por isso eu conto a história pra eles. Pra ninguém esquecer o que tem debaixo dessa água."],
	])
	if tw:
		tw.kill()
		boia.scale = Vector2.ONE
	p["lucia"] = true
	ocupado = false
	Objetivos.aviso("Conversa com a Lúcia", "A casa dela ficou debaixo do lago")
	_atualizar_objetivos()


func _falar_jovem() -> void:
	if ocupado:
		return
	if p["jovem"]:
		await Dialogo.falar([["Jovem Avá-Guarani", "Aguyjevete! Quer dizer obrigado, e boa caminhada."]])
		return
	await Dialogo.falar([
		["Jovem Avá-Guarani", "Oi! Você é o Agente de quem o Ernesto fala?"],
		["Jovem Avá-Guarani", "Meu avô contava de Jacutinga, a aldeia na beira do rio. Ele pescava ali desde criança."],
		["Jovem Avá-Guarani", "Quando a água veio, a comunidade foi levada pro Ocoy, uma terra bem menor."],
		["Jovem Avá-Guarani", "Muita gente acha que os Guarani sumiram daqui. Mas a gente ainda está aqui."],
		["Jovem Avá-Guarani", "E continua lutando pela nossa terra, o nosso [g]tekoha[/g]."],
	])
	Historia.aprender("tekoha")
	p["jovem"] = true
	Objetivos.aviso("Conversa com o jovem Avá-Guarani", "Os Guarani continuam na região")
	_atualizar_objetivos()


# ---------- diário: linha do tempo, quiz e fim ----------

func _diario() -> void:
	ocupado = true
	await Dialogo.falar([
		["Ernesto", "Que bom passeio. Agora vamos organizar o diário do Agente."],
		["Ernesto", "Primeiro, coloque os acontecimentos em ordem."],
	])
	if not p["linha"]:
		var lt := LinhaTempo.new()
		add_child(lt)
		var primeira: bool = await lt.concluido
		p["linha"] = true
		p["linha_primeira"] = primeira
		_atualizar_objetivos()
	await Dialogo.falar([["Ernesto", "Agora umas perguntas, pra ver o que ficou de toda essa história."]])
	var qz := Quiz.new()
	add_child(qz)
	var r: Array = await qz.concluido
	p["acertos"] = int(r[0])
	p["perguntas"] = int(r[1])
	p["quiz"] = true
	_atualizar_objetivos()
	await Dialogo.falar([
		["Ernesto", "O lago trouxe energia para milhões de pessoas."],
		["Ernesto", "E custou a terra de muita gente, e a vida de muitos bichos."],
		["Ernesto", "As duas coisas são verdade, Agente. Lembrar das duas é o que faz a gente decidir melhor."],
		["Ernesto", "Vou escrever seu nome na última página do diário."],
	])
	p["fim"] = true
	_atualizar_objetivos()
	await _resultado()
	ocupado = false


func _pontos() -> Dictionary:
	var linha := 50 if p["linha_primeira"] else 20
	var quiz := 30 * int(p["acertos"])
	return {"linha": linha, "quiz": quiz, "total": linha + quiz}


func _titulo(total: int) -> String:
	if total >= 290:
		return "Guardião do Lago"
	if total >= 200:
		return "Agente Ambiental de Santa Helena"
	return "Aprendiz do Lago"


func _rotulo(t: String, tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _resultado() -> void:
	Audio.musica("despedida")
	Audio.sfx("insignia", -2.0)
	var pt := _pontos()
	var total := int(pt["total"])
	Historia.registrar(7, 3 if total >= 290 else (2 if total >= 200 else 1), total)
	Historia.salvar(false)
	var tela := CanvasLayer.new()
	tela.layer = 70
	tela.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(tela)
	get_tree().paused = true
	var preto := ColorRect.new()
	preto.color = Color(0.06, 0.04, 0.04)
	preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	preto.modulate.a = 0.0
	tela.add_child(preto)
	var papel := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color8(247, 219, 198)
	s.border_color = Color8(74, 33, 35)
	s.set_border_width_all(6)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(28)
	papel.add_theme_stylebox_override("panel", s)
	papel.custom_minimum_size = Vector2(820, 0)
	papel.set_anchors_preset(Control.PRESET_CENTER)
	papel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	papel.grow_vertical = Control.GROW_DIRECTION_BOTH
	preto.add_child(papel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	papel.add_child(v)
	var tinta := Color8(74, 33, 35)
	var lapis := Color8(153, 78, 74)
	v.add_child(_rotulo("Diário do Agente - última página", 20, lapis))
	var quem := "Agente " + Historia.nome_jogador if Historia.nome_jogador != "" else "Agente Ambiental de Santa Helena"
	v.add_child(_rotulo(quem, 34, tinta))
	v.add_child(_rotulo("Linha do tempo: %s  (+%d)" % ["certa de primeira" if p["linha_primeira"] else "montada", pt["linha"]], 20, tinta))
	v.add_child(_rotulo("Quiz final: %d de %d acertos  (+%d)" % [int(p["acertos"]), int(p["perguntas"]), pt["quiz"]], 20, tinta))
	v.add_child(_rotulo("Pontos da Fase 7: %d" % int(pt["total"]), 26, tinta))
	v.add_child(_rotulo("Estrelas em todo o jogo: %d de 24" % Historia.estrelas_total(), 22, tinta))
	if not Historia.palavras.is_empty():
		var lista: Array = []
		for w in Historia.palavras:
			lista.append("%s (%s)" % [w, Historia.GLOSSARIO.get(w, "")])
		v.add_child(_rotulo("Palavras em guarani que você aprendeu: " + ", ".join(PackedStringArray(lista)), 18, lapis))
	v.add_child(_rotulo("Título: " + _titulo(int(pt["total"])), 26, Color8(47, 125, 58)))
	v.add_child(_rotulo("Insígnia: Guardião do Lago", 22, Color8(47, 125, 58)))
	var b := Button.new()
	b.text = "Fechar o diário  (Z)"
	b.add_theme_font_size_override("font_size", 22)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	var tw := tela.create_tween()
	tw.tween_property(preto, "modulate:a", 1.0, 1.0)
	await tw.finished
	b.grab_focus()
	var apertou := [false]
	b.pressed.connect(func() -> void: apertou[0] = true)
	while not apertou[0]:
		await get_tree().process_frame
		if Input.is_action_just_pressed("entrar"):
			apertou[0] = true
	# fim do jogo: créditos e volta ao menu
	var creditos = preload("res://menu/tela_creditos.gd").new()
	tela.add_child(creditos)
	await creditos.voltou
	Transicao.ir_para("res://menu/titulo.tscn")


func _atualizar_objetivos() -> void:
	if p["fim"]:
		Objetivos.limpar()
		return
	Objetivos.definir("Fase 7 - A orla hoje")
	if not p["intro"]:
		Objetivos.adicionar("ernesto", "Falar com o Ernesto")
		return
	var conversas := int(p["lucia"]) + int(p["jovem"])
	Objetivos.adicionar("conversas", "Conversar com a Lúcia (píer) e com o jovem Avá-Guarani (mirante) (%d/2)" % conversas)
	if conversas >= 2:
		Objetivos.concluir("conversas")
	Objetivos.adicionar("linha", "Montar a linha do tempo com o Ernesto")
	if p["linha"]:
		Objetivos.concluir("linha")
	Objetivos.adicionar("quiz", "Responder ao quiz final")
