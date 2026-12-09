extends Node2D

## Fase 0: tutorial no Refúgio Biológico (2026). Vai no sh_refugio (com o filho Ernesto)
## e na casa de apoio (sem filhos: usa o nó "Diario" do mapa).
## Cada tecla é ensinada na hora em que o jogador precisa dela. Não tem como falhar.

const Interagivel := preload("res://sistema/interagivel.gd")
const EMOJIS: Texture2D = preload("res://assets/UI/speech bubble, emojis, reaction.png")
const PROXIMA_CENA := "res://sh_antescidade.tscn"
const COCHO := Vector2(530, 222)
const PERTO_CAPIVARA := Vector2(530, 252)

enum { INTRO, FRUTAS, CAPIVARA, MIRANTE, DIARIO, ABRIR, FIM }

const SEPIA := """
shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, filter_nearest;
uniform float forca = 0.0;
void fragment() {
	vec3 c = texture(tela, SCREEN_UV).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 s = vec3(g * 1.07 + 0.08, g * 0.86 + 0.04, g * 0.62);
	COLOR = vec4(mix(c, s, forca), 1.0);
}
"""

var p: Dictionary
var player: CharacterBody2D
var ernesto: Node2D
var capivara: Node2D
var setas: Node2D
var mirante: Node2D
var i_frutas
var i_cocho
var i_diario
var ocupado := false
var caderno_aberto := false


func _ready() -> void:
	Historia.aplicar_teste()
	if Historia.fase != 0:
		queue_free()
		return
	p = Historia.progresso("fase0")
	if p.is_empty():
		p.merge({"passo": INTRO, "placa": false})
	player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	var raiz := owner as Node
	_liberar_caderno(int(p["passo"]) >= ABRIR)

	ernesto = get_node_or_null("Ernesto") as Node2D
	if ernesto:
		Interagivel.criar(ernesto, 22.0, 36.0).usado.connect(_falar_ernesto)
	var placa := raiz.get_node_or_null("Coisas/Obj0") as Node2D
	if placa:
		Interagivel.criar(placa, 20.0, 34.0).usado.connect(_ler_placa)
	var frutas := raiz.get_node_or_null("Coisas/Obj1") as Node2D
	if frutas:
		i_frutas = Interagivel.criar(frutas, 20.0, 24.0)
		i_frutas.usado.connect(_pegar_frutas)
	capivara = raiz.get_node_or_null("Coisas/Capivara") as Node2D
	if capivara:
		var c := Node2D.new()
		c.position = COCHO
		add_child(c)
		i_cocho = Interagivel.criar(c, 18.0, 20.0)
		i_cocho.usado.connect(_alimentar)
		if int(p["passo"]) > CAPIVARA:
			capivara.position = PERTO_CAPIVARA
	setas = raiz.get_node_or_null("Setas") as Node2D
	mirante = raiz.get_node_or_null("Mirante_ponto") as Node2D
	var diario := raiz.get_node_or_null("Diario") as Node2D
	if diario:
		diario.visible = int(p["passo"]) <= DIARIO
		i_diario = Interagivel.criar(diario, 20.0, 34.0)
		i_diario.usado.connect(_pegar_diario.bind(diario))
	get_tree().process_frame.connect(_vigiar_caderno)
	_atualizar()
	if int(p["passo"]) == INTRO and ernesto:
		await get_tree().create_timer(0.8).timeout
		Objetivos.aviso("Use as setas ou W A S D para andar", "Vá até o Ernesto, na entrada")


func _process(_delta: float) -> void:
	if p.is_empty() or ocupado:
		return
	var passo := int(p["passo"])
	if passo == MIRANTE and mirante and player.global_position.distance_to(mirante.global_position) < 40.0:
		_chegou_mirante()
	elif passo == ABRIR and caderno_aberto and not Caderno.aberto:
		_terminou_diario()


## O caderno pausa o jogo, então o _process não vê ele aberto; o process_frame da árvore roda mesmo pausado.
func _vigiar_caderno() -> void:
	if not p.is_empty() and int(p["passo"]) == ABRIR and Caderno.aberto:
		caderno_aberto = true


func _liberar_caderno(sim: bool) -> void:
	Caderno.liberado = sim
	if not Caderno.aberto:
		Caderno.icone.visible = sim


# ---------- passos ----------

