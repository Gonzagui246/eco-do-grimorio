## Monta a árvore de animação do Lio e a alimenta com a velocidade real do corpo.
## Cada ciclo dura 1 s e cobre PASSADA metros; a cadência sai da velocidade, então o pé não desliza.
class_name PlayerAnimator
extends AnimationTree

signal pisou(forca: float)

const PASSADA := {"andar": 1.62, "correr": 2.85, "disparar": 4.50, "agachado_andar": 1.30, "andar_tras": 1.05, "andar_esquerda": 0.74, "andar_direita": 0.74}        ## as mesmas de blender/lio_captura.py
const CICLOS := ["cansado", "solto_cansado", "solto_parado", "solto_andar", "solto_correr", "solto_disparar", "bracada", "machado_pronto", "lanca_mira", "sentado_fogo", "assa", "guarda", "maos_guarda", "parado", "agachado_parado", "andar", "correr", "disparar", "agachado_andar", "andar_tras", "andar_esquerda", "andar_direita"]
## Gestos de corpo inteiro: nome, segundos para entrar e para sair.
const GESTOS := [["ajeita", 0.45, 0.45], ["testa", 0.40, 0.45], ["ombros", 0.40, 0.45], ["parar", 0.08, 0.22], ["virar", 0.05, 0.16],
	["m_jabe", 0.05, 0.18], ["m_direto", 0.05, 0.20], ["m_gancho", 0.06, 0.24], ["m_chute", 0.06, 0.24], ["m_giro", 0.06, 0.26], ["m_lado", 0.06, 0.24], ["m_meia", 0.06, 0.24],
	["m_chao", 0.07, 0.28], ["m_corre", 0.05, 0.24], ["m_esquiva", 0.05, 0.24], ["m_sobe", 0.06, 0.24], ["f_rajada", 0.05, 0.24], ["f_explosao", 0.07, 0.30], ["f_cajado", 0.06, 0.24],
	["embainha", 0.06, 0.22], ["saque", 0.05, 0.24], ["derrubado", 0.05, 0.30],
	["golpe_1", 0.06, 0.24], ["golpe_2", 0.08, 0.24], ["golpe_3", 0.08, 0.28], ["golpe_forte", 0.08, 0.28],
	["giro", 0.07, 0.24], ["ascende", 0.07, 0.24], ["queda", 0.08, 0.28], ["finca", 0.08, 0.30], ["estocada", 0.06, 0.22], ["agulhas", 0.06, 0.24],
	["moinho", 0.07, 0.24], ["investida", 0.06, 0.22], ["contra", 0.05, 0.24], ["palma", 0.06, 0.24],
	["conj_chama", 0.08, 0.28], ["conj_peso", 0.08, 0.30], ["conj_travessia", 0.05, 0.22], ["conj_voz", 0.08, 0.30], ["chama", 0.20, 0.35], ["chama_luta", 0.08, 0.30], ["peso", 0.20, 0.35], ["peso_luta", 0.08, 0.30], ["cheia", 0.20, 0.35], ["cheia_luta", 0.08, 0.30],
	["voz", 0.20, 0.35], ["voz_luta", 0.08, 0.30], ["mago", 0.20, 0.35], ["mago_luta", 0.10, 0.35],
	["esquiva", 0.09, 0.22], ["esquiva_tras", 0.07, 0.22], ["esquiva_esq", 0.07, 0.22], ["esquiva_dir", 0.07, 0.22], ["abaixar", 0.25, 0.30], ["alcancar", 0.25, 0.30], ["proteger", 0.20, 0.40], ["conjurar", 0.08, 0.28], ["apanhar", 0.05, 0.22], ["cair", 0.08, 0.40], ["acordar", 0.0, 0.40], ["rachar", 0.10, 0.25], ["acender", 0.30, 0.35],
	["arremesso", 0.06, 0.28], ["talhar", 0.30, 0.35], ["come_carne", 0.35, 0.35], ["fogo_peito", 0.22, 0.30], ["fogo_circulo", 0.20, 0.30], ["fogo_palma", 0.10, 0.30], ["feitico", 0.25, 0.35], ["queimou", 0.15, 0.35], ["abafa", 0.10, 0.30],
	["guardar", 0.16, 0.34], ["puxar", 0.22, 0.26], ["cortar", 0.30, 0.30], ["mexer", 0.40, 0.45], ["comer", 0.40, 0.45], ["cortar_raiz", 0.30, 0.30], ["mexer_colher", 0.40, 0.45], ["comer_colher", 0.40, 0.45]]
