# Lio: junta os módulos (Movimento, CameraOmbro, Conjurador, Combate, Finalizacao), decide o estado e toca as animações.
# Estados: move, golpe, cast, dodge, hit, final (finalizando), cena (cutscene), dead.
extends CharacterBody3D

@export var dados: JogadorData = preload("res://resources/jogador.tres")

@onready var movimento: Movimento = $Movimento
@onready var camera: CameraOmbro = $CameraOmbro
@onready var conjurador: Conjurador = $Conjurador
@onready var holder: Node3D = $Holder

var combate := Combate.new()
var finalizacao := Finalizacao.new()
var world: Node3D
var model: Node3D
var anim: AnimationPlayer
var mao: Node3D            # palma esquerda: de onde sai a magia
var ponta: Node3D          # ponta do cajado, quando ele voltar
var brilho: MeshInstance3D # fagulha na mão enquanto golpeia ou conjura

var state := "move"
var state_t := 0.0
var magia: MagiaData       # a que está sendo lançada
var solta := false
var invuln := 0.0
var dodge_dir := Vector3.ZERO
var dodge_cool := 0.0
var cur_anim := ""
var locked := false        # cutscene / menu
var _pedida := ""          # magia apertada, esperando a hora de sair
var _pedida_t := 0.0

func _ready() -> void:
	add_to_group("jogador")
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.6
	floor_max_angle = deg_to_rad(50)
	model = load("res://assets/models/mago.glb").instantiate()
	model.scale = Vector3.ONE * 0.8
	model.rotation.y = PI
	holder.add_child(model)
	Game.toonify(model, 0.011)
	Game.vestir(model)
	Game.roupa_mudou.connect(func(): Game.vestir(model))
	anim = model.find_child("AnimationPlayer", true, false)
	for a in ["idle", "walk", "run", "fall"]:
		anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_play("idle")
	var sk: Skeleton3D = model.find_child("Skeleton3D", true, false)
	mao = _prender(sk, ["hand.L", "hand_L"])
	ponta = _prender(sk, ["orb"])
	brilho = MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = Vector2(0.3, 0.3); q.material = world._glow_mat(Color(0.7, 0.6, 1.0), 2.0)
	brilho.mesh = q; brilho.visible = false; brilho.position.y = 0.2
	brilho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mao.add_child(brilho)
	movimento.preparar(self, dados)
	movimento.pulou.connect(func(): cur_anim = ""; _play("jump", 0.06, 1.3); Som.em(self, "pulo", global_position, -8.0))
	movimento.aterrissou.connect(func(): Som.em(self, "passo", global_position, -6.0))
	conjurador.preparar(self, world)
	add_child(combate); combate.preparar(self, world)
	add_child(finalizacao); finalizacao.preparar(self)
	camera.preparar(self)
	Game.vida.esgotou.connect(_morrer)
	Game.player = self

func _prender(sk: Skeleton3D, nomes: Array) -> Node3D:
	for n in nomes:
		if sk.find_bone(n) >= 0:
			var b := BoneAttachment3D.new(); b.bone_name = n
			sk.add_child(b)
			return b
	push_error("Osso não encontrado: %s" % str(nomes))
	return holder

func _play(a: String, blend := 0.15, speed := 1.0) -> void:
	var chave := a + ("<" if speed < 0.0 else "")
	if cur_anim == chave and anim.is_playing():
		return
	cur_anim = chave
	anim.play(a, blend, speed)

func no_controle() -> bool:
	return not locked and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Game.teste)

# ---------------- entrada ----------------
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and no_controle():
		camera.girar(e.screen_relative)   # nao muda com o tamanho da janela
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom(-0.4)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom(0.4)
		elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused and not Game.shot_mode:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
	for i in Game.ORDEM_MAGIAS.size():
		if e.is_action_pressed("feitico_%d" % (i + 1)):
			_tecla_magia(Game.ORDEM_MAGIAS[i])
	if e.is_action_pressed("explosao") and state != "final":
		_tecla_magia("explosao")

# Projétil: escolhe o que sai no R. Área: lança assim que o Lio puder.
func _tecla_magia(id: String) -> void:
	var m: MagiaData = Game.spells[id]
	if not m.aprendido:
		Game.toast.emit("%s ainda não foi aprendida" % m.nome)
	elif m.tipo == MagiaData.Tipo.PROJETIL:
		Game.current_spell = id
		Game.stats_changed.emit()
	elif no_controle():
		_pedida = id; _pedida_t = 0.3

func _physics_process(dt: float) -> void:
	state_t += dt
	invuln = maxf(0.0, invuln - dt)
	dodge_cool = maxf(0.0, dodge_cool - dt)
	_pedida_t -= dt
	if _pedida_t <= 0.0:
		_pedida = ""
	var ctrl := no_controle()
	var dir := movimento.direcao(camera.yaw) if ctrl else Vector3.ZERO
	combate.ouvir(dt, ctrl)
	if ctrl and Input.is_action_just_pressed("magia") and state != "final":
		_pedida = Game.current_spell; _pedida_t = 0.3
	brilho.visible = state in ["cast", "golpe"]
	if brilho.visible:
		brilho.scale = Vector3.ONE * randf_range(0.6, 1.1)
	if ctrl and Input.is_action_just_pressed("pular"):
		movimento.pedir_pulo()
	match state:
		"move": _estado_move(dir, dt, ctrl)
		"golpe": combate.processar(dir, dt, ctrl)
		"cast": _estado_cast(dir, dt, ctrl)
		"dodge":
			var k := 1.0 - smoothstep(0.15, dados.esquiva_duracao - 0.03, state_t)
			velocity.x = dodge_dir.x * (dados.esquiva_vel * k + 1.5)
			velocity.z = dodge_dir.z * (dados.esquiva_vel * k + 1.5)
			if state_t > dados.esquiva_duracao:
				_livre()
		"hit":
			movimento.andar(Vector3.ZERO, dt, 6.0)
			if state_t > 0.3:
				_livre()
		"final", "cena":
			velocity.x = 0.0; velocity.z = 0.0
		"dead":
			velocity.x = 0.0; velocity.z = 0.0
			if state_t > 3.0:
				_respawn()
	if state == "golpe" and combate.pode_pular() and movimento._pulo_pedido > 0.0:
		combate.parar()
		_livre()
	movimento.aplicar(dt, state == "move")
	global_position = world.conter(global_position, 0.3)
	if global_position.y < -30.0:
		_respawn()

