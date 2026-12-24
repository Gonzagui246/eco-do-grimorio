## Caminhante Sombrio: ronda, desconfia, percebe, persegue e ataca de perto. Todo golpe tem uma preparação visível
## (o corpo recua e as rachaduras acendem), e depois dele a criatura fica aberta por um instante.
class_name Caminhante
extends CharacterBody3D

signal morreu
signal percebeu

enum E { RONDA, DESCONFIA, RUGE, PERSEGUE, GOLPE, ESPREITA, DANO, ATORDOADO, MORTO }

const CORPO := preload("res://assets/characters/criaturas/caminhante.glb")
const ROXO := Color(0.70, 0.28, 1.0)
const VIDA := 130.0
const POSTURA := 58.0                   ## quanto apanha antes de ficar atordoado
const PASSADA := {"andar": 1.45, "correr": 3.1}         ## metros por ciclo de 1 s
const VISAO := 15.0
const GIRO := 4.2
## acerto = segundos até a garra chegar; trava = até quando ele ainda corrige a mira; pulo = m/s perto do acerto
const GOLPES := {
	"garra_1": {"acerto": 0.74, "trava": 0.50, "fim": 1.10, "alcance": 2.15, "abre": 62.0, "dano": 14, "pulo": 2.6, "emenda": "garra_2"},
	"garra_2": {"acerto": 0.49, "trava": 0.28, "fim": 1.05, "alcance": 2.15, "abre": 62.0, "dano": 14, "pulo": 2.6, "emenda": ""},
	"esmaga": {"acerto": 1.26, "trava": 0.95, "fim": 1.90, "alcance": 2.45, "abre": 48.0, "dano": 30, "pulo": 7.5, "emenda": ""},
}

var lio: PlayerController
var limites := Callable()               ## (x, z) -> distância até a área livre; negativa = dentro
var ronda: Array[Vector3] = []          ## pontos por onde anda enquanto não vê ninguém
var estado := E.RONDA
var vida := VIDA
var _postura := POSTURA
var _t := 0.0                           ## segundos no estado
var _golpe := ""
var _bateu := false
var _rumo := 0.0
var _alvo_ronda := 0
var _suspeita := 0.0                    ## 0 a 1: enche enquanto vê ou ouve o Lio
var _onde_ouviu := Vector3.ZERO
var _descanso := 0.0
var _lado := 1.0
var _queima := 0.0                      ## segundos de fogo no corpo
var _energia := 1.0
var _clarao := 0.0
var _visual := Node3D.new()
var _anim: AnimationPlayer
var _esqueleto: Skeleton3D
var _pele := ShaderMaterial.new()
var _raios := RaiosSombra.new()
var _luz := OmniLight3D.new()
var _fumacas: Array[GPUParticles3D] = []
var _fogo: GPUParticles3D
var _pe := {}

static var _ruido: NoiseTexture2D


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2
	floor_max_angle = 0.87
	floor_snap_length = 0.4
	var c := CollisionShape3D.new()
	c.shape = CapsuleShape3D.new()
	c.shape.radius = 0.36
	c.shape.height = 1.9
	c.position.y = 0.97
	add_child(c)
	add_child(_visual)
	var corpo := CORPO.instantiate()
	_visual.add_child(corpo)
	_anim = corpo.find_child("AnimationPlayer", true, false)
	_esqueleto = corpo.find_child("Skeleton3D", true, false)
	for n in ["parado", "fareja", "atordoado", "andar", "correr"]:
		_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_anim.playback_default_blend_time = 0.22
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	_pele.shader = Leveza.shader("res://shaders/criatura.gdshader")
	_pele.set_shader_parameter("fibra", preload("res://assets/efeitos/casca.jpg"))
	_pele.set_shader_parameter("ruido", ruido())
	for m: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
		m.material_override = _pele
		m.layers |= Mundo.CAMADA_VIVA
		m.extra_cull_margin = 0.8
		if MateriaisCenario.leve:
			m.mesh = Leveza.simplificar(m.mesh, 0.008)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if MateriaisCenario.leve:
		SombraSimples.para(_visual, 0.8)
	_efeitos()
	add_to_group("alvo")
	add_to_group("criatura")
	_rumo = rotation.y
	rotation = Vector3.ZERO
	_visual.rotation.y = _rumo
	for p in ["LeftFoot", "RightFoot"]:
		_pe[p] = {"osso": _esqueleto.find_bone(p), "alto": false}
	_toca("parado")


