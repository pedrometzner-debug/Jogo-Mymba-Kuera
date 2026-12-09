extends Node2D

## Fase 4: a água sobe (outubro de 1982). Fica no nó "Fase4" dos mapas alagados
## (vila, roça e porto). Usa os filhos que existirem: Marta, animais, portas "Porta_<casa>",
## AreaSegura e PontoResgate. O andamento fica em Historia.progresso("fase4").

const Interagivel := preload("res://sistema/interagivel.gd")
const SHADER: Shader = preload("res://fase4/agua_sobe.gdshader")
const BANDEIRA: Texture2D = preload("res://fase4/bandeira.png")
const CANOA: Texture2D = preload("res://porto/canoa.png")
const ERNESTO: PackedScene = preload("res://npcs/ernesto.tscn")
const CINTURA: Shader = preload("res://sistema/cintura.gdshader")
const EMOJIS: Texture2D = preload("res://assets/UI/speech bubble, emojis, reaction.png")
const PROXIMA_CENA := "res://sh_lago.tscn"

const DIAS: Array[int] = [1, 4, 7, 10, 14]
const NIVEIS: Array[float] = [0.15, 0.35, 0.55, 0.78, 1.0]
const DURACAO := 90.0
const TOTAL_ANIMAIS := 6
const META_MEMORIAS := 5
const MAX_SEGUINDO := 2
const RASO := 0.06
const MAPAS := {"sh_antescidade_alagada": "vila", "sh_rural_alagado": "rural", "sh_porto_alagado": "porto"}
const VAGAS := [Vector2(-12, -4), Vector2(12, -6), Vector2(0, 8), Vector2(-16, 10), Vector2(16, 10), Vector2(0, -14)]

## todos os bichos da fase (id = mapa/nome do nó) e onde ficam, pra dar a dica do que falta
const BICHOS := {
	"sh_antescidade_alagada/Gato": "o gato, na vila",
	"sh_antescidade_alagada/Cachorro": "o cachorro, na vila",
	"sh_rural_alagado/Ovelha": "a ovelha, no sítio",
	"sh_rural_alagado/Porco": "o porco, no sítio",
	"sh_porto_alagado/Capivara": "a capivara, no porto",
	"sh_porto_alagado/Veado": "o veado, no porto",
}

## casas com interior: nome do marcador "Porta_<id>" no nó Fase4 -> cena do interior
const CASAS := {
	"vila_ferreiro": "res://fase4/casas/vila_ferreiro.tscn",
	"vila_sobrado": "res://fase4/casas/vila_sobrado.tscn",
	"vila_professora": "res://fase4/casas/vila_professora.tscn",
	"vila_lucia": "res://fase4/casas/vila_lucia.tscn",
	"vila_cerca": "res://fase4/casas/vila_cerca.tscn",
	"sitio_casa": "res://fase4/casas/sitio_casa.tscn",
	"sitio_azul": "res://fase4/casas/sitio_azul.tscn",
	"sitio_galpao": "res://fase4/casas/sitio_galpao.tscn",
	"sitio_celeiro": "res://fase4/casas/sitio_celeiro.tscn",
}

## porta de cada casa: [nível do mapa, posição da porta, quantas memórias tem, nome]
const PORTAS := {
	"vila_ferreiro": ["vila", Vector2(27, 128), 1, "a casa do ferreiro"],
	"vila_sobrado": ["vila", Vector2(240, 122), 2, "o sobrado"],
	"vila_professora": ["vila", Vector2(320, 286), 0, "a casa da professora"],
	"vila_lucia": ["vila", Vector2(227, 292), 0, "a casa da Lúcia"],
	"vila_cerca": ["vila", Vector2(57, 288), 0, "a casa da cerca"],
	"sitio_casa": ["rural", Vector2(56, 330), 0, "a casa do sítio"],
	"sitio_azul": ["rural", Vector2(321, 330), 0, "a casa azul"],
	"sitio_galpao": ["rural", Vector2(225, 244), 0, "o galinheiro"],
	"sitio_celeiro": ["rural", Vector2(352, 103), 2, "o celeiro"],
}

const RADIO := {
	1: [["Rádio", "Dia 4. A água já cobre as partes mais baixas da vila. Quem ainda está na área, procure os lugares altos."]],
	2: [["Rádio", "Dia 7. O lago cresce a cada hora. Roças, casas e matas estão sumindo debaixo d'água."]],
	3: [["Rádio", "Dia 10. As chuvas não param. O nível do lago sobe muito mais rápido do que o previsto."]],
	4: [["Rádio", "Dia 14. As Sete Quedas, em Guaíra, desapareceram debaixo das águas do lago..."],
		["Rádio", "A água está chegando ao nível máximo. Quem ainda está na área, vá para o ponto de resgate, no porto!"]],
}


