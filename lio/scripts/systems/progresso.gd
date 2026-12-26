## O que o Lio aprendeu e carrega: experiência, nível das armas, poderes, pertences e vida. Fica salvo entre as partidas.
extends Node

signal mudou
signal ganhou_experiencia(quanto: int)

const VIDA_BASE := 100.0
## Quanto custava cada golpe quando eram comprados um a um, para devolver a quem já tinha pago.
const PAGOU := {"giro": 60, "ascende": 280, "queda": 620, "finca": 560, "estocada": 60, "agulhas": 460, "moinho": 560, "m_giro": 60, "m_sobe": 280, "m_lado": 180, "m_meia": 360, "m_chao": 560}
## Pertences: nome, descrição e o que acontece ao usar.
const PERTENCES := {
	"erva": {"nome": "Mil-folhas seca", "texto": "Estanca o sangue. Mastigada, devolve parte da vida.", "cura": 40.0, "usa": true, "limite": 5},
	"pocao": {"nome": "Poção verde", "texto": "Vidro grosso, rolha de cera. Fecha qualquer ferida, mas só cabem duas no cinto.", "cura": 999.0, "usa": true, "limite": 2},
	"raiz": {"nome": "Raiz de valeriana", "texto": "Acalma as mãos. Os feitiços voltam na hora.", "recarrega": 99.0, "usa": true, "limite": 5},
	"runa_vida": {"nome": "Runa da Vida", "texto": "Uma pedra de rio que se desfez na mão. O risco subiu pelo braço e ficou. A cada três, o corpo aguenta mais.", "usa": false, "junta": 3, "vida": 25.0},
	"cinza": {"nome": "Cinza de sombra", "texto": "O que sobra quando uma delas se desfaz. O mercador deve querer.", "usa": false},
	"resina": {"nome": "Resina de pinheiro", "texto": "Grossa, quase preta. Segura o fogo onde a lenha não segura.", "usa": false, "limite": 3},
	# artefatos: ficam no diário e podem ser girados na mão. peca = o modelo (PecasLenha), perto = metros da câmera
	"retrato": {"nome": "O retrato", "texto": "Estava debaixo do piso, com o diário.", "usa": false, "limite": 1, "peca": "retrato", "perto": 0.84},
	"cachimbo": {"nome": "Cachimbo do vizinho", "texto": "Estava na ruína. Ainda cheira a fumo.", "usa": false, "limite": 1, "peca": "cachimbo", "perto": 0.36, "vira": Vector3(18, -35, 0)},
	"boneca": {"nome": "Boneca de pano", "texto": "Tem um capuz costurado e as mãos abertas. Alguém a deixou onde só se chega dando a volta.", "usa": false, "limite": 1, "peca": "boneca", "perto": 0.62},
}

var experiencia := 0
var poderes: Array[String] = []         ## poderes do cajado, na ordem em que vieram
var poder := ""                         ## o que está aceso no cajado
var maos := false                       ## a magia das mãos já acordou (com o fogo do Forjador, no fim do Capítulo 1)
var niveis := {}                        ## "cajado", "maos" ou "mago" -> nível, de 1 a 3: abre combos e muda o desenho das magias
var posto := {}                         ## "cajado" ou "maos" -> experiência já posta para o próximo nível
var runas := {}                         ## runa -> força, de 1 a 3, que o mercador aumenta
var especial := false                   ## já pode virar o mago gigante de luz
var pertences := {}
var abertos: Array[String] = []         ## baús que já foram abertos: quem volta não os acha cheios de novo
var escritos: Array[String] = []        ## papéis já lidos (textos/escritos.json), na ordem em que apareceram
var vida_extra := 0.0
var prova := false                      ## campo de prova: tudo liberado e nada é salvo
var ensaio := false                     ## "Testar uma cena": grava na pasta dos testes, nunca na partida
var _guardado := {}
var _salvo := arquivo("progresso.json")


## Onde o jogo grava. A partida de verdade tem uma pasta só dela; testes, fotos e filmagens (tudo que abre sem janela ou com
## opções depois de "--") gravam em outra, para nunca mexerem no progresso de quem joga.
func arquivo(nome: String) -> String:
	var teste := ensaio or DisplayServer.get_name() == "headless"
	for a in OS.get_cmdline_user_args():
		teste = teste or a != "--leve"
	var pasta := "user://testes/" if teste else "user://partida/"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--guarda="):            # uma versão instalada ao lado de outra guarda à parte
			pasta = "user://%s/" % a.trim_prefix("--guarda=").validate_filename()
	DirAccess.make_dir_recursive_absolute(pasta)
	if not teste:
		_traz("user://" + nome, pasta + nome)
	return pasta + nome


## Partida começada antes de existir a pasta própria: muda de lugar uma vez só.
func _traz(antigo: String, novo: String) -> void:
	if FileAccess.file_exists(antigo) and not FileAccess.file_exists(novo):
		DirAccess.rename_absolute(antigo, novo)


## Entra e sai do modo de testar uma cena. Ao sair, a partida volta como estava no disco.
func ensaiar(sim: bool) -> void:
	if sim == ensaio:
		return
	ensaio = sim
	_salvo = arquivo("progresso.json")
	if not sim:
		_ready()


## Recarrega o jogo a partir da tela inicial. A cena sai da memória na hora: só tirá-la da tela deixaria a história
## correndo mais um quadro sem mundo nenhum em volta, e a vigília da fogueira nunca pararia.
func reabrir() -> void:
	_reabre.call_deferred()