## Ruído contínuo usado pela pele e pela fumaça.
static func ruido() -> NoiseTexture2D:
	if not _ruido:
		var n := FastNoiseLite.new()
		n.frequency = 0.02
		n.fractal_octaves = 4
		_ruido = NoiseTexture2D.new()
		_ruido.width = 256
		_ruido.height = 256
		_ruido.seamless = true
		_ruido.generate_mipmaps = true
		_ruido.noise = n
	return _ruido


func _no_osso(osso: String) -> BoneAttachment3D:
	var b := BoneAttachment3D.new()
	_esqueleto.add_child(b)
	b.bone_name = osso
	return b


func _efeitos() -> void:
	_raios.montar(_esqueleto, [["LeftLowerArm", "LeftMiddleDistal"], ["RightLowerArm", "RightMiddleDistal"], ["LeftUpperArm", "LeftHand"], ["RightUpperArm", "RightHand"], ["LeftLowerLeg", "LeftFoot"]], Color(0.62, 0.32, 1.0))
	add_child(_raios)
	_luz.light_color = ROXO
	_luz.light_energy = 0.16
	_luz.light_specular = 0.15
	_luz.omni_range = 4.0
	_luz.light_volumetric_fog_energy = 0.5
	_luz.position = Vector3(0, -0.06, 0.34)
	_no_osso("Head").add_child(_luz)
	var leve := MateriaisCenario.leve
	for par: Array in [["UpperChest", 16, 0.20], ["Head", 7, 0.10], ["LeftLowerArm", 6, 0.08], ["RightLowerArm", 6, 0.08], ["Hips", 8, 0.16]]:
		var f := fumaca(par[1] if not leve else ceili(par[1] * 0.4), par[2])
		_no_osso(par[0]).add_child(f)
		_fumacas.append(f)
	_fogo = Efeitos.chamas(26, 0.7, Vector2(0.22, 0.44), 0.8, 0.32, 0.42, Vector3(0, 2.4, 0))
	_fogo.local_coords = false
	_fogo.emitting = false
	_no_osso("Chest").add_child(_fogo)


