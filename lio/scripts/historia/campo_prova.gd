## Campo de prova: o quintal à noite, com todos os golpes e poderes liberados. As criaturas vêm em ondas cada vez mais duras.
## Fica fora da história: nada aqui é salvo.
class_name CampoProva
extends Node

const COMECO := Vector3(1.2, 0.02, -5.6)
const ONDAS := [["caminhante"], ["caminhante_casca"], ["caminhante", "caminhante_casca"], ["vulto", "vulto", "caminhante_casca"], ["bruto"], ["caminhante_velho", "vulto"]]
const DE_ONDE := [Vector3(1.0, 0, -18.2), Vector3(-0.6, 0, -21.4)]        ## na trilha, longe da vista

var capitulo: Capitulo1
var criaturas: Array[Caminhante] = []
var criatura: Caminhante:                ## a primeira que ainda está de pé
	get:
		for c in criaturas:
			if is_instance_valid(c) and c.estado != Caminhante.E.MORTO:
				return c
		return null
var _vez := 0
var _textos: Dictionary
var _primeira := true                   ## na primeira vez há tempo para experimentar o corpo antes do monstro

@onready var mundo: Mundo = capitulo.mundo
@onready var lio: PlayerController = mundo.lio
@onready var combate: CombatComponent = capitulo.combate


func _ready() -> void:
	_textos = capitulo.textos.campo
	capitulo.examinaveis([])
	mundo.atmosfera.mudar("noite")
	mundo.casa.forca_fogo = 0.5
	mundo.arredores.limite_z = -INF
	mundo.arredores.acender_lampiao(true)
	for g: String in combate.liberado:
		combate.liberar(g)
	Progresso.entrar_na_prova(true)
	combate.especial.carga = 100.0          # para experimentar logo
	Diretor.recomecar()
	combate.apanhou.connect(func(_d: int) -> void: capitulo.tela.ferir(combate.vida / combate.VIDA))
	combate.caiu.connect(_caiu)
	Sons.ate(capitulo._vento, -20.0, 1.0)
	Sons.ate(capitulo.som_da_noite, -24.0, 1.0)
	_recomecar()


func _process(_dt: float) -> void:
	capitulo.tela.sangue(1.0 - combate.vida / combate.VIDA)


func _recomecar() -> void:
	capitulo.volta_ao_jogo("noite", COMECO, Vector3(0, 0, -1))
	lio.cajado_visivel(true)
	if _primeira and not "--teste" in OS.get_cmdline_user_args():
		_primeira = false
		capitulo.tela.objetivo(_textos.movimento)
		await _licoes(["passo", "esquiva", "rola"], 9.0)
		await _espera(14.0)
	capitulo.tela.objetivo(_textos.objetivo)
	_licoes(["golpes", "fogo", "poderes", "mago"], 6.5)
	await _espera(9.0)
	if criatura == null:
		_chega()


func _licoes(quais: Array, cada: float) -> void:
	for l: String in quais:
		capitulo.tela.licao(_textos[l][0], _textos[l][1], _textos[l][2])
		await _espera(cada)
	capitulo.tela.fecha_licao()


func _chega() -> void:
	for tipo: String in ONDAS[mini(_vez, ONDAS.size() - 1)]:
		var c := Caminhante.new()
		c.tipo = tipo
		c.lio = lio
		c.limites = mundo.arredores.fora
		c.ronda = [Vector3(1.6, 0, -13.4), Vector3(-4.6, 0, -9.6), Vector3(4.4, 0, -10.4), Vector3(1.8, 0, -15.5)] as Array[Vector3]
		c.position = DE_ONDE[(_vez + criaturas.size()) % DE_ONDE.size()] + Vector3(0, 0.15, 0)
		c.percebeu.connect(func() -> void: Sons.ate(capitulo.som_da_noite, -60.0, 0.6))
		c.morreu.connect(_venceu)
		mundo.add_child(c)
		criaturas.append(c)
		Sons.tocar("rosnado", c.position + Vector3.UP * 1.7, 6.0)
	_vez += 1


func _venceu() -> void:
	if criatura != null:
		return
	criaturas.clear()
	Sons.ate(capitulo.som_da_noite, -24.0, 6.0)
	capitulo.tela.objetivo(_textos.outro)
	await _espera(7.0)
	_chega()


func _caiu() -> void:
	await _espera(1.5)
	capitulo.tela.escurecer(1.0, 1.0)
	await _espera(1.3)
	for c in criaturas:
		if is_instance_valid(c):
			c.queue_free()
	criaturas.clear()
	_vez = maxi(0, _vez - 1)
	Diretor.recomecar()
	combate.reviver()
	_recomecar()


func _espera(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


## F2 troca entre o Lio atual e o novo, para comparar os dois no mesmo lugar.
func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo() and (e as InputEventKey).keycode == KEY_F2:
		var modelo: Node = lio.visual.get_node("CharacterModel")
		modelo.trocar(not modelo.novo)
