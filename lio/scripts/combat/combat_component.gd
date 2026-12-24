## As duas armas do Lio (mãos e cajado), as sequências de botões, a troca entre elas, a esquiva e a vida.
## Cada coisa só funciona depois de liberada pela história.
## As fichas dos golpes estão em golpes.gd. Alvos: nós no grupo "alvo" com `levar_golpe(golpe, de_onde, dano, como)`.
class_name CombatComponent
extends Node

signal golpeou(golpe: String, acertos: int)
signal comecou_golpe(golpe: String, sequencia: String)
signal esquivou
signal esquiva_perfeita
signal apanhou(dano: int)
signal caiu
signal trocou_de_arma(arma: String)

const S := PlayerStateMachine.State
## fim = devolve o controle; golpe = a partir daqui um golpe sai por cima; entre livre_de e livre_ate nada o acerta.
## Quanto o corpo anda vem da animação (Deslocamento); quanto cansa, de MovementData.
const ESQUIVAS := {
	"esquiva_esq": {"fim": 0.50, "golpe": 0.30, "livre_de": 0.02, "livre_ate": 0.32},
	"esquiva_dir": {"fim": 0.50, "golpe": 0.30, "livre_de": 0.02, "livre_ate": 0.32},
	"esquiva_tras": {"fim": 0.54, "golpe": 0.34, "livre_de": 0.02, "livre_ate": 0.32},
	"esquiva": {"fim": 0.84, "golpe": 0.64, "livre_de": 0.04, "livre_ate": 0.52},
}
const TONTO := 0.46                     ## segundos sem controle ao levar um golpe
const NO_CHAO := 1.32                   ## o mesmo, quando o golpe o derruba
const TROCA := {"arma_cajado": "cajado", "arma_maos": "maos"}
const LEMBRA := 0.45                    ## um botão apertado cedo ainda vale por este tempo
const VOLTA_A_CORRENTE := 0.55          ## depois do fim de um golpe, a sequência ainda continua por este tempo
const CONTRA := 0.40                    ## depois da esquiva, o golpe rápido vira a resposta
const ADIANTA := 0.35                   ## segundos de recarga que cada acerto tira dos feitiços

var liberado := {"golpe": false, "golpe_forte": false, "esquivar": false}
var travado := false                    ## na caça e nos gestos do templo os botões servem a outra coisa
var intocavel := false                  ## durante a esquiva, nada acerta o Lio
var vida := 100.0
var acertos_seguidos := 0
var alvo: Node3D                        ## quem o Lio encara na luta
var VIDA: float:
	get: return Progresso.vida_maxima()
## A arma que está na mão. Sem o cajado (guardado nas costas, ou ainda não é dele), são as mãos; o gigante luta sempre com o cajado de luz.
var arma: String:
	get: return "cajado" if especial.ativo or not lio.luta_com_as_maos() else "maos"
var especial := EspecialLuz.new()       ## o mago gigante
const RITMO := {"cajado": 0.90, "maos": 1.12}
const PESO_DO_GOLPE := {"cajado": 1.15, "maos": 0.95}
var porte: float:                        ## quantas vezes mais longe os golpes chegam
	get: return EspecialLuz.ALCANCE if especial.ativo else 1.0
var _ileso_ha := 0.0                    ## segundos desde o último golpe levado
var _golpe := ""
var _sequencia := ""
var _bateu := 0                         ## quantos acertos da ficha já aconteceram
var _andou := 0                         ## quantos passos da ficha já foram dados
var _fim_do_golpe := 0.0
var _saiu_da_esquiva := INF
var _esquiva := "esquiva"               ## qual das quatro está em curso
var _olhava := Vector3.FORWARD          ## para onde ele olhava nela
var _sem_acerto := 0.0
var _pedido := ""
var _pedido_ha := 0.0
var _tonto := TONTO
var _parado_ate := 0
var _ritmo := 1.0                       ## tempo do mundo fora das pausas de impacto