## Fiapos escuros que sobem devagar e ficam para trás quando ele anda.
static func fumaca(n: int, raio: float) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = n
	g.lifetime = 2.6
	g.local_coords = false
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = raio
	m.direction = Vector3.UP
	m.spread = 50.0
	m.initial_velocity_min = 0.05
	m.initial_velocity_max = 0.28
	m.gravity = Vector3(0, 0.16, 0)
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.9
	m.turbulence_noise_scale = 2.2
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.angular_velocity_min = -25.0
	m.angular_velocity_max = 25.0
	var c := Curve.new()
	c.add_point(Vector2(0, 0.35))
	c.add_point(Vector2(1, 1.0))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	m.scale_min = 0.7
	m.scale_max = 1.3
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	gr.colors = PackedColorArray([Color(0.018, 0.013, 0.026, 0.0), Color(0.018, 0.013, 0.026, 0.85), Color(0.03, 0.026, 0.04, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	m.color_ramp = gt
	g.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.62, 0.62)
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/fumaca.gdshader")
	s.set_shader_parameter("ruido", ruido())
	q.material = s
	g.draw_pass_1 = q
	return g


# ------------------------------------------------------------------ pensar

func _troca(e: E) -> void:
	estado = e
	_t = 0.0


func _toca(n: String, mistura := -1.0, ritmo := 1.0) -> void:
	if _anim.current_animation != n:
		_anim.play(n, mistura)
	_anim.speed_scale = ritmo


func _ate_lio() -> Vector3:
	var v := lio.global_position - global_position
	v.y = 0.0
	return v


## Vê num cone à frente, se nada tapar; escuta corrida de longe e quase nada de quem anda agachado.
func _sente() -> float:
	if not lio or lio.estados.atual == PlayerStateMachine.State.DEAD:
		return 0.0
	var v := _ate_lio()
	var d := v.length()
	var barulho := 1.2 if lio.agachado else lerpf(2.0, 9.0, smoothstep(0.5, 5.0, lio.velocidade_plana()))
	if d < barulho:
		_onde_ouviu = lio.global_position
		return 1.6
	if d > VISAO * (0.55 if lio.agachado else 1.0) or rad_to_deg(v.angle_to(_frente())) > 62.0:
		return 0.0
	var r := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.7, lio.global_position + Vector3.UP * (0.9 if lio.agachado else 1.4), 1)
	if get_world_3d().direct_space_state.intersect_ray(r):
		return 0.0
	_onde_ouviu = lio.global_position
	return lerpf(3.0, 0.6, d / VISAO)


func _frente() -> Vector3:
	return Vector3(sin(_rumo), 0, cos(_rumo))


func _physics_process(dt: float) -> void:
	_t += dt
	var quer := Vector3.ZERO            ## velocidade pedida
	var olha := Vector3.ZERO            ## para onde virar
	var giro := GIRO
	match estado:
		E.RONDA:
			_perceber(dt)
			if ronda.is_empty():
				_toca("fareja", 0.4)
			elif _descanso > 0.0:
				_descanso -= dt
				_toca("fareja", 0.4)
			else:
				var v := ronda[_alvo_ronda] - global_position
				v.y = 0.0
				olha = v
				giro = 1.8
				quer = _desvia(v.normalized()) * 0.95
				if v.length() < 0.5:
					_alvo_ronda = (_alvo_ronda + 1) % ronda.size()
					_descanso = randf_range(3.0, 6.0)
		E.DESCONFIA:
			var v := _onde_ouviu - global_position
			v.y = 0.0
			olha = v
			giro = 2.4
			if v.length() > 1.4 and _t > 0.9:
				quer = _desvia(v.normalized()) * 1.25
			else:
				_toca("fareja", 0.3)
			_perceber(dt)
			if _suspeita <= 0.0 and _t > 6.0:
				_troca(E.RONDA)
		E.RUGE:
			olha = _ate_lio()
			if _t > 1.75:
				_troca(E.PERSEGUE)
		E.PERSEGUE:
			quer = _perseguir()
			olha = _ate_lio() if _ate_lio().length() < 3.0 else quer
		E.ESPREITA:
			# recua e circula por um instante: é a vez do jogador
			olha = _ate_lio()
			var d := olha.length()
			quer = _desvia((olha.normalized().cross(Vector3.UP) * _lado - olha.normalized() * smoothstep(3.6, 1.8, d)).normalized()) * 1.05
			if _t > _descanso:
				_troca(E.PERSEGUE)
		E.GOLPE:
			quer = _golpear(dt)
			var g: Dictionary = GOLPES[_golpe] if _golpe != "" else {}
			if g and _t < g.trava:
				olha = _ate_lio()
				giro = 5.5
		E.DANO:
			if _t > 0.50:
				_troca(E.PERSEGUE)
		E.ATORDOADO:
			_toca("atordoado", 0.25)
			if _t > 3.0:
				_postura = POSTURA
				_troca(E.RUGE)
				_toca("ruge", 0.2)
				Sons.tocar("criatura_grito", global_position + Vector3.UP * 1.8, 0.0, randf_range(0.95, 1.05))
	_arder(dt)
	_mover(quer, olha, giro, dt)
	_aparencia(dt)


func _perceber(dt: float) -> void:
	var s := _sente()
	_suspeita = clampf(_suspeita + (s * 0.9 if s > 0.0 else -0.12) * dt, 0.0, 1.0)
	if _suspeita >= 1.0:
		_acorda()
	elif _suspeita > 0.35 and estado == E.RONDA:
		_troca(E.DESCONFIA)
		Sons.tocar("rosnado", global_position + Vector3.UP * 1.7, 0.0, 1.25)


func _acorda() -> void:
	_suspeita = 1.0
	_troca(E.RUGE)
	_toca("ruge", 0.15)
	Sons.tocar("criatura_grito", global_position + Vector3.UP * 1.8, 2.0, randf_range(0.95, 1.05), 0.55)
	percebeu.emit()
	for c: Caminhante in get_tree().get_nodes_in_group("criatura"):
		if c != self and c.estado in [E.RONDA, E.DESCONFIA] and c.global_position.distance_to(global_position) < 14.0:
			c._onde_ouviu = lio.global_position
			c._suspeita = 0.9


func _perseguir() -> Vector3:
	var v := _ate_lio()
	var d := v.length()
	if lio.estados.atual == PlayerStateMachine.State.DEAD:
		_suspeita = 0.0
		_troca(E.RONDA)
		return Vector3.ZERO
	if d < 2.0:
		_ataca("garra_1" if randf() < 0.75 else "esmaga")
	elif d < 4.6 and d > 3.2 and _t > 0.6 and randf() < 0.025:
		_ataca("esmaga")
	elif rad_to_deg(v.angle_to(_frente())) > 70.0:
		return _frente() * 0.6
	return _desvia(v.normalized()) * (4.3 if d > 3.0 else 2.4)


## Vira um pouco para o lado livre quando há algo na frente.
func _desvia(d: Vector3) -> Vector3:
	var e := get_world_3d().direct_space_state
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
		var n := d.rotated(Vector3.UP, a * _lado)
		var o := global_position + Vector3.UP * 0.75
		if limites.is_valid() and limites.call(o.x + n.x, o.z + n.z) > 0.6:
			continue
		if not e.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + n * 1.5, 1)):
			return n
	return -d