class Marca extends Node2D:
	var cor := Color.WHITE
	var raio := 26.0
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var a := 0.45 + 0.35 * sin(t * 3.0)
		var c := Color(cor, a)
		var n := 28
		for i in n:
			if i % 2 == 1:
				continue
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var p0 := Vector2(cos(a0) * raio, sin(a0) * raio * 0.55)
			var p1 := Vector2(cos(a1) * raio, sin(a1) * raio * 0.55)
			draw_line(p0, p1, c, 2.0)


var p: Dictionary
var mapa := ""
var player: CharacterBody2D
var agua_mat: ShaderMaterial
var img: Image
var altura := 0.15
var seguindo: Array = []
var animais: Array = []
var enfeites: Array = []
var area_segura: Node2D
var resgate: Node2D
var marta: Node2D
var vel_andar := 60.0
var vel_correr := 100.0
var invulneravel := 0.0
var t_enfeites := 0.0
var t_aviso := 0.0
var perto_resgate := false
var subindo := false
var ocupado := false

var niveis_mapa := {}
var hud: CanvasLayer
var hud_dia: Label
var hud_tempo: Label
var hud_barra: ColorRect
var hud_coracoes: Array = []


func _ready() -> void:
	Historia.aplicar_teste()
	if Historia.fase != 4:
		queue_free()
		return
	mapa = owner.scene_file_path.get_file().get_basename() if owner else ""
	p = Historia.progresso("fase4")
	if p.is_empty():
		p.merge({
			"intro": false, "fim": false, "etapa": 0, "tempo": 0.0, "coracoes": 3,
			"animais": [], "checkpoint": {}, "casas": [],
		})
	if not p.has("casas"):
		p["casas"] = []
	player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	vel_andar = float(player.get("velocidade_andar"))
	vel_correr = float(player.get("velocidade_correr"))
	_preparar_mapa()
	_ligar()
	_montar_hud()
	_definir_altura(NIVEIS[int(p["etapa"])])

	if p.get("voltar_mapa", "") == mapa:
		player.call("teleportar", p["voltar_pos"], "down")
		p.erase("voltar_mapa")
		p.erase("voltar_pos")
	if _profundidade(player.global_position) > 0.0:
		player.call("teleportar", _ponto_seco(player.global_position), "down")
	_reposicionar_animais()
	_atualizar_objetivos()
	_atualizar_hud()

	if not p["intro"] and marta == null:
		await get_tree().create_timer(0.6).timeout
		await _introducao(false)


func _preparar_mapa() -> void:
	var raiz := owner as Node
	for n in raiz.get_children():
		if n == self:
			continue
		if n.name == "Bichos" or n.name == "AguaColisao" or n.is_in_group("resgatavel"):
			n.queue_free()
		elif String(n.name) in ["Submersos", "Entulho", "Afundado"]:
			for f in n.get_children():
				if f is Node2D:
					enfeites.append(f)
		elif String(n.name).begins_with("Onda"):
			enfeites.append(n)
	var agua := raiz.get_node_or_null("Agua") as Sprite2D
	var nome: String = MAPAS.get(mapa, "")
	if agua == null or nome == "":
		return
	var tex: Texture2D = load("res://fase4/nivel_%s.png" % nome)
	img = tex.get_image()
	if img.is_compressed():
		img.decompress()
	agua_mat = ShaderMaterial.new()
	agua_mat.shader = SHADER
	var velho := agua.material as ShaderMaterial
	if velho:
		var cb = velho.get_shader_parameter("cor_brilho")
		if cb != null:
			agua_mat.set_shader_parameter("cor_brilho", cb)
	agua_mat.set_shader_parameter("nivel", tex)
	agua.material = agua_mat


func _ligar() -> void:
	for c in get_children():
		if c.name == "AreaSegura":
			area_segura = c as Node2D
			_marcar(area_segura, Color8(120, 230, 120), "área alta")
		elif c.name == "PontoResgate":
			resgate = c as Node2D
			_marcar(resgate, Color8(250, 200, 80), "resgate")
	for c in get_children():
		if c.name == "Marta":
			marta = c as Node2D
			Interagivel.criar(marta, 22.0, 36.0).usado.connect(_falar_marta)
		elif c is CharacterBody2D:
			_preparar_animal(c as CharacterBody2D)
		elif String(c.name).begins_with("Porta_") and int(PORTAS.get(String(c.name).trim_prefix("Porta_"), [0, 0, 0])[2]) > 0:
			var porta := c as Node2D
			Interagivel.criar(porta, 14.0, 34.0).usado.connect(_entrar_casa.bind(porta))


