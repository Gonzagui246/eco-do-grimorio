## Estados do Lio e as trocas permitidas entre eles.
class_name PlayerStateMachine
extends Node

signal mudou(de: State, para: State)

enum State {
	IDLE, WALK, RUN, SPRINT, STOP, TURN, CROUCH,        # etapa 1
	DODGE, ATTACK_LIGHT, ATTACK_HEAVY, BLOCK, PARRY,    # etapa 3
	CAST, HIT, INTERACT, DEAD,                          # etapas 4 a 7
}

const LOCOMOCAO: Array[State] = [State.IDLE, State.WALK, State.RUN, State.SPRINT, State.STOP, State.TURN, State.CROUCH]
## Estados que só saem sozinhos (fim do golpe, da esquiva...) ou por estes caminhos.
const SAIDAS := {
	State.TURN: [State.IDLE, State.WALK, State.RUN, State.SPRINT, State.DODGE, State.HIT, State.DEAD],
	State.ATTACK_LIGHT: [State.ATTACK_LIGHT, State.ATTACK_HEAVY, State.DODGE, State.CAST, State.HIT, State.DEAD],
	State.ATTACK_HEAVY: [State.DODGE, State.HIT, State.DEAD],
	State.CAST: [State.HIT, State.DEAD],
	State.HIT: [State.HIT, State.DEAD],
	State.DODGE: [State.ATTACK_LIGHT, State.HIT, State.DEAD],
	State.DEAD: [],
}

var atual := State.IDLE
var tempo := 0.0            ## segundos no estado atual
var ritmo := 1.0            ## menor que 1 = gestos mais pesados (o gigante)


func _physics_process(dt: float) -> void:
	tempo += dt * ritmo


func pode(para: State) -> bool:
	return not SAIDAS.has(atual) or para in SAIDAS[atual]


## `fim` = o próprio estado terminou e está devolvendo o controle.
func trocar(para: State, fim := false) -> bool:
	if para == atual:
		return true
	if not fim and not pode(para):
		return false
	var de := atual
	atual = para
	tempo = 0.0
	mudou.emit(de, para)
	return true


func livre() -> bool:
	return atual in LOCOMOCAO


func nome() -> String:
	return State.keys()[atual]
