extends Control

## Linha do tempo: as 8 fases (concluída / próxima / bloqueada) e as estrelas. Clicar joga a fase.

signal escolheu(fase: int)
signal voltou

const UI := preload("res://menu/ui.gd")
const LARG := 140.0
const ALT := 178.0
const LINHA_Y := 372.0

var botoes: Array[Button] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI.fundo(self)
	var volta := UI.cabecalho(self, "Diário do Agente", "Linha do tempo",
		"Cada fase revela uma parte da história de Santa Helena e do lago de Itaipu.")
	volta.pressed.connect(func() -> void: voltou.emit())

	var est := UI.rotulo("★ %d / 24 estrelas" % Historia.estrelas_total(), 22, UI.TINTA)
	var st := UI.estilo(UI.PAPEL)
	est.add_theme_stylebox_override("normal", st)
	est.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	est.offset_left = -290
	est.offset_right = -48
	est.offset_top = 44
	est.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(est)

	var trilho := ColorRect.new()
	trilho.color = UI.AMARELO
	trilho.position = Vector2(110, LINHA_Y - 4)
	trilho.size = Vector2(1060, 8)
	add_child(trilho)
	var borda := ColorRect.new()
	borda.color = UI.TINTA
	borda.position = Vector2(110, LINHA_Y + 4)
	borda.size = Vector2(1060, 3)
	add_child(borda)

	var primeiro: Button = null
	for n in 8:
		var b := _no(n)
		if primeiro == null and not b.disabled:
			primeiro = b
		if n == Historia.fase and not b.disabled:
			primeiro = b
	_legenda()
	if primeiro:
		primeiro.grab_focus()


func _estado(n: int) -> String:
	if Historia.resultados.has(n):
		return "feita"
	if n <= Historia.fase_max:
		return "proxima"
	return "bloqueada"


func _no(n: int) -> Button:
	var estado := _estado(n)
	var x := 80.0 + n * 142.0
	var em_cima := n % 2 == 1
	var b := Button.new()
	b.position = Vector2(x, LINHA_Y - 26 - ALT if em_cima else LINHA_Y + 26)
	b.size = Vector2(LARG, ALT)
	var cor := UI.PAPEL if estado != "bloqueada" else UI.PAPEL.darkened(0.12)
	var borda := UI.LARANJA if estado == "proxima" else UI.TINTA
	b.add_theme_stylebox_override("normal", UI.estilo(cor, borda, 4 if estado == "proxima" else 3, 6))
	b.add_theme_stylebox_override("hover", UI.estilo(cor.lightened(0.2), borda, 4, 6))
	b.add_theme_stylebox_override("pressed", UI.estilo(cor, borda, 4, 2))
	b.add_theme_stylebox_override("focus", UI.estilo(Color(0, 0, 0, 0), UI.AMARELO, 5, 0))
	b.add_theme_stylebox_override("disabled", UI.estilo(cor, UI.CINZA, 3, 3))
	b.disabled = estado == "bloqueada"
	b.pressed.connect(_escolher.bind(n))
	add_child(b)
	botoes.append(b)

	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 10
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var icone := UI.rotulo(String({"feita": "✓", "proxima": "▶", "bloqueada": "▣"}[estado]), 30, UI.PAPEL)
	icone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icone.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icone.custom_minimum_size = Vector2(56, 52)
	icone.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var fundo_icone: Color = {"feita": UI.VERDE, "proxima": UI.LARANJA, "bloqueada": UI.CINZA}[estado]
	var si := UI.estilo(fundo_icone, UI.TINTA, 3, 3)
	si.set_content_margin_all(0)
	icone.add_theme_stylebox_override("normal", si)
	v.add_child(icone)
	var cap: Array = Historia.NOME_CAPITULO[n]
	var tinta := UI.TINTA if estado != "bloqueada" else UI.CINZA
	for l in [UI.rotulo("Fase %d · %s" % [n, cap[0]], 15, tinta), UI.rotulo(String(cap[1]), 19, tinta)]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var rodape: Label
	if estado == "feita":
		var e := int(Historia.resultados[n][0])
		rodape = UI.rotulo("★".repeat(e) + "☆".repeat(3 - e), 20, UI.AMARELO.darkened(0.2))
	elif estado == "proxima":
		rodape = UI.rotulo(" PRÓXIMA FASE ", 12, UI.PAPEL)
		var sr := UI.estilo(UI.LARANJA, UI.LARANJA, 0, 0)
		sr.set_content_margin_all(3)
		rodape.add_theme_stylebox_override("normal", sr)
		rodape.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	else:
		rodape = UI.rotulo("bloqueada", 13, UI.CINZA)
	rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rodape)
	for c in v.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _legenda() -> void:
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	h.offset_left = -230
	h.offset_right = 230
	h.offset_top = -86
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 22)
	add_child(h)
	for par in [[UI.VERDE, "Concluída"], [UI.LARANJA, "Próxima"], [UI.CINZA, "Bloqueada"]]:
		var q := ColorRect.new()
		q.color = par[0]
		q.custom_minimum_size = Vector2(14, 14)
		q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(q)
		h.add_child(UI.rotulo(String(par[1]), 17))


func _escolher(n: int) -> void:
	if _estado(n) == "bloqueada":
		Audio.sfx("erro", -6.0)
		return
	escolheu.emit(n)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		voltou.emit()
