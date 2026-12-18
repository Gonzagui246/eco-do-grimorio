# Lio: junta os módulos (Movimento, CameraOmbro, Conjurador), decide o estado e toca as animações.
# Estados: move, cast, attack (cajado), dodge, hit, dead.
extends CharacterBody3D

@export var dados: JogadorData = preload("res://resources/jogador.tres")

@onready var movimento: Movimento = $Movimento
@onready var camera: CameraOmbro = $CameraOmbro
@onready var conjurador: Conjurador = $Conjurador
@onready var holder: Node3D = $Holder

var world: Node3D
var model: Node3D
var anim: AnimationPlayer
var mao: Node3D            # palma esquerda: de onde sai a magia
var ponta: Node3D          # ponta do cajado, quando ele voltar
var brilho: MeshInstance3D # fagulha na mão enquanto mira

var state := "move"
var state_t := 0.0
var mirando := false
var magia: MagiaData       # a que está sendo lançada
var solta := false
var combo := 0
var combo_t := 0.0
var hit_done := false
var invuln := 0.0
var dodge_dir := Vector3.ZERO
var dodge_cool := 0.0
var cur_anim := ""
var locked := false        # cutscene / menu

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
	for a in ["idle", "walk", "run", "mira", "fall"]:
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
	if e.is_action_pressed("explosao"):
		_tecla_magia("explosao")

# Projétil: escolhe o que sai no botão esquerdo. Área: lança na hora.
func _tecla_magia(id: String) -> void:
	var m: MagiaData = Game.spells[id]
	if not m.aprendido:
		Game.toast.emit("%s ainda não foi aprendida" % m.nome)
	elif m.tipo == MagiaData.Tipo.PROJETIL:
		Game.current_spell = id
		Game.stats_changed.emit()
	elif no_controle() and state == "move":
		_start_cast(m)

func _physics_process(dt: float) -> void:
	state_t += dt
	invuln = maxf(0.0, invuln - dt)
	dodge_cool = maxf(0.0, dodge_cool - dt)
	combo_t = maxf(0.0, combo_t - dt)
	if combo_t <= 0.0:
		combo = 0
	var ctrl := no_controle()
	var dir := movimento.direcao(camera.yaw) if not locked else Vector3.ZERO
	mirando = ctrl and state in ["move", "cast"] and Input.is_action_pressed("mirar")
	camera.mirando = mirando
	brilho.visible = mirando or state == "cast"
	if brilho.visible:
		brilho.scale = Vector3.ONE * randf_range(0.6, 1.1)
	if ctrl and Input.is_action_just_pressed("pular"):
		movimento.pedir_pulo()
	match state:
		"move": _estado_move(dir, dt, ctrl)
		"cast": _estado_cast(dir, dt, ctrl)
		"attack": _estado_attack(dir, dt, ctrl)
		"dodge":
			var k := 1.0 - smoothstep(0.15, dados.esquiva_duracao - 0.03, state_t)
			velocity.x = dodge_dir.x * (dados.esquiva_vel * k + 1.5)
			velocity.z = dodge_dir.z * (dados.esquiva_vel * k + 1.5)
			if state_t > dados.esquiva_duracao:
				_livre()
		"hit":
			movimento.andar(Vector3.ZERO, dt, 6.0)
			if state_t > 0.35:
				_livre()
		"dead":
			velocity.x = 0.0; velocity.z = 0.0
			if state_t > 3.0:
				_respawn()
	movimento.aplicar(dt, state == "move")
	if global_position.y < -30.0:
		_respawn()

func _livre() -> void:
	state = "move"; state_t = 0.0

