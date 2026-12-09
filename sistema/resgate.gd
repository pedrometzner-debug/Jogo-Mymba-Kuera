extends CanvasLayer

signal animal_resgatado(nome: String, total: int)

var total := 0
var ja_resgatados := {}

var texto: Label


func _ready() -> void:
	layer = 50
	texto = Label.new()
	texto.position = Vector2(8, 6)
	texto.add_theme_font_size_override("font_size", 16)
	texto.add_theme_constant_override("outline_size", 4)
	texto.add_theme_color_override("font_outline_color", Color.BLACK)
	texto.visible = false
	add_child(texto)


func foi_resgatado(id: String) -> bool:
	return ja_resgatados.has(id)


func registrar(id: String, nome: String) -> void:
	if ja_resgatados.has(id):
		return
	ja_resgatados[id] = nome
	total += 1
	texto.text = "Resgatados: %d" % total
	texto.visible = true
	animal_resgatado.emit(nome, total)