@onready var lio: PlayerController = get_parent()
@onready var magia: MagicComponent = lio.get_node("MagicComponent")
@onready var rastro := RastroCajado.new()


func _ready() -> void:
	vida = VIDA
	rastro.combate = self
	rastro.name = "Rastro"
	lio.get_node("Equipment/Staff").add_child(rastro)
	var runas := RunasDoCajado.new()
	runas.lio = lio
	runas.name = "Runas"
	lio.get_node("Equipment/Staff/Cajado").add_child(runas)
	var corpo := MagiaNoCorpo.new()
	corpo.combate = self
	corpo.visual = lio.get_node("VisualRoot/CharacterModel")
	lio.add_child.call_deferred(corpo)
	especial.combate = self
	especial.name = "Especial"
	add_child(especial)


func liberar(qual: String) -> void:
	liberado[qual] = true


func _unhandled_input(e: InputEvent) -> void:
	if travado or not lio.controlavel or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and e is InputEventMouseButton:
		return
	# no controle, L1 seguro transforma os golpes no Feitiço
	var com_l1 := (e is InputEventJoypadButton or e is InputEventJoypadMotion) and Input.is_action_pressed("segura_magia")
	for a: String in ["golpe", "golpe_forte", "esquivar"]:
		if not e.is_action_pressed(a) or e is InputEventJoypadMotion and not Input.is_action_just_pressed(a):
			continue
		if com_l1 and a != "esquivar":
			magia.pedir()
		elif liberado[a]:
			pedir(a)
	if e.is_action_pressed("feitico"):
		magia.pedir()
	if e.is_action_pressed("especial"):
		especial.pedir()
	for a: String in TROCA:
		if e.is_action_pressed(a):
			pedir(a)
	if Progresso.poderes.size() > 1:
		var i := Progresso.poderes.find(Progresso.poder)
		if e.is_action_pressed("poder_seguinte"):
			Progresso.escolher((i + 1) % Progresso.poderes.size())
		elif e.is_action_pressed("poder_anterior"):
			Progresso.escolher(posmod(i - 1, Progresso.poderes.size()))
	if e.is_action_pressed("pocao") or (e.is_action_pressed("erva") and Input.is_action_pressed("segura_magia")):
		usar_erva("pocao")
	elif e.is_action_pressed("erva"):
		usar_erva()


func usar_erva(item := "erva") -> bool:
	var p: Dictionary = Progresso.PERTENCES[item]
	var cheio := vida >= VIDA if p.has("cura") else magia.recargas.values().all(func(s: float) -> bool: return s <= 0.0)
	if not p.usa or lio.estados.atual == S.DEAD or cheio or not Progresso.gastar(item):
		return false
	vida = minf(VIDA, vida + p.get("cura", 0.0))
	magia.adianta(p.get("recarrega", 0.0))
	Sons.tocar("cura", lio.global_position + Vector3.UP * 1.5, -4.0)
	var brilho := Efeitos.particulas(Vector3.UP * 0.9, 40, 1.4, Vector2(0.02, 0.02), Color(0.45, 1.0, 0.5), Color(0.1, 0.6, 0.2, 0.0), 0.9, 0.45, 5.0, Vector3(0, 0.8, 0))
	Efeitos.uma_vez(lio, brilho, 2.0)
	return true


func pedir(acao: String) -> void:
	_pedido = acao
	_pedido_ha = 0.0


## Há este botão guardado? Vazio = qualquer um.
func quer(acao: String) -> bool:
	return _pedido != "" and (acao == "" or _pedido == acao)


## O golpe em curso já acertou (ou ainda nem começou a cortar o ar): dá para emendar um feitiço.
func ja_bateu() -> bool:
	return _golpe == "" or _bateu > 0 or lio.estados.tempo < 0.10


func largar_golpe() -> void:
	_golpe = ""
	_pedido = ""
	_fim_do_golpe = 0.0
	intocavel = false
	lio.gesto_que_anda = ""
	lio.golpe_que_anda = false