func _estado_move(dir: Vector3, dt: float, ctrl: bool) -> void:
	var andando := Input.is_action_pressed("andar")
	var sp := dados.vel_mirando if mirando else (dados.vel_andar if andando else dados.vel_correr)
	movimento.andar(dir * sp, dt)
	if mirando:
		_face(camera.frente(), dt * 18.0)
	elif dir.length() > 0.1:
		_face(dir, dt * 12.0)
	# animação
	if movimento.no_ar > 0.12:
		if velocity.y < 0.5:
			_play("fall", 0.2)
	elif dir.length() > 0.1:
		if mirando or andando or dir.length() < 0.5:
			_play("walk", 0.18, -1.0 if mirando and dir.dot(_fwd()) < -0.3 else 1.0)
		else:
			_play("run", 0.18, 1.05)
	else:
		_play("mira" if mirando else "idle", 0.2)
	if not ctrl:
		return
	if Input.is_action_just_pressed("esquiva"):
		_start_dodge(dir)
	elif Input.is_action_pressed("atirar"):
		_start_cast(Game.spells[Game.current_spell])
	elif Input.is_action_just_pressed("golpe"):
		if Game.vestido.Cajado:
			_start_attack()
		else:
			Game.toast.emit("O cajado se partiu na queda. Use a magia da mão.")

# ---------------- magia ----------------
func _start_cast(m: MagiaData) -> void:
	if not conjurador.iniciar(m):
		return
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
	elif state_t >= magia.duracao:
		_livre()

func origem_magia() -> Vector3:
	return ponta.global_position if Game.vestido.Cajado else mao.global_transform * Vector3(0, 0.15, 0)

# ---------------- cajado (volta numa fase futura) ----------------
func _start_attack() -> void:
	state = "attack"; state_t = 0.0; hit_done = false
	combo += 1; combo_t = 0.9
	_face(camera.frente(), 1.0)
	cur_anim = ""
	_play("attack", 0.08, 1.35 + combo * 0.1)

func _estado_attack(dir: Vector3, dt: float, ctrl: bool) -> void:
	movimento.andar(_fwd() * (2.5 if state_t < 0.2 else 0.0), dt, 12.0)
	if state_t > 0.17 and not hit_done:
		hit_done = true
		_melee()
	if state_t > 0.3 and ctrl and Input.is_action_just_pressed("golpe") and combo < 3:
		_start_attack()
	elif state_t > 0.3 and ctrl and Input.is_action_just_pressed("esquiva"):
		_start_dodge(dir)
	elif state_t > 0.55:
		_livre()

func _melee() -> void:
	var dmg: float = dados.golpe_dano + Game.skills.golpe.nivel * 2.0 + (6.0 if combo == 3 else 0.0)
	var hit := false
	for e in get_tree().get_nodes_in_group("inimigo"):
		var to: Vector3 = e.global_position - global_position
		to.y = 0
		if to.length() < dados.golpe_alcance and _fwd().dot(to.normalized()) > 0.25:
			e.hurt(dmg, global_position, 6.0 if combo == 3 else 3.0)
			hit = true
	if hit:
		Game.add_mana(1.0)
		camera.tremor = 0.35
		get_parent().hitstop(0.06)

# ---------------- esquiva, dano e morte ----------------
func _start_dodge(dir: Vector3) -> void:
	if dodge_cool > 0.0 or movimento.no_ar > 0.1:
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
	if invuln > 0.0 or state == "dead":
		return
	invuln = 0.6
	camera.tremor = 0.5
	Som.em(self, "dano", global_position, -2.0)
	var push := global_position - from; push.y = 0
	velocity = push.normalized() * 6.0
	if state == "cast" and not solta:
		conjurador.cancelar(magia)
	state = "hit"; state_t = 0.0
	cur_anim = ""
	_play("hit", 0.05)
	Game.damage(v)      # se a vida acabar, o sinal chama _morrer

func _morrer() -> void:
	state = "dead"; state_t = 0.0
	cur_anim = ""
	_play("die", 0.1)
	Game.toast.emit("Lio desmaiou...")

func _respawn() -> void:
	Game.vida.definir(Game.hp_max); Game.mana.definir(Game.mp_max)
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
	holder.rotation.y = lerp_angle(holder.rotation.y, atan2(-d.x, -d.z), minf(1.0, k))
