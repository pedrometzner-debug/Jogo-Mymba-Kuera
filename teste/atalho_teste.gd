extends Node

## SÓ PRA TESTE: F10 (ou Ctrl+T) abre o menu de fases (não funciona com diálogo ou caderno aberto).

const MENU := "res://teste/menu_teste.tscn"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var f10 := k.physical_keycode == KEY_F10 or k.keycode == KEY_F10
	var ctrl_t := k.ctrl_pressed and (k.physical_keycode == KEY_T or k.keycode == KEY_T)
	if f10 or ctrl_t:
		if get_tree().paused or get_tree().current_scene == null:
			return
		if get_tree().current_scene.scene_file_path == MENU:
			return
		Transicao.ir_para(MENU, "", "down")
