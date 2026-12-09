extends CanvasLayer

## Lista de objetivos no canto da tela e avisos rápidos (ex.: palavra nova).

## avisos que aparecem no topo e somem (desligados a pedido)
const MOSTRAR_AVISOS := false
const COR_FEITO := Color8(120, 210, 120)

var painel: PanelContainer
var titulo: Label
var lista: VBoxContainer
var itens := {}
var _feitos := {}

var aviso_caixa: PanelContainer
var aviso_titulo: Label
var aviso_sub: Label
var _avisos: Array = []
var _mostrando_aviso := false


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	_montar()
	painel.visible = false
	aviso_caixa.visible = false


func _rotulo(tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l


func _montar() -> void:
	painel = PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.set_content_margin_all(10)
	s.set_corner_radius_all(4)
	painel.add_theme_stylebox_override("panel", s)
	painel.position = Vector2(12, 44)
	add_child(painel)
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 6)
	painel.add_child(caixa)
	titulo = _rotulo(20, Color8(250, 220, 120))
	caixa.add_child(titulo)
	lista = VBoxContainer.new()
	lista.add_theme_constant_override("separation", 4)
	caixa.add_child(lista)

	aviso_caixa = PanelContainer.new()
	var a := StyleBoxFlat.new()
	a.bg_color = Color8(247, 219, 198)
	a.border_color = Color8(74, 33, 35)
	a.set_border_width_all(4)
	a.set_content_margin_all(14)
	aviso_caixa.add_theme_stylebox_override("panel", a)
	aviso_caixa.set_anchors_preset(Control.PRESET_CENTER_TOP)
	aviso_caixa.offset_top = 40
	aviso_caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(aviso_caixa)
	var v := VBoxContainer.new()
	aviso_caixa.add_child(v)
	aviso_titulo = Label.new()
	aviso_titulo.add_theme_font_size_override("font_size", 26)
	aviso_titulo.add_theme_color_override("font_color", Color8(47, 125, 58))
	aviso_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(aviso_titulo)
	aviso_sub = Label.new()
	aviso_sub.add_theme_font_size_override("font_size", 20)
	aviso_sub.add_theme_color_override("font_color", Color8(74, 33, 35))
	aviso_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(aviso_sub)


func definir(t: String) -> void:
	if t != titulo.text:
		_feitos.clear()
	limpar()
	titulo.text = t
	painel.visible = true


func limpar() -> void:
	for id in itens:
		itens[id].queue_free()
	itens.clear()
	painel.visible = false


func adicionar(id: String, t: String) -> void:
	if itens.has(id):
		texto(id, t)
		return
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	var marca := Label.new()
	marca.name = "Marca"
	marca.text = "[ ]"
	marca.add_theme_font_size_override("font_size", 18)
	marca.add_theme_color_override("font_color", Color.WHITE)
	marca.add_theme_color_override("font_outline_color", Color.BLACK)
	marca.add_theme_constant_override("outline_size", 6)
	linha.add_child(marca)
	var l := _rotulo(18, Color.WHITE)
	l.name = "Texto"
	l.text = t
	linha.add_child(l)
	lista.add_child(linha)
	itens[id] = linha
	painel.visible = true


func texto(id: String, t: String) -> void:
	if itens.has(id):
		(itens[id].get_node("Texto") as Label).text = t


func concluir(id: String) -> void:
	if not itens.has(id):
		return
	var marca := itens[id].get_node("Marca") as Label
	if not _feitos.has(id):
		_feitos[id] = true
		Audio.sfx("objetivo", -6.0)
	marca.text = "[x]"
	marca.add_theme_color_override("font_color", COR_FEITO)
	(itens[id].get_node("Texto") as Label).add_theme_color_override("font_color", COR_FEITO)


func remover(id: String) -> void:
	if itens.has(id):
		itens[id].queue_free()
		itens.erase(id)


## Aviso no topo da tela por alguns segundos. Vários avisos entram em fila.
func aviso(t: String, sub := "") -> void:
	if not MOSTRAR_AVISOS:
		return
	_avisos.append([t, sub])
	if not _mostrando_aviso:
		_proximo_aviso()


func _proximo_aviso() -> void:
	if _avisos.is_empty():
		_mostrando_aviso = false
		return
	_mostrando_aviso = true
	var a: Array = _avisos.pop_front()
	if not String(a[0]).begins_with("Memória"):
		Audio.sfx("aviso", -10.0)
	aviso_titulo.text = a[0]
	aviso_sub.text = a[1]
	aviso_sub.visible = a[1] != ""
	aviso_caixa.reset_size()
	aviso_caixa.offset_left = -aviso_caixa.size.x / 2.0
	aviso_caixa.offset_right = aviso_caixa.size.x / 2.0
	aviso_caixa.modulate.a = 0.0
	aviso_caixa.visible = true
	var tw := create_tween()
	tw.tween_property(aviso_caixa, "modulate:a", 1.0, 0.25)
	tw.tween_interval(2.6)
	tw.tween_property(aviso_caixa, "modulate:a", 0.0, 0.4)
	await tw.finished
	aviso_caixa.visible = false
	_proximo_aviso()