func _falar_ernesto() -> void:
	if ocupado:
		return
	var passo := int(p["passo"])
	if passo == INTRO:
		ocupado = true
		await Dialogo.falar([
			["Ernesto", "Bem-vindo ao Refúgio Biológico de Santa Helena, Agente! Eu sou o Ernesto, biólogo daqui."],
			["Ernesto", "Sabia que esse lago tem só pouco mais de 40 anos? Antes dele, tudo isso era outra paisagem."],
			["Ernesto", "Hoje você vai conhecer o refúgio. E já pode me ajudar: a capivara do recinto está com fome."],
			["Ernesto", "Pegue frutas na cesta ao lado do recinto. Chegue perto e aperte Z, igual fez pra falar comigo."],
		])
		p["passo"] = FRUTAS
		ocupado = false
		_atualizar()
		return
	var dicas := {
		FRUTAS: "A cesta de frutas fica ao lado do recinto da capivara. Chegue perto e aperte Z.",
		CAPIVARA: "Leve as frutas até a cerca do recinto e aperte Z pra dar pra ela.",
		MIRANTE: "Siga as setas da trilha até o mirante. Segure Shift pra correr!",
		DIARIO: "Seu Diário de Campo está na mesa da casa de apoio, aqui do lado.",
		ABRIR: "Aperte N pra abrir o diário. Esc fecha.",
		FIM: "Boa viagem, Agente.",
	}
	await Dialogo.falar([["Ernesto", String(dicas.get(passo, ""))]])


func _ler_placa() -> void:
	await Dialogo.falar([
		"REFÚGIO BIOLÓGICO DE SANTA HELENA",
		"Criado pela Itaipu em terras desapropriadas para a formação do lago. O reflorestamento começou em 1981.",
		"Aqui foram soltos muitos animais resgatados quando a água subiu, em 1982. Hoje a mata protege a margem do lago e abriga muitas espécies.",
	])
	if not p["placa"]:
		p["placa"] = true
		_atualizar()


func _pegar_frutas() -> void:
	if int(p["passo"]) != FRUTAS:
		if int(p["passo"]) == INTRO:
			await Dialogo.falar([["Agente", "Uma cesta de frutas. Melhor falar com o Ernesto primeiro."]])
		return
	p["passo"] = CAPIVARA
	Objetivos.aviso("Você pegou frutas!", "Leve até a cerca do recinto e aperte Z")
	_atualizar()


func _alimentar() -> void:
	if ocupado or int(p["passo"]) != CAPIVARA:
		return
	ocupado = true
	var anim := capivara.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if anim:
		anim.play("walk_up")
	var tw := capivara.create_tween()
	tw.tween_property(capivara, "position", PERTO_CAPIVARA, 1.6)
	await tw.finished
	if anim:
		anim.play("idle_up")
	_coracao(capivara)
	await get_tree().create_timer(0.8).timeout
	await Dialogo.falar([
		["Ernesto", "Ela adorou! Capivara come capim, frutas e plantas da beira d'água."],
		["Ernesto", "Agora siga as setas da trilha até o mirante. Quero que você veja o lago lá de cima."],
		["Ernesto", "Dica: segure Shift pra correr."],
	])
	p["passo"] = MIRANTE
	ocupado = false
	Objetivos.aviso("Segure Shift para correr", "Siga as setas até o mirante")
	_atualizar()


func _coracao(alvo: Node2D) -> void:
	var c := Sprite2D.new()
	var a := AtlasTexture.new()
	a.atlas = EMOJIS
	a.region = Rect2(64, 80, 16, 16)
	c.texture = a
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.position = Vector2(0, -24)
	c.z_index = 10
	alvo.add_child(c)
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "position:y", -36.0, 1.2)
	tw.tween_property(c, "modulate:a", 0.0, 1.2).set_delay(0.4)
	tw.chain().tween_callback(c.queue_free)


func _chegou_mirante() -> void:
	ocupado = true
	var tela := CanvasLayer.new()
	tela.layer = 50
	add_child(tela)
	var faixa := ColorRect.new()
	faixa.color = Color(0, 0, 0, 0.45)
	faixa.set_anchors_preset(Control.PRESET_CENTER)
	faixa.anchor_left = 0.0
	faixa.anchor_right = 1.0
	faixa.offset_top = -50
	faixa.offset_bottom = 50
	faixa.modulate.a = 0.0
	tela.add_child(faixa)
	var t := Label.new()
	t.text = "Ali corria o Rio Paraná."
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 40)
	t.add_theme_color_override("font_outline_color", Color.BLACK)
	t.add_theme_constant_override("outline_size", 6)
	faixa.add_child(t)
	var tw := tela.create_tween()
	tw.tween_property(faixa, "modulate:a", 1.0, 1.2)
	tw.tween_interval(2.6)
	tw.tween_property(faixa, "modulate:a", 0.0, 1.0)
	await tw.finished
	tela.queue_free()
	await Dialogo.falar([
		"Antes de 1982, lá embaixo corria o Rio Paraná, com vilas, sítios e matas nas margens.",
		"Do outro lado da água fica o Paraguai.",
		["Agente", "Quero entender como tudo isso aconteceu. Vou pegar meu Diário de Campo na casa de apoio."],
	])
	p["passo"] = DIARIO
	ocupado = false
	_atualizar()


