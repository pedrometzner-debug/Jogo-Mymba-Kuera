extends CharacterBody2D


@export var velocidade_andar := 60.0
@export var velocidade_correr := 100.0
## Tamanho do mapa em pixels (41 x 24 tiles de 16px).
@export var tamanho_mapa := Vector2(656, 384)
@export var usar_camera := true
@export var alcance_rede := 24.0
@export var largura_rede := 20.0
@export var alcance_laco := 72.0
@export var velocidade_barco := 75.0
@export var aceleracao_barco := 120.0
@export var atrito_barco := 60.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D
@onready var forma_rede: CollisionShape2D = $AlcanceRede/Forma
@onready var colisao: CollisionShape2D = $CollisionShape2D

var direcao_olhando := "down"
var usando_rede := false
var rede_ja_pegou := false
var usando_laco := false
var laco_lancado := false
var laco = null

# canoa: a terra do mapa de barco fica na camada 2
const CENTRO_CANOA := Vector2(0, -6)
var no_barco := false
var canoa_do_mapa = null
var canoa_spr: Sprite2D = null
var forma_andando: Shape2D
var pos_forma_andando: Vector2
var t_remo := 0.0
var t_passo := 0.0
var piso_madeira := false


func _ready() -> void:
	add_to_group("player")
	_criar_controles()
	if usar_camera:
		camera.make_current()
		# mapas maiores (ex.: lago) abrem o limite da câmera
		camera.limit_right = maxi(camera.limit_right, int(tamanho_mapa.x))
		camera.limit_bottom = maxi(camera.limit_bottom, int(tamanho_mapa.y))
	else:
		camera.enabled = false
	var cena := get_tree().current_scene
	piso_madeira = cena != null and ("interior" in cena.scene_file_path or "/casas/" in cena.scene_file_path)
	_aplicar_agente()
	anim.frame_changed.connect(_on_frame_mudou)
	anim.animation_finished.connect(_on_animacao_terminou)


## Agente Ara: troca as folhas do Alex pelas da Manu (mesmo formato, mesmas animações).
func _aplicar_agente() -> void:
	var pasta := "res://player/skins/%s/" % ("ara" if Historia.agente == "ara" else "sol")
	var velho := anim.sprite_frames
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	var folhas := {}
	for a in velho.get_animation_names():
		sf.add_animation(a)
		sf.set_animation_speed(a, velho.get_animation_speed(a))
		sf.set_animation_loop(a, velho.get_animation_loop(a))
		for i in velho.get_frame_count(a):
			var tex := velho.get_frame_texture(a, i)
			var t := tex as AtlasTexture
			if t != null and t.atlas != null:
				var caminho := pasta + t.atlas.resource_path.get_file()
				if not folhas.has(caminho):
					folhas[caminho] = load(caminho) if ResourceLoader.exists(caminho) else t.atlas
				var novo := AtlasTexture.new()
				novo.atlas = folhas[caminho]
				novo.region = t.region
				tex = novo
			sf.add_frame(a, tex, velho.get_frame_duration(a, i))
	var atual := anim.animation
	anim.sprite_frames = sf
	if sf.has_animation(atual):
		anim.play(atual)


func _physics_process(delta: float) -> void:
	if usando_rede or usando_laco:
		velocity = Vector2.ZERO
		return

	if Input.is_action_just_pressed("rede"):
		_usar_rede()
		return

	if Input.is_action_just_pressed("laco"):
		_usar_laco()
		return

	if Input.is_action_just_pressed("entrar"):
		if no_barco:
			_tentar_desembarcar()
		else:
			_tentar_embarcar()

	var dir := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")

	if no_barco:
		_remar(dir, delta)
		return
	var correndo := Input.is_action_pressed("correr")

	velocity = dir * (velocidade_correr if correndo else velocidade_andar)
	move_and_slide()

	# segura o player dentro do mapa
	position = position.clamp(Vector2(6, 12), tamanho_mapa - Vector2(6, 2))

	_atualizar_animacao(dir, correndo)
	if dir != Vector2.ZERO and get_real_velocity().length() > 5.0:
		t_passo -= delta
		if t_passo <= 0.0:
			t_passo = 0.24 if correndo else 0.34
			Audio.passo(piso_madeira)
	else:
		t_passo = 0.0