func _livre() -> void:
	state = "move"; state_t = 0.0

func _estado_move(dir: Vector3, dt: float, ctrl: bool) -> void:
	var andando := Input.is_action_pressed("andar")
	movimento.andar(dir * (dados.vel_andar if andando else dados.vel_correr), dt)
	if dir.length() > 0.1:
		_face(dir, dt * 12.0)
	# animação
	if movimento.no_ar > 0.12:
		if velocity.y < 0.5:
			_play("fall", 0.2)
	elif dir.length() > 0.1:
		if andando or dir.length() < 0.5: _play("walk", 0.18)
		else: _play("run", 0.18, 1.05)
	else:
		_play("idle", 0.2)
	if not ctrl:
		return
	if Input.is_action_just_pressed("esquiva"):
		_start_dodge(dir)
	elif combate.tentar(dir):
		return
	else:
		_tentar_magia()

# ---------------- magia ----------------
func _tentar_magia() -> bool:
	var id := _pedida
	if id == "" and Input.is_action_pressed("magia"):
		id = Game.current_spell
	if id == "" or not conjurador.iniciar(Game.spells[id]):
		return false
	_pedida = ""
	_lancar(Game.spells[id])
	return true

func _start_cast(m: MagiaData) -> void:
	if conjurador.iniciar(m):
		_lancar(m)

func _lancar(m: MagiaData) -> void:
	if state == "golpe":
		combate.parar()
	state = "cast"; state_t = 0.0; solta = false; magia = m
	cur_anim = ""
	_play(m.anim, 0.07, m.anim_velocidade)

func _estado_cast(dir: Vector3, dt: float, ctrl: bool) -> void:
	movimento.andar(dir * dados.vel_conjurando, dt)
	if magia.tipo == MagiaData.Tipo.PROJETIL:
		_face(camera.frente(), dt * 22.0)
	if not solta and state_t >= magia.tempo_disparo:
		solta = true
		conjurador.disparar(magia, origem_magia(), camera.ponto_de_tiro(magia.alcance))
		camera.tremor = 0.45 * magia.potencia_atual() + (0.12 if magia.tipo == MagiaData.Tipo.AREA else 0.0)
	if solta and ctrl and Input.is_action_just_pressed("esquiva"):
		_start_dodge(dir)
	elif solta and ctrl and combate.tentar(dir):      # magia também emenda em golpe
		return
	elif state_t >= magia.duracao:
		_livre()

func origem_magia() -> Vector3:
	return ponta.global_position if Game.vestido.Cajado else mao.global_transform * Vector3(0, 0.15, 0)

# ---------------- esquiva, dano e morte ----------------
func _start_dodge(dir: Vector3) -> void:
	if dodge_cool > 0.0 or movimento.no_ar > 0.1:
		if state == "golpe": _livre()
		return
	state = "dodge"; state_t = 0.0
	dodge_cool = dados.esquiva_duracao + dados.esquiva_recarga
	dodge_dir = dir.normalized() if dir.length() > 0.1 else _fwd()
	_face(dodge_dir, 1.0)
	invuln = dados.esquiva_invulneravel + 0.06 * (Game.skills.esquiva.nivel - 1)
	cur_anim = ""
	_play("dodge", 0.05, 1.4)
	Som.em(self, "esquiva", global_position, -6.0)

func hurt(v: float, from: Vector3) -> void:
	if invuln > 0.0 or state in ["dead", "cena"]:
		return
	invuln = 0.7
	camera.tremor = 0.5
	Som.em(self, "dano", global_position, -2.0)
	var push := global_position - from; push.y = 0
	velocity = push.normalized() * 6.0
	if state == "cast" and not solta:
		conjurador.cancelar(magia)
	if state == "golpe":
		combate.parar()
	state = "hit"; state_t = 0.0
	cur_anim = ""
	_play("hit", 0.05)
	Game.damage(v)      # se a vida acabar, o sinal chama _morrer

func _morrer() -> void:
	if state == "golpe":
		combate.parar()
	finalizacao.cancelar()
	state = "dead"; state_t = 0.0
	cur_anim = ""
	_play("die", 0.1)
	Game.toast.emit("Lio desmaiou...")

func _respawn() -> void:
	Game.vida.definir(Game.hp_max); Game.mana.definir(Game.mp_max)
	world.renascer()
	global_position = world.spawn
	velocity = Vector3.ZERO
	invuln = 1.5
	cur_anim = ""
	_livre()
	camera.encaixar()

# ---------------- direção ----------------
func _fwd() -> Vector3:
	return -holder.global_basis.z

func _face(d: Vector3, k: float) -> void:
	if d.length() > 0.01:
		holder.rotation.y = lerp_angle(holder.rotation.y, atan2(-d.x, -d.z), minf(1.0, k))
