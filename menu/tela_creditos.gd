extends Control

## Créditos: equipe, fontes, arte, músicas e sons.

signal voltou

const UI := preload("res://menu/ui.gd")
const ESCURO := Color8(18, 46, 48)

const EQUIPE := "[b]Desenvolvimento[/b]\nSamuel Albertini Silva\nThais Camila do Nascimento\nPedro Eduardo Metzner\n[b]Patrocinador e orientação[/b]\nProf. Dr. Agnaldo da Costa\nUTFPR Câmpus Santa Helena"
const FONTES := "Agência Pública, \"Os ecos de Itaipu\" (2015).\nArtigo sobre Itaipu e a Operação Mymba Kuera (Dialnet, nº 5612590).\nInventário ornitológico do Refúgio Biológico de Santa Helena (SciELO, Papéis Avulsos de Zoologia)."
const ARTE := "Farm RPG Asset Pack, de EmanuelleDev\n(emanuelledev.itch.io)\nPersonagens, cenários, animais e ícones."
const MUSICAS := "OpenGameArt.org (CC0)\n\"Happy Lullaby\" e \"Town Theme RPG\" - cynicmusic\n\"The Field Of Dreams\" - pauliuw\n\"Underwater Theme\" - CleytonKauffman\n\"Snowfall\" - Kistol\n\"Next to You\" - Joth"
const SONS := "Ambientes, OpenGameArt.org (CC0): \"Forest Ambience\" - TinyWorlds, \"Ambient Bird Sounds\" - isaiah658, \"rain and thunders\" - kindland, \"Sea and river wave sounds\" - Vistula.\nEfeitos: Kenney (kenney.nl, CC0) - RPG Audio, Interface Sounds, Impact Sounds, Music Jingles."


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var f := ColorRect.new()
	f.color = ESCURO
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	var agua := ColorRect.new()
	agua.color = Color8(26, 72, 76)
	agua.set_anchors_preset(Control.PRESET_FULL_RECT)
	agua.anchor_top = 0.55
	add_child(agua)

	var volta := UI.botao("←", ESCURO, UI.PAPEL, 24)
	volta.position = Vector2(48, 40)
	volta.custom_minimum_size = Vector2(56, 50)
	volta.pressed.connect(func() -> void: voltou.emit())
	add_child(volta)

	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 80
	v.offset_right = -80
	v.offset_top = 40
	v.offset_bottom = -30
	v.add_theme_constant_override("separation", 18)
	add_child(v)
	var sobre := UI.rotulo("UMA JORNADA PELA HISTÓRIA DE ITAIPU", 15, UI.AMARELO)
	sobre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sobre)
	var t := UI.rotulo("Mymba Kuera", 54, UI.PAPEL)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)

	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 40)
	g.add_theme_constant_override("v_separation", 16)
	v.add_child(g)
	_coluna(g, "REALIZAÇÃO", "Equipe do projeto", EQUIPE)
	_coluna(g, "REFERÊNCIAS", "Fontes", FONTES)
	_coluna(g, "FEITO COM", "Godot Engine", "Godot Engine (godotengine.org), licença MIT.")
	_coluna(g, "ARTE", "Pixel art", ARTE)
	_coluna(g, "MÚSICAS", "Trilha sonora", MUSICAS)
	_coluna(g, "SONS", "Ambientes e efeitos", SONS)

	var esp := Control.new()
	esp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(esp)
	var linha := ColorRect.new()
	linha.color = UI.PAPEL.darkened(0.5)
	linha.custom_minimum_size = Vector2(0, 2)
	v.add_child(linha)
	var rod := HBoxContainer.new()
	v.add_child(rod)
	var frase := UI.rotulo("Feito com respeito às pessoas, comunidades e animais que fazem parte desta história.", 15, UI.PAPEL.darkened(0.15))
	frase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rod.add_child(frase)
	rod.add_child(UI.rotulo("2026", 15, UI.PAPEL.darkened(0.15)))
	volta.grab_focus()


func _coluna(pai: Control, sobre: String, titulo: String, texto: String) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.custom_minimum_size = Vector2(340, 0)
	c.add_theme_constant_override("separation", 6)
	pai.add_child(c)
	c.add_child(UI.rotulo(sobre, 13, UI.LARANJA))
	c.add_child(UI.rotulo(titulo, 24, UI.AMARELO))
	if texto != "":
		c.add_child(UI.texto(texto, 14, 330, UI.PAPEL))
	return c


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		voltou.emit()
