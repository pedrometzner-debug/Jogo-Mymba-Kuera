extends Node

## Som do jogo: música e ambiente trocam sozinhos conforme a fase; efeitos com Audio.sfx("nome").
## Volumes de música e efeitos ficam em user://opcoes.cfg.

const OPCOES := "user://opcoes.cfg"
const PASTA_SFX := "res://audio/sfx/%s.ogg"

const MUSICA_FASE := {
	0: "titulo", 1: "vila", 2: "noticia", 3: "", 4: "despedida", 5: "lago", 6: "plantio", 7: "titulo",
}
const AMBIENTE_FASE := {
	0: "passaros", 1: "passaros", 2: "passaros", 3: "mata", 4: "chuva", 5: "rio", 6: "passaros", 7: "rio",
}
const CENA_TITULO := "res://menu/titulo.tscn"

var vol_musica := 0.8
var vol_efeitos := 0.8

var _musicas: Array[AudioStreamPlayer] = []
var _musica_atual := 0
var _nome_musica := ""
var _ambiente: AudioStreamPlayer
var _nome_ambiente := ""
var _efeitos: Array[AudioStreamPlayer] = []
var _cache := {}
var _cena: Node = null
var _fase := -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for nome in ["Musica", "Efeitos"]:
		if AudioServer.get_bus_index(nome) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, nome)
	for i in 2:
		_musicas.append(_player("Musica"))
	_ambiente = _player("Musica")
	for i in 10:
		_efeitos.append(_player("Efeitos"))
	_carregar_opcoes()


func _player(bus: String) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	a.bus = bus
	add_child(a)
	return a


func _process(_delta: float) -> void:
	var cena := get_tree().current_scene
	if cena != _cena or Historia.fase != _fase:
		_cena = cena
		_fase = Historia.fase
		_trilha_automatica()


func _trilha_automatica() -> void:
	if _cena == null:
		return
	var caminho := _cena.scene_file_path
	if caminho == CENA_TITULO or caminho == "res://menu/abertura.tscn":
		musica("titulo")
		ambiente("")
	elif caminho.begins_with("res://teste/"):
		musica("")
		ambiente("")
	else:
		musica(String(MUSICA_FASE.get(Historia.fase, "")))
		ambiente(String(AMBIENTE_FASE.get(Historia.fase, "")))


func _carregar_som(caminho: String, loop: bool) -> AudioStream:
	if _cache.has(caminho):
		return _cache[caminho]
	if not ResourceLoader.exists(caminho):
		push_warning("Audio: não achei " + caminho)
		return null
	var s := load(caminho) as AudioStream
	if loop and s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	_cache[caminho] = s
	return s


## Troca a música com fade. "" = silêncio.
func musica(nome: String, fade := 1.5) -> void:
	if nome == _nome_musica:
		return
	_nome_musica = nome
	var velho := _musicas[_musica_atual]
	if velho.playing:
		var t := create_tween()
		t.tween_property(velho, "volume_db", -60.0, fade)
		t.tween_callback(velho.stop)
	if nome == "":
		return
	_musica_atual = 1 - _musica_atual
	var novo := _musicas[_musica_atual]
	novo.stream = _carregar_som("res://audio/musica/%s.ogg" % nome, true)
	novo.volume_db = -60.0
	novo.play()
	create_tween().tween_property(novo, "volume_db", -4.0, fade)


func ambiente(nome: String) -> void:
	if nome == _nome_ambiente:
		return
	_nome_ambiente = nome
	if nome == "":
		create_tween().tween_property(_ambiente, "volume_db", -60.0, 1.0)
		return
	_ambiente.stream = _carregar_som("res://audio/ambiente/%s.ogg" % nome, true)
	_ambiente.volume_db = -60.0
	_ambiente.play()
	create_tween().tween_property(_ambiente, "volume_db", -10.0, 1.5)


## Toca um efeito curto. variar = muda um pouco o tom pra não cansar o ouvido.
func sfx(nome: String, volume_db := 0.0, variar := 0.0) -> void:
	var s := _carregar_som(PASTA_SFX % nome, false)
	if s == null:
		return
	var livre: AudioStreamPlayer = null
	for a in _efeitos:
		if not a.playing:
			livre = a
			break
	if livre == null:
		livre = _efeitos[0]
	livre.stream = s
	livre.volume_db = volume_db
	livre.pitch_scale = 1.0 + randf_range(-variar, variar)
	livre.play()


func passo(madeira: bool) -> void:
	sfx("passo_%s_%d" % ["madeira" if madeira else "grama", randi() % 5], -14.0, 0.08)


## Telas de fim de fase: toca o som certo pra frase que aparece.
func frase_final(frase: String) -> void:
	if "Insígnia" in frase:
		sfx("insignia", -2.0)
	elif "concluída" in frase:
		sfx("fase_concluida", -2.0)


# ---------- volume ----------

func definir_volumes(m: float, e: float) -> void:
	vol_musica = clampf(m, 0.0, 1.0)
	vol_efeitos = clampf(e, 0.0, 1.0)
	_aplicar()
	var c := ConfigFile.new()
	c.set_value("audio", "musica", vol_musica)
	c.set_value("audio", "efeitos", vol_efeitos)
	c.save(OPCOES)


func _carregar_opcoes() -> void:
	var c := ConfigFile.new()
	if c.load(OPCOES) == OK:
		vol_musica = float(c.get_value("audio", "musica", vol_musica))
		vol_efeitos = float(c.get_value("audio", "efeitos", vol_efeitos))
	_aplicar()


func _aplicar() -> void:
	for par in [["Musica", vol_musica], ["Efeitos", vol_efeitos]]:
		var i := AudioServer.get_bus_index(String(par[0]))
		var v: float = par[1]
		AudioServer.set_bus_mute(i, v <= 0.001)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))
