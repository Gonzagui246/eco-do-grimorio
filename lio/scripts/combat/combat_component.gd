## Golpes de cajado e esquiva. Cada um só funciona depois de liberado pela história.
## Alvos: nós no grupo "alvo" com o método `levar_golpe(golpe, de_onde)`.
class_name CombatComponent
extends Node

signal golpeou(golpe: String, acertos: int)
signal esquivou
signal apanhou(dano: int)
signal caiu

const S := PlayerStateMachine.State
## acerto e fim em segundos; passo = impulso para a frente (m/s); pausa = congelamento no impacto (s).
const GOLPES := {
	"golpe_1": {"acerto": 0.38, "emenda": 0.50, "fim": 0.74, "alcance": 1.75, "abre": 70.0, "passo": 2.6, "dano": 10, "pausa": 0.05, "tremor": 0.012, "som": "assobio_1"},
	"golpe_2": {"acerto": 0.35, "emenda": 0.50, "fim": 0.74, "alcance": 1.75, "abre": 75.0, "passo": 2.6, "dano": 10, "pausa": 0.05, "tremor": 0.012, "som": "assobio_2"},
	"golpe_3": {"acerto": 0.50, "emenda": 0.74, "fim": 0.92, "alcance": 1.85, "abre": 40.0, "passo": 3.0, "dano": 18, "pausa": 0.08, "tremor": 0.022, "som": "assobio_1"},
	"golpe_forte": {"acerto": 0.82, "emenda": 1.05, "fim": 1.25, "alcance": 2.0, "abre": 85.0, "passo": 3.6, "dano": 32, "pausa": 0.11, "tremor": 0.035, "som": "assobio_forte"},
}
const SEQUENCIA := ["golpe_1", "golpe_2", "golpe_3"]
const ESQUIVA := {"fim": 0.52, "velocidade": 7.2, "livre_de": 0.05, "livre_ate": 0.36}
const VIDA := 100.0
const TONTO := 0.50                     ## segundos sem controle ao levar um golpe
const LEMBRA := 0.35                    ## um botão apertado cedo ainda vale por este tempo

var liberado := {"golpe": false, "golpe_forte": false, "esquivar": false}
var intocavel := false                  ## durante a esquiva, nada acerta o Lio
var vida := VIDA
var _ileso_ha := 0.0                    ## segundos desde o último golpe levado
var _golpe := ""
var _bateu := false
var _pedido := ""
var _pedido_ha := 0.0
var _parado_ate := 0

@onready var lio: PlayerController = get_parent()
@onready var magia: MagicComponent = lio.get_node("MagicComponent")


func liberar(qual: String) -> void:
	liberado[qual] = true


func _unhandled_input(e: InputEvent) -> void:
	if not lio.controlavel or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and e is InputEventMouseButton:
		return
	for a: String in liberado:
		if liberado[a] and e.is_action_pressed(a):
			# mirando, o golpe leve vira feitiço
			if a == "golpe" and magia.liberado and lio.em_foco():
				magia.pedir()
			else:
				pedir(a)


func pedir(acao: String) -> void:
	_pedido = acao
	_pedido_ha = 0.0


func _physics_process(dt: float) -> void:
	_pedido_ha += dt
	_ileso_ha += dt
	if _ileso_ha > 7.0 and lio.estados.atual != S.DEAD:
		vida = minf(VIDA, vida + 7.0 * dt)
	if _pedido != "" and _pedido_ha > LEMBRA:
		_pedido = ""
	var t := lio.estados.tempo
	match lio.estados.atual:
		S.ATTACK_LIGHT, S.ATTACK_HEAVY:
			var g: Dictionary = GOLPES[_golpe]
			if not _bateu and t >= g.acerto:
				_bateu = true
				_acertar(g)
			if _pedido != "" and t >= g.emenda:
				_atender()
			elif t >= g.fim:
				_terminar()
		S.DODGE:
			intocavel = t > ESQUIVA.livre_de and t < ESQUIVA.livre_ate
			if t >= ESQUIVA.fim:
				_terminar()
		S.HIT:
			intocavel = false
			if t >= TONTO:
				_terminar()
		S.DEAD:
			pass
		_:
			intocavel = false
			if _pedido != "" and lio.estados.livre() and lio.controlavel and lio.is_on_floor():
				_atender()


func _terminar() -> void:
	intocavel = false
	_golpe = ""
	lio.freio_da_acao = 14.0
	lio.estados.trocar(S.IDLE, true)
	if _pedido != "":
		_atender()