## Um feitiço conta para a sequência como qualquer golpe.
func acertou_feitico(n: int) -> void:
	acertos_seguidos += n
	_sem_acerto = 0.0
	_congelar(0.05)


## O cajado pesa: cada golpe demora um pouco mais e bate mais forte. De mãos livres tudo sai mais depressa e mais fraco.
func _compasso() -> void:
	if especial.fase != EspecialLuz.F.COMUM:
		return                              # o Mago de Luz tem o ritmo dele
	var s := lio.estados.atual
	var r: float = RITMO[arma] if s in [S.ATTACK_LIGHT, S.ATTACK_HEAVY] or s == S.CAST and arma == "maos" else 1.0
	lio.estados.ritmo = r
	lio.animador.ritmo = r


func _physics_process(dt: float) -> void:
	_compasso()
	_pedido_ha += dt
	_ileso_ha += dt
	_sem_acerto += dt
	_saiu_da_esquiva += dt
	if _sem_acerto > 3.0:
		acertos_seguidos = 0
	if _ileso_ha > 7.0 and lio.estados.atual != S.DEAD:
		vida = minf(VIDA, vida + 5.0 * dt)
	# no meio de um golpe o próximo botão fica guardado até a hora da emenda
	if _pedido != "" and _pedido_ha > LEMBRA and _golpe == "":
		_pedido = ""
	_encarar()
	var t := lio.estados.tempo
	match lio.estados.atual:
		S.ATTACK_LIGHT, S.ATTACK_HEAVY:
			var g: Dictionary = Golpes.FICHAS[_golpe]
			if lio.golpe_que_anda:
				_levar(g, t)
			while not lio.golpe_que_anda and _andou < g.passos.size() and t >= g.passos[_andou][0]:
				_avancar(g.passos[_andou][1])
				_andou += 1
			while _bateu < g.acertos.size() and t >= g.acertos[_bateu]:
				_bateu += 1
				_acertar(g, _bateu == g.acertos.size())
			if t > g.acertos[0] - 0.17 and t < g.acertos[-1] + 0.06:
				_rebater(g)
			# a esquiva corta o golpe a partir do primeiro acerto; os outros botões, na hora da emenda
			if _pedido == "esquivar" and (_bateu > 0 or t < 0.12) or _pedido in TROCA and _bateu == g.acertos.size() or _pedido != "" and t >= g.emenda:
				_atender()
			elif t >= g.fim:
				_terminar()
		S.DODGE:
			var e: Dictionary = ESQUIVAS[_esquiva]
			intocavel = t > e.livre_de and t < e.livre_ate
			if t >= e.fim or t > e.golpe and _pedido in ["golpe", "golpe_forte", "arma_cajado", "arma_maos"]:
				_saiu_da_esquiva = 0.0
				_terminar()
		S.HIT:
			intocavel = false
			if t >= _tonto or _pedido == "esquivar" and t > _tonto * 0.62:
				_terminar()
		S.DEAD, S.CAST:
			pass
		_:
			intocavel = false
			_fim_do_golpe += dt
			if _fim_do_golpe > VOLTA_A_CORRENTE:
				_sequencia = ""
			if _pedido != "" and lio.estados.livre() and lio.controlavel and lio.is_on_floor():
				_atender()


## Quem está mais perto e acordado é quem o Lio encara; os bonecos só contam bem de perto.
func _encarar() -> void:
	if is_instance_valid(alvo) and alvo.is_in_group("criatura") and alvo.is_in_group("alvo") and _dist(alvo) < 10.0 * porte and Engine.get_physics_frames() % 20 != 0:
		return
	alvo = null
	var nota := INF
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		var d := _dist(a)
		if a.is_in_group("criatura") and d < 9.0 * porte and a.get("acordada") and d < nota:
			nota = d
			alvo = a


