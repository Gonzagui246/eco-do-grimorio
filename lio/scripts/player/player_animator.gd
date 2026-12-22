## Monta a árvore de animação do Lio e a alimenta com a velocidade real do corpo.
## Cada ciclo dura 1 s e cobre PASSADA metros; a cadência sai da velocidade, então o pé não desliza.
class_name PlayerAnimator
extends AnimationTree

signal pisou(forca: float)

const PASSADA := {"andar": 1.36, "correr": 2.25, "disparar": 3.25, "agachado_andar": 1.02, "andar_tras": 1.0, "andar_esquerda": 0.72, "andar_direita": 0.72}
const CICLOS := ["parado", "agachado_parado", "andar", "correr", "disparar", "agachado_andar", "andar_tras", "andar_esquerda", "andar_direita"]
## Gestos de corpo inteiro: nome, segundos para entrar e para sair.
const GESTOS := [["parar", 0.10, 0.28], ["virar", 0.08, 0.20], ["golpe_1", 0.07, 0.25], ["golpe_2", 0.09, 0.25], ["golpe_3", 0.09, 0.30], ["golpe_forte", 0.10, 0.30],
	["esquiva", 0.05, 0.20], ["esquiva_tras", 0.05, 0.20], ["abaixar", 0.25, 0.30], ["alcancar", 0.25, 0.30], ["proteger", 0.20, 0.40], ["conjurar", 0.08, 0.28], ["apanhar", 0.05, 0.22], ["cair", 0.08, 0.40], ["acordar", 0.0, 0.40]]
const VEL := {"andar": 1.5, "correr": 3.5, "disparar": 5.4}

var _corpo: PlayerController
var _esqueleto: Skeleton3D
var _pe := {}
var _v := 0.0
var _lado := Vector2.ZERO


func preparar(c: PlayerController) -> void:
	_corpo = c
	var modelo := get_parent().get_node("CharacterModel")
	var tocador: AnimationPlayer = modelo.find_child("AnimationPlayer", true, false)
	_esqueleto = modelo.find_child("Skeleton3D", true, false)
	for n in CICLOS:
		tocador.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	anim_player = get_path_to(tocador)
	tree_root = _montar()
	active = true
	for p in ["LeftFoot", "RightFoot"]:
		_pe[p] = {"osso": _esqueleto.find_bone(p), "alto": false}


func _anima(n: String) -> AnimationNodeAnimation:
	var a := AnimationNodeAnimation.new()
	a.animation = n
	return a


func _montar() -> AnimationNodeBlendTree:
	var t := AnimationNodeBlendTree.new()
	# em pé, livre: andar -> correr -> disparar
	var livre := AnimationNodeBlendSpace1D.new()
	livre.min_space = 0.0
	livre.max_space = VEL.disparar
	livre.sync = true
	for n in VEL:
		livre.add_blend_point(_anima(n), VEL[n], -1, n)
	# em foco: anda em qualquer direção olhando para a frente
	var foco := AnimationNodeBlendSpace2D.new()
	foco.sync = true
	for par in [["andar", Vector2(0, 1)], ["andar_tras", Vector2(0, -1)], ["andar_esquerda", Vector2(-1, 0)], ["andar_direita", Vector2(1, 0)]]:
		foco.add_blend_point(_anima(par[0]), par[1], -1, par[0])
	t.add_node("livre", livre)
	t.add_node("foco", foco)
	t.add_node("parado", _anima("parado"))
	t.add_node("parado_foco", _anima("parado"))
	t.add_node("agachado_andar", _anima("agachado_andar"))
	t.add_node("agachado_parado", _anima("agachado_parado"))
	for n in ["livre", "foco", "agachado_andar"]:
		t.add_node("ritmo_" + n, AnimationNodeTimeScale.new())
		t.connect_node("ritmo_" + n, 0, n)
	for par in [["mexe_livre", "parado", "ritmo_livre"], ["mexe_foco", "parado_foco", "ritmo_foco"], ["mexe_agachado", "agachado_parado", "ritmo_agachado_andar"]]:
		var b := AnimationNodeBlend2.new()
		t.add_node(par[0], b)
		t.connect_node(par[0], 0, par[1])
		t.connect_node(par[0], 1, par[2])
	var modo := AnimationNodeTransition.new()
	modo.xfade_time = 0.28
	t.add_node("modo", modo)
	for n in ["livre", "foco", "agachado"]:
		modo.add_input(n)
	for i in 3:
		t.connect_node("modo", i, ["mexe_livre", "mexe_foco", "mexe_agachado"][i])
	# gestos de corpo inteiro por cima da locomoção
	var ultimo := "modo"
	for par in GESTOS:
		var o := AnimationNodeOneShot.new()
		o.fadein_time = par[1]
		o.fadeout_time = par[2]
		t.add_node(par[0], o)
		t.add_node(par[0] + "_anim", _anima(par[0]))
		t.connect_node(par[0], 0, ultimo)
		t.connect_node(par[0], 1, par[0] + "_anim")
		ultimo = par[0]
	t.connect_node("output", 0, ultimo)
	return t