func _pegar_diario(diario: Node2D) -> void:
	if int(p["passo"]) != DIARIO:
		if int(p["passo"]) < DIARIO:
			await Dialogo.falar([["Agente", "Meu Diário de Campo. Depois eu pego, primeiro quero ver o refúgio."]])
		return
	diario.visible = false
	i_diario.ativo = false
	p["passo"] = ABRIR
	_liberar_caderno(true)
	_atualizar()
	await Dialogo.falar([
		["Agente", "Meu Diário de Campo! Aqui eu anoto tudo o que descobrir."],
		"Aperte N para abrir o diário. Para fechar, aperte Esc.",
	])
	Objetivos.aviso("Aperte N para abrir o diário", "Esc fecha")


func _terminou_diario() -> void:
	ocupado = true
	p["passo"] = FIM
	_atualizar()
	await get_tree().create_timer(0.4).timeout
	await Dialogo.falar([
		"Você folheia as páginas antigas do diário...",
		"Uma foto da beira do rio, um mapa, um nome: Santa Helena.",
		"Parece que o tempo começa a voltar.",
	])
	await _saida()
	ocupado = false


# ---------- objetivos ----------

func _atualizar() -> void:
	var passo := int(p["passo"])
	if i_frutas != null:
		i_frutas.ativo = passo <= FRUTAS
	if i_cocho != null:
		i_cocho.ativo = passo == CAPIVARA
	if setas:
		setas.visible = passo >= MIRANTE
		if passo == MIRANTE and not setas.has_meta("piscando"):
			setas.set_meta("piscando", true)
			var tw := setas.create_tween().set_loops()
			tw.tween_property(setas, "modulate:a", 0.45, 0.6)
			tw.tween_property(setas, "modulate:a", 1.0, 0.6)
	if passo >= FIM:
		Objetivos.limpar()
		return
	Objetivos.definir("Fase 0 - Refúgio Biológico")
	var lista := [
		["ernesto", "Falar com o Ernesto, na entrada (Z)"],
		["frutas", "Pegar frutas na cesta ao lado do recinto"],
		["capivara", "Alimentar a capivara no recinto"],
		["mirante", "Seguir as setas da trilha até o mirante"],
		["diario", "Pegar o Diário de Campo na casa de apoio"],
		["abrir", "Abrir o diário com N"],
	]
	for i in lista.size():
		if i > passo:
			break
		Objetivos.adicionar(lista[i][0], lista[i][1])
		if i < passo:
			Objetivos.concluir(lista[i][0])
	Objetivos.adicionar("placa", "Ler a placa da entrada (opcional)")
	if p["placa"]:
		Objetivos.concluir("placa")


# ---------- saída ----------

func _saida() -> void:
	var tela := CanvasLayer.new()
	tela.layer = 70
	tela.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(tela)
	var filtro := ColorRect.new()
	filtro.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = SEPIA
	var mat := ShaderMaterial.new()
	mat.shader = sh
	filtro.material = mat
	filtro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(filtro)
	var t := Label.new()
	t.text = "Santa Helena, fim dos anos 1970"
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 44)
	t.add_theme_color_override("font_color", Color8(255, 240, 210))
	t.add_theme_color_override("font_outline_color", Color8(60, 36, 20))
	t.add_theme_constant_override("outline_size", 8)
	t.modulate.a = 0.0
	tela.add_child(t)
	get_tree().paused = true
	var tw := tela.create_tween()
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("forca", v), 0.0, 1.0, 2.5)
	tw.tween_property(t, "modulate:a", 1.0, 1.2)
	tw.tween_interval(3.0)
	tw.tween_property(t, "modulate:a", 0.0, 1.0)
	await tw.finished
	ir_para_fase_1()


func ir_para_fase_1() -> void:
	Caderno.liberado = true
	Historia.registrar(0, 3)
	Historia.fase = 1
	Historia.salvar()
	Transicao.ir_para(PROXIMA_CENA, "", "down")
