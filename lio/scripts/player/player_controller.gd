## PlayerController: movimentação, corrida, direção do corpo e ligação com a câmera.
class_name PlayerController
extends CharacterBody3D

const S := PlayerStateMachine.State

@export var dados: MovementData

@onready var estados: PlayerStateMachine = $StateMachine
@onready var visual: Node3D = $VisualRoot
@onready var animador: PlayerAnimator = $VisualRoot/AnimationTree
@onready var camera: CameraController = $CameraPivot
@onready var colisao: CollisionShape3D = $CollisionShape3D

var controlavel := true                 ## cutscenes e diálogos desligam
var agachado := false
var rumo := 0.0                         ## para onde o corpo aponta (radianos)
var giro_atual := 0.0
var freio_da_acao := 14.0               ## quanto o impulso de um golpe ou esquiva se perde, em m/s²
var caminho: Array[Vector3] = []        ## nas cutscenes, por onde o Lio anda sozinho
var levando: Node3D                     ## braçada de lenha nos braços: anda devagar, sem correr nem agachar
var lanca: Node3D                       ## na mão direita, no lugar do cajado: mira com o botão direito, mesmo agachado
var escala := 1.0                       ## tamanho do corpo; no especial ele cresce até virar o gigante
var folego := Folego.new()              ## o ar: esquivar e disparar gastam
var golpe_que_anda := false             ## o gesto que anda é um golpe ou um feitiço, e quem o faz diz a velocidade
var guia := Callable()                  ## no sonho, a mão da mãe: recebe a direção pedida e devolve a que vale
var gesto_que_anda := ""                ## este gesto leva o corpo junto, na direção de `para_onde`
var para_onde := Vector3.FORWARD
var cajado_costas: CajadoCostas
var pernas := PernasLio.new()           ## quadril, chão embaixo dos pés e trancos no corpo
var _v_antes := 0.0
var _embalo_quadro := 0
var _embalo := 0.0                      ## a velocidade que o corpo está fazendo força para ter
var _pende := 0.0                       ## inclinação à frente ou para trás, em radianos
var _deita := 0.0
var virou_luz := 0.0                    ## 1 = o corpo comum sumiu dentro do corpo de luz
var _capsula: CapsuleShape3D
var _rumo_alvo := 0.0
var _andar_travado := false


func _enter_tree() -> void:
	Controles.registrar()


func _ready() -> void:
	_capsula = colisao.shape.duplicate()
	colisao.shape = _capsula
	_altura(dados.altura_em_pe)
	rumo = visual.global_rotation.y
	_rumo_alvo = rumo
	rotation = Vector3.ZERO             # só o visual gira; o corpo de colisão fica reto
	visual.basis = Basis(Vector3.UP, rumo)
	folego.lio = self
	folego.name = "Folego"
	add_child(folego)
	camera.preparar(self)
	animador.preparar(self)
	var olhar := OlharLio.new()
	olhar.lio = self
	pernas.lio = self
	var esqueleto: Skeleton3D = visual.find_child("Skeleton3D", true, false)
	esqueleto.add_child(pernas)
	esqueleto.add_child(olhar)
	cajado_costas = CajadoCostas.new()
	cajado_costas.lio = self
	cajado_costas.name = "CajadoCostas"
	add_child(cajado_costas)


func _unhandled_input(e: InputEvent) -> void:
	if not controlavel:
		return
	if e.is_action_pressed("agachar") and not levando and escala < 1.1:
		alternar_agachado()
	elif e.is_action_pressed("andar"):
		_andar_travado = not _andar_travado


func em_foco() -> bool:
	return controlavel and (not agachado or lanca != null) and not levando and Input.is_action_pressed("foco")


func velocidade_plana() -> float:
	return Vector2(velocity.x, velocity.z).length()


## Quanto o tamanho pesa no andar: o gigante cobre mais chão, mas a passada é lenta.
func passo() -> float:
	return 1.0 + (escala - 1.0) * 0.13


## Sem cajado na mão e já sabendo lutar: os punhos sobem diante de alguém.
func luta_com_as_maos() -> bool:
	return cajado_costas != null and (cajado_costas.guardado or not $Equipment/Staff/Cajado.visible)


## Nem com os braços cheios, nem com outra coisa na mão, nem antes de o cajado ser dele.
func pode_trocar_de_arma() -> bool:
	return levando == null and lanca == null and animador.machado < 0.1 and $Equipment/Staff/Cajado.visible


## Metros do centro do Lio até onde o corpo dele termina, além do tamanho comum: os monstros param na barra do manto.
func sobra() -> float:
	return maxf(0.0, escala - 1.0) * 0.55