const CONJURACOES := ["conjuras_lio", "mesa_lio"]
const DESCANSO := Vector2(6.0, 12.0)    ## parado este tempo, ele olha em volta, ajusta a correia ou testa o peso do cajado
## Ossos que mudam quando o Lio não leva o cajado, e quando carrega lenha.
const BRACO := ["Shoulder", "UpperArm", "LowerArm", "Hand", "Index", "Middle", "Ring", "Little", "Thumb"]
const VEL := {"andar": 1.65, "correr": 3.7, "disparar": 6.2}

var _corpo: PlayerController
var _esqueleto: Skeleton3D
var _pe := {}
var _v := 0.0
var _lado := 1.0
var maos_livres := 0.0                  ## 1 = sem cajado: o braço direito balança solto
var bracada := 0.0                      ## 1 = carregando lenha nos dois braços
var machado := 0.0                      ## 1 = parado diante do cepo, com o machado nas mãos
var ritmo := 1.0                        ## velocidade de todas as animações; o gigante se mexe mais devagar
var mira := 0.0                         ## 1 = braços erguidos com a lança, prontos para arremessar
var _parado_ha := 0.0
var _proximo_descanso := 5.0
var _descanso := ""                     ## o último jeito de ficar parado
var _misturas := {}
var _trilhas: Array[NodePath] = []
var emenda := EmendaPose.new()           ## a passagem de um gesto para o outro


func preparar(c: PlayerController) -> void:
	_corpo = c
	var modelo := get_parent().get_node("CharacterModel")
	var tocador: AnimationPlayer = modelo.find_child("AnimationPlayer", true, false)
	_esqueleto = modelo.find_child("Skeleton3D", true, false)
	_esqueleto.add_child(emenda)
	_esqueleto.move_child(emenda, 0)            # antes do olhar e das pernas
	_conjuracoes(tocador)
	for n in CICLOS:
		tocador.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	var a := tocador.get_animation("solto_andar")
	for i in a.get_track_count():
		if not a.track_get_path(i) in _trilhas:
			_trilhas.append(a.track_get_path(i))
	anim_player = get_path_to(tocador)
	tree_root = _montar()
	callback_mode_process = ANIMATION_CALLBACK_MODE_PROCESS_MANUAL      # quem avança é _physics_process: trocar o modo no meio recomeçaria o gesto
	active = true
	for p in ["LeftFoot", "RightFoot"]:
		_pe[p] = {"osso": _esqueleto.find_bone(p), "alto": false}


## Corpo e mãos das conjurações novas: cada uma vem no seu arquivo, feita no Blender sobre o mesmo esqueleto (blender/conjuracoes/).
func _conjuracoes(tocador: AnimationPlayer) -> void:
	var minhas := tocador.get_animation_library("")
	for arq: String in CONJURACOES:
		var cena: Node = load("res://assets/conjuracoes/%s.glb" % arq).instantiate()
		var de: AnimationPlayer = cena.find_child("AnimationPlayer", true, false)
		for n in de.get_animation_list():
			if not minhas.has_animation(n):
				minhas.add_animation(n, de.get_animation(n))
		cena.free()


func _anima(n: String) -> AnimationNodeAnimation:
	var a := AnimationNodeAnimation.new()
	a.animation = n
	return a


