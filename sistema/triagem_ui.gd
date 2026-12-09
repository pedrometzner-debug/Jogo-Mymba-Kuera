extends CanvasLayer

## Triagem com o mouse: clicar numa caixa mostra a ficha; arrastar até o caminhão certo.
## Destino errado: a caixa volta com uma dica.

signal concluido(de_primeira: int, erros: int)

const COR_TINTA := Color8(74, 33, 35)
const COR_LAPIS := Color8(153, 78, 74)
const COR_PAPEL := Color8(247, 219, 198)
const COR_CERTO := Color8(47, 125, 58)
const COR_ERRADO := Color8(190, 60, 50)
const COR_CAIXA := Color8(196, 140, 82)

const DESTINOS := {
	"refugio": ["Refúgio Biológico", "bichos silvestres saudáveis", "res://triagem/caminhao_refugio.png"],
	"veterinario": ["Veterinário", "bichos feridos e bichos de casa", "res://triagem/caminhao_veterinario.png"],
	"butantan": ["Instituto Butantan", "animais peçonhentos (venenosos)", "res://triagem/caminhao_butantan.png"],
}
const TAM_CAIXA := Vector2(104, 104)

## cada caixa: {especie, nome, cientifico, ferido, obs, tipo ("silvestre"/"domestico"/"peconhento"), destino, icone}
var caixas: Array = []

var raiz: Control
var nos: Array = []
var vagas: Array = []
var caminhoes := {}
var f_icone: TextureRect
var f_nome: Label
var f_cient: Label
var f_estado: Label
var f_obs: RichTextLabel
var dica: RichTextLabel
var contador: Label
var arrastando := -1
var desvio := Vector2.ZERO
var errou := {}
var feitos := 0
var erros := 0
var de_primeira := 0
var acabou := false


func _ready() -> void:
	layer = 58
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	_montar()
	_mostrar_ficha(0)


func _estilo(cor: Color, borda: Color, largura := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(8)
	return s


func _rotulo(t: String, tam: int, cor: Color, pos: Vector2, larg := 0.0) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.position = pos
	if larg > 0.0:
		l.custom_minimum_size = Vector2(larg, 0)
		l.size = Vector2(larg, 0)
	raiz.add_child(l)
	return l


func _texto(t: String, tam: int, cor: Color, pos: Vector2, pai: Control, larg: float) -> RichTextLabel:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("normal_font_size", tam)
	l.add_theme_color_override("default_color", cor)
	l.position = pos
	l.custom_minimum_size = Vector2(larg, 0)
	l.size = Vector2(larg, 0)
	l.text = t
	pai.add_child(l)
	return l



func _painel(pos: Vector2, tam: Vector2, s: StyleBoxFlat) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = tam
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(p)
	return p


func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.65)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	raiz = Control.new()
	raiz.size = Vector2(1280, 720)
	var tela := get_viewport().get_visible_rect().size
	raiz.position = ((tela - raiz.size) / 2.0).floor()
	add_child(raiz)
	_painel(Vector2(16, 12), Vector2(1248, 696), _estilo(COR_PAPEL, COR_TINTA, 6))

	_rotulo("Triagem dos animais resgatados", 28, COR_TINTA, Vector2(44, 28))
	_rotulo("Clique numa caixa para ler a ficha. Depois arraste a caixa até o caminhão certo.", 18, COR_LAPIS, Vector2(44, 66))
	contador = _rotulo("", 20, COR_TINTA, Vector2(1000, 32))

	var por_linha := 6
	for i in caixas.size():
		var v := Vector2(44 + (i % por_linha) * (TAM_CAIXA.x + 18), 100 + floori(i / float(por_linha)) * (TAM_CAIXA.y + 14))
		vagas.append(v)
		nos.append(_caixa(i, v))

	var ficha := _painel(Vector2(830, 100), Vector2(410, 222), _estilo(Color8(255, 240, 225), COR_LAPIS))
	ficha.name = "Ficha"
	f_icone = TextureRect.new()
	f_icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	f_icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	f_icone.position = Vector2(846, 114)
	f_icone.size = Vector2(88, 88)
	raiz.add_child(f_icone)
	_rotulo("FICHA", 14, COR_LAPIS, Vector2(946, 112))
	f_nome = _rotulo("", 24, COR_TINTA, Vector2(946, 130))
	f_cient = _rotulo("", 16, COR_LAPIS, Vector2(946, 164))
	f_estado = _rotulo("", 20, COR_TINTA, Vector2(846, 212))
	f_obs = _texto("", 17, COR_TINTA, Vector2(846, 242), raiz, 380)

	dica = _texto("", 20, COR_LAPIS, Vector2(44, 340), raiz, 1190)

	var i := 0
	for d in DESTINOS:
		var info: Array = DESTINOS[d]
		var x := 44.0 + i * 404.0
		var alvo := _painel(Vector2(x, 404), Vector2(384, 284), _estilo(Color8(236, 205, 180), COR_TINTA, 4))
		caminhoes[d] = alvo
		var t := TextureRect.new()
		t.texture = load(info[2]) as Texture2D
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.position = Vector2(x + 44, 418)
		t.size = Vector2(296, 168)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		raiz.add_child(t)
		var n := _rotulo(info[0], 24, COR_TINTA, Vector2(x, 596), 384)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var s := _rotulo(info[1], 18, COR_LAPIS, Vector2(x, 634), 384)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		i += 1
	_atualizar_contador()


