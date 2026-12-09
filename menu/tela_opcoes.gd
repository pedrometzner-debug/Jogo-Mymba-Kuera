extends Control

## Opções: volume de música e de efeitos. Usada no menu e na pausa.

signal voltou

const UI := preload("res://menu/ui.gd")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var escuro := ColorRect.new()
	escuro.color = Color(0, 0, 0, 0.55)
	escuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(escuro)
	var c := UI.cartao()
	c.set_anchors_preset(Control.PRESET_CENTER)
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	c.add_child(v)
	var t := UI.rotulo("Opções", 34)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var sm := _volume(v, "Música", Audio.vol_musica)
	sm.value_changed.connect(func(x: float) -> void: Audio.definir_volumes(x / 100.0, Audio.vol_efeitos))
	var se := _volume(v, "Efeitos", Audio.vol_efeitos)
	se.value_changed.connect(_mudou_efeitos)
	var esp := Control.new()
	esp.custom_minimum_size = Vector2(0, 6)
	v.add_child(esp)
	var b := UI.botao("Voltar")
	b.pressed.connect(func() -> void: voltou.emit())
	v.add_child(b)
	sm.grab_focus()


func _volume(pai: Control, nome: String, valor: float) -> HSlider:
	var l := UI.rotulo("%s: %d%%" % [nome, roundi(valor * 100.0)], 22)
	pai.add_child(l)
	var sl := HSlider.new()
	sl.min_value = 0
	sl.max_value = 100
	sl.step = 10
	sl.value = roundi(valor * 100.0)
	sl.custom_minimum_size = Vector2(400, 32)
	sl.value_changed.connect(func(x: float) -> void: l.text = "%s: %d%%" % [nome, roundi(x)])
	pai.add_child(sl)
	return sl


func _mudou_efeitos(x: float) -> void:
	Audio.definir_volumes(Audio.vol_musica, x / 100.0)
	Audio.sfx("acerto", -4.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		voltou.emit()