## Mistura que só mexe nos braços dos lados pedidos.
func _so_bracos(lados: Array, com_a_arma := false) -> AnimationNodeBlend2:
	var b := AnimationNodeBlend2.new()
	b.sync = true
	b.filter_enabled = true
	for t in _trilhas:
		var osso := t.get_concatenated_subnames()
		if com_a_arma and osso == "Cajado":
			b.set_filter_path(t, true)
		for l: String in lados:
			if osso.begins_with(l) and BRACO.any(func(p: String) -> bool: return osso.trim_prefix(l).begins_with(p)):
				b.set_filter_path(t, true)
	return b


func _montar() -> AnimationNodeBlendTree:
	var t := AnimationNodeBlendTree.new()
	# em pé, livre: andar -> correr -> disparar
	var livre := AnimationNodeBlendSpace1D.new()
	livre.min_space = 0.0
	livre.max_space = VEL.disparar
	livre.sync = true
	for n in VEL:
		livre.add_blend_point(_anima(n), VEL[n], -1, n)
	# em foco o tronco olha para a frente e o quadril vira para o caminho (PernasLio): basta a passada de ida, a corrida e a de recuo
	var foco := AnimationNodeBlendSpace1D.new()
	foco.min_space = -1.0
	foco.max_space = 2.0
	foco.sync = true
	for par in [["andar_tras", -1.0], ["andar", 1.0], ["correr", 2.0]]:
		foco.add_blend_point(_anima(par[0]), par[1], -1, par[0])
	var livre_solto := AnimationNodeBlendSpace1D.new()
	livre_solto.min_space = 0.0
	livre_solto.max_space = VEL.disparar
	livre_solto.sync = true
	for n in VEL:
		livre_solto.add_blend_point(_anima("solto_" + n), VEL[n], -1, n)
	t.add_node("livre_cajado", livre)
	t.add_node("livre_solto", livre_solto)
	t.add_node("livre", _so_bracos(["Right"]))
	t.connect_node("livre", 0, "livre_cajado")
	t.connect_node("livre", 1, "livre_solto")
	t.add_node("foco", foco)
	t.add_node("parado_cajado", _anima("parado"))
	t.add_node("parado_solto", _anima("solto_parado"))
	t.add_node("parado", _so_bracos(["Right"]))
	t.connect_node("parado", 0, "parado_cajado")
	t.connect_node("parado", 1, "parado_solto")
	t.add_node("parado_foco", _anima("parado"))
	# sem ar, ele se curva sobre o cajado
	t.add_node("cansado_cajado", _anima("cansado"))
	t.add_node("cansado_solto", _anima("solto_cansado"))
	t.add_node("cansado", AnimationNodeBlend2.new())
	t.connect_node("cansado", 0, "cansado_cajado")
	t.connect_node("cansado", 1, "cansado_solto")
	t.add_node("cansa", AnimationNodeBlend2.new())
	t.connect_node("cansa", 0, "parado")
	t.connect_node("cansa", 1, "cansado")
	# diante de um inimigo o descanso vira postura de luta
	for n in ["parado", "parado_foco"]:
		t.add_node(n + "_guarda_cajado", _anima("guarda"))
		t.add_node(n + "_guarda_maos", _anima("maos_guarda"))
		t.add_node(n + "_guarda_anim", AnimationNodeBlend2.new())
		t.connect_node(n + "_guarda_anim", 0, n + "_guarda_cajado")
		t.connect_node(n + "_guarda_anim", 1, n + "_guarda_maos")
		t.add_node(n + "_guarda", AnimationNodeBlend2.new())
		t.connect_node(n + "_guarda", 0, "cansa" if n == "parado" else n)
		t.connect_node(n + "_guarda", 1, n + "_guarda_anim")
	t.add_node("agachado_andar", _anima("agachado_andar"))
	t.add_node("agachado_parado", _anima("agachado_parado"))
	for n in ["livre", "foco", "agachado_andar"]:
		t.add_node("ritmo_" + n, AnimationNodeTimeScale.new())
		t.connect_node("ritmo_" + n, 0, n)
	for par in [["mexe_livre", "parado_guarda", "ritmo_livre"], ["mexe_foco", "parado_foco_guarda", "ritmo_foco"], ["mexe_agachado", "agachado_parado", "ritmo_agachado_andar"]]:
		var b := AnimationNodeBlend2.new()
		t.add_node(par[0], b)
		t.connect_node(par[0], 0, par[1])
		t.connect_node(par[0], 1, par[2])
	var modo := AnimationNodeTransition.new()
	modo.xfade_time = 0.28
	t.add_node("modo", modo)
	for n in ["livre", "foco", "agachado"]:
		modo.add_input(n)
	# diante de alguém, a arma (ou os punhos) fica erguida enquanto ele anda em volta
	t.add_node("punhos_cajado", _anima("guarda"))
	t.add_node("punhos_maos", _anima("maos_guarda"))
	t.add_node("punhos_anim", AnimationNodeBlend2.new())
	t.connect_node("punhos_anim", 0, "punhos_cajado")
	t.connect_node("punhos_anim", 1, "punhos_maos")
	t.add_node("punhos", _so_bracos(["Left", "Right"], true))
	t.connect_node("punhos", 0, "mexe_foco")
	t.connect_node("punhos", 1, "punhos_anim")
	for i in 3:
		t.connect_node("modo", i, ["mexe_livre", "punhos", "mexe_agachado"][i])
	t.add_node("bracada_anim", _anima("bracada"))
	t.add_node("bracos", _so_bracos(["Left", "Right"]))
	t.connect_node("bracos", 0, "modo")
	t.connect_node("bracos", 1, "bracada_anim")
	t.add_node("pronto_anim", _anima("machado_pronto"))
	t.add_node("pronto", AnimationNodeBlend2.new())
	t.add_node("mira_anim", _anima("lanca_mira"))
	t.add_node("mira", _so_bracos(["Left", "Right"], true))
	t.connect_node("mira", 0, "bracos")
	t.connect_node("mira", 1, "mira_anim")
	t.connect_node("pronto", 0, "mira")
	t.connect_node("pronto", 1, "pronto_anim")
	# gestos de corpo inteiro por cima da locomoção
	var ultimo := "pronto"
	for par in GESTOS:
		var o := AnimationNodeOneShot.new()
		o.fadein_time = 0.0                         # quem suaviza a entrada é EmendaPose
		o.fadeout_time = par[2]
		if par[0] in ["guardar", "puxar"]:          # só o tronco e o braço direito: dá para guardar o cajado andando
			o.filter_enabled = true
			for trilha in _trilhas:
				var osso := trilha.get_concatenated_subnames()
				if osso in ["Cajado", "Spine", "Chest", "UpperChest", "Neck", "Head"] or (osso.begins_with("Right") and BRACO.any(func(p: String) -> bool: return osso.trim_prefix("Right").begins_with(p))):
					o.set_filter_path(trilha, true)
		t.add_node(par[0], o)
		t.add_node(par[0] + "_anim", _anima(par[0]))
		t.connect_node(par[0], 0, ultimo)
		t.connect_node(par[0], 1, par[0] + "_anim")
		ultimo = par[0]
	t.connect_node("output", 0, ultimo)
	return t


