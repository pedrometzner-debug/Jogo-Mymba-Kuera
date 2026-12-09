extends CharacterBody2D

const CORACAO := preload("res://assets/UI/speech bubble, emojis, reaction.png")

@export_enum("down", "up", "side") var olhar := "side"
@export var olhar_esquerda := false
@export var resgatavel := true
@export var nome := ""

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	if nome == "":
		nome = name
	if resgatavel:
		if Resgate.foi_resgatado(_id()):
			queue_free()
			return
		add_to_group("resgatavel")
	virar(olhar, olhar_esquerda)


func virar(direcao: String, esquerda := false) -> void:
	olhar = direcao
	anim.flip_h = esquerda and direcao == "side"
	anim.play("idle_" + direcao)


## Uma fase pode decidir o que acontece quando tentam pegar o bicho (ex.: ferramenta certa).
var ao_tentar: Callable
var ao_resgatar: Callable


func tentar(ferramenta: String) -> bool:
	if ao_tentar.is_valid():
		return bool(ao_tentar.call(self, ferramenta))
	return true


func prender() -> void:
	remove_from_group("resgatavel")
	$CollisionShape2D.set_deferred("disabled", true)


func soltar() -> void:
	add_to_group("resgatavel")
	$CollisionShape2D.set_deferred("disabled", false)


func resgatar() -> void:
	if ao_resgatar.is_valid():
		ao_resgatar.call(self)
		return
	prender()
	Resgate.registrar(_id(), nome)
	sumir_com_coracao()


func sumir_com_coracao() -> void:
	prender()

	var coracao := Sprite2D.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = CORACAO
	atlas.region = Rect2(64, 80, 16, 16)
	coracao.texture = atlas
	coracao.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coracao.position = anim.position + Vector2(0, -16)
	coracao.z_index = 10
	add_child(coracao)

	var t := create_tween().set_parallel()
	t.tween_property(coracao, "position:y", coracao.position.y - 10, 1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_property(anim, "modulate:a", 0.0, 0.9)
	t.tween_property(anim, "scale", Vector2(0.6, 0.6), 0.9)
	t.chain().tween_property(coracao, "modulate:a", 0.0, 0.3)
	t.chain().tween_callback(queue_free)


func _id() -> String:
	var mapa := owner if owner else get_tree().current_scene
	if mapa:
		return mapa.scene_file_path + ":" + str(mapa.get_path_to(self))
	return str(get_path())
