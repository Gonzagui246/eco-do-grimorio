## O que o Lio aprendeu e carrega: experiência, golpes, poderes, pertences e vida. Fica salvo entre as partidas.
extends Node

signal mudou
signal ganhou_experiencia(quanto: int)

const VIDA_BASE := 100.0
const CONCENTRACAO_BASE := 100.0
## Pertences: nome, descrição e o que acontece ao usar.
const PERTENCES := {
	"erva": {"nome": "Mil-folhas seca", "texto": "Estanca o sangue. Mastigada, devolve parte da vida.", "cura": 45.0, "usa": true},
	"raiz": {"nome": "Raiz de valeriana", "texto": "Acalma as mãos. Devolve a concentração.", "foco": 60.0, "usa": true},
	"cinza": {"nome": "Cinza de sombra", "texto": "O que sobra quando uma delas se desfaz. O mercador deve querer.", "usa": false},
	"cachimbo": {"nome": "Cachimbo do vizinho", "texto": "Estava na ruína. Ainda cheira a fumo.", "usa": false},
}

var experiencia := 0
var golpes := {}                        ## golpes comprados no caderno
var poderes: Array[String] = []         ## poderes do cajado, na ordem em que vieram
var poder := ""                         ## o que está aceso no cajado
var especial := false                   ## já pode virar o mago gigante de luz
var pertences := {}
var escritos: Array[String] = []        ## papéis já lidos (textos/escritos.json), na ordem em que apareceram
var vida_extra := 0.0
var prova := false                      ## campo de prova: tudo liberado e nada é salvo
var _guardado := {}
var _salvo := arquivo("progresso.json")


## Onde o jogo grava. A partida de verdade tem uma pasta só dela; testes, fotos e filmagens (tudo que abre sem janela ou com
## opções depois de "--") gravam em outra, para nunca mexerem no progresso de quem joga.
func arquivo(nome: String) -> String:
	var teste := DisplayServer.get_name() == "headless"
	for a in OS.get_cmdline_user_args():
		teste = teste or a != "--leve"
	var pasta := "user://testes/" if teste else "user://partida/"
	DirAccess.make_dir_recursive_absolute(pasta)
	if not teste:
		_traz("user://" + nome, pasta + nome)
	return pasta + nome


## Partida começada antes de existir a pasta própria: muda de lugar uma vez só.
func _traz(antigo: String, novo: String) -> void:
	if FileAccess.file_exists(antigo) and not FileAccess.file_exists(novo):
		DirAccess.rename_absolute(antigo, novo)


func _ready() -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(_salvo)) if FileAccess.file_exists(_salvo) else null
	_ler(d if d is Dictionary else {})


func _ler(d: Dictionary) -> void:
	experiencia = int(d.get("experiencia", 0))
	golpes = d.get("golpes", {})
	poderes.assign(d.get("poderes", []))
	poder = d.get("poder", "")
	especial = d.get("especial", false)
	pertences = d.get("pertences", {})
	escritos.assign(d.get("escritos", []))
	vida_extra = d.get("vida_extra", 0.0)
	mudou.emit()


func _dados() -> Dictionary:
	return {"experiencia": experiencia, "golpes": golpes, "poderes": poderes, "poder": poder, "especial": especial, "pertences": pertences, "escritos": escritos, "vida_extra": vida_extra}


func salvar() -> void:
	mudou.emit()
	if prova:
		return
	var f := FileAccess.open(_salvo, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_dados()))


func novo_jogo() -> void:
	_ler({})
	salvar()


## No campo de prova o Lio sabe tudo; ao sair, volta ao que era.
func entrar_na_prova(sim: bool) -> void:
	if sim == prova:
		return
	if sim:
		_guardado = _dados().duplicate(true)
		prova = true
		for g: String in Golpes.FICHAS:
			golpes[g] = true
		poderes.assign(Poderes.FICHAS.keys())
		poder = poderes[0]
		especial = true
		pertences = {"erva": 5, "raiz": 3, "cinza": 0}
		mudou.emit()
	else:
		prova = false
		_ler(_guardado)


func vida_maxima() -> float:
	return VIDA_BASE + vida_extra


func sabe(golpe: String) -> bool:
	return Golpes.FICHAS[golpe].preco == 0 or golpes.get(golpe, false)


func ganhar(quanto: int) -> void:
	experiencia += quanto
	ganhou_experiencia.emit(quanto)
	salvar()


func aprender(golpe: String) -> bool:
	var preco: int = Golpes.FICHAS[golpe].preco
	if sabe(golpe) or experiencia < preco:
		return false
	experiencia -= preco
	golpes[golpe] = true
	salvar()
	return true


func receber_poder(p: String) -> void:
	if not p in poderes:
		poderes.append(p)
	poder = p
	salvar()


func escolher(i: int) -> void:
	if i >= 0 and i < poderes.size() and poder != poderes[i]:
		poder = poderes[i]
		mudou.emit()


func guardar(item: String, n := 1) -> void:
	pertences[item] = int(pertences.get(item, 0)) + n
	salvar()


func achar_escrito(nome: String) -> void:
	if not nome in escritos:
		escritos.append(nome)
		salvar()


func tem(item: String) -> int:
	return int(pertences.get(item, 0))


func gastar(item: String) -> bool:
	if tem(item) <= 0:
		return false
	pertences[item] = tem(item) - 1
	salvar()
	return true