func tocar(gesto: String) -> void:
	var entra := 0.2
	for g in GESTOS:
		if g[0] == gesto:
			entra = clampf(g[1] * 2.6, 0.15, 0.9)
		elif get("parameters/%s/active" % g[0]):
			set("parameters/%s/request" % g[0], AnimationNodeOneShot.ONE_SHOT_REQUEST_ABORT)
	set("parameters/%s/request" % gesto, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	if active and is_inside_tree():
		advance(0.0)                            # a pose nova já vale: a diferença até ela é medida agora
	emenda.emendar(entra)


## Postura de corpo inteiro em que ele fica enquanto `machado` vale 1: "machado_pronto", "sentado_fogo"...
func postura(nome: String) -> void:
	((tree_root as AnimationNodeBlendTree).get_node("pronto_anim") as AnimationNodeAnimation).animation = nome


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
	_v = lerpf(_v, _corpo.velocidade_plana() / _corpo.escala, k)          # num corpo maior, a mesma passada cobre mais chão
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
	set("parameters/livre_cajado/blend_position", clampf(_v, VEL.andar, VEL.disparar))
	set("parameters/livre_solto/blend_position", clampf(_v, VEL.andar, VEL.disparar))
	var guarda := 1.0 if _corpo.encarando() and _corpo.controlavel and (maos_livres < 0.5 or _corpo.luta_com_as_maos()) else 0.0
	_descansar(dt, guarda)
	mira = 1.0 if _corpo.lanca and foco else 0.0
	for par in [["mira", mira], ["livre", maos_livres], ["parado", maos_livres], ["cansado", maos_livres], ["cansa", 1.0 if _corpo.folego.esgotado else 0.0], ["bracos", bracada], ["pronto", machado], ["parado_guarda", guarda], ["parado_foco_guarda", guarda],
		["parado_guarda_anim", maos_livres], ["parado_foco_guarda_anim", maos_livres], ["punhos_anim", maos_livres], ["punhos", guarda]]:
		_misturas[par[0]] = move_toward(_misturas.get(par[0], 0.0), par[1], dt * 4.5)
		set("parameters/%s/blend_amount" % par[0], smoothstep(0.0, 1.0, _misturas[par[0]]))
	set("parameters/ritmo_livre/scale", clampf(_v / passada, 0.55, 2.4) / ritmo)
	set("parameters/mexe_livre/blend_amount", smoothstep(0.12, 0.85, _v))
	var tras := _corpo.pernas.de_costas
	_lado = lerpf(_lado, -1.0 if tras else 1.0 + smoothstep(1.9, 3.2, _v), k)
	set("parameters/foco/blend_position", _lado)
	var passo_foco: float = PASSADA.andar_tras if tras else lerpf(PASSADA.andar, PASSADA.correr, clampf(_lado - 1.0, 0.0, 1.0))
	set("parameters/ritmo_foco/scale", clampf(_v / passo_foco, 0.6, 2.2) / ritmo)
	set("parameters/mexe_foco/blend_amount", smoothstep(0.10, 0.7, _v))
	set("parameters/ritmo_agachado_andar/scale", clampf(_v / PASSADA.agachado_andar, 0.5, 1.6))
	set("parameters/mexe_agachado/blend_amount", smoothstep(0.08, 0.6, _v))
	if active:
		advance(dt * ritmo)
	_passos()


## Parado e em paz, ele está atento: olha em volta, ajusta a correia, testa o peso do cajado, solta os ombros.
func _descansar(dt: float, guarda: float) -> void:
	var quieto := _corpo.controlavel and guarda < 0.5 and _v < 0.1 and _corpo.estados.atual == PlayerStateMachine.State.IDLE and bracada < 0.5 and machado < 0.5
	_parado_ha = _parado_ha + dt if quieto else 0.0
	if not quieto:
		if _descanso != "":
			_cancelar(_descanso)
			_descanso = ""
	elif _parado_ha > _proximo_descanso:
		var antes := _descanso
		var quais := (["ajeita", "ombros"] if maos_livres > 0.5 else ["ajeita", "testa", "ombros"]).filter(func(n: String) -> bool: return n != antes)
		_descanso = quais.pick_random()
		_parado_ha = -duracao(_descanso)
		_proximo_descanso = randf_range(DESCANSO.x, DESCANSO.y)
		set("parameters/%s/request" % _descanso, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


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