# ------------------------------------------------------------------ atacar

func _ataca(g: String) -> void:
	_golpe = g
	_bateu = false
	_troca(E.GOLPE)
	_anim.stop(true)
	_toca(g, 0.14)
	Sons.tocar("criatura_arma", global_position + Vector3.UP * 1.7, 0.0, 0.8 if g == "esmaga" else randf_range(0.95, 1.1))
	Sons.tocar("assobio_forte" if g == "esmaga" else "assobio_2", global_position + Vector3.UP * 1.4, -4.0, 0.8, GOLPES[g].acerto - 0.16)


func _golpear(_dt: float) -> Vector3:
	var g: Dictionary = GOLPES[_golpe]
	var v := _ate_lio()
	if not _bateu and _t >= g.acerto:
		_bateu = true
		if _golpe == "esmaga":
			lio.camera.tremer(0.05 * smoothstep(8.0, 1.5, v.length()))
			Sons.tocar("criatura_bate", global_position + _frente(), 0.0, 0.8)
			var p := Efeitos.particulas(Vector3.ZERO, 40, 0.9, Vector2(0.05, 0.05), Color(0.55, 0.2, 1.0), Color(0.3, 0.05, 0.8, 0.0), 3.2, 0.5, 3.0, Vector3(0, -5, 0))
			_solta(p, global_position + _frente() * 1.3 + Vector3.UP * 0.1, 1.2)
		if v.length() < g.alcance and rad_to_deg(v.angle_to(_frente())) < g.abre:
			if lio.get_node("CombatComponent").apanhar(g.dano, global_position):
				Sons.tocar("criatura_bate", lio.global_position + Vector3.UP, -2.0, randf_range(0.95, 1.1))
	if _t >= g.fim:
		if g.emenda != "" and v.length() < 3.0:
			_ataca(g.emenda)
		else:
			_descanso = randf_range(1.0, 1.9)
			_lado = 1.0 if randf() < 0.5 else -1.0
			_troca(E.ESPREITA)
	# o avanço acontece junto com a garra e para antes de atropelar
	if _t > g.trava and _t < g.acerto + 0.08:
		return _frente() * minf(g.pulo, maxf(0.0, (v.length() - 1.25) * 5.0))
	return Vector3.ZERO


static func _ligar_uma_vez(p: GPUParticles3D) -> void:
	p.one_shot = true
	p.explosiveness = 0.95
	p.preprocess = 0.0
	p.emitting = true


func _solta(p: GPUParticles3D, onde: Vector3, dura: float) -> void:
	p.local_coords = false
	_ligar_uma_vez(p)
	get_parent().add_child(p)
	p.global_position = onde
	get_tree().create_timer(dura, false).timeout.connect(p.queue_free)


# ------------------------------------------------------------------ apanhar

func levar_golpe(golpe: String, de_onde: Vector3, dano: int) -> void:
	if estado == E.MORTO:
		return
	var fogo := golpe == "fogo"
	var furtivo := estado in [E.RONDA, E.DESCONFIA]
	vida -= dano * (1.6 if estado == E.ATORDOADO else 2.0 if furtivo else 1.0)
	_postura -= dano * (1.4 if golpe == "golpe_forte" else 1.0)
	_clarao = 1.0
	_suspeita = 1.0
	var d := global_position - de_onde
	d.y = 0.0
	velocity += d.normalized() * (1.5 + dano * 0.07)
	var p := Efeitos.particulas(Vector3.ZERO, 26, 0.7, Vector2(0.035, 0.035), Color(0.72, 0.42, 1.0), Color(0.35, 0.06, 0.9, 0.0), 2.6, 0.10, 4.0, Vector3(0, -4.5, 0))
	_solta(p, global_position + Vector3.UP * 1.25 - d.normalized() * 0.25, 1.0)
	Sons.tocar("madeira_3", global_position + Vector3.UP, -2.0, randf_range(0.7, 0.8))
	if fogo:
		_queima = 3.2
		_fogo.emitting = true
	if vida <= 0.0:
		_morrer()
	elif _postura <= 0.0 and estado != E.ATORDOADO:
		_postura = 0.0
		_troca(E.ATORDOADO)
		Sons.tocar("criatura_dano", global_position + Vector3.UP * 1.6, 0.0, 0.8)
	elif estado == E.ATORDOADO:
		pass
	elif estado == E.GOLPE and (_golpe == "esmaga" or _t > 0.4) and golpe != "golpe_forte" and not fogo:
		pass                                 # no meio do ataque ele aguenta golpe leve
	else:
		_troca(E.DANO)
		_anim.stop(true)
		_toca("dano", 0.06)
		Sons.tocar("criatura_dano", global_position + Vector3.UP * 1.6, -2.0, randf_range(0.95, 1.15))


