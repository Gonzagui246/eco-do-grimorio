## O primeiro feitiço do Lio. A história só o libera no fim do capítulo; o campo de prova libera na hora.
## Ele junta o fogo na mão esquerda, recua e atira para onde a câmera olha.
class_name MagicComponent
extends Node

signal conjurou

const S := PlayerStateMachine.State
const SOLTA_EM := 0.60
const FIM := 0.98
const RECARGA := 1.5
const LEMBRA := 0.35

var liberado := false
var _bola := BolaFogo.new()
var _pedido_ha := INF
var _espera := 0.0
var _lancou := false
var _mira: Node3D
var _ponto := Vector3.ZERO

@onready var lio: PlayerController = get_parent()


func _ready() -> void:
	lio.add_to_group("lio")
	var e: Skeleton3D = lio.get_node("VisualRoot/CharacterModel").find_child("Skeleton3D", true, false)
	var b := BoneAttachment3D.new()
	e.add_child(b)
	b.bone_name = "LeftMiddleProximal"
	b.add_child(_bola)


func _unhandled_input(e: InputEvent) -> void:
	if liberado and lio.controlavel and e.is_action_pressed("feitico"):
		pedir()


func pedir() -> void:
	_pedido_ha = 0.0


func _physics_process(dt: float) -> void:
	_pedido_ha += dt
	_espera = maxf(0.0, _espera - dt)
	if lio.estados.atual == S.CAST:
		_conjurando()
		return
	_bola.forca = move_toward(_bola.forca, 0.0, dt * 6.0)
	if _pedido_ha < LEMBRA and _espera <= 0.0 and lio.controlavel and not lio.agachado and lio.is_on_floor() and (lio.estados.livre() or lio.estados.atual == S.ATTACK_LIGHT and lio.estados.tempo > 0.45):
		_comecar()


func _comecar() -> void:
	_pedido_ha = INF
	_lancou = false
	lio.estados.trocar(S.IDLE, true)
	lio.estados.trocar(S.CAST, true)
	lio.animador.tocar("conjurar")
	lio.freio_da_acao = 10.0
	_apontar()
	Sons.tocar("fogo_junta", lio.global_position + Vector3.UP * 1.3, 0.0, randf_range(0.97, 1.05))


func _conjurando() -> void:
	var t := lio.estados.tempo
	if t < SOLTA_EM:
		_bola.forca = smoothstep(0.02, 0.42, t)
		_bola.abre = lerpf(1.9, 0.75, smoothstep(0.0, 0.5, t))          # os anéis vêm de fora e se fecham na palma
		_apontar()
	elif not _lancou:
		_lancou = true
		_bola.forca = 0.0
		_espera = RECARGA
		var de := _bola.global_position
		var fogo := FeiticoFogo.lancar(lio.get_parent(), de, _ponto, lio, _mira)
		fogo.name = "Fogo"
		lio.camera.tremer(0.014)
		Sons.tocar("fogo_lanca", de, 2.0, randf_range(0.95, 1.05))
		conjurou.emit()
	if t >= FIM:
		lio.freio_da_acao = 14.0
		lio.estados.trocar(S.IDLE, true)


## Procura uma criatura perto do centro da tela; sem ninguém, vai no ponto que a câmera está olhando.
func _apontar() -> void:
	var cam := lio.camera.cam
	var o := cam.global_position
	var f := -cam.global_basis.z
	var espaco := lio.get_world_3d().direct_space_state
	_mira = null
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
		_mira = a
	if _mira:
		_ponto = _mira.global_position + Vector3.UP * 1.15
	else:
		var r := PhysicsRayQueryParameters3D.create(o + f * 2.6, o + f * 30.0, 1 | 4)
		r.exclude = [lio.get_rid()]
		var h := espaco.intersect_ray(r)
		_ponto = h.position if h else o + f * 30.0
	lio.virar_para(_ponto)