func _atualizar_animacao(dir: Vector2, correndo: bool) -> void:
	if dir != Vector2.ZERO:
		if absf(dir.x) > absf(dir.y):
			direcao_olhando = "side"
			anim.flip_h = dir.x < 0  # o sprite de lado olha pra direita
		else:
			direcao_olhando = "down" if dir.y > 0 else "up"

	var estado := "idle"
	if dir != Vector2.ZERO:
		estado = "run" if correndo else "walk"

	var nome := estado + "_" + direcao_olhando
	if anim.animation != nome:
		anim.play(nome)


func _remar(dir: Vector2, delta: float) -> void:
	if dir != Vector2.ZERO:
		velocity = velocity.move_toward(dir * velocidade_barco, aceleracao_barco * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, atrito_barco * delta)
	move_and_slide()
	position = position.clamp(Vector2(12, 20), tamanho_mapa - Vector2(12, 4))

	if velocity.length() > 4.0:
		# 8 direções: girar de 45 em 45 graus não borra tanto o pixel
		var ang := snappedf(velocity.angle(), PI / 4.0)
		canoa_spr.rotation = ang + PI / 2.0
		var v := Vector2.from_angle(ang)
		if absf(v.x) > 0.5:
			direcao_olhando = "side"
			anim.flip_h = v.x < 0
		else:
			direcao_olhando = "down" if v.y > 0 else "up"
		t_remo += delta * (2.0 + velocity.length() / 20.0)
		canoa_spr.frame = int(t_remo) % canoa_spr.hframes
	var nome := "idle_" + direcao_olhando
	if anim.animation != nome:
		anim.play(nome)


func _tentar_embarcar() -> void:
	for c in get_tree().get_nodes_in_group("canoa"):
		if c.visible and global_position.distance_to(c.global_position) < 44.0:
			_embarcar(c)
			return


func _embarcar(c) -> void:
	no_barco = true
	canoa_do_mapa = c
	c.visible = false
	velocity = Vector2.ZERO
	global_position = c.global_position - CENTRO_CANOA

	canoa_spr = Sprite2D.new()
	canoa_spr.texture = c.texture
	canoa_spr.hframes = c.hframes
	canoa_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canoa_spr.position = CENTRO_CANOA
	canoa_spr.rotation = c.rotation
	add_child(canoa_spr)
	move_child(canoa_spr, 0)

	var mat := ShaderMaterial.new()
	mat.shader = preload("res://sistema/cintura.gdshader")
	anim.material = mat

	forma_andando = colisao.shape
	pos_forma_andando = colisao.position
	var circulo := CircleShape2D.new()
	circulo.radius = 10.0
	colisao.shape = circulo
	colisao.position = CENTRO_CANOA
	collision_mask = 2


func _tentar_desembarcar() -> void:
	for m in get_tree().get_nodes_in_group("cais"):
		if global_position.distance_to(m.global_position) < 48.0:
			_desembarcar(m.global_position)
			return


func _desembarcar(destino: Vector2) -> void:
	no_barco = false
	velocity = Vector2.ZERO
	canoa_do_mapa.global_position = global_position + CENTRO_CANOA
	canoa_do_mapa.rotation = canoa_spr.rotation
	canoa_do_mapa.visible = true
	canoa_do_mapa = null
	canoa_spr.queue_free()
	canoa_spr = null
	anim.material = null
	colisao.shape = forma_andando
	colisao.position = pos_forma_andando
	collision_mask = 1
	global_position = destino
	anim.play("idle_" + direcao_olhando)


