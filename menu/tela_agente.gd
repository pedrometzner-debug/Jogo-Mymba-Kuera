extends Control

## "Escolha seu Agente Ambiental": Sol ou Ara, e o nome do jogador.

signal confirmado(agente: String, nome: String)
signal voltou

const UI := preload("res://menu/ui.gd")

var escolha := "sol"
var cartoes := {}
var marcas := {}
var campo: LineEdit
var comecar: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI.fundo(self)

	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_top = 36
	v.offset_bottom = -36
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	for l in [UI.rotulo("ANTES DE COMEÇAR", 14, UI.LARANJA), UI.rotulo("Escolha seu Agente Ambiental", 40),
			UI.rotulo("Você vai ajudar a preservar memórias e proteger os animais do lago.", 18, UI.TINTA.lightened(0.25))]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)

	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 28)
	v.add_child(h)
	_cartao(h, "sol", "Agente Sol", "Atento e corajoso")
	_cartao(h, "ara", "Agente Ara", "Curiosa e determinada")

	var nome_v := VBoxContainer.new()
	nome_v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(nome_v)
	nome_v.add_child(UI.rotulo("COMO DEVEMOS CHAMAR VOCÊ?", 14, UI.LARANJA))
	campo = LineEdit.new()
	campo.placeholder_text = "Digite seu nome"
	campo.max_length = 16
	campo.custom_minimum_size = Vector2(420, 50)
	campo.add_theme_font_size_override("font_size", 22)
	campo.add_theme_stylebox_override("normal", UI.estilo(UI.PAPEL))
	campo.add_theme_stylebox_override("focus", UI.estilo(UI.PAPEL, UI.LARANJA))
	campo.add_theme_color_override("font_color", UI.TINTA)
	campo.add_theme_color_override("font_placeholder_color", UI.CINZA)
	campo.text_changed.connect(func(_t: String) -> void: _atualizar())
	campo.text_submitted.connect(func(_t: String) -> void: _confirmar())
	nome_v.add_child(campo)

	var volta := UI.botao("← Voltar")
	volta.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	volta.offset_left = 44
	volta.offset_top = -92
	volta.pressed.connect(func() -> void: voltou.emit())
	add_child(volta)
	comecar = UI.botao("Começar jornada  →", UI.LARANJA, UI.PAPEL)
	comecar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	comecar.offset_left = -300
	comecar.offset_right = -44
	comecar.offset_top = -92
	comecar.pressed.connect(_confirmar)
	add_child(comecar)

	_escolher("sol")
	campo.grab_focus()


func _cartao(pai: Control, id: String, titulo: String, sub: String) -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(300, 320)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(_escolher.bind(id))
	pai.add_child(b)
	cartoes[id] = b
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var r := UI.retrato_agente(id, 6.0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(r)
	for l in [UI.rotulo(titulo, 26), UI.rotulo(sub, 17, UI.TINTA.lightened(0.3))]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	var m := Label.new()
	m.text = "✓"
	m.add_theme_font_size_override("font_size", 24)
	m.add_theme_color_override("font_color", UI.PAPEL)
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	m.position = Vector2(250, 12)
	m.size = Vector2(36, 36)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	marcas[id] = m


func _escolher(id: String) -> void:
	escolha = id
	for k in cartoes:
		var b: Button = cartoes[k]
		var sel: bool = k == id
		var st := UI.estilo(UI.PAPEL if sel else UI.PAPEL.darkened(0.06), UI.TINTA, 4 if sel else 3, 8 if sel else 3)
		for e in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(e, st)
		var m: Label = marcas[k]
		var mst := UI.estilo(UI.LARANJA if sel else UI.PAPEL, UI.TINTA, 3, 2)
		mst.set_content_margin_all(0)
		m.add_theme_stylebox_override("normal", mst)
		m.text = "✓" if sel else ""
	_atualizar()


func _atualizar() -> void:
	comecar.disabled = campo.text.strip_edges() == ""


func _confirmar() -> void:
	var nome := campo.text.strip_edges()
	if nome == "":
		Audio.sfx("erro", -6.0)
		campo.grab_focus()
		return
	confirmado.emit(escolha, nome)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		voltou.emit()