func _atender() -> void:
	var p := _pedido
	_pedido = ""
	if lio.agachado:
		lio.alternar_agachado()
		if lio.agachado:
			return
	if p == "esquivar":
		_esquivar()
	elif p == "golpe_forte":
		_golpear("golpe_forte", S.ATTACK_HEAVY)
	else:
		_golpear(SEQUENCIA[(SEQUENCIA.find(_golpe) + 1) % 3], S.ATTACK_LIGHT)


func _golpear(nome: String, estado: PlayerStateMachine.State) -> void:
	var g: Dictionary = GOLPES[nome]
	_golpe = nome
	_bateu = false
	lio.estados.trocar(S.IDLE, true)
	lio.estados.trocar(estado, true)
	lio.animador.tocar(nome)
	Sons.tocar(g.som, lio.global_position + Vector3.UP * 1.2, -8.0, randf_range(0.92, 1.08), g.acerto - 0.20)
	# vira para o alvo mais próximo da direção pedida; sem alvo, golpeia para onde o jogador aponta
	var d := lio.comando()
	if d.length() < 0.1:
		d = Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	var a := _alvo_perto(d)
	var perto := INF
	if a:
		var ate := a.global_position - lio.global_position
		ate.y = 0.0
		perto = ate.length()
		d = ate
	lio.virar_para(lio.global_position + d)
	# o passo para antes de atropelar o alvo
	var passo: float = minf(g.passo, maxf(0.0, (perto - 1.15) * 4.0))
	lio.freio_da_acao = 5.5
	lio.velocity = d.normalized() * passo + Vector3(0, lio.velocity.y, 0)


func _alvo_perto(d: Vector3) -> Node3D:
	var melhor: Node3D = null
	var nota := INF
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		var v := a.global_position - lio.global_position
		v.y = 0.0
		var ang := rad_to_deg(v.angle_to(d))
		if v.length() < 3.2 and ang < 95.0 and v.length() + ang * 0.02 < nota:
			nota = v.length() + ang * 0.02
			melhor = a
	return melhor


func _acertar(g: Dictionary) -> void:
	var frente := Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	var n := 0
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		var v := a.global_position - lio.global_position
		v.y = 0.0
		if v.length() < g.alcance and rad_to_deg(v.angle_to(frente)) < g.abre:
			a.levar_golpe(_golpe, lio.global_position, g.dano)
			n += 1
	if n > 0:
		lio.camera.tremer(g.tremor)
		_congelar(g.pausa)
	golpeou.emit(_golpe, n)


## O Lio leva um golpe. Devolve falso se ele esquivou.
func apanhar(dano: int, de_onde: Vector3) -> bool:
	if intocavel or lio.estados.atual == S.DEAD or not lio.controlavel:
		return false
	vida = maxf(0.0, vida - dano)
	_ileso_ha = 0.0
	_golpe = ""
	_pedido = ""
	var d := lio.global_position - de_onde
	d.y = 0.0
	lio.virar_para(de_onde)
	lio.freio_da_acao = 11.0
	lio.velocity = d.normalized() * (2.2 + dano * 0.07) + Vector3(0, lio.velocity.y, 0)
	lio.camera.tremer(0.02 + dano * 0.0012)
	_congelar(0.06)
	lio.estados.trocar(S.IDLE, true)
	if vida <= 0.0:
		lio.estados.trocar(S.DEAD, true)
		lio.animador.tocar("cair")
		caiu.emit()
	else:
		lio.estados.trocar(S.HIT, true)
		lio.animador.tocar("apanhar")
	apanhou.emit(dano)
	return true


## Depois de cair: de pé e inteiro outra vez.
func reviver() -> void:
	vida = VIDA
	lio.animador.soltar()
	lio.estados.trocar(S.IDLE, true)


## O tempo quase para no impacto, para o golpe ter peso.
func _congelar(s: float) -> void:
	_parado_ate = Time.get_ticks_msec() + int(s * 1000)
	Engine.time_scale = 0.06


func _process(_dt: float) -> void:
	if _parado_ate > 0 and Time.get_ticks_msec() >= _parado_ate:
		_parado_ate = 0
		Engine.time_scale = 1.0


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _esquivar() -> void:
	var d := lio.comando()
	var tras := d.length() < 0.1
	if tras:
		d = -Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	else:
		lio.virar_para(lio.global_position + d)
	_golpe = ""
	lio.estados.trocar(S.IDLE, true)
	lio.estados.trocar(S.DODGE, true)
	lio.animador.tocar("esquiva_tras" if tras else "esquiva")
	lio.freio_da_acao = 13.0
	lio.velocity = d.normalized() * ESQUIVA.velocidade * (0.8 if tras else 1.0) + Vector3(0, lio.velocity.y, 0)
	Sons.tocar("assobio_2", lio.global_position + Vector3.UP, -14.0, 0.75)
	esquivou.emit()
