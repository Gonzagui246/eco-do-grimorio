## O ar do Lio: esquivar e disparar gastam; parado ou andando ele volta. Sem ar, só depois de recuperar um pouco.
## Os números estão em MovementData (resources/player/movimento_lio.tres).
class_name Folego
extends Node

signal faltou                           ## tentou e não tinha ar

var lio: PlayerController
var ar := 100.0
var esgotado := false                   ## acabou: não dispara nem esquiva até passar do mínimo
var _descansa := 0.0


func pode(custo: float) -> bool:
	return livre() or not esgotado and ar >= custo


## O gigante de luz não se cansa.
func livre() -> bool:
	return lio.escala > 1.1


## Gasta de uma vez (uma esquiva). Devolve falso, e avisa, se não dá.
func gastar(custo: float) -> bool:
	if livre():
		return true
	if not pode(custo):
		faltou.emit()
		return false
	_tira(custo)
	return true


func _tira(quanto: float) -> void:
	ar = maxf(0.0, ar - quanto)
	_descansa = lio.dados.folego_descanso
	if ar < 1.0:
		esgotado = true


func encher() -> void:
	ar = lio.dados.folego
	esgotado = false


func _physics_process(dt: float) -> void:
	if livre():
		return
	if lio.estados.atual == PlayerStateMachine.State.SPRINT and lio.velocidade_plana() > lio.dados.correr:
		if lio.controlavel:
			_tira(lio.dados.folego_corrida * dt)
			if esgotado:
				faltou.emit()
		return
	_descansa -= dt
	if _descansa <= 0.0 and lio.estados.livre():
		ar = minf(lio.dados.folego, ar + lio.dados.folego_volta * Traje.vezes("folego_volta") * (1.0 if lio.velocidade_plana() < lio.dados.correr * 0.6 else 0.6) * dt)
	if ar >= lio.dados.folego_minimo:
		esgotado = false