## Direção pedida pelo jogador, relativa à câmera; o tamanho vem do analógico.
func comando() -> Vector3:
	if not controlavel:
		return _seguir_caminho()
	var i := Input.get_vector("mover_esq", "mover_dir", "mover_frente", "mover_tras")
	var d := (Basis(Vector3.UP, camera.yaw) * Vector3(i.x, 0, i.y)).limit_length(1.0)
	return guia.call(d) if guia.is_valid() else d


## Usado pelas cutscenes: anda devagar até cada ponto de `caminho`.
func _seguir_caminho() -> Vector3:
	while not caminho.is_empty():
		var d := caminho[0] - global_position
		d.y = 0.0
		if d.length() > 0.18:
			return d.normalized() * 0.5
		caminho.pop_front()
	return Vector3.ZERO


## Vira o corpo para um ponto do mundo, sem sair do lugar.
## `ja` = quase de uma vez, para o começo de um golpe.
func virar_para(p: Vector3, ja := false) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		_rumo_alvo = atan2(d.x, d.z)
		if ja:
			rumo = lerp_angle(rumo, _rumo_alvo, 0.65)


## O inimigo que ele encara, se estiver perto o bastante para mudar a postura.
func encarando(longe := 7.0) -> Node3D:
	var a: Variant = $CombatComponent.alvo          # pode ter acabado de se desfazer
	return a if is_instance_valid(a) and not levando and a.global_position.distance_to(global_position) < longe else null


func _physics_process(dt: float) -> void:
	if estados.livre():
		_locomover(comando(), dt)
	elif gesto_que_anda != "":
		# num golpe ou feitiço, `para_onde` já traz a velocidade; na esquiva, só a direção
		var v := para_onde * (1.0 if golpe_que_anda else Deslocamento.rapidez(gesto_que_anda, estados.tempo) * passo()) * estados.ritmo
		velocity = Vector3(v.x, velocity.y, v.z)
	else:
		_acelerar(Vector3.ZERO, freio_da_acao, dt)
	if is_on_floor() and velocity.y <= 0.0:
		velocity.y = -1.0
	else:
		velocity.y -= dados.gravidade * dt
	move_and_slide()
	_girar(dt)


func _locomover(d: Vector3, dt: float) -> void:
	var plana := Vector3(velocity.x, 0, velocity.z)
	var v := plana.length()
	var forca := d.length()

	if estados.atual == S.TURN:
		if v > dados.vira_a and forca > 0.1 and rad_to_deg(plana.angle_to(d)) > 70.0:
			_acelerar(Vector3.ZERO, dados.freio * 1.25, dt)
			return
		estados.trocar(S.RUN if forca > 0.1 else S.IDLE, true)

	if forca < 0.1:
		_embalo = v
		if not agachado and escala < 1.1 and v > dados.velocidade_parada and estados.atual in [S.RUN, S.SPRINT]:
			estados.trocar(S.STOP)
		elif agachado:
			estados.trocar(S.CROUCH)
		elif estados.atual != S.STOP or v < 0.15:
			estados.trocar(S.IDLE)
		_acelerar(Vector3.ZERO, dados.freio, dt)
		if em_foco():
			_olhar_na_luta()
		elif encarando():
			virar_para(encarando().global_position)
		return

	if em_foco():
		estados.trocar(S.CROUCH if agachado else S.WALK)
		_olhar_na_luta()
		var recuo := lerpf(1.0, 0.72, smoothstep(0.2, 0.9, -Vector3(sin(rumo), 0, cos(rumo)).dot(d.normalized())))
		_acelerar(d * (dados.agachado * 0.7 if agachado else dados.foco * recuo) * passo() * (1.25 if encarando() else 1.0), dados.na_luta, dt)
		return

	if not agachado and escala < 1.1 and v > dados.velocidade_minima and rad_to_deg(plana.angle_to(d)) > dados.angulo_meia_volta:
		estados.trocar(S.TURN)
		return

	var alvo := dados.correr
	if agachado:
		alvo = dados.agachado
		estados.trocar(S.CROUCH)
	elif levando:
		alvo = dados.andar * 0.92
		estados.trocar(S.WALK)
	elif Input.is_action_pressed("disparar") and forca > 0.6 and not folego.esgotado:
		alvo = dados.disparar
		estados.trocar(S.SPRINT)
	elif _andar_travado or forca < 0.55:
		alvo = dados.andar
		estados.trocar(S.WALK)
	else:
		estados.trocar(S.RUN)
		if folego.esgotado:
			alvo *= dados.sem_ar
	alvo *= passo()
	_rumo_alvo = atan2(d.x, d.z)
	# ele anda para onde o corpo aponta: ganha velocidade aos poucos, perde nas curvas fechadas e desenha um arco
	var frente := Vector3(sin(rumo), 0, cos(rumo))
	alvo *= lerpf(0.30, 1.0, smoothstep(-0.2, 0.9, frente.dot(d.normalized())))
	if v < 0.3 or rad_to_deg(plana.angle_to(frente)) < 50.0:
		# contra uma pedra ou um degrau ele continua fazendo força, em vez de recomeçar do zero a cada instante
		# só vale de um instante para o seguinte: depois de virar, esquivar ou bater ele recomeça do que tem
		var q := Engine.get_physics_frames()
		_embalo = maxf(_embalo, v) if q - _embalo_quadro <= 1 else v
		_embalo_quadro = q
		var a := lerpf(dados.aceleracao, dados.aceleracao_disparado, smoothstep(dados.andar, dados.disparar, _embalo)) if alvo > _embalo else dados.freio
		_embalo = move_toward(_embalo, alvo, a * dt)
		var p := frente * _embalo
		velocity.x = p.x
		velocity.z = p.z
	else:                                   # vinha de lado ou de costas (esquiva, mira): primeiro acerta o passo
		_acelerar(frente * alvo, dados.na_luta, dt)