func _usar_rede() -> void:
	usando_rede = true
	rede_ja_pegou = false
	Audio.sfx("rede", -4.0, 0.1)
	velocity = Vector2.ZERO
	var forma := forma_rede.shape as RectangleShape2D
	var centro := Vector2(0, -6)
	match direcao_olhando:
		"down":
			forma.size = Vector2(largura_rede, alcance_rede)
			forma_rede.position = centro + Vector2(0, alcance_rede / 2.0)
		"up":
			forma.size = Vector2(largura_rede, alcance_rede)
			forma_rede.position = centro - Vector2(0, alcance_rede / 2.0)
		"side":
			forma.size = Vector2(alcance_rede, largura_rede)
			var lado := -1.0 if anim.flip_h else 1.0
			forma_rede.position = centro + Vector2(lado * alcance_rede / 2.0, 0)
	anim.play("rede_" + direcao_olhando)


func _usar_laco() -> void:
	usando_laco = true
	laco_lancado = false
	velocity = Vector2.ZERO
	anim.play("lancar_" + direcao_olhando)


func _soltar_laco() -> void:
	laco_lancado = true
	Audio.sfx("laco", -4.0, 0.1)
	laco = preload("res://sistema/laco.gd").new()
	laco.dono = self
	laco.alcance = alcance_laco
	match direcao_olhando:
		"down": laco.direcao = Vector2.DOWN
		"up": laco.direcao = Vector2.UP
		"side": laco.direcao = Vector2.LEFT if anim.flip_h else Vector2.RIGHT
	laco.terminou.connect(_on_laco_terminou)
	add_child(laco)


func _on_laco_terminou() -> void:
	usando_laco = false
	laco = null
	anim.play("idle_" + direcao_olhando)


# o bicho só é pego quando a rede desce (quadro 3 de 0-5)
func _on_frame_mudou() -> void:
	if usando_laco and not laco_lancado and anim.frame >= 3:
		_soltar_laco()
		return
	if not usando_rede or rede_ja_pegou or anim.frame < 3:
		return
	for corpo in $AlcanceRede.get_overlapping_bodies():
		if corpo.is_in_group("resgatavel"):
			rede_ja_pegou = true
			if corpo.has_method("tentar") and not corpo.tentar("rede"):
				return
			corpo.resgatar()
			return


func _on_animacao_terminou() -> void:
	if usando_laco and not laco_lancado:
		_soltar_laco()
	if usando_rede:
		usando_rede = false
		anim.play("idle_" + direcao_olhando)


func teleportar(pos: Vector2, olhar := "down") -> void:
	global_position = pos
	velocity = Vector2.ZERO
	usando_rede = false
	usando_laco = false
	if is_instance_valid(laco):
		laco.queue_free()
	laco = null
	# "left"/"right" viram "side" com o flip certo
	anim.flip_h = olhar == "left"
	if olhar == "left" or olhar == "right":
		olhar = "side"
	direcao_olhando = olhar
	anim.play("idle_" + olhar)
	if usar_camera:
		camera.reset_smoothing()


## Cria as ações de controle se ainda não existirem no Input Map do projeto.

func _criar_controles() -> void:
	var controles := {
		"mover_cima": [KEY_W, KEY_UP],
		"mover_baixo": [KEY_S, KEY_DOWN],
		"mover_esquerda": [KEY_A, KEY_LEFT],
		"mover_direita": [KEY_D, KEY_RIGHT],
		"correr": [KEY_SHIFT],
		"entrar": [KEY_Z],
		"rede": [KEY_E],
		"laco": [KEY_C],
	}
	for acao in controles:
		if InputMap.has_action(acao):
			continue
		InputMap.add_action(acao)
		for tecla in controles[acao]:
			var evento := InputEventKey.new()
			evento.physical_keycode = tecla
			InputMap.action_add_event(acao, evento)
