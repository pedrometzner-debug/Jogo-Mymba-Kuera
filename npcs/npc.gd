extends CharacterBody2D

@export_enum("down", "up", "side") var olhar := "down"
@export var olhar_esquerda := false

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	virar(olhar, olhar_esquerda)


func virar(direcao: String, esquerda := false) -> void:
	olhar = direcao
	anim.flip_h = esquerda and direcao == "side"
	anim.play("idle_" + direcao)
