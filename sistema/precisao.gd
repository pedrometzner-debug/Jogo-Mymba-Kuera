extends CanvasLayer

## Minijogo de precisão: o marcador vai e volta na barra; apertar Z (ou Espaço) na zona verde.

signal concluido(acertou: bool)

const COR_TINTA := Color8(74, 33, 35)
const COR_PAPEL := Color8(247, 219, 198)
const LARGURA := 420.0

var titulo_texto := "Segure firme!"
var zona := 80.0
var velocidade := 1.1

var barra: Control
var marcador: ColorRect
var verde: ColorRect
var resultado: Label
var _t := 0.0
var _pode := false
var _fim := false
var _inicio_zona := 0.0


func _ready() -> void:
	layer = 58
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_montar()
	await get_tree().create_timer(0.35, true).timeout
	_pode = true


func _montar() -> void:
	var papel := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = COR_PAPEL
	s.border_color = COR_TINTA
	s.set_border_width_all(5)
	s.set_content_margin_all(18)
	papel.add_theme_stylebox_override("panel", s)
	papel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	papel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	papel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	papel.offset_bottom = -90
	add_child(papel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	papel.add_child(v)
	var t := Label.new()
	t.text = titulo_texto
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", COR_TINTA)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)

	barra = Control.new()
	barra.custom_minimum_size = Vector2(LARGURA, 30)
	v.add_child(barra)
	var fundo := ColorRect.new()
	fundo.color = Color8(120, 80, 60)
	fundo.size = Vector2(LARGURA, 30)
	barra.add_child(fundo)
	_inicio_zona = randf_range(40.0, LARGURA - zona - 40.0)
	verde = ColorRect.new()
	verde.color = Color8(110, 200, 100)
	verde.position = Vector2(_inicio_zona, 0)
	verde.size = Vector2(zona, 30)
	barra.add_child(verde)
	marcador = ColorRect.new()
	marcador.color = Color.WHITE
	marcador.size = Vector2(6, 40)
	marcador.position = Vector2(0, -5)
	barra.add_child(marcador)

	resultado = Label.new()
	resultado.text = "Aperte Z quando o marcador estiver no verde"
	resultado.add_theme_font_size_override("font_size", 18)
	resultado.add_theme_color_override("font_color", COR_TINTA)
	resultado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(resultado)


func _process(delta: float) -> void:
	if _fim:
		return
	_t += delta * velocidade
	var f := pingpong(_t, 1.0)
	marcador.position.x = f * (LARGURA - marcador.size.x)
	if _pode and (Input.is_action_just_pressed("entrar") or Input.is_action_just_pressed("ui_accept")):
		_decidir()


func _decidir() -> void:
	_fim = true
	var x := marcador.position.x + marcador.size.x / 2.0
	var acertou := x >= _inicio_zona and x <= _inicio_zona + zona
	resultado.text = "Pegou!" if acertou else "Escapou!"
	Audio.sfx("captura" if acertou else "erro", -4.0)
	resultado.add_theme_font_size_override("font_size", 26)
	resultado.add_theme_color_override("font_color", Color8(47, 125, 58) if acertou else Color8(190, 60, 50))
	await get_tree().create_timer(0.8, true).timeout
	get_tree().paused = false
	concluido.emit(acertou)
	queue_free()