func _reabre() -> void:
	var arvore := get_tree()
	var arquivo_da_cena := arvore.current_scene.scene_file_path
	arvore.current_scene.free()
	arvore.change_scene_to_file(arquivo_da_cena)


func _ready() -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(_salvo)) if FileAccess.file_exists(_salvo) else null
	_ler(d if d is Dictionary else {})


func _ler(d: Dictionary) -> void:
	experiencia = int(d.get("experiencia", 0))
	poderes.assign(d.get("poderes", []))
	poder = d.get("poder", "")
	maos = d.get("maos", false)
	posto = d.get("posto", {})
	runas = d.get("runas", {})
	niveis = _por_arma(d.get("niveis", {}))
	for g: String in d.get("golpes", {}):    # partidas de antes dos níveis compravam golpe por golpe: a experiência volta
		experiencia += int(PAGOU.get(g, 0))
	especial = d.get("especial", false)
	pertences = d.get("pertences", {})
	escritos.assign(d.get("escritos", []))
	abertos.assign(d.get("abertos", []))
	vida_extra = d.get("vida_extra", 0.0)
	mudou.emit()


## Partidas antigas guardavam um nível por feitiço: a arma fica com o maior dos seus.
func _por_arma(antes: Dictionary) -> Dictionary:
	var n := {}
	for f: String in antes:
		var a: String = arma_de(f) if Poderes.FEITICOS.has(f) else f
		n[a] = maxi(int(n.get(a, 1)), int(antes[f]))
	return n


func _dados() -> Dictionary:
	return {"experiencia": experiencia, "poderes": poderes, "poder": poder, "maos": maos, "niveis": niveis, "posto": posto, "runas": runas, "especial": especial, "pertences": pertences, "escritos": escritos, "abertos": abertos, "vida_extra": vida_extra}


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


## No campo de prova o Lio tem todas as runas; ao sair, volta ao que era.
func entrar_na_prova(sim: bool) -> void:
	if sim == prova:
		return
	if sim:
		_guardado = _dados().duplicate(true)
		prova = true
		poderes.assign(Poderes.FICHAS.keys())
		poder = poderes[0]
		maos = true
		especial = true
		niveis = {}                          # começa no primeiro, com experiência de sobra: subir um por um mostra a diferença
		posto = {}
		experiencia = 5000
		pertences = {"erva": 5, "pocao": 2, "raiz": 3, "cinza": 0}
		mudou.emit()
	else:
		prova = false
		_ler(_guardado)


func vida_maxima() -> float:
	return VIDA_BASE + vida_extra


func ganhar(quanto: int) -> void:
	experiencia += quanto
	ganhou_experiencia.emit(quanto)
	salvar()


static func arma_de(feitico: String) -> String:
	return "maos" if Poderes.FEITICOS[feitico].arma == "maos" else "cajado"


## O nível do cajado, das mãos ou do Mago de Luz.
func nivel_da(arma: String) -> int:
	return clampi(int(niveis.get(arma, 1)), 1, 3)


## Com que tamanho e desenho a magia sai: o nível da arma que a conjura. Os testes podem forçar um nível para uma magia só.
func nivel(feitico: String) -> int:
	return clampi(int(niveis.get(feitico, nivel_da(arma_de(feitico)))), 1, 3)


func sabe(sequencia: String, arma: String) -> bool:
	return Golpes.NIVEL.get(sequencia, 1) <= nivel_da(arma)


## Quanta experiência ainda falta para o próximo nível; 0 se já está no último.
func falta_para(arma: String) -> int:
	return maxi(0, Poderes.PRECO[arma][nivel_da(arma)] - int(posto.get(arma, 0)))


## Põe experiência na arma, aos poucos: o que já entrou fica lá. Devolve verdadeiro quando o nível sobe.
func por(arma: String, quanto: int) -> bool:
	quanto = mini(quanto, mini(experiencia, falta_para(arma)))
	if quanto <= 0:
		return false
	experiencia -= quanto
	posto[arma] = int(posto.get(arma, 0)) + quanto
	if falta_para(arma) > 0:
		return false
	niveis[arma] = nivel_da(arma) + 1
	posto[arma] = 0
	salvar()
	return true


## O Lio já tem esta runa (ou a magia das mãos)?
func tem_runa(arma: String) -> bool:
	return maos if arma == "maos" else arma in poderes


## A força de uma runa: só o mercador mexe nela.
func forca_da(runa: String) -> int:
	return clampi(int(runas.get(runa, 1)), 1, 3)


## Quanta cinza o mercador pede para fortalecer a runa; 0 se já está no último.
func preco_da_runa(runa: String) -> int:
	return Poderes.PRECO_RUNA[forca_da(runa)]


func fortalecer(runa: String) -> bool:
	var preco := preco_da_runa(runa)
	if preco == 0 or tem("cinza") < preco or not runa in poderes:
		return false
	pertences["cinza"] = tem("cinza") - preco
	runas[runa] = forca_da(runa) + 1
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


## Guarda o que couber e devolve quanto coube.
func guardar(item: String, n := 1) -> int:
	var p: Dictionary = PERTENCES[item]
	var tinha := tem(item)
	var coube := clampi(n, 0, maxi(0, int(p.get("limite", 9999)) - tinha))
	pertences[item] = tinha + coube
	if p.has("junta"):                      # as runas pequenas: a cada tantas, a barra cresce
		vida_extra += float(p.vida) * (int(pertences[item]) / int(p.junta) - tinha / int(p.junta))
	salvar()
	return coube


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