func _dist(a: Node3D) -> float:
	return Vector2(a.global_position.x - lio.global_position.x, a.global_position.z - lio.global_position.z).length()


func _terminar() -> void:
	intocavel = false
	_golpe = ""
	_fim_do_golpe = 0.0
	lio.gesto_que_anda = ""
	lio.golpe_que_anda = false
	lio.freio_da_acao = 14.0
	lio.estados.trocar(S.IDLE, true)
	if _pedido != "":
		_atender()


func _atender() -> void:
	var p := _pedido
	if p == "esquivar" and _saiu_da_esquiva < lio.dados.entre_esquivas:
		return                              # o corpo ainda assenta: o pedido espera
	_pedido = ""
	if lio.agachado:
		lio.alternar_agachado()
		if lio.agachado:
			return
	if p == "esquivar":
		_esquivar()
		return
	if p in TROCA:
		trocar_arma(TROCA[p])
		return
	if _sequencia == "":
		if _saiu_da_esquiva < CONTRA:
			_golpear(Golpes.SOLTOS[arma].esquiva, "L")
			return
		if lio.velocidade_plana() > lio.dados.correr * 1.12:
			_golpear(Golpes.SOLTOS[arma].corre, "L")
			return
	var r := Golpes.proximo(_sequencia, "L" if p == "golpe" else "P", Progresso.nivel_da(arma), arma)
	_golpear(r[0], r[1])


## Troca de arma. Diante de alguém ela já sai batendo, e a sequência continua com a outra; em paz é só o gesto de guardar ou puxar.
func trocar_arma(para: String) -> void:
	if para == arma or especial.fase != EspecialLuz.F.COMUM or not lio.pode_trocar_de_arma():
		return
	var gesto: String = Golpes.SOLTOS[para].troca
	var na_luta: bool = liberado.golpe and (lio.encarando(8.0) != null or _sequencia != "")
	lio.cajado_costas.levar(para == "maos", gesto if na_luta else "")
	trocou_de_arma.emit(para)
	if na_luta:
		_golpear(gesto, "L")


func _golpear(nome: String, sequencia: String) -> void:
	var g: Dictionary = Golpes.FICHAS[nome]
	_golpe = nome
	lio.gesto_que_anda = ""
	lio.golpe_que_anda = false
	_sequencia = sequencia
	_bateu = 0
	_andou = 0
	intocavel = false
	lio.estados.trocar(S.IDLE, true)
	lio.estados.trocar(S.ATTACK_HEAVY if sequencia.ends_with("P") else S.ATTACK_LIGHT, true)
	lio.animador.tocar(nome)
	for a: float in g.acertos:
		Sons.tocar(g.som, lio.global_position + Vector3.UP * 1.2, -8.0 if porte == 1.0 else -2.0, randf_range(0.92, 1.08) / sqrt(porte), maxf(0.01, a / RITMO[arma] - 0.20))
	# vira para o alvo mais próximo da direção pedida; sem alvo, golpeia para onde o jogador aponta
	var d := lio.comando()
	if d.length() < 0.1:
		d = Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	_mirado = _alvo_perto(d)
	if _mirado:
		d = _mirado.global_position - lio.global_position
	lio.virar_para(lio.global_position + d, true)
	_rumo_do_golpe = Vector3(d.x, 0, d.z).normalized()
	lio.freio_da_acao = 7.0
	if Deslocamento.tem(nome):
		lio.gesto_que_anda = nome
		lio.golpe_que_anda = true
		_levar(g, 0.0)
	comecou_golpe.emit(nome, sequencia)


var _mirado: Node3D
var _rumo_do_golpe := Vector3.FORWARD


