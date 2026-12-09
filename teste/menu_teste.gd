extends Control

## MENU SÓ PRA TESTE: escolhe a fase e começa do início dela.
## Pra tirar do jogo: apague a pasta teste/ e tire o autoload AtalhoTeste do project.godot.

const FASES := [
	[0, "Fase 0 - Refúgio (2026), tutorial", "res://sh_refugio.tscn", "", "down"],
	[1, "Fase 1 - A vila nos anos 70", "res://sh_antescidade.tscn", "", "down"],
	[2, "Fase 2 - A notícia (1978-81)", "res://sh_antescidade.tscn", "", "down"],
	[3, "Fase 3 - Jacutinga (1981-82)", "res://sh_porto.tscn", "chegada_oeste", "right"],
	[4, "Fase 4 - A água sobe (1982)", "res://sh_antescidade_alagada.tscn", "", "down"],
	[5, "Fase 5 - Operação Mymba Kuera", "res://sh_lago.tscn", "chegada_base", "down"],
	[6, "Fase 6 - Triagem e plantio", "res://sh_triagem.tscn", "", "down"],
	[7, "Fase 7 - A orla hoje", "res://sh_praia.tscn", "", "down"],
]


func _ready() -> void:
	get_tree().paused = false
	Objetivos.limpar()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color8(40, 28, 26)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	centro.add_child(v)
	var t := Label.new()
	t.text = "MENU DE TESTE - escolha a fase"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 32)
	v.add_child(t)
	var s := Label.new()
	s.text = "Cada fase começa do zero. No jogo, F10 volta pra este menu."
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_font_size_override("font_size", 18)
	s.add_theme_color_override("font_color", Color8(220, 190, 160))
	v.add_child(s)
	var primeiro: Button = null
	for f in FASES:
		var b := Button.new()
		b.text = f[1]
		b.custom_minimum_size = Vector2(520, 48)
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(_jogar.bind(f))
		v.add_child(b)
		if primeiro == null:
			primeiro = b
	var volta := Button.new()
	volta.text = "Voltar à tela de título"
	volta.custom_minimum_size = Vector2(520, 40)
	volta.add_theme_font_size_override("font_size", 18)
	volta.pressed.connect(func() -> void: Transicao.ir_para("res://menu/titulo.tscn"))
	v.add_child(volta)
	primeiro.grab_focus()


func _jogar(f: Array) -> void:
	var n: int = f[0]
	for i in 8:
		Historia.progresso("fase%d" % i).clear()
	Historia.fase = n
	Historia.comecar_fase()
