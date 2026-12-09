extends CanvasLayer

## Esc durante o jogo: Continuar, Como jogar, Opções e Voltar ao menu.

const UI := preload("res://menu/ui.gd")
const TITULO := "res://menu/titulo.tscn"

var aberta := false
var raiz: Control
var cartao: PanelContainer
var primeiro: Button


func _ready() -> void:
	layer = 66
	process_mode = Node.PROCESS_MODE_ALWAYS


func _pode_abrir() -> bool:
	var cena := get_tree().current_scene
	if cena == null or get_tree().paused or Transicao.trocando or Caderno.aberto or not Dialogo.livre():
		return false
	var c := cena.scene_file_path
	return not c.begins_with("res://menu/") and not c.begins_with("res://teste/")


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or event.is_echo() or not Dialogo.livre():
		return
	if aberta:
		get_viewport().set_input_as_handled()
		fechar()
	elif _pode_abrir():
		get_viewport().set_input_as_handled()
		abrir()


func abrir() -> void:
	aberta = true
	get_tree().paused = true
	Audio.sfx("caderno_abrir", -8.0)
	raiz = Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(raiz)
	var escuro := ColorRect.new()
	escuro.color = Color(0, 0, 0, 0.55)
	escuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(escuro)
	cartao = UI.cartao()
	cartao.set_anchors_preset(Control.PRESET_CENTER)
	cartao.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cartao.grow_vertical = Control.GROW_DIRECTION_BOTH
	raiz.add_child(cartao)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	cartao.add_child(v)
	var t := UI.rotulo("Jogo pausado", 34)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var quem := ("Agente " + Historia.nome_jogador) if Historia.nome_jogador != "" else ""
	var sub := UI.rotulo("%s%sFase %d - %s" % [quem, "  ·  " if quem != "" else "", Historia.fase, Caderno.NOME_FASE.get(Historia.fase, "")], 17, UI.LARANJA)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	primeiro = _botao(v, "Continuar", fechar, UI.AMARELO)
	_botao(v, "Como jogar", _tutorial)
	_botao(v, "Opções", _opcoes)
	_botao(v, "Reiniciar fase", _reiniciar_fase)
	_botao(v, "Reiniciar partida", _reiniciar_partida)
	_botao(v, "Voltar ao menu", _menu)
	primeiro.grab_focus()


func _botao(pai: Control, t: String, f: Callable, cor := UI.PAPEL) -> Button:
	var b := UI.botao(t, cor)
	b.custom_minimum_size = Vector2(380, 50)
	b.pressed.connect(f)
	pai.add_child(b)
	return b


func fechar() -> void:
	if not aberta:
		return
	aberta = false
	if raiz:
		raiz.queue_free()
		raiz = null
	Audio.sfx("caderno_fechar", -8.0)
	get_tree().paused = false


func _sub(tela: Control) -> void:
	cartao.visible = false
	raiz.add_child(tela)
	if tela.has_signal("voltou"):
		tela.connect("voltou", _fechar_sub.bind(tela))
	if tela.has_signal("terminou"):
		tela.connect("terminou", _fechar_sub.bind(tela))


func _fechar_sub(tela: Control) -> void:
	tela.queue_free()
	cartao.visible = true
	primeiro.grab_focus()


func _tutorial() -> void:
	_sub(preload("res://menu/tela_tutorial.gd").new())


func _opcoes() -> void:
	_sub(preload("res://menu/tela_opcoes.gd").new())


## Pergunta antes de uma ação; se o jogador aceitar, fecha a pausa e devolve true.
func _confirmar(pergunta: String, sim: String) -> bool:
	raiz.visible = false
	var r: int = await Dialogo.escolher("", pergunta, [sim, "Não"])
	if r != 0:
		raiz.visible = true
		primeiro.grab_focus()
		return false
	aberta = false
	raiz.queue_free()
	raiz = null
	get_tree().paused = false
	return true


func _menu() -> void:
	if await _confirmar("Voltar ao menu? Se continuar depois, você volta pro começo desta fase.", "Sim, voltar ao menu"):
		Transicao.ir_para(TITULO)


func _reiniciar_fase() -> void:
	if await _confirmar("Reiniciar esta fase? Você volta pro começo dela.", "Sim, reiniciar a fase"):
		Historia.fase_max = maxi(Historia.fase_max, Historia.fase)
		Historia.jogar_fase(Historia.fase)


func _reiniciar_partida() -> void:
	if not await _confirmar("Reiniciar a partida? Todo o progresso é apagado e o jogo volta pra Fase 0.", "Sim, reiniciar tudo"):
		return
	var agente := Historia.agente
	var nome := Historia.nome_jogador
	Historia.novo_jogo()
	Historia.agente = agente
	Historia.nome_jogador = nome
	Caderno.apagar_texto()
	Resgate.ja_resgatados.clear()
	Resgate.total = 0
	Historia.salvar()
	Historia.comecar_fase()