## O corpo anda o que a animação anda, e assim o pé não escorrega. Diante de alguém o caminho estica ou encolhe,
## para o golpe chegar na distância certa.
func _levar(g: Dictionary, t: float) -> void:
	var anda := Deslocamento.frente(_golpe, t) * lio.passo()
	var v := anda
	if is_instance_valid(_mirado) and _mirado.is_in_group("alvo"):
		var ate := _mirado.global_position - lio.global_position
		ate.y = 0.0
		var sobra: float = ate.length() - g.get("perto", 1.0 if arma == "maos" else 1.5) * porte
		if _bateu < g.acertos.size():
			_rumo_do_golpe = ate.normalized()
			lio.virar_para(lio.global_position + ate)
			var falta: float = (Deslocamento.ate(_golpe, g.acertos[_bateu]) - Deslocamento.ate(_golpe, t)) * lio.passo()
			if sobra > falta:                   # longe: além do passo, um bote que chega junto com o golpe
				v += minf((sobra - falta) / maxf(g.acertos[_bateu] - t, 0.05), 8.5 * porte)
			else:
				v *= clampf(sobra / maxf(falta, 0.05), 0.0, 1.0)
		elif sobra < 0.0:
			v = minf(v, 0.0)
	lio.para_onde = _rumo_do_golpe * v


## O passo leva o Lio até o alvo, mas para antes de atropelar.
func _avancar(v: float) -> void:
	if is_instance_valid(_mirado) and _mirado.is_in_group("alvo"):
		var ate := _mirado.global_position - lio.global_position
		ate.y = 0.0
		_rumo_do_golpe = ate.normalized()
		lio.virar_para(lio.global_position + ate)
		v = minf(v * 1.35 * lio.passo(), maxf(0.0, (ate.length() - (0.98 if arma == "maos" else 1.25) * porte) * 5.0))
	lio.velocity = _rumo_do_golpe * v + Vector3(0, lio.velocity.y, 0)


## Com `magia`, também vê o que só o feitiço alcança (raízes, braseiros, resina), quando não há inimigo por perto.
func _alvo_perto(d: Vector3, longe := 4.2, com_magia := false) -> Node3D:
	var melhor: Node3D = null
	var nota := INF
	var coisas := com_magia and not get_tree().get_nodes_in_group("criatura").any(func(c: Node3D) -> bool: return c.is_in_group("alvo") and _dist(c) < 14.0)
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		if a.is_in_group("so_magia") and not coisas:
			continue
		var v := a.global_position - lio.global_position
		v.y = 0.0
		var ang := rad_to_deg(v.angle_to(d))
		if v.length() < longe * porte and ang < 100.0 and v.length() + ang * 0.025 < nota:
			nota = v.length() + ang * 0.025
			melhor = a
	return melhor


func _acertar(g: Dictionary, ultimo: bool) -> void:
	var frente := Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	var maos: bool = g.arma == "maos"
	var poder: Dictionary = {} if maos else Poderes.FICHAS.get(Progresso.poder, {})
	var cor: Color = rastro.cor
	var magico: float = rastro.magia
	var dano := roundi(g.dano * (1.0 + minf(acertos_seguidos, 12) * 0.02) * PESO_DO_GOLPE[g.arma] * (EspecialLuz.DANO[especial.nivel - 1] if especial.ativo else 1.0))
	var como := {"postura": g.postura * poder.get("postura", 1.0) * (Traje.vezes("postura_maos") if maos else 1.0), "ergue": g.get("ergue", 0.0), "empurra": g.get("empurra", 0.0), "arma": g.arma, "forte": g.dano >= 24 or g.efeito != "", "poder": ("maos" if magia.liberado else "") if maos else Progresso.poder}
	if especial.ativo:
		como.empurra += 5.0 if ultimo and g.dano >= 20 else 0.5
		como.poder = "luz"
	var n := 0
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		if a.is_in_group("so_magia"):
			continue
		var v := a.global_position - lio.global_position
		var alto := absf(v.y)
		v.y = 0.0
		if v.length() < (g.alcance + poder.get("alcance", 0.0)) * porte and alto < 2.6 * porte and rad_to_deg(v.angle_to(frente)) < g.abre * (1.0 if porte == 1.0 else 1.35):
			a.levar_golpe(_golpe, lio.global_position, dano, como)
			EfeitosGolpe.faisca(lio.get_parent(), a.global_position + Vector3.UP * 1.2 - v.normalized() * 0.35, v.normalized(), cor, clampf(dano / 22.0, 0.5, 1.8), magico)
			n += 1
	EfeitosGolpe.do_golpe(lio, g, frente, cor, magico, porte)
	if maos:
		EfeitosGolpe.soco(lio, _golpe, g, frente, n > 0, magico)
	if ultimo and g.dano >= 16 and n > 0:
		lio.pernas.abalar(-frente, 1.6)
	if n > 0:
		acertos_seguidos += n
		_sem_acerto = 0.0
		magia.adianta(ADIANTA * n)
		lio.camera.tremer(g.tremor)
		lio.camera.empurrar(g.tremor * 1.4)
		_congelar(g.pausa * (1.0 if ultimo else 0.6) * (1.25 if g.arma == "cajado" else 1.0))
	elif g.efeito in ["onda", "runas"]:
		lio.camera.tremer(g.tremor * 0.7)
	if ultimo and Golpes.MAGIA.has(_sequencia):
		Arremate.soltar(self, Golpes.MAGIA[_sequencia], n > 0)
	golpeou.emit(_golpe, n)


