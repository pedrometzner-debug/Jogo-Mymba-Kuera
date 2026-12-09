extends Control

## T01 Abertura: UTFPR e o nome do jogo, com fade; qualquer tecla ou clique pula.

const UI := preload("res://menu/ui.gd")
const TITULO := "res://menu/titulo.tscn"

var conteudo: VBoxContainer
var saindo := false


func _ready() -> void:
	Caderno.liberado = false
	Caderno.icone.visible = false
	var f := ColorRect.new()
	f.color = UI.TINTA
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(f)
	conteudo = VBoxContainer.new()
	conteudo.set_anchors_preset(Control.PRESET_FULL_RECT)
	conteudo.alignment = BoxContainer.ALIGNMENT_CENTER
	conteudo.add_theme_constant_override("separation", 14)
	conteudo.modulate.a = 0.0
	add_child(conteudo)
	for l in [
		UI.rotulo("UTFPR · CÂMPUS SANTA HELENA", 22, UI.AMARELO),
		UI.rotulo("apresenta", 18, UI.PAPEL.darkened(0.2)),
		UI.rotulo("Mymba Kuera", 72, UI.PAPEL),
		UI.rotulo("Uma jornada pela história de Itaipu", 22, UI.PAPEL.darkened(0.1)),
	]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		conteudo.add_child(l)
	var tw := create_tween()
	tw.tween_property(conteudo, "modulate:a", 1.0, 0.8)
	tw.tween_interval(2.0)
	tw.tween_callback(_sair)


func _sair() -> void:
	if saindo:
		return
	saindo = true
	var tw := create_tween()
	tw.tween_property(conteudo, "modulate:a", 0.0, 0.5)
	await tw.finished
	get_tree().change_scene_to_file(TITULO)


func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		get_viewport().set_input_as_handled()
		_sair()
