extends Node

## Fase atual da história (0 = refúgio, 1 = vila em 1970... 7 = hoje).
var fase := 0

## Palavras em guarani que o jogador já aprendeu (na ordem).
var palavras: Array[String] = []

## Memórias guardadas no caderno (nomes, na ordem em que foram achadas).
var memorias: Array[String] = []

## Animais já catalogados no resgate (aparecem na página Mymba Kuera do caderno).
var fauna: Array[String] = []

## Pessoas com quem o jogador já conversou (aba Pessoas do caderno).
var pessoas: Array[String] = []

const GLOSSARIO := {
	"avati": "milho",
	"y": "água",
	"ka'aguy": "mata",
	"mymba": "animal",
	"tekoha": "o lugar onde se vive o modo de ser guarani",
}

## Fase usada quando um mapa é aberto direto pelo editor (F6) pra testar. 0 = não muda.
var fase_teste := 0

## Fica true depois do primeiro quadro: serve pra saber se a cena foi aberta direto (F6).
var jogo_iniciado := false

var _progresso := {}

## "sol" ou "ara" e o nome que o jogador escolheu.
var agente := "sol"
var nome_jogador := ""
## Fases concluídas: fase -> [estrelas (1 a 3), pontos]. Fica a melhor de cada.
var resultados := {}
## A fase mais longe que o jogador já chegou.
var fase_max := 0

const NOME_CAPITULO := {
	0: ["2026", "O refúgio"],
	1: ["Anos 70", "A vila"],
	2: ["1978-81", "A notícia"],
	3: ["1981-82", "Jacutinga"],
	4: ["1982", "A água sobe"],
	5: ["1982", "Mymba Kuera"],
	6: ["1982", "Triagem e plantio"],
	7: ["2026", "A orla hoje"],
}


func _ready() -> void:
	await get_tree().process_frame
	jogo_iniciado = true


## Chamada pelas fases: se o mapa foi aberto direto (F6), entra na fase de teste.
func aplicar_teste() -> void:
	if not jogo_iniciado and fase == 0 and fase_teste > 0 and OS.is_debug_build():
		fase = fase_teste


func aprender(palavra: String) -> void:
	if palavra in palavras:
		return
	palavras.append(palavra)
	Objetivos.aviso("Palavra nova: " + palavra, GLOSSARIO.get(palavra, ""))


func conhecer(quem: String) -> void:
	if quem != "" and not quem in pessoas:
		pessoas.append(quem)


func catalogar(especie: String) -> void:
	if not especie in fauna:
		fauna.append(especie)


func guardar_memoria(nome: String) -> void:
	if not nome in memorias:
		memorias.append(nome)


## Dicionário que guarda o andamento de uma fase entre trocas de cena.
func progresso(nome: String) -> Dictionary:
	if not _progresso.has(nome):
		_progresso[nome] = {}
	return _progresso[nome]


## --- Jogo salvo: um ponto de volta no começo de cada fase. ---

const SAVE := "user://jogo_salvo.txt"

## Onde cada fase começa: [cena, ponto de chegada, olhar].
const INICIO_FASE := {
	0: ["res://sh_refugio.tscn", "", "down"],
	1: ["res://sh_antescidade.tscn", "", "down"],
	2: ["res://sh_antescidade.tscn", "", "down"],
	3: ["res://sh_porto.tscn", "chegada_oeste", "right"],
	4: ["res://sh_antescidade_alagada.tscn", "", "down"],
	5: ["res://sh_lago.tscn", "chegada_base", "down"],
	6: ["res://sh_triagem.tscn", "", "down"],
	7: ["res://sh_praia.tscn", "", "down"],
}


func tem_jogo_salvo() -> bool:
	return FileAccess.file_exists(SAVE)


## Chamada no fim de cada fase.
func registrar(n: int, estrelas: int, pontos := 0) -> void:
	var antes: Array = resultados.get(n, [0, 0])
	resultados[n] = [maxi(int(antes[0]), clampi(estrelas, 1, 3)), maxi(int(antes[1]), pontos)]


func estrelas_total() -> int:
	var t := 0
	for k in resultados:
		t += int(resultados[k][0])
	return t