## Uma seta de sombra ao alcance do cajado em movimento volta para quem mandou.
func _rebater(g: Dictionary) -> void:
	var frente := Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	for a: Node3D in get_tree().get_nodes_in_group("projetil"):
		var v := a.global_position - lio.global_position
		v.y = 0.0
		if a.rebatida or v.length() > (g.alcance + 0.6) * porte or rad_to_deg(v.angle_to(frente)) > maxf(g.abre, 75.0):
			continue
		a.rebater(rastro.cor if rastro.magia > 0.0 else Color(1.0, 0.86, 0.66))
		EfeitosGolpe.faisca(lio.get_parent(), a.global_position, -v.normalized(), rastro.cor, 1.5, 1.0)
		Sons.tocar("rebate", a.global_position, 2.0)
		Diretor.esquivou_bem()
		_congelar(0.08)
		lio.camera.tremer(0.03)


## O Lio leva um golpe. Devolve falso se ele esquivou. `como`: derruba = vai ao chão.
func apanhar(dano: int, de_onde: Vector3, como := {}) -> bool:
	if lio.estados.atual == S.DEAD or not lio.controlavel:
		return false
	if especial.fase != EspecialLuz.F.COMUM:
		especial.levar(dano, de_onde)
		return false
	if intocavel:
		if lio.estados.atual == S.DODGE and _perfeita_ha < 0.0:
			_perfeita()
		return false
	dano = maxi(1, roundi(dano * Traje.vezes("dano")))
	vida = maxf(0.0, vida - dano)
	Diretor.levou(dano)
	_ileso_ha = 0.0
	_golpe = ""
	_sequencia = ""
	_pedido = ""
	acertos_seguidos = 0
	var d := lio.global_position - de_onde
	d.y = 0.0
	lio.virar_para(de_onde)
	lio.gesto_que_anda = ""
	lio.golpe_que_anda = false
	lio.freio_da_acao = 11.0
	lio.velocity = d.normalized() * (2.2 + dano * 0.07) + Vector3(0, lio.velocity.y, 0)
	lio.pernas.abalar(d.normalized(), 3.5 + dano * 0.10)
	lio.camera.tremer(0.02 + dano * 0.0012)
	_congelar(0.06)
	lio.estados.trocar(S.IDLE, true)
	if vida <= 0.0:
		lio.estados.trocar(S.DEAD, true)
		lio.animador.tocar("cair")
		Diretor.caiu()
		caiu.emit()
	else:
		lio.estados.trocar(S.HIT, true)
		_tonto = NO_CHAO if como.get("derruba", false) else TONTO
		if como.get("derruba", false):
			lio.animador.tocar("derrubado")
			lio.gesto_que_anda = "derrubado"
			lio.para_onde = d.normalized()
		else:
			lio.animador.tocar("apanhar")
	apanhou.emit(dano)
	return true


