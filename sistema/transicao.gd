extends CanvasLayer

@export var duracao := 0.25

var trocando := false

@onready var tela: ColorRect = $Tela


func _ready() -> void:
	tela.modulate.a = 0.0


func ir_para(cena: String, ponto_chegada := "", olhar := "down") -> void:
	if trocando or cena == "":
		return
	trocando = true
	get_tree().paused = true

	var t := create_tween()
	t.tween_property(tela, "modulate:a", 1.0, duracao)
	await t.finished

	var antiga := get_tree().current_scene
	get_tree().change_scene_to_file(cena)
	while get_tree().current_scene == null or get_tree().current_scene == antiga:
		await get_tree().process_frame

	if ponto_chegada != "":
		var marcador := get_tree().current_scene.find_child(ponto_chegada, true, false) as Node2D
		var player = get_tree().get_first_node_in_group("player")
		if marcador == null:
			push_warning("Transicao: não achei o ponto de chegada '%s' em %s" % [ponto_chegada, cena])
		elif player:
			player.teleportar(marcador.global_position, olhar)

	get_tree().paused = false
	t = create_tween()
	t.tween_property(tela, "modulate:a", 0.0, duracao)
	await t.finished
	trocando = false