func _arder(dt: float) -> void:
	if _queima <= 0.0:
		return
	_queima -= dt
	if _queima <= 0.0:
		_fogo.emitting = false
	if estado != E.MORTO:
		vida -= 4.0 * dt
		if vida <= 0.0:
			_morrer()


func _morrer() -> void:
	_troca(E.MORTO)
	remove_from_group("alvo")
	collision_layer = 0
	collision_mask = 1
	_anim.stop(true)
	_toca("morte", 0.10)
	Sons.tocar("criatura_morte", global_position + Vector3.UP * 1.5, 2.0)
	var t := create_tween()
	t.tween_interval(1.1)
	t.tween_callback(func() -> void:
		_solta(fumaca(46, 0.55), global_position + Vector3.UP * 0.7, 4.0)
		for f in _fumacas:
			f.emitting = false)
	t.tween_method(func(k: float) -> void: _pele.set_shader_parameter("sumindo", k), 0.0, 1.0, 2.2)
	t.tween_interval(2.0)
	t.tween_callback(queue_free)
	morreu.emit()


# ------------------------------------------------------------------ corpo

func _mover(quer: Vector3, olha: Vector3, giro: float, dt: float) -> void:
	var p := Vector3(velocity.x, 0, velocity.z).move_toward(quer, (22.0 if estado == E.GOLPE else 9.0) * dt)
	velocity = Vector3(p.x, -1.0 if is_on_floor() else velocity.y - 14.0 * dt, p.z)
	move_and_slide()
	if olha.length_squared() > 0.01:
		var falta := angle_difference(_rumo, atan2(olha.x, olha.z))
		_rumo = wrapf(_rumo + clampf(falta * 6.0, -giro, giro) * dt, -PI, PI)
	_visual.rotation.y = _rumo
	# o passo sai da velocidade real, então o pé não escorrega
	if estado in [E.RONDA, E.DESCONFIA, E.PERSEGUE, E.ESPREITA]:
		var v := Vector2(velocity.x, velocity.z).length()
		if v > 2.6:
			_toca("correr", 0.25, v / PASSADA.correr)
		elif v > 0.25:
			_toca("andar", 0.30, maxf(0.35, v / PASSADA.andar))
		elif estado == E.PERSEGUE or estado == E.ESPREITA:
			_toca("parado", 0.30)
	for o: Dictionary in _pe.values():
		var y := (_esqueleto.global_transform * _esqueleto.get_bone_global_pose(o.osso).origin).y - global_position.y
		if y > 0.17:
			o.alto = true
		elif o.alto and y < 0.13:
			o.alto = false
			if is_on_floor() and velocity.length() > 0.5:
				Sons.tocar("passo", global_position, 3.0, randf_range(0.55, 0.65))


func _aparencia(dt: float) -> void:
	var alvo := 1.0
	match estado:
		E.RONDA: alvo = 0.7
		E.RUGE: alvo = 2.4
		E.GOLPE: alvo = 3.4 if not _bateu else 1.2
		E.ATORDOADO: alvo = 0.35
		E.MORTO: alvo = 0.25
	_energia = lerpf(_energia, alvo, 1.0 - exp(-(7.0 if alvo > _energia else 4.0) * dt))
	_clarao = move_toward(_clarao, 0.0, dt * 5.0)
	_pele.set_shader_parameter("energia", _energia)
	_pele.set_shader_parameter("clarao", _clarao)
	_pele.set_shader_parameter("queima", clampf(_queima, 0.0, 1.0))
	_raios.forca = 0.0 if estado == E.MORTO else _energia
	_luz.light_energy = 0.16 * _energia * (1.0 + 0.2 * sin(Time.get_ticks_msec() * 0.013)) + 3.0 * clampf(_queima, 0.0, 1.0)
	_luz.light_color = ROXO.lerp(Color(1.0, 0.45, 0.14), clampf(_queima, 0.0, 1.0) * 0.8)