## Depois de cair: de pé e inteiro outra vez.
func reviver() -> void:
	especial.cancelar()
	vida = VIDA
	magia.recargas.clear()
	lio.folego.encher()
	lio.animador.soltar()
	lio.estados.trocar(S.IDLE, true)


## O tempo quase para no impacto, para o golpe ter peso.
func _congelar(s: float) -> void:
	_parado_ate = Time.get_ticks_msec() + int(s * 1000)
	Engine.time_scale = 0.06


var _perfeita_ha := -1.0                ## segundos (de relógio) que ainda faltam de câmera lenta


## Esquivou no último instante: o mundo desacelera e a resposta sai com tudo.
func _perfeita() -> void:
	_perfeita_ha = 0.9
	magia.adianta(3.0)
	Sons.tocar("luz_surge", Vector3.INF, -12.0, 1.5)
	Diretor.esquivou_bem()
	esquiva_perfeita.emit()


func _process(dt: float) -> void:
	var de_relogio := dt / maxf(Engine.time_scale, 0.01)
	if _perfeita_ha >= 0.0:
		_perfeita_ha -= de_relogio
	_ritmo = lerpf(1.0, 0.32, smoothstep(0.0, 0.25, _perfeita_ha))
	if _parado_ate > 0 and Time.get_ticks_msec() >= _parado_ate:
		_parado_ate = 0
	if _parado_ate == 0 and Engine.time_scale != _ritmo:
		Engine.time_scale = _ritmo


func _exit_tree() -> void:
	Engine.time_scale = 1.0


## Para onde ele olha ao esquivar: o inimigo que encara; correndo, o caminho; parado, a frente da câmera.
func _frente_da_esquiva() -> Vector3:
	var quem := lio.encarando(9.0)
	if quem != null:
		var p := quem.global_position - lio.global_position
		p.y = 0.0
		if p.length() > 0.1:
			return p.normalized()
	if _saiu_da_esquiva < 0.6:              # uma atrás da outra: continua olhando para o mesmo lado
		return _olhava
	if lio.velocidade_plana() > 2.4 or lio.comando().length() < 0.1:
		return Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	return -Vector3(sin(lio.camera.yaw), 0, cos(lio.camera.yaw))


## Passo curto para os lados ou para trás; para a frente ele rola por baixo, mais longe e mais caro.
func _esquivar() -> void:
	var d := lio.comando()
	var frente := _frente_da_esquiva()
	if d.length() < 0.1:
		d = -frente
	d = d.normalized()
	var ang := rad_to_deg(frente.signed_angle_to(d, Vector3.UP))        # + = para a esquerda dele
	var qual := "esquiva"
	if absf(ang) > 135.0:
		qual = "esquiva_tras"
	elif absf(ang) > 45.0:
		qual = "esquiva_esq" if ang > 0.0 else "esquiva_dir"
	if not lio.folego.gastar((lio.dados.folego_rolamento if qual == "esquiva" else lio.dados.folego_passo) * Traje.vezes("esquiva")):
		return
	_golpe = ""
	_sequencia = ""
	_esquiva = qual
	lio.estados.trocar(S.IDLE, true)
	lio.estados.trocar(S.DODGE, true)
	_olhava = d if qual == "esquiva" else frente
	lio.virar_para(lio.global_position + _olhava, true)
	lio.animador.tocar(qual)
	lio.gesto_que_anda = qual
	lio.para_onde = d
	Sons.tocar("assobio_2", lio.global_position + Vector3.UP, -14.0, 0.75)
	EfeitosGolpe.esquiva(lio, rastro.cor, rastro.magia)
	esquivou.emit()