## Chamada quando uma fase começa: guarda o que já foi feito até aqui.
## As fases dali pra frente começam do zero (limpar = false no fim do jogo, pra não reiniciar a fase 7).
func salvar(limpar := true) -> void:
	var prog := {}
	for k in _progresso.keys():
		var n := String(k).trim_prefix("fase").to_int()
		if n >= fase:
			if limpar:
				_progresso.erase(k)
			continue
		prog[k] = _limpo(_progresso[k])
	fase_max = maxi(fase_max, fase)
	var dados := {"fase": fase, "palavras": Array(palavras), "memorias": Array(memorias), "fauna": Array(fauna), "pessoas": Array(pessoas), "progresso": prog,
		"data": Time.get_datetime_dict_from_system(), "agente": agente, "nome": nome_jogador,
		"resultados": resultados, "fase_max": fase_max}
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(var_to_str(dados))


## Resumo do jogo salvo pra mostrar no menu (vazio se não tem).
func info_salvo() -> Dictionary:
	if not tem_jogo_salvo():
		return {}
	var d: Variant = str_to_var(FileAccess.get_file_as_string(SAVE))
	if not d is Dictionary:
		return {}
	var dados := d as Dictionary
	var prog: Dictionary = dados.get("progresso", {})
	var f5: Dictionary = prog.get("fase5", {})
	return {
		"fase": int(dados.get("fase", 0)),
		"data": dados.get("data", {}),
		"palavras": (dados.get("palavras", []) as Array).size(),
		"memorias": (dados.get("memorias", []) as Array).size(),
		"animais": maxi((dados.get("fauna", []) as Array).size(), (f5.get("catalogados", []) as Array).size()),
		"nome": String(dados.get("nome", "")),
		"agente": String(dados.get("agente", "sol")),
	}


func apagar_salvo() -> void:
	if tem_jogo_salvo():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))


func carregar() -> bool:
	if not tem_jogo_salvo():
		return false
	var d: Variant = str_to_var(FileAccess.get_file_as_string(SAVE))
	if not d is Dictionary:
		return false
	var dados := d as Dictionary
	fase = clampi(int(dados.get("fase", 0)), 0, 7)
	palavras.assign(dados.get("palavras", []))
	memorias.assign(dados.get("memorias", []))
	fauna.assign(dados.get("fauna", []))
	pessoas.assign(dados.get("pessoas", []))
	_progresso = (dados.get("progresso", {}) as Dictionary).duplicate(true)
	for e in (_progresso.get("fase5", {}) as Dictionary).get("catalogados", []):
		catalogar(String(e))
	_progresso.erase("fase%d" % fase)
	agente = String(dados.get("agente", "sol"))
	nome_jogador = String(dados.get("nome", ""))
	resultados = (dados.get("resultados", {}) as Dictionary).duplicate(true)
	fase_max = maxi(int(dados.get("fase_max", fase)), fase)
	return true


## Linha do tempo: joga de novo uma fase já liberada, do começo dela.
func jogar_fase(n: int) -> void:
	fase = clampi(n, 0, fase_max)
	_progresso.erase("fase%d" % fase)
	comecar_fase()


func novo_jogo() -> void:
	fase = 0
	palavras.clear()
	memorias.clear()
	fauna.clear()
	pessoas.clear()
	_progresso.clear()
	resultados.clear()
	fase_max = 0
	apagar_salvo()


## Começa a fase atual do jeito certo (cena, caderno, objetivos).
func comecar_fase() -> void:
	jogo_iniciado = true
	Caderno.liberado = fase != 0
	Caderno.icone.visible = fase != 0
	Objetivos.limpar()
	var ini: Array = INICIO_FASE.get(fase, INICIO_FASE[0])
	Transicao.ir_para(String(ini[0]), String(ini[1]), String(ini[2]))


## Só guarda o que dá pra escrever em texto (números, textos, listas).
func _limpo(v: Variant) -> Variant:
	match typeof(v):
		TYPE_DICTIONARY:
			var r := {}
			for k in v:
				var x: Variant = _limpo(v[k])
				if x != null:
					r[k] = x
			return r
		TYPE_ARRAY:
			var a := []
			for x in v:
				var y: Variant = _limpo(x)
				if y != null:
					a.append(y)
			return a
		TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_STRING_NAME, TYPE_VECTOR2, TYPE_VECTOR2I:
			return v
	return null
