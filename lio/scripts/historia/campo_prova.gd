## Campo de prova: o quintal à noite, com todos os golpes e o fogo liberados, e um Caminhante Sombrio que sai da mata.
## Fica fora da história: nada aqui é salvo.
class_name CampoProva
extends Node

const COMECO := Vector3(1.2, 0.02, -5.6)
const DE_ONDE := [Vector3(1.0, 0, -18.2), Vector3(-0.6, 0, -21.4)]        ## na trilha, longe da vista

var capitulo: Capitulo1
var criatura: Caminhante
var _vez := 0
var _textos: Dictionary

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
	combate.magia.liberado = true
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
	capitulo.tela.objetivo(_textos.objetivo)
	capitulo.tela.licao(_textos.fogo[0], _textos.fogo[1], _textos.fogo[2])
	await _espera(9.0)
	capitulo.tela.fecha_licao()
	if not is_instance_valid(criatura):
		_chega()


func _chega() -> void:
	criatura = Caminhante.new()
	criatura.lio = lio
	criatura.limites = mundo.arredores.fora
	criatura.ronda = [Vector3(1.6, 0, -13.4), Vector3(-4.6, 0, -9.6), Vector3(4.4, 0, -10.4), Vector3(1.8, 0, -15.5)] as Array[Vector3]
	criatura.position = DE_ONDE[_vez % DE_ONDE.size()] + Vector3(0, 0.15, 0)
	_vez += 1
	criatura.percebeu.connect(func() -> void: Sons.ate(capitulo.som_da_noite, -60.0, 0.6))
	criatura.morreu.connect(_venceu)
	mundo.add_child(criatura)
	Sons.tocar("rosnado", criatura.position + Vector3.UP * 1.7, 6.0)


func _venceu() -> void:
	Sons.ate(capitulo.som_da_noite, -24.0, 6.0)
	capitulo.tela.objetivo(_textos.outro)
	await _espera(9.0)
	_chega()


func _caiu() -> void:
	await _espera(1.5)
	capitulo.tela.escurecer(1.0, 1.0)
	await _espera(1.3)
	if is_instance_valid(criatura):
		criatura.queue_free()
		criatura = null
	combate.reviver()
	_recomecar()


func _espera(s: float) -> void:
	await get_tree().create_timer(s, false).timeout