func _marcar(no: Node2D, cor: Color, texto: String) -> void:
	var m := Marca.new()
	m.cor = cor
	m.z_index = -1
	no.add_child(m)
	var b := Sprite2D.new()
	b.texture = BANDEIRA
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.position = no.position + Vector2(-20, 0)
	b.offset = Vector2(4, -12)
	add_child(b)
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(60, 12)
	l.position = Vector2(-30, -40)
	l.z_index = 20
	b.add_child(l)


# ---------- água ----------

func _definir_altura(v: float) -> void:
	altura = v
	if agua_mat:
		agua_mat.set_shader_parameter("altura", v)
	_atualizar_enfeites()


func _nivel(pos: Vector2) -> float:
	if img == null:
		return 2.0
	var x := clampi(int(pos.x), 0, img.get_width() - 1)
	var y := clampi(int(pos.y), 0, img.get_height() - 1)
	var r := img.get_pixel(x, y).r
	if r > 0.99:
		return 2.0
	return r * 255.0 / 250.0


## > 0 dentro d'água; acima de RASO é água funda.
func _profundidade(pos: Vector2) -> float:
	return altura - _nivel(pos)


func _seco(pos: Vector2) -> bool:
	return _profundidade(pos) <= 0.0


func _livre(pos: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = pos
	q.collision_mask = 1
	q.exclude = [player.get_rid()]
	return get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()


func _ponto_seco(origem: Vector2) -> Vector2:
	for r in range(0, 260, 6):
		var passos := maxi(1, int(r * 0.8))
		for k in passos:
			var q := origem + Vector2.from_angle(TAU * k / passos) * r
			if q.x < 10 or q.y < 16 or q.x > 646 or q.y > 378:
				continue
			if _seco(q) and _seco(q + Vector2(8, 0)) and _seco(q - Vector2(8, 0)) \
					and _seco(q + Vector2(0, 8)) and _seco(q - Vector2(0, 8)) and _livre(q):
				return q
	return origem


func _fundo(q: Vector2, raio: float) -> bool:
	if _profundidade(q) <= RASO * 2.0:
		return false
	for k in 8:
		if _profundidade(q + Vector2.from_angle(TAU * k / 8.0) * Vector2(raio, raio * 0.6)) <= RASO * 1.5:
			return false
	return true


## [onde o barco para, de onde ele vem]: só por água funda; se não tiver caminho, ele aparece no lugar
func _rota_barco(origem: Vector2) -> Array:
	var destino := Vector2.INF
	for r in range(0, 600, 6):
		var passos := maxi(1, int(r * 0.8))
		for k in passos:
			var q := origem + Vector2.from_angle(TAU * k / passos) * r
			if q.x < 20 or q.y < 20 or q.x > 636 or q.y > 370:
				continue
			if _fundo(q, 22.0):
				destino = q
				break
		if destino != Vector2.INF:
			break
	if destino == Vector2.INF:
		destino = _ponto_agua(origem)
	var melhor := destino
	for k in 16:
		var dir := Vector2.from_angle(TAU * k / 16.0)
		var ok := true
		for d in range(12, 300, 6):
			var q := destino + dir * d
			if q.x < 0 or q.y < 0 or q.x > 656 or q.y > 384:
				break
			if _profundidade(q) <= RASO * 1.5:
				ok = false
				break
		if ok:
			melhor = destino + dir * 300.0
			break
	return [destino, melhor]


func _ponto_agua(origem: Vector2) -> Vector2:
	for r in range(0, 600, 6):
		var passos := maxi(1, int(r * 0.8))
		for k in passos:
			var q := origem + Vector2.from_angle(TAU * k / passos) * r
			if q.x < 10 or q.y < 16 or q.x > 646 or q.y > 378:
				continue
			if _profundidade(q) > RASO * 1.5:
				return q
	return origem + Vector2(200, 0)


func _atualizar_enfeites() -> void:
	for e in enfeites:
		if is_instance_valid(e):
			e.visible = _profundidade(e.global_position) > 0.0


func _checar_agua(delta: float) -> void:
	invulneravel -= delta
	var prof := _profundidade(player.global_position)
	var fator := 1.0
	if prof > RASO:
		if invulneravel <= 0.0:
			_afogar()
	elif prof > 0.0:
		fator = 0.55
	player.set("velocidade_andar", vel_andar * fator)
	player.set("velocidade_correr", vel_correr * fator)


func _afogar() -> void:
	invulneravel = 2.0
	p["coracoes"] = int(p["coracoes"]) - 1
	_atualizar_hud()
	var tw := player.create_tween()
	tw.tween_property(player, "modulate", Color(1, 0.4, 0.4), 0.1)
	tw.tween_property(player, "modulate", Color.WHITE, 0.4)
	if int(p["coracoes"]) <= 0:
		_falhar("A água te alcançou!")
		return
	Objetivos.aviso("Água funda!", "Você perdeu um coração. Fique no seco.")
	var seco := _ponto_seco(player.global_position)
	player.call("teleportar", seco, "down")
	var i := 0
	for a in seguindo:
		a.global_position = seco + Vector2(-10 + 20 * i, 10)
		i += 1


# ---------- tempo e etapas ----------

func _physics_process(delta: float) -> void:
	if p.is_empty() or ocupado:
		return
	_mover_seguidores(delta)
	if not p["intro"] or p["fim"]:
		return
	if not subindo:
		p["tempo"] = float(p["tempo"]) + delta
		if float(p["tempo"]) >= DURACAO:
			_proxima_etapa()
			return
	_checar_agua(delta)
	_checar_area()
	_checar_resgate(delta)
	_atualizar_hud()
	t_enfeites -= delta
	if t_enfeites <= 0.0:
		t_enfeites = 0.25
		_atualizar_enfeites()


func _proxima_etapa() -> void:
	var e := int(p["etapa"])
	if e >= DIAS.size() - 1:
		var faltou := PackedStringArray()
		if p["animais"].size() < TOTAL_ANIMAIS:
			faltou.append("salvar " + _bichos_faltando())
		var mf := META_MEMORIAS - int(p["casas"].size())
		if mf > 0:
			faltou.append("achar mais %d memória%s nas casas" % [mf, "s" if mf > 1 else ""])
		if faltou.is_empty():
			_falhar("O Dia 14 chegou e você não alcançou o ponto de resgate.")
		else:
			_falhar("O Dia 14 chegou e a água cobriu tudo.\nNão deu tempo de " + " e ".join(faltou) + ".",
				"Guie 2 bichos de cada vez e não perca tempo: a água não espera.")
		return
	e += 1
	var faltam := META_MEMORIAS - int(p["casas"].size())
	if faltam > 0 and _memorias_possiveis(NIVEIS[e]) < faltam:
		_falhar("A água entrou nas casas antes de você achar as memórias.",
			"As casas mais baixas inundam primeiro. Visite elas logo no começo!")
		return
	p["etapa"] = e
	p["tempo"] = 0.0
	_salvar_checkpoint()
	subindo = true
	_atualizar_hud()
	await Dialogo.falar(RADIO[e])
	Objetivos.aviso("Dia %d: a água está subindo!" % DIAS[e], "Procure os lugares altos")
	var tw := create_tween()
	tw.tween_method(_definir_altura, altura, NIVEIS[e], 6.0)
	await tw.finished
	subindo = false
	_reposicionar_animais()
	_avisar_casas()


func _salvar_checkpoint() -> void:
	p["checkpoint"] = {
		"etapa": p["etapa"], "mapa": mapa, "pos": player.global_position,
		"animais": p["animais"].duplicate(),
	}


# ---------- animais ----------

func _id(a: Node) -> String:
	return mapa + "/" + String(a.name)


func _salvos_aqui() -> int:
	var n := 0
	for id in p["animais"]:
		if String(id).begins_with(mapa + "/"):
			n += 1
	return n


func _preparar_animal(a: CharacterBody2D) -> void:
	animais.append(a)
	var id := _id(a)
	if id in p["animais"]:
		var i := 0
		for s in p["animais"]:
			if s == id:
				break
			if String(s).begins_with(mapa + "/"):
				i += 1
		_colocar_na_area(a, i)
		return
	var inter = Interagivel.criar(a, 18.0, 28.0)
	inter.usado.connect(_alternar_seguir.bind(a))
	a.set_meta("inter", inter)


func _colocar_na_area(a: CharacterBody2D, i: int) -> void:
	a.collision_layer = 0
	a.collision_mask = 0
	if area_segura:
		a.global_position = area_segura.global_position + VAGAS[i % VAGAS.size()]
	a.call("virar", "down")


func _reposicionar_animais() -> void:
	for a in animais:
		if not is_instance_valid(a) or a in seguindo or _id(a) in p["animais"]:
			continue
		if _profundidade(a.global_position) > 0.0:
			a.global_position = _ponto_seco(a.global_position)


func _alternar_seguir(a: CharacterBody2D) -> void:
	if not p["intro"] or p["fim"]:
		return
	var nome := String(a.get("nome"))
	if a in seguindo:
		seguindo.erase(a)
		a.collision_layer = 1
		a.collision_mask = 1
		_animar(a, Vector2.ZERO, "idle")
		Objetivos.aviso(nome + " ficou aqui")
		return
	if seguindo.size() >= MAX_SEGUINDO:
		Objetivos.aviso("Só dá pra guiar 2 animais de cada vez", "Leve estes até a bandeira da área alta")
		return
	seguindo.append(a)
	a.collision_layer = 0
	a.collision_mask = 0
	Objetivos.aviso(nome + " está seguindo você", "Leve até a bandeira da área alta")


func _mover_seguidores(delta: float) -> void:
	var i := 0
	for a in seguindo:
		var d: Vector2 = player.global_position - a.global_position
		var perto := 16.0 + i * 14.0
		if d.length() > 180.0:
			a.global_position = player.global_position - d.normalized() * perto
		elif d.length() > perto:
			var vel := maxf(player.velocity.length(), 60.0) * (1.25 if d.length() > perto + 24.0 else 1.0)
			a.global_position += d.normalized() * minf(vel * delta, d.length() - perto)
			_animar(a, d, "walk")
		else:
			_animar(a, Vector2.ZERO, "idle")
		i += 1


func _animar(a: Node, d: Vector2, estado: String) -> void:
	var anim := a.get_node("AnimatedSprite2D") as AnimatedSprite2D
	var dir: String = anim.get_meta("dir", "down")
	if d != Vector2.ZERO:
		if absf(d.x) > absf(d.y):
			dir = "side"
			anim.flip_h = d.x < 0
		else:
			dir = "down" if d.y > 0 else "up"
		anim.set_meta("dir", dir)
	var nome := estado + "_" + dir
	if anim.animation != nome:
		anim.play(nome)


func _checar_area() -> void:
	if area_segura == null:
		return
	for a in seguindo.duplicate():
		if a.global_position.distance_to(area_segura.global_position) < 30.0:
			_salvar_animal(a)


func _salvar_animal(a: CharacterBody2D) -> void:
	seguindo.erase(a)
	p["animais"].append(_id(a))
	var inter = a.get_meta("inter", null)
	if inter:
		inter.queue_free()
	_coracao(a)
	_colocar_na_area(a, _salvos_aqui() - 1)
	var n: int = p["animais"].size()
	Objetivos.aviso("%s está a salvo!" % String(a.get("nome")), "Animais salvos: %d de %d" % [n, TOTAL_ANIMAIS])
	_atualizar_objetivos()


func _coracao(a: Node2D) -> void:
	var s := Sprite2D.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = EMOJIS
	atlas.region = Rect2(64, 80, 16, 16)
	s.texture = atlas
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = Vector2(0, -30)
	s.z_index = 10
	a.add_child(s)
	var t := s.create_tween()
	t.tween_property(s, "position:y", -42.0, 1.0)
	t.parallel().tween_property(s, "modulate:a", 0.0, 1.0).set_delay(0.5)
	t.tween_callback(s.queue_free)


# ---------- casas ----------

func _entrar_casa(porta: Node2D) -> void:
	if ocupado or not p["intro"] or p["fim"]:
		if not p["intro"]:
			await Dialogo.falar([["Agente", "A casa está vazia. Primeiro vou ouvir o que está acontecendo."]])
		return
	var id := String(porta.name).trim_prefix("Porta_")
	if _profundidade(porta.global_position + Vector2(0, -10)) > RASO * 0.5:
		Dialogo.falar([["Agente", "A água já entrou nessa casa. Não dá mais pra entrar."]])
		return
	if not seguindo.is_empty():
		Dialogo.falar([["Agente", "Os bichos não cabem aí dentro. Primeiro levo eles pra área alta."]])
		return
	Transicao.ir_para(String(CASAS[id]), "entrada", "up")


func _img_nivel(nome: String) -> Image:
	if not niveis_mapa.has(nome):
		var tex := load("res://fase4/nivel_%s.png" % nome) as Texture2D
		niveis_mapa[nome] = tex.get_image() if tex else null
	return niveis_mapa[nome]


func _porta_alagada(id: String, nivel_agua: float) -> bool:
	var info: Array = PORTAS[id]
	var im := _img_nivel(String(info[0]))
	if im == null:
		return false
	var pos: Vector2 = info[1] + Vector2(0, -10)
	var r := im.get_pixel(clampi(int(pos.x), 0, im.get_width() - 1), clampi(int(pos.y), 0, im.get_height() - 1)).r
	if r > 0.99:
		return false
	return nivel_agua - r * 255.0 / 250.0 > RASO * 0.5


func _sobrando(id: String) -> int:
	var n := 0
	for i in int(PORTAS[id][2]):
		if not "%s:%d" % [id, i] in p["casas"]:
			n += 1
	return n


## quantas memórias ainda dá pra pegar com a água nessa altura
func _memorias_possiveis(nivel_agua: float) -> int:
	var n := 0
	for id in PORTAS:
		if not _porta_alagada(id, nivel_agua):
			n += _sobrando(id)
	return n


func _avisar_casas() -> void:
	var e := int(p["etapa"])
	var faltam := META_MEMORIAS - int(p["casas"].size())
	if faltam <= 0 or e >= DIAS.size() - 1:
		return
	var vao := PackedStringArray()
	for id in PORTAS:
		if _sobrando(id) > 0 and not _porta_alagada(id, NIVEIS[e]) and _porta_alagada(id, NIVEIS[e + 1]):
			vao.append(String(PORTAS[id][3]))
	if not vao.is_empty():
		Objetivos.aviso("No Dia %d a água vai entrar em: %s" % [DIAS[e + 1], ", ".join(vao)], "Ainda faltam %d memórias" % faltam)
	if _memorias_possiveis(NIVEIS[e + 1]) < faltam:
		Objetivos.aviso("Atenção: se não achar memórias agora, não vai dar mais tempo!", "Corra pras casas que ainda estão secas")


# ---------- Marta e objetivos ----------

func _falar_marta() -> void:
	if p["intro"]:
		var fala := "Vá logo! A água não espera."
		if p["animais"].size() < TOTAL_ANIMAIS:
			fala += " Ainda faltam bichos: " + _bichos_faltando() + ". Cada um vai pra bandeira de área alta do seu mapa."
		await Dialogo.falar([["Engenheira Marta", fala]])
		return
	await _introducao(true)


func _introducao(com_marta: bool) -> void:
	var quem := "Engenheira Marta" if com_marta else "Rádio"
	await Dialogo.falar([
		[quem, "13 de outubro de 1982. As comportas da barragem foram fechadas às 5h45 da manhã."],
		[quem, "A partir de agora, o rio não passa mais. A água vai subir todos os dias."],
		[quem, "A vila já está vazia, mas ficaram animais e lembranças para trás. Faça a última vistoria."],
		[quem, "Leve os bichos até as bandeiras das áreas altas: chegue perto e aperte Z pra ele seguir você. No máximo 2 de cada vez."],
		[quem, "As famílias deixaram lembranças dentro das casas. Ache as %d que estão na casa do ferreiro e no sobrado, na vila, e no celeiro, no sítio (Z na porta)." % META_MEMORIAS],
		[quem, "Cuidado: na água rasa você fica lento, e a água funda é perigosa."],
		[quem, "Quando todos os bichos estiverem a salvo e você tiver achado as memórias, vá até o resgate no porto. Não demore: em 14 dias tudo isso vira lago."],
	])
	p["intro"] = true
	_salvar_checkpoint()
	_atualizar_objetivos()
	_atualizar_hud()


func _atualizar_objetivos() -> void:
	if p["fim"]:
		Objetivos.limpar()
		return
	Objetivos.definir("Fase 4 - A água sobe (outubro de 1982)")
	if not p["intro"]:
		Objetivos.adicionar("marta", "Ouvir a Engenheira Marta, na vila")
		return
	var n: int = p["animais"].size()
	Objetivos.adicionar("animais", "Guiar animais para as áreas altas (%d/%d)" % [n, TOTAL_ANIMAIS])
	if n >= TOTAL_ANIMAIS:
		Objetivos.concluir("animais")
	var c: int = p["casas"].size()
	Objetivos.adicionar("casas", "Procurar memórias dentro das casas (%d/%d)" % [mini(c, META_MEMORIAS), META_MEMORIAS])
	if c >= META_MEMORIAS:
		Objetivos.concluir("casas")
	Objetivos.adicionar("resgate", "Depois de tudo, chegar ao resgate no porto, antes do Dia 14")


func _bichos_faltando() -> String:
	var f := PackedStringArray()
	for id in BICHOS:
		if not id in p["animais"]:
			f.append(String(BICHOS[id]))
	return ", ".join(f)


func _checar_resgate(_delta: float) -> void:
	if resgate == null or not Dialogo.livre() or Transicao.trocando:
		return
	var bichos := TOTAL_ANIMAIS - int(p["animais"].size())
	var memorias := META_MEMORIAS - int(p["casas"].size())
	if seguindo.is_empty() and bichos <= 0 and memorias <= 0:
		_encerramento()
		return
	var perto := player.global_position.distance_to(resgate.global_position) <= 24.0
	if not perto:
		perto_resgate = false
		return
	if perto_resgate:
		return
	perto_resgate = true
	var falta := ""
	if not seguindo.is_empty():
		falta = "Leve o bicho que está te seguindo pra área alta primeiro."
	elif bichos > 0:
		falta = "Ainda falta%s: %s." % ["m" if bichos > 1 else "", _bichos_faltando()]
	else:
		falta = "Ainda falta%s %d memória%s pra achar nas casas." % ["m" if memorias > 1 else "", memorias, "s" if memorias > 1 else ""]
	Dialogo.falar([["Agente", "O barco ainda não pode vir. " + falta]])


# ---------- HUD ----------

func _rotulo(tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	return l


func _montar_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 44
	add_child(hud)
	var painel := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0.45)
	s.set_content_margin_all(10)
	s.set_corner_radius_all(4)
	painel.add_theme_stylebox_override("panel", s)
	painel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	painel.offset_left = -232
	painel.offset_right = -12
	painel.offset_top = 64
	painel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hud.add_child(painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	painel.add_child(v)
	hud_dia = _rotulo(24, Color8(250, 220, 120))
	v.add_child(hud_dia)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	v.add_child(linha)
	var la := _rotulo(16, Color.WHITE)
	la.text = "Água"
	linha.add_child(la)
	var fundo := ColorRect.new()
	fundo.color = Color(0.15, 0.12, 0.1, 0.9)
	fundo.custom_minimum_size = Vector2(150, 14)
	fundo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(fundo)
	hud_barra = ColorRect.new()
	hud_barra.color = Color8(90, 150, 210)
	hud_barra.size = Vector2(0, 14)
	fundo.add_child(hud_barra)

	hud_tempo = _rotulo(16, Color.WHITE)
	v.add_child(hud_tempo)

	var cor := HBoxContainer.new()
	cor.add_theme_constant_override("separation", 4)
	v.add_child(cor)
	var atlas := AtlasTexture.new()
	atlas.atlas = EMOJIS
	atlas.region = Rect2(64, 80, 16, 16)
	for i in 3:
		var t := TextureRect.new()
		t.texture = atlas
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.custom_minimum_size = Vector2(28, 28)
		cor.add_child(t)
		hud_coracoes.append(t)


func _atualizar_hud() -> void:
	if hud == null:
		return
	hud.visible = p["intro"] and not p["fim"]
	var e := int(p["etapa"])
	hud_dia.text = "Dia %d de 14" % DIAS[e]
	hud_barra.size.x = 150.0 * altura
	var resta := maxi(0, int(ceil(DURACAO - float(p["tempo"]))))
	var tempo := "%d:%02d" % [floori(resta / 60.0), resta % 60]
	if e >= DIAS.size() - 1:
		hud_tempo.text = "Último prazo: " + tempo
		hud_tempo.add_theme_color_override("font_color", Color8(255, 140, 120))
	else:
		hud_tempo.text = "A água sobe em " + tempo
		hud_tempo.add_theme_color_override("font_color", Color.WHITE)
	for i in hud_coracoes.size():
		var t: TextureRect = hud_coracoes[i]
		t.modulate = Color.WHITE if i < int(p["coracoes"]) else Color(0.2, 0.2, 0.2, 0.6)


# ---------- falha ----------

func _falhar(motivo: String, dica := "Os caminhos baixos somem primeiro. Planeje a rota pelo alto!") -> void:
	Audio.sfx("falha", -2.0)
	if ocupado:
		return
	ocupado = true
	get_tree().paused = true
	var tela := CanvasLayer.new()
	tela.layer = 70
	tela.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(tela)
	var preto := ColorRect.new()
	preto.color = Color(0, 0, 0, 0.82)
	preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.add_child(preto)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 22)
	preto.add_child(v)
	var t := _rotulo(32, Color.WHITE)
	t.text = motivo
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var d := _rotulo(24, Color8(250, 220, 120))
	d.text = "Dica: " + dica
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(d)
	var cp: Dictionary = p["checkpoint"]
	var e := int(cp.get("etapa", 0))
	var b := Button.new()
	b.text = "Tentar de novo a partir do Dia %d  (Z)" % DIAS[e]
	b.add_theme_font_size_override("font_size", 22)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	b.grab_focus()
	var apertou := [false]
	b.pressed.connect(func() -> void: apertou[0] = true)
	await get_tree().create_timer(0.6, true).timeout
	while not apertou[0]:
		await get_tree().process_frame
		if Input.is_action_just_pressed("entrar"):
			apertou[0] = true

	p["etapa"] = e
	p["tempo"] = 0.0
	p["coracoes"] = 3
	p["animais"] = (cp.get("animais", []) as Array).duplicate()
	var volta: String = cp.get("mapa", mapa)
	p["voltar_mapa"] = volta
	p["voltar_pos"] = cp.get("pos", player.global_position)
	player.set("velocidade_andar", vel_andar)
	player.set("velocidade_correr", vel_correr)
	Transicao.ir_para("res://%s.tscn" % volta, "", "down")


# ---------- fim da fase ----------

func _encerramento() -> void:
	p["fim"] = true
	ocupado = true
	player.set("velocidade_andar", vel_andar)
	player.set("velocidade_correr", vel_correr)
	for a in seguindo:
		_animar(a, Vector2.ZERO, "idle")
	seguindo.clear()
	_atualizar_hud()
	Objetivos.limpar()

	var rota := _rota_barco(player.global_position)
	var destino: Vector2 = rota[0]
	var barco := Node2D.new()
	barco.position = rota[1]
	add_child(barco)
	var canoa := Sprite2D.new()
	canoa.texture = CANOA
	canoa.hframes = 4
	canoa.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canoa.rotation = PI * 1.5
	canoa.position = Vector2(0, -6)
	barco.add_child(canoa)
	var ernesto := ERNESTO.instantiate() as CharacterBody2D
	var mat := ShaderMaterial.new()
	mat.shader = CINTURA
	barco.add_child(ernesto)
	var spr := ernesto.get_node_or_null("AnimatedSprite2D") as CanvasItem
	if spr:
		spr.material = mat
	ernesto.call("virar", "side", true)
	ernesto.collision_layer = 0
	ernesto.collision_mask = 0
	var tw := create_tween()
	if rota[1] == destino:
		barco.modulate.a = 0.0
		tw.tween_property(barco, "modulate:a", 1.0, 1.2)
	else:
		tw.tween_property(barco, "position", destino, 3.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	await tw.finished

	await Dialogo.falar([
		["Ernesto", "Agente! Sobe no barco!"],
		["Ernesto", "Tem bicho ilhado em todo canto. Precisamos de você."],
	])

	var n: int = p["animais"].size()
	var restante := (DIAS.size() - 1 - int(p["etapa"])) * DURACAO + (DURACAO - float(p["tempo"]))
	var mc: int = p["casas"].size()
	var pontos := n * 30 + mc * 25 + int(restante) * 5
	Historia.registrar(4, 1 + int(restante >= DURACAO) + int(restante >= DURACAO * 2.0), pontos)

	var tela := CanvasLayer.new()
	tela.layer = 70
	tela.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(tela)
	var preto := ColorRect.new()
	preto.color = Color.BLACK
	preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	preto.modulate.a = 0.0
	tela.add_child(preto)
	var t := Label.new()
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.offset_left = 160
	t.offset_right = -160
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.add_theme_font_size_override("font_size", 30)
	t.modulate.a = 0.0
	preto.add_child(t)
	get_tree().paused = true

	tw = tela.create_tween()
	tw.tween_property(preto, "modulate:a", 1.0, 1.0)
	await tw.finished
	var frases := [
		"Em poucos dias, o rio virou lago.",
		"Casas, roças, matas e as Sete Quedas ficaram debaixo d'água.",
		"Animais salvos: %d de %d\nMemórias encontradas nas casas: %d\nPontos: %d\nInsígnia: Testemunha das Águas" % [n, TOTAL_ANIMAIS, mc, pontos],
		"Fase 4 concluída",
	]
	for frase in frases:
		t.text = frase
		Audio.frase_final(frase)
		tw = tela.create_tween()
		tw.tween_property(t, "modulate:a", 1.0, 0.8)
		tw.tween_interval(3.2)
		tw.tween_property(t, "modulate:a", 0.0, 0.6)
		await tw.finished

	ir_para_fase_5()


func ir_para_fase_5() -> void:
	Historia.fase = 5
	Historia.salvar()
	Transicao.ir_para(PROXIMA_CENA, "", "down")