func tocar(gesto: String) -> void:
	for g in GESTOS:
		if g[0] != gesto:
			_cancelar(g[0])
	set("parameters/%s/request" % gesto, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


## Interrompe qualquer gesto.
func soltar() -> void:
	for g in GESTOS:
		_cancelar(g[0])


func duracao(gesto: String) -> float:
	return (get_node(anim_player) as AnimationPlayer).get_animation(gesto).length


func _cancelar(gesto: String) -> void:
	if get("parameters/%s/active" % gesto):
		set("parameters/%s/request" % gesto, AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)


func _physics_process(dt: float) -> void:
	if not _corpo:
		return
	var k := 1.0 - exp(-12.0 * dt)
	_v = lerpf(_v, _corpo.velocidade_plana(), k)
	if _corpo.comando().length() > 0.1:
		_cancelar("parar")
	var foco := _corpo.em_foco()
	var modo := "agachado" if _corpo.agachado else ("foco" if foco else "livre")
	if get("parameters/modo/current_state") != modo:
		set("parameters/modo/transition_request", modo)
	# passada média entre os ciclos vizinhos, com os mesmos pesos da mistura
	var passada: float
	if _v < VEL.correr:
		passada = lerpf(PASSADA.andar, PASSADA.correr, clampf(inverse_lerp(VEL.andar, VEL.correr, _v), 0, 1))
	else:
		passada = lerpf(PASSADA.correr, PASSADA.disparar, clampf(inverse_lerp(VEL.correr, VEL.disparar, _v), 0, 1))
	set("parameters/livre/blend_position", clampf(_v, VEL.andar, VEL.disparar))
	set("parameters/ritmo_livre/scale", clampf(_v / passada, 0.55, 2.4))
	set("parameters/mexe_livre/blend_amount", smoothstep(0.12, 0.85, _v))
	var local := Basis(Vector3.UP, _corpo.rumo).inverse() * _corpo.velocity
	var d := Vector2(-local.x, local.z)
	_lado = _lado.lerp(d.normalized() if d.length() > 0.15 else _lado, k)
	set("parameters/foco/blend_position", _lado)
	var passo_foco := lerpf(PASSADA.andar_direita, PASSADA.andar if _lado.y > 0 else PASSADA.andar_tras, absf(_lado.y))
	set("parameters/ritmo_foco/scale", clampf(_v / passo_foco, 0.6, 2.2))
	set("parameters/mexe_foco/blend_amount", smoothstep(0.10, 0.7, _v))
	set("parameters/ritmo_agachado_andar/scale", clampf(_v / PASSADA.agachado_andar, 0.5, 1.6))
	set("parameters/mexe_agachado/blend_amount", smoothstep(0.08, 0.6, _v))
	_passos()


## O som sai quando o pé realmente encosta no chão.
func _passos() -> void:
	for p in _pe.values():
		var y := _esqueleto.get_bone_global_pose(p.osso).origin.y
		if y > 0.150:
			p.alto = true
		elif p.alto and y < 0.118:
			p.alto = false
			if _corpo.is_on_floor() and _v > 0.3:
				pisou.emit(clampf(_v / VEL.disparar, 0.12, 1.0) * (0.45 if _corpo.agachado else 1.0))