## Mirando, ele olha para onde a câmera aponta; com um inimigo quase no centro, olha para ele.
func _olhar_na_luta() -> void:
	_rumo_alvo = camera.yaw + PI
	var a := encarando()
	if a:
		var d := a.global_position - global_position
		if absf(angle_difference(_rumo_alvo, atan2(d.x, d.z))) < 0.7:
			_rumo_alvo = atan2(d.x, d.z)


func _acelerar(alvo: Vector3, a: float, dt: float) -> void:
	var p := Vector3(velocity.x, 0, velocity.z).move_toward(alvo, a * dt)
	velocity.x = p.x
	velocity.z = p.z


func _girar(dt: float) -> void:
	var v := velocidade_plana()
	# solto pelo mundo o corpo pesa para virar; lutando ou mirando ele responde
	var solto := estados.livre() and not em_foco() and not encarando()
	var maximo := lerpf(dados.giro, dados.giro_disparado, smoothstep(dados.andar, dados.disparar, v)) if solto else 12.0
	if estados.atual == S.TURN and v > dados.vira_a:
		maximo = 0.6
	maximo /= 1.0 + (escala - 1.0) * 0.35
	var falta := angle_difference(rumo, _rumo_alvo)
	var quanto := clampf(falta * (7.0 if solto else 11.0), -maximo, maximo)
	giro_atual = lerpf(giro_atual, quanto, 1.0 - exp(-(9.0 if solto else 14.0) * dt))
	rumo = wrapf(rumo + (giro_atual * dt if absf(giro_atual * dt) < absf(falta) or signf(giro_atual) != signf(falta) else falta), -PI, PI)
	# o peso aparece no corpo: à frente ao arrancar, para trás ao frear, para dentro na curva
	var andando := estados.livre() and controlavel and not agachado
	var ganho := (v - _v_antes) / dt if andando else 0.0
	_v_antes = v
	_pende = lerpf(_pende, deg_to_rad(dados.arranco) * clampf(ganho / 8.0, -0.8, 1.0), 1.0 - exp(-7.0 * dt))
	_deita = lerpf(_deita, deg_to_rad(dados.inclinacao) * clampf(giro_atual * v / 12.0, -1, 1) if andando else 0.0, 1.0 - exp(-8.0 * dt))
	visual.basis = (Basis(Vector3.UP, rumo) * Basis(Vector3.BACK, -_deita) * Basis(Vector3.RIGHT, _pende)).scaled(Vector3.ONE * escala)


func alternar_agachado() -> void:
	if agachado and not cabe_em_pe():
		return
	agachado = not agachado
	_altura(dados.altura_agachado if agachado else dados.altura_em_pe)
	if estados.livre():
		estados.trocar(S.CROUCH if agachado else S.IDLE)


## Só levanta se não houver teto em cima.
func cabe_em_pe() -> bool:
	var f := CapsuleShape3D.new()
	f.radius = _capsula.radius - 0.02
	f.height = dados.altura_em_pe - 0.05
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = f
	q.transform = Transform3D(Basis(), global_position + Vector3.UP * (dados.altura_em_pe * 0.5 + 0.03))
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _altura(h: float) -> void:
	_capsula.height = h
	colisao.position.y = h * 0.5


## Nas cenas em que ele está de mãos vazias.
func cajado_visivel(sim: bool) -> void:
	cajado_costas.ja(false)
	$Equipment/Staff/Cajado.visible = sim
	animador.maos_livres = 0.0 if sim else 1.0


## Leva o cajado da mão para as costas, ou das costas para a mão, com o gesto calmo. Na luta quem troca é o CombatComponent.
func guardar_cajado(sim: bool) -> void:
	cajado_costas.levar(sim)


