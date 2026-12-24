## Escolhe o que está ao alcance do Lio e na direção do olhar, e o usa quando o jogador pede.
class_name InteractionComponent
extends Node

const S := PlayerStateMachine.State
const MOMENTO := {"alcancar": 0.45, "abaixar": 0.45, "fogo_peito": 0.7, "fogo_circulo": 0.7, "fogo_palma": 0.7, "": 0.0}        ## fração do gesto em que a mão chega

var alvo: Interagivel

@onready var lio: PlayerController = get_parent()


func _physics_process(_dt: float) -> void:
	alvo = null
	if not lio.controlavel or not lio.estados.livre():
		return
	var nota := INF
	var olhar := Basis(Vector3.UP, lio.camera.yaw) * Vector3.FORWARD
	for i: Interagivel in get_tree().get_nodes_in_group("interagivel"):
		if not i.ativo:
			continue
		var d := i.global_position - lio.global_position
		d.y = 0.0
		if d.length() > i.alcance:
			continue
		var ang := d.angle_to(olhar) if d.length() > 0.4 else 0.0
		if ang < 1.3 and d.length() + ang < nota:
			nota = d.length() + ang
			alvo = i


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("interagir") and alvo:
		usar(alvo)


func usar(i: Interagivel) -> void:
	lio.virar_para(i.global_position)
	if lio.agachado:
		lio.alternar_agachado()
	if i.gesto != "" and lio.estados.trocar(S.INTERACT, true):
		lio.animador.tocar(i.gesto)
		var s := lio.animador.duracao(i.gesto)
		await get_tree().create_timer(s * MOMENTO[i.gesto], false).timeout
		_pronto(i)
		await get_tree().create_timer(s * (0.92 - MOMENTO[i.gesto]), false).timeout
		if lio.estados.atual == S.INTERACT:
			lio.estados.trocar(S.IDLE, true)
	else:
		_pronto(i)


func _pronto(i: Interagivel) -> void:
	i.visto = true
	i.usado.emit()
