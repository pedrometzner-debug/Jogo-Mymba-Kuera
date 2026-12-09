extends Node2D

## Moradores e crianças de enfeite. Cada mapa tem sua lista em LISTAS (chave = nome do arquivo da cena).
## Entrada: [sprite, posição dos pés, direção, quem fala, fala]

const Interagivel := preload("res://sistema/interagivel.gd")
const PREMADE := "res://assets/Character/Character/Pre-made/%s/Idle.png"
const CHEF := "res://assets/Character/NPC'S/Chef/Premade/Gaston/Chef Sprites Idle.png"
const FERREIRO := "res://assets/Character/NPC'S/Blacksmith/Premade/Alaric/Blacksmith Idle.png"
const CORDA := "res://assets/Character/NPC'S/Child/Premade/Jump rope.png"
const BOLA := "res://assets/Character/NPC'S/Child/Premade/play soccer.png"

const LISTAS := {
	"sh_antescidade_2": [
		["chef", Vector2(96, 236), "left", "Pipoqueiro", "Pipoca quentinha! No domingo a praça enche de gente."],
		["ferreiro", Vector2(176, 238), "right", "Ferreiro", "Ferradura, enxada, portão... se é de ferro, eu conserto."],
		["Josh", Vector2(366, 254), "right", "Morador", "Dizem que vão fazer uma usina enorme no rio Paraná. Será que muda alguma coisa aqui?"],
		["Lyria", Vector2(420, 294), "up", "Moradora", "Venho neste chafariz desde pequena. Aqui todo mundo se conhece."],
		["Tori", Vector2(488, 224), "left", "Moradora", "O sorvete de milho verde daqui é o melhor da região!"],
		["Manu", Vector2(160, 358), "right", "Moradora", "Meus filhos adoram o balanço. Daqui a pouco é hora do almoço."],
		["corda", Vector2(520, 254), "", "Crianças", "Um, dois, três... quer pular corda com a gente?"],
		["bola", Vector2(600, 290), "", "Crianças", "Passa a bola! Passa a bola!"],
	],
	"sh_antescidade": [
		["Josh", Vector2(384, 124), "left", "Morador", "O ônibus pra Foz passa duas vezes por dia. Vou visitar minha irmã."],
		["Tori", Vector2(488, 270), "up", "Moradora", "Essa caixa d'água abastece a vila inteira."],
	],
	"sh_antescidade_3": [
		["Lyria", Vector2(110, 100), "left", "Moradora", "Domingo, depois da missa, todo mundo se encontra aqui no chafariz."],
		["Manu", Vector2(576, 334), "left", "Moradora", "Minha filha estuda nessa escola. A professora é muito querida."],
	],
	"sh_cidade_cemiterio": [
		["Josh", Vector2(176, 130), "up", "Morador", "Vim comprar uma enxada nova pra roça."],
		["Lyria", Vector2(472, 130), "up", "Moradora", "Todo mês eu venho visitar o túmulo dos meus avós."],
	],
}


func _ready() -> void:
	y_sort_enabled = true
	var cena := owner.scene_file_path.get_file().get_basename() if owner else ""
	for f in LISTAS.get(cena, []):
		_criar(f)


func _criar(f: Array) -> void:
	var no := StaticBody2D.new()
	no.position = f[1]
	add_child(no)
	var spr := AnimatedSprite2D.new()
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = Vector2(0, -14)
	spr.sprite_frames = _quadros(String(f[0]), String(f[2]))
	spr.flip_h = f[2] == "left" and not f[0] in ["chef", "ferreiro", "corda", "bola"]
	no.add_child(spr)
	spr.play("a")
	spr.frame = randi() % spr.sprite_frames.get_frame_count("a")
	var largura := 10.0
	if f[0] == "corda":
		largura = 64.0
	elif f[0] == "bola":
		largura = 44.0
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(largura, 6)
	forma.shape = r
	forma.position = Vector2(0, -2)
	no.add_child(forma)
	var quem := String(f[3])
	var fala := String(f[4])
	Interagivel.criar(no, 16.0 + largura * 0.5, 34.0).usado.connect(func() -> void: Dialogo.falar([[quem, fala]]))


func _quadros(tipo: String, dir: String) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.add_animation("a")
	sf.set_animation_speed("a", 6.0)
	var tex: Texture2D
	var regioes: Array[Rect2] = []
	match tipo:
		"corda", "bola":
			tex = load(CORDA if tipo == "corda" else BOLA)
			var w := 80 if tipo == "corda" else 64
			for k in tex.get_width() / w:
				regioes.append(Rect2(k * w, 0, w, 32))
		"chef", "ferreiro":
			tex = load(CHEF if tipo == "chef" else FERREIRO)
			var ini: int = {"down": 0, "up": 4, "right": 8, "left": 12}.get(dir, 0)
			for k in 4:
				regioes.append(Rect2((ini + k) * 32, 0, 32, 32))
		_:
			tex = load(PREMADE % tipo)
			var linha: int = {"down": 0, "up": 1}.get(dir, 2)
			for k in 4:
				regioes.append(Rect2(k * 32, linha * 32, 32, 32))
	for reg in regioes:
		var a := AtlasTexture.new()
		a.atlas = tex
		a.region = reg
		sf.add_frame("a", a)
	return sf
