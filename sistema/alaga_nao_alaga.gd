extends CanvasLayer

## Minijogo "Alaga ou não alaga?": olhando o corte do terreno, arrastar cada cartão
## para "vai ficar debaixo d'água" ou "fica acima da água".

signal concluido(erros: int)

const COR_TINTA := Color8(74, 33, 35)
const COR_LAPIS := Color8(153, 78, 74)
const COR_PAPEL := Color8(247, 219, 198)
const COR_CERTO := Color8(150, 210, 140)
const COR_ERRADO := Color8(230, 120, 110)
const COTA := 84.0

## nome -> [x no corte, vai alagar]
const LUGARES := {
	"porto": [200.0, true],
	"aldeia Jacutinga": [270.0, true],
	"casa do Alcides": [360.0, true],
	"cemitério": [450.0, true],
	"igreja": [530.0, true],
	"escola": [600.0, true],
	"roça alta": [760.0, false],
	"estrada nova": [900.0, false],
}
const TERRENO := [
	Vector2(0, 120), Vector2(40, 150), Vector2(70, 205), Vector2(150, 205), Vector2(180, 150),
	Vector2(260, 140), Vector2(340, 128), Vector2(420, 118), Vector2(500, 104), Vector2(580, 96),
	Vector2(660, 88), Vector2(740, 68), Vector2(820, 52), Vector2(900, 40), Vector2(1040, 30),
]

var titulo: Label
var dica: Label
var perfil: Control
var erros := 0
var colocados := {}
var cartoes := {}
var destaque := ""
var _t := 0.0


static func altura(x: float) -> float:
	for i in TERRENO.size() - 1:
		var a: Vector2 = TERRENO[i]
		var b: Vector2 = TERRENO[i + 1]
		if x >= a.x and x <= b.x:
			return lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
	return TERRENO[-1].y


