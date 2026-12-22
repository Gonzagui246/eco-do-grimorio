## Conjurações do Lio: o fogo da mão (a história libera no templo) e o poder aceso no cajado (poderes.gd).
## Quem recebe o botão é o CombatComponent; aqui ficam a mira, o preparo e a hora de soltar.
class_name MagicComponent
extends Node

signal conjurou(qual: String)
signal sem_concentracao

const S := PlayerStateMachine.State
const MAO := {"nome": "Fogo da mão", "anim": "conjurar", "solta": 0.60, "fim": 0.98, "custo": 0.0, "recarga": 1.1, "som": "fogo_junta"}
const LEMBRA := 0.35

var liberado := false                   ## o fogo da mão
var mira: Node3D                        ## quem vai receber
var ponto := Vector3.ZERO               ## onde vai bater
var _bola := BolaFogo.new()
var _pedido := ""
var _pedido_ha := INF
var _espera := 0.0
var _lancou := false
var _qual := ""
var _ficha := {}

@onready var lio: PlayerController = get_parent()
@onready var combate: CombatComponent = lio.get_node("CombatComponent")


func _ready() -> void:
	lio.add_to_group("lio")
	var e: Skeleton3D = lio.get_node("VisualRoot/CharacterModel").find_child("Skeleton3D", true, false)
	var b := BoneAttachment3D.new()
	e.add_child(b)
	b.bone_name = "LeftMiddleProximal"
	b.add_child(_bola)


## "mao" = fogo da mão; "" = o poder aceso no cajado, ou a mão se não houver nenhum.
func pedir(qual := "mao") -> void:
	if combate.especial.ativo and not Poderes.GIGANTE.has(qual):
		qual = "chuva"                      # gigante, a magia é outra
	_pedido = qual if qual != "" else Progresso.poder if Progresso.poder != "" else "mao"
	_pedido_ha = 0.0


## A ponta do cajado, de onde saem os poderes.
func ponta() -> Vector3:
	return combate.rastro.global_transform * RastroCajado.PONTAS[0][0]


func _physics_process(dt: float) -> void:
	_pedido_ha += dt
	_espera = maxf(0.0, _espera - dt)
	if lio.estados.atual == S.CAST:
		_conjurando()
		return
	_bola.forca = move_toward(_bola.forca, 0.0, dt * 6.0)
	if _pedido_ha < LEMBRA and _espera <= 0.0 and lio.controlavel and not lio.agachado and lio.is_on_floor() and _da_para_comecar():
		_comecar()


## Livre, ou no fim de um golpe: o poder também entra na sequência.
func _da_para_comecar() -> bool:
	if lio.estados.livre():
		return true
	return lio.estados.atual in [S.ATTACK_LIGHT, S.ATTACK_HEAVY] and lio.estados.tempo > 0.42


func _comecar() -> void:
	_pedido_ha = INF
	_qual = _pedido
	_ficha = MAO if _qual == "mao" else Poderes.GIGANTE[_qual] if Poderes.GIGANTE.has(_qual) else Poderes.FICHAS[_qual]
	if combate.concentracao < _ficha.custo:
		sem_concentracao.emit()
		Sons.tocar("aviso", Vector3.INF, -18.0, 0.6)
		return
	combate.concentracao -= _ficha.custo
	_lancou = false
	lio.estados.trocar(S.IDLE, true)
	lio.estados.trocar(S.CAST, true)
	lio.animador.tocar(_ficha.anim)
	lio.freio_da_acao = 10.0
	_apontar()
	if _qual == "mago":
		combate.especial.preparar()
	if _ficha.som != "":
		Sons.tocar(_ficha.som, lio.global_position + Vector3.UP * 1.3, 0.0, randf_range(0.97, 1.05))


func _conjurando() -> void:
	var t := lio.estados.tempo
	if t < _ficha.solta:
		if _qual == "mao":
			_bola.forca = smoothstep(0.02, 0.42, t)
			_bola.abre = lerpf(1.9, 0.75, smoothstep(0.0, 0.5, t))          # os anéis vêm de fora e se fecham na palma
		_apontar()
	elif not _lancou:
		_lancou = true
		_bola.forca = 0.0
		_espera = _ficha.recarga
		if _qual == "mao":
			var de := _bola.global_position
			FeiticoFogo.lancar(lio.get_parent(), de, ponto, lio, mira).name = "Fogo"
			lio.camera.tremer(0.014)
			Sons.tocar("fogo_lanca", de, 2.0, randf_range(0.95, 1.05))
		elif Poderes.GIGANTE.has(_qual):
			combate.especial.soltar(_qual)
		else:
			load(_ficha.efeito).soltar(self)
		conjurou.emit(_qual)
	if t >= _ficha.fim:
		lio.freio_da_acao = 14.0
		lio.estados.trocar(S.IDLE, true)


## Quem está perto do centro da tela; se ninguém estiver, o inimigo que o Lio encara; por fim, o ponto que a câmera olha.
func _apontar() -> void:
	var cam := lio.camera.cam
	var o := cam.global_position
	var f := -cam.global_basis.z
	var espaco := lio.get_world_3d().direct_space_state
	mira = null
	var nota := INF
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		var p := a.global_position + Vector3.UP * 1.15
		var d := p.distance_to(lio.global_position)
		var ang := rad_to_deg((p - o).angle_to(f))
		if d > 22.0 or ang > (28.0 if d < 5.0 else 13.0) or ang + d * 0.4 > nota:
			continue
		var r := PhysicsRayQueryParameters3D.create(lio.global_position + Vector3.UP * 1.5, p, 1)
		var h := espaco.intersect_ray(r)
		if h and h.position.distance_to(p) > 0.7:
			continue
		nota = ang + d * 0.4
		mira = a
	if not mira and is_instance_valid(combate.alvo) and not lio.em_foco() and combate.alvo.global_position.distance_to(lio.global_position) < 6.0:
		mira = combate.alvo
	if mira:
		ponto = mira.global_position + Vector3.UP * 1.15
	else:
		var r := PhysicsRayQueryParameters3D.create(o + f * 2.6, o + f * 30.0, 1 | 4)
		r.exclude = [lio.get_rid()]
		var h := espaco.intersect_ray(r)
		ponto = h.position if h else o + f * 30.0
	lio.virar_para(ponto)