func _caixa(i: int, pos: Vector2) -> Panel:
	var c: Dictionary = caixas[i]
	var b := Panel.new()
	b.position = pos
	b.size = TAM_CAIXA
	b.pivot_offset = TAM_CAIXA / 2.0
	b.add_theme_stylebox_override("panel", _estilo(COR_CAIXA, Color8(110, 70, 40), 4))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	raiz.add_child(b)
	var t := TextureRect.new()
	t.texture = c.get("icone", null)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = Vector2(18, 8)
	t.size = Vector2(68, 68)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)
	var l := Label.new()
	l.text = c["nome"]
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color8(60, 36, 20))
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(0, 78)
	l.size = Vector2(TAM_CAIXA.x, 20)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.gui_input.connect(_clique.bind(i))
	return b


func _mostrar_ficha(i: int) -> void:
	if i < 0 or i >= caixas.size():
		return
	var c: Dictionary = caixas[i]
	f_icone.texture = c.get("icone", null)
	f_nome.text = c["nome"]
	f_cient.text = c["cientifico"]
	if bool(c["ferido"]):
		f_estado.text = "Estado: FERIDO"
		f_estado.add_theme_color_override("font_color", COR_ERRADO)
	else:
		f_estado.text = "Estado: saudável"
		f_estado.add_theme_color_override("font_color", COR_CERTO)
	f_obs.text = c["obs"]


func _atualizar_contador() -> void:
	contador.text = "Caixas no caminhão: %d de %d" % [feitos, caixas.size()]


func _clique(ev: InputEvent, i: int) -> void:
	var mb := ev as InputEventMouseButton
	if mb == null or acabou or arrastando >= 0:
		return
	if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
		_mostrar_ficha(i)
		arrastando = i
		var b: Panel = nos[i]
		desvio = b.position - raiz.get_local_mouse_position()
		b.move_to_front()
		b.scale = Vector2(1.08, 1.08)


func _input(event: InputEvent) -> void:
	if arrastando < 0:
		return
	var b: Panel = nos[arrastando]
	if event is InputEventMouseMotion:
		b.position = raiz.get_local_mouse_position() + desvio
	var mb := event as InputEventMouseButton
	if mb and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
		var i := arrastando
		arrastando = -1
		b.scale = Vector2.ONE
		_soltar(i)


func _soltar(i: int) -> void:
	var b: Panel = nos[i]
	var m := raiz.get_global_mouse_position()
	var alvo := ""
	for d in caminhoes:
		if (caminhoes[d] as Control).get_global_rect().has_point(m):
			alvo = d
	if alvo == "":
		_voltar(b, vagas[i])
		return
	var c: Dictionary = caixas[i]
	if alvo == c["destino"]:
		Audio.sfx("caixa", -4.0, 0.1)
		Audio.sfx("acerto", -6.0)
		feitos += 1
		if not errou.has(i):
			de_primeira += 1
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var destino_painel: Control = caminhoes[alvo]
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(b, "position", destino_painel.position + Vector2(140, 60), 0.35)
		tw.tween_property(b, "scale", Vector2(0.3, 0.3), 0.35)
		tw.tween_property(b, "modulate:a", 0.0, 0.35)
		dica.text = "Certo! %s vai para: %s." % [c["nome"], DESTINOS[alvo][0]]
		dica.add_theme_color_override("default_color", COR_CERTO)
		_atualizar_contador()
		if feitos >= caixas.size():
			_terminar()
			return
		for j in caixas.size():
			if (nos[j] as Panel).mouse_filter != Control.MOUSE_FILTER_IGNORE:
				_mostrar_ficha(j)
				break
	else:
		Audio.sfx("erro", -6.0)
		errou[i] = true
		erros += 1
		dica.text = _dica_erro(c, alvo)
		dica.add_theme_color_override("default_color", COR_ERRADO)
		_voltar(b, vagas[i])


func _voltar(b: Panel, v: Vector2) -> void:
	var tw := create_tween()
	tw.tween_property(b, "position", v, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _dica_erro(c: Dictionary, alvo: String) -> String:
	var nome: String = c["nome"]
	if c["tipo"] == "peconhento":
		return "Cuidado! %s é peçonhenta (venenosa). Vai para o Instituto Butantan, que estuda o veneno e produz soro contra picadas." % nome
	if alvo == "butantan":
		return "O Butantan recebe animais peçonhentos, como cobras venenosas. Esse bicho não é peçonhento: leia a ficha de novo!"
	if bool(c["ferido"]):
		return "Leia a ficha: o estado diz FERIDO. Antes de tudo, esse bicho precisa do veterinário."
	if c["tipo"] == "domestico":
		return "%s é bicho de casa, não de mata. O veterinário examina e depois procura a família." % nome
	return "%s é silvestre e está saudável: pode ir direto pro Refúgio, a mata protegida." % nome


func _terminar() -> void:
	acabou = true
	await get_tree().create_timer(0.6, true).timeout
	dica.text = "Todas as caixas foram para o lugar certo!"
	dica.add_theme_color_override("default_color", COR_CERTO)
	await get_tree().create_timer(1.4, true).timeout
	get_tree().paused = false
	concluido.emit(de_primeira, erros)
	queue_free()
