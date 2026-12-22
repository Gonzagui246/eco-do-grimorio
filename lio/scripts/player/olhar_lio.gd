## A cabeça do Lio procura o que importa: o inimigo, uma coisa que dá para usar, ou o lado para onde a câmera olha.
class_name OlharLio
extends SkeletonModifier3D

const LADO := 1.05                      ## até onde o pescoço vira, em radianos
const ALTO := 0.42

var lio: PlayerController
var _olha := Vector2.ZERO               ## [lado, alto] de agora
var _pescoco := -1
var _cabeca := -1
var _antes := 0


func _process_modification() -> void:
	var e := get_skeleton()
	if _cabeca < 0:
		_cabeca = e.find_bone("Head")
		_pescoco = e.find_bone("Neck")
	var agora := Time.get_ticks_msec()
	var dt := clampf((agora - _antes) / 1000.0, 0.0, 0.1) * Engine.time_scale
	_antes = agora
	_olha = _olha.lerp(_quer(), 1.0 - exp(-5.5 * dt))
	if _olha.length() < 0.004:
		return
	for par: Array in [[_pescoco, 0.38], [_cabeca, 0.62]]:
		var t := e.get_bone_global_pose(par[0])
		t.basis = Basis(Vector3.UP, _olha.x * par[1]) * Basis(Vector3.RIGHT, -_olha.y * par[1]) * t.basis
		e.set_bone_global_pose(par[0], t)


func _quer() -> Vector2:
	if not lio.controlavel or not lio.estados.livre() or lio.estados.atual == PlayerStateMachine.State.TURN:
		return Vector2.ZERO
	var d: Vector3
	var a := lio.encarando(10.0)
	var coisa: Interagivel = lio.get_node("InteractionComponent").alvo
	if a:
		d = a.global_position + Vector3.UP * 1.6 - (lio.global_position + Vector3.UP * 1.6)
	elif coisa:
		d = coisa.global_position - (lio.global_position + Vector3.UP * 1.6)
	else:
		d = -lio.camera.cam.global_basis.z
		if lio.velocidade_plana() > 4.5:
			d = Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	var lado := angle_difference(lio.rumo, atan2(d.x, d.z))
	if absf(lado) > 2.2:                # está atrás: ele não quebra o pescoço
		return Vector2.ZERO
	var alto := atan2(d.y, Vector2(d.x, d.z).length())
	return Vector2(clampf(lado, -LADO, LADO) * (1.0 if a or coisa else 0.75), clampf(alto, -ALTO, ALTO) * 0.8)