## Põe uma peça na mão direita, no lugar do cajado; null tira.
func na_mao(peca: Node3D) -> void:
	cajado_costas.ja(false)
	var osso: Node3D = $Equipment/Staff
	for f in osso.get_children():
		if not f.name in [&"Cajado", &"Rastro"]:
			f.queue_free()
	if peca:
		osso.add_child(peca)
	animador.postura("machado_pronto")
	animador.machado = 1.0 if peca else 0.0


## Leva algo em pé no punho direito, como leva o cajado, sem perder o jeito de andar: uma vela, um machado baixo.
func empunhar(peca: Node3D) -> void:
	na_mao(peca)
	$Equipment/Staff/Cajado.visible = false
	animador.machado = 0.0
	animador.maos_livres = 0.0 if peca else 1.0


## Uma coisa na mão direita e o cajado nas costas (o archote); null devolve o cajado à mão. Quem tira a peça da mão é o dono dela.
func levar_na_mao(peca: Node3D) -> void:
	empunhar(peca)
	if peca:
		nas_costas(preload("res://assets/characters/lio/cajado.glb").instantiate(), Transform3D(Basis(Vector3.BACK, 0.50) * Basis(Vector3.RIGHT, 0.10), Vector3(0.02, 0.02, -0.215)))
	else:
		nas_costas(null)
		cajado_visivel(true)


## Troca o cajado pela lança: ele vai para as costas. null devolve o cajado à mão.
func pegar_lanca(peca: Node3D) -> void:
	empunhar(peca)
	lanca = peca
	if peca:
		nas_costas(preload("res://assets/characters/lio/cajado.glb").instantiate(), Transform3D(Basis(Vector3.BACK, 0.50) * Basis(Vector3.RIGHT, 0.10), Vector3(0.02, 0.02, -0.215)))
	else:
		nas_costas(null)
		cajado_visivel(true)


## Solta a lança da mão sem devolver o cajado, que continua nas costas.
func soltar_lanca() -> void:
	empunhar(null)
	lanca = null


## Prende uma peça às costas (medidas a partir do peito, com o corpo em pé); null tira.
func nas_costas(peca: Node3D, onde := Transform3D()) -> void:
	_prende("Costas", "UpperChest", peca, onde)


## O mesmo na cintura.
func na_cintura(peca: Node3D, onde := Transform3D()) -> void:
	_prende("Cintura", "Hips", peca, onde)


func _prende(nome: String, osso: String, peca: Node3D, onde: Transform3D) -> void:
	var e: Skeleton3D = visual.find_child("Skeleton3D", true, false)
	var velho := e.get_node_or_null(nome)
	if velho:
		velho.name = nome + "_velho"
		velho.queue_free()
	if not peca:
		return
	var a := BoneAttachment3D.new()
	a.name = nome
	a.bone_name = osso
	e.add_child(a)
	a.add_child(peca)
	var desc := e.get_bone_global_rest(e.find_bone(osso))
	peca.transform = desc.affine_inverse() * Transform3D(onde.basis, desc.origin + onde.origin)


## Senta (ou levanta) onde está. O assento fica a uns 43 cm do chão.
func sentar(sim: bool) -> void:
	animador.postura("sentado_fogo" if sim else "machado_pronto")
	animador.machado = 1.0 if sim else 0.0


## Enche (ou esvazia, com null) os braços do Lio.
func carregar(peca: Node3D) -> void:
	if levando:
		levando.queue_free()
	levando = peca
	animador.bracada = 1.0 if peca else 0.0
	if peca:
		if agachado:
			alternar_agachado()
		var a := BoneAttachment3D.new()
		var e: Skeleton3D = visual.find_child("Skeleton3D", true, false)
		a.bone_name = "UpperChest"
		e.add_child(a)
		levando = a
		a.add_child(peca)
		# de frente para o peito, na altura da barriga, qualquer que seja a orientação do osso
		var desc := e.get_bone_global_rest(e.find_bone("UpperChest"))
		peca.transform = desc.affine_inverse() * Transform3D(Basis().scaled(Vector3(1, 1, 0.82)), desc.origin + Vector3(0, -0.15, 0.30))


## Coloca o Lio num ponto, sem deslizar a câmera até lá.
func teleportar(p: Vector3, rumo_novo: float) -> void:
	global_position = p
	velocity = Vector3.ZERO
	rumo = rumo_novo
	_rumo_alvo = rumo_novo
	giro_atual = 0.0
	visual.basis = Basis(Vector3.UP, rumo).scaled(Vector3.ONE * escala)
	reset_physics_interpolation()
	camera.yaw = rumo_novo + PI
	camera.encaixar()
