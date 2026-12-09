extends Node2D

## Interior de uma casa na Fase 4: tem uma ou mais memórias pra achar (filhos Memoria0, Memoria1...) e o tempo continua correndo.
## Se a água subir enquanto o jogador está dentro, ele é levado pra fora.

const Interagivel := preload("res://sistema/interagivel.gd")
const DURACAO := 90.0
const DIAS: Array[int] = [1, 4, 7, 10, 14]
const NIVEIS: Array[float] = [0.15, 0.35, 0.55, 0.78, 1.0]

@export var casa := ""
@export_file("*.tscn") var mapa := ""
@export var porta := ""
@export var porta_pos := Vector2.ZERO
@export_file("*.png") var nivel_img := ""
## uma entrada [nome, texto] pra cada filho Memoria0, Memoria1...
@export var itens: Array = []
@export var meta := 5

var p: Dictionary
var saindo := false
var hud_tempo: Label


func _ready() -> void:
	Historia.aplicar_teste()
	if Historia.fase != 4:
		queue_free()
		return
	p = Historia.progresso("fase4")
	if not p.has("casas"):
		p["casas"] = []
	for i in itens.size():
		var item := get_node_or_null("Memoria%d" % i) as Node2D
		if item == null:
			continue
		if _id(i) in p["casas"]:
			item.queue_free()
		else:
			Interagivel.criar(item, 14.0, 22.0).usado.connect(_pegar.bind(item, i))
	_agua()
	_montar_hud()


func _agua() -> void:
	if nivel_img == "" or not p.has("etapa"):
		return
	var tex := load(nivel_img) as Texture2D
	if tex == null:
		return
	var img := tex.get_image()
	var r := img.get_pixel(clampi(int(porta_pos.x), 0, img.get_width() - 1), clampi(int(porta_pos.y), 0, img.get_height() - 1)).r
	var nivel := 2.0 if r > 0.99 else r * 255.0 / 250.0
	var prof := NIVEIS[int(p["etapa"])] - (nivel - 0.04)
	if prof <= 0.0:
		return
	var poca := ColorRect.new()
	poca.color = Color(0.25, 0.45, 0.6, clampf(0.2 + prof * 3.0, 0.2, 0.45))
	poca.position = Vector2(16, 120 + maxf(0.0, 50.0 - prof * 600.0))
	poca.size = Vector2(192, 64)
	poca.z_index = 1
	add_child(poca)
	Objetivos.aviso("A água está entrando na casa!", "Ache o que procura e saia logo")


func _montar_hud() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 44
	add_child(hud)
	hud_tempo = Label.new()
	hud_tempo.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hud_tempo.offset_left = -300
	hud_tempo.offset_right = -16
	hud_tempo.offset_top = 64
	hud_tempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_tempo.add_theme_font_size_override("font_size", 20)
	hud_tempo.add_theme_color_override("font_outline_color", Color.BLACK)
	hud_tempo.add_theme_constant_override("outline_size", 4)
	hud.add_child(hud_tempo)


func _process(delta: float) -> void:
	if p.is_empty() or saindo or not p.get("intro", false) or p.get("fim", false):
		if hud_tempo:
			hud_tempo.text = ""
		return
	p["tempo"] = float(p.get("tempo", 0.0)) + delta
	var resta := maxi(0, int(ceil(DURACAO - float(p["tempo"]))))
	hud_tempo.text = "Dia %d - a água sobe em %d:%02d" % [DIAS[int(p["etapa"])], floori(resta / 60.0), resta % 60]
	if float(p["tempo"]) >= DURACAO:
		saindo = true
		Objetivos.aviso("A água está subindo!", "Saia da casa!")
		Transicao.ir_para(mapa, porta, "down")


func _id(i: int) -> String:
	return "%s:%d" % [casa, i]


func _pegar(item: Node2D, i: int) -> void:
	if _id(i) in p["casas"]:
		return
	var nome := String(itens[i][0])
	p["casas"].append(_id(i))
	Historia.guardar_memoria(nome)
	Audio.sfx("memoria", -2.0)
	item.queue_free()
	await Dialogo.falar([nome.to_upper(), String(itens[i][1])])
	var n: int = p["casas"].size()
	if n == meta:
		Objetivos.aviso("Memória: " + nome, "Você já achou %d memórias! Agora corra pro resgate." % n)
	else:
		Objetivos.aviso("Memória: " + nome, "Guardada no caderno (%d/%d)" % [mini(n, meta), meta])