class Perfil extends Control:
	var dono

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color8(214, 232, 240))
		# água do rio no fundo do vale
		draw_rect(Rect2(40, 160, 140, h - 160), Color8(70, 130, 190))
		var pts := PackedVector2Array()
		for p in dono.TERRENO:
			pts.append(p)
		pts.append(Vector2(w, h))
		pts.append(Vector2(0, h))
		draw_colored_polygon(pts, Color8(150, 110, 70))
		var topo := PackedVector2Array()
		for p in dono.TERRENO:
			topo.append(p)
		draw_polyline(topo, Color8(90, 150, 70), 5.0)
		# linha da cota (tracejada)
		var x := 0.0
		while x < w:
			draw_line(Vector2(x, dono.COTA), Vector2(minf(x + 14, w), dono.COTA), Color8(30, 90, 200), 3.0)
			x += 22
		var fonte := ThemeDB.fallback_font
		draw_string(fonte, Vector2(w - 330, dono.COTA + 22), "cota: a água vai subir até esta linha", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		draw_string(fonte, Vector2(56, h - 8), "Rio Paraná", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		var k := 0
		for nome in dono.LUGARES:
			var lx: float = dono.LUGARES[nome][0]
			var ly: float = dono.altura(lx)
			var alto := 26.0 if k % 2 == 0 else 52.0
			alto = minf(alto, ly - 22.0)
			var cor := Color8(74, 33, 35)
			if dono.destaque == nome and fmod(dono._t * 4.0, 2.0) < 1.0:
				cor = Color8(230, 160, 20)
			draw_line(Vector2(lx, ly), Vector2(lx, ly - alto), cor, 2.0)
			draw_circle(Vector2(lx, ly), 6, cor)
			var tw: float = fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			draw_string(fonte, Vector2(lx - tw / 2.0, ly - alto - 4), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, cor)
			k += 1


class Cartao extends PanelContainer:
	var nome := ""
	var dono

	func _get_drag_data(_pos: Vector2) -> Variant:
		if dono.colocados.has(nome):
			return null
		var p := Label.new()
		p.text = nome
		p.add_theme_font_size_override("font_size", 18)
		p.add_theme_color_override("font_color", Color8(74, 33, 35))
		var f := PanelContainer.new()
		f.add_theme_stylebox_override("panel", dono.estilo(Color8(250, 220, 120)))
		f.add_child(p)
		set_drag_preview(f)
		return {"cartao": nome}


class Zona extends PanelContainer:
	var vai_alagar := true
	var dono
	var fila: HFlowContainer

	func _can_drop_data(_pos: Vector2, data: Variant) -> bool:
		return data is Dictionary and data.has("cartao")

	func _drop_data(_pos: Vector2, data: Variant) -> void:
		dono.soltou(data["cartao"], self)


func _ready() -> void:
	layer = 58
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_montar()


func _process(delta: float) -> void:
	_t += delta
	if destaque != "":
		perfil.queue_redraw()


func estilo(cor: Color, borda := COR_LAPIS) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(3)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(8)
	return s


func _rotulo(t: String, tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var papel := PanelContainer.new()
	var sp := estilo(COR_PAPEL, COR_TINTA)
	sp.set_border_width_all(6)
	sp.set_content_margin_all(18)
	papel.add_theme_stylebox_override("panel", sp)
	fundo.add_child(papel)
	var tela := get_viewport().get_visible_rect().size
	papel.position = ((tela - Vector2(1100, 660)) / 2.0).floor()
	papel.size = Vector2(1100, 660)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	papel.add_child(v)
	titulo = _rotulo("Alaga ou não alaga?", 30, COR_TINTA)
	v.add_child(titulo)
	dica = _rotulo("Olhe o corte do terreno. Arraste cada cartão: o que está abaixo da linha azul vai ficar debaixo d'água.", 18, COR_LAPIS)
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(dica)

	perfil = Perfil.new()
	perfil.dono = self
	perfil.custom_minimum_size = Vector2(1040, 230)
	v.add_child(perfil)

	var linha := HFlowContainer.new()
	linha.add_theme_constant_override("h_separation", 8)
	linha.add_theme_constant_override("v_separation", 8)
	v.add_child(linha)
	var nomes: Array = LUGARES.keys()
	nomes.shuffle()
	for n in nomes:
		var c := Cartao.new()
		c.nome = n
		c.dono = self
		c.mouse_default_cursor_shape = Control.CURSOR_DRAG
		c.add_theme_stylebox_override("panel", estilo(COR_PAPEL))
		c.add_child(_rotulo(n, 18, COR_TINTA))
		linha.add_child(c)
		cartoes[n] = c

	var zonas := HBoxContainer.new()
	zonas.add_theme_constant_override("separation", 16)
	zonas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(zonas)
	for alaga in [true, false]:
		var z := Zona.new()
		z.vai_alagar = alaga
		z.dono = self
		z.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		z.add_theme_stylebox_override("panel", estilo(Color8(190, 215, 240) if alaga else Color8(200, 230, 180), COR_TINTA))
		var zv := VBoxContainer.new()
		zv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		z.add_child(zv)
		var zt := _rotulo("Vai ficar debaixo d'água" if alaga else "Fica acima da água", 22, COR_TINTA)
		zt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		zv.add_child(zt)
		z.fila = HFlowContainer.new()
		z.fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
		z.fila.add_theme_constant_override("h_separation", 6)
		z.fila.add_theme_constant_override("v_separation", 6)
		zv.add_child(z.fila)
		zonas.add_child(z)


func soltou(nome: String, zona: Control) -> void:
	if colocados.has(nome):
		return
	var certo: bool = LUGARES[nome][1] == zona.get("vai_alagar")
	var c: PanelContainer = cartoes[nome]
	if certo:
		Audio.sfx("acerto", -6.0)
		colocados[nome] = true
		c.add_theme_stylebox_override("panel", estilo(COR_CERTO))
		c.mouse_default_cursor_shape = Control.CURSOR_ARROW
		c.reparent(zona.get("fila"))
		if destaque == nome:
			destaque = ""
			perfil.queue_redraw()
		if colocados.size() == LUGARES.size():
			_terminar()
		return
	erros += 1
	Audio.sfx("erro", -6.0)
	c.add_theme_stylebox_override("panel", estilo(COR_ERRADO))
	destaque = nome
	dica.text = "Olhe de novo onde fica \"%s\" no corte do terreno: está acima ou abaixo da linha azul?" % nome
	await get_tree().create_timer(0.5, true).timeout
	if not colocados.has(nome):
		c.add_theme_stylebox_override("panel", estilo(COR_PAPEL))


func _terminar() -> void:
	titulo.text = "Muito bem!"
	titulo.add_theme_color_override("font_color", Color8(47, 125, 58))
	dica.text = "Tudo o que ficava abaixo da cota foi coberto pelo lago."
	await get_tree().create_timer(2.2, true).timeout
	get_tree().paused = false
	concluido.emit(erros)
	queue_free()
