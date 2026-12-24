## Caminhante Sombrio: ronda, desconfia, percebe, persegue, ataca de perto e usa os poderes da ficha dele (fichas_monstros.gd).
## Todo golpe tem uma preparação visível (o corpo recua e as rachaduras acendem), e depois dele a criatura fica aberta por um instante.
## Quem diz o quanto ele aperta é o Diretor.
class_name Caminhante
extends CharacterBody3D

signal morreu
signal percebeu

signal perdeu_a_casca

enum E { RONDA, DESCONFIA, RUGE, PERSEGUE, GOLPE, ESPREITA, DANO, ATORDOADO, MORTO, PODER, NO_AR, RECUA }

const CORPO := "res://assets/characters/criaturas/%s.glb"
const PERIGO := Color(1.0, 0.16, 0.10)                  ## o brilho dos golpes que derrubam
const ROXO := Color(0.70, 0.28, 1.0)
const PASSADA := {"andar": 1.45, "correr": 3.1}         ## metros por ciclo de 1 s
const VISAO := 15.0
const GIRO := 4.2
## acerto = segundos até a garra chegar; trava = até quando ele ainda corrige a mira; pulo = m/s perto do acerto
const GOLPES := {
	"garra_1": {"acerto": 0.74, "trava": 0.50, "fim": 1.10, "alcance": 2.15, "abre": 62.0, "dano": 14, "pulo": 2.6, "emenda": "garra_2"},
	"garra_2": {"acerto": 0.49, "trava": 0.28, "fim": 1.05, "alcance": 2.15, "abre": 62.0, "dano": 14, "pulo": 2.6, "emenda": ""},
	"esmaga": {"acerto": 1.26, "trava": 0.95, "fim": 1.90, "alcance": 2.45, "abre": 48.0, "dano": 30, "pulo": 7.5, "emenda": "", "derruba": true},
	"investe": {"acerto": 0.80, "trava": 0.74, "fim": 2.30, "alcance": 1.75, "abre": 70.0, "dano": 24, "pulo": 9.5, "emenda": "", "derruba": true},
}

var lio: PlayerController
var limites := Callable()               ## (x, z) -> distância até a área livre; negativa = dentro
var ronda: Array[Vector3] = []          ## pontos por onde anda enquanto não vê ninguém
var tipo := "caminhante"
var ficha: Dictionary
var estado := E.RONDA
var vida := 0.0
var acordada: bool:                    ## já viu o Lio e está na luta
	get: return not estado in [E.RONDA, E.DESCONFIA, E.MORTO]
## Sem defesa: tonto, no ar ou preso no fim de um golpe pesado. É a hora do cajado.
var aberto: bool:
	get: return estado in [E.ATORDOADO, E.NO_AR] or estado == E.GOLPE and _bateu and _golpe in ["esmaga", "investe"]
## O que a barra fina mostra: primeiro as placas, depois o equilíbrio.
var guarda: float:
	get: return clampf(_casca / ficha.casca if _casca > 0.0 else _postura / ficha.postura, 0.0, 1.0)
var _casca := 0.0                       ## quanto as placas ainda aguentam
var _placas: MeshInstance3D
var _pele_placas: ShaderMaterial
var _tranco := Vector3.ZERO             ## o corpo se dobra para longe do golpe
var _anel := 3.6                        ## a que distância ele cerca
var _avisou := false
var _postura := 0.0                     ## quanto ainda aguenta antes de ficar atordoado
var _poder := ""
var _descanso_poder := 2.5
var _cura_postura := 0.0
var _suspenso := 0.0                    ## segundos que ainda fica pendurado no ar
var _altura_suspenso := 0.0
var _some := 0.0                        ## 0 = inteiro, 1 = desfeito em fumaça
var _vulto := Vector3.ZERO              ## onde ele vai reaparecer
var _seguidos := 0                      ## quantas vezes apanhou sem conseguir reagir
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
	ficha = FichasMonstros.ficha(tipo)
	vida = ficha.vida
	_postura = ficha.postura
	_casca = ficha.casca
	_anel = randf_range(3.2, 4.4) + (0.8 if ficha.tamanho > 1.2 else 0.0)
	_lado = 1.0 if randf() < 0.5 else -1.0
	collision_layer = 4
	collision_mask = 1 | 2 | 16            # 16 = troncos, que o gigante atravessa mas elas não
	floor_max_angle = 0.87
	floor_snap_length = 0.4
	var c := CollisionShape3D.new()
	c.shape = CapsuleShape3D.new()
	c.shape.radius = ficha.capsula.x
	c.shape.height = ficha.capsula.y
	c.position.y = ficha.capsula.y * 0.5 + 0.02
	add_child(c)
	add_child(_visual)
	var corpo: Node3D = load(CORPO % ficha.corpo).instantiate()
	_visual.add_child(corpo)
	_visual.scale = Vector3.ONE * ficha.tamanho
	_anim = corpo.find_child("AnimationPlayer", true, false)
	_esqueleto = corpo.find_child("Skeleton3D", true, false)
	for n in ["parado", "fareja", "atordoado", "andar", "correr"]:
		_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_anim.playback_default_blend_time = 0.22
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	_pele.shader = Leveza.shader("res://shaders/criatura.gdshader")
	_pele.set_shader_parameter("fibra", preload("res://assets/efeitos/casca.jpg"))
	_pele.set_shader_parameter("ruido", ruido())
	_pele.set_shader_parameter("brasa", ficha.cor)
	_pele.set_shader_parameter("esvai", ficha.esvai)
	for m: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
		m.material_override = _pele
		if m.name.begins_with("Placas"):
			_placas = m
			m.visible = _casca > 0.0
			_pele_placas = _pele.duplicate()
			_pele_placas.set_shader_parameter("placa", 1.0)
			m.material_override = _pele_placas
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
	_girar_corpo()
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
	_raios.montar(_esqueleto, [["LeftLowerArm", "LeftMiddleDistal"], ["RightLowerArm", "RightMiddleDistal"], ["LeftUpperArm", "LeftHand"], ["RightUpperArm", "RightHand"], ["LeftLowerLeg", "LeftFoot"]], (ficha.cor as Color).lerp(Color(0.5, 0.4, 1.0), 0.3))
	add_child(_raios)
	_luz.light_color = ficha.cor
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
	return v.normalized() * maxf(0.05, v.length() - lio.sobra())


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
	if d > VISAO * Traje.vezes("visto") * (0.55 if lio.agachado else 1.0) or rad_to_deg(v.angle_to(_frente())) > 62.0:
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
	_descanso_poder -= dt
	_cura_postura += dt
	if _cura_postura > 4.0 and estado != E.ATORDOADO:
		_postura = minf(ficha.postura, _postura + 14.0 * dt)
	if _suspenso > 0.0 or estado == E.NO_AR:
		_pairar(dt)
		return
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
			quer = _desvia(_cerca(olha, d)) * lerpf(1.05, 1.9, smoothstep(1.4, 0.0, d - _anel + 1.4))
			if _tenta_poder(d):
				quer = Vector3.ZERO
			elif _t > _descanso and (Diretor.pode_atacar(self) or d > 5.5):
				_troca(E.PERSEGUE)
		E.GOLPE:
			quer = _golpear(dt)
			var g: Dictionary = GOLPES[_golpe] if _golpe != "" else {}
			if g and _t * _ritmo() < g.trava:
				olha = _ate_lio()
				giro = 5.5
		E.DANO:
			if _t > 0.42:
				_depois_de_apanhar()
		E.RECUA:
			olha = _ate_lio()
			if _t > 0.34:
				_troca(E.PERSEGUE if randf() < Diretor.entre(0.3, 0.8) else E.ESPREITA)
				_descanso = 0.7
		E.PODER:
			olha = _ate_lio()
			giro = 3.0
			_conjurar()
		E.ATORDOADO:
			_toca("atordoado", 0.25)
			if _t > Diretor.entre(3.4, 2.2):
				_postura = ficha.postura
				_troca(E.RUGE)
				_toca("ruge", 0.2)
				Sons.tocar("criatura_grito", global_position + Vector3.UP * 1.8, 0.0, randf_range(0.95, 1.05))
				_voltou_a_si()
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


## Anda em volta do Lio, na distância dele, e se afasta dos outros para fechar o cerco por todos os lados.
func _cerca(v: Vector3, d: float) -> Vector3:
	var n := v.normalized()
	if fmod(_t, 0.9) < 0.017:
		var perto := INF
		for c: Caminhante in get_tree().get_nodes_in_group("criatura"):
			if c == self or c.estado == E.MORTO or not c.acordada:
				continue
			var a := (-n).signed_angle_to(-c._ate_lio().normalized(), Vector3.UP)
			if absf(a) < perto:
				perto = absf(a)
				_lado = signf(a) if a != 0.0 else 1.0
	var q := n.cross(Vector3.UP) * _lado - n * smoothstep(_anel + 0.2, _anel - 1.6, d) * 1.3 + n * smoothstep(_anel + 0.6, _anel + 2.6, d)
	return _solta_dos_outros(q).normalized()


func _solta_dos_outros(q: Vector3) -> Vector3:
	for c: Caminhante in get_tree().get_nodes_in_group("criatura"):
		var v := global_position - c.global_position
		v.y = 0.0
		if c != self and c.estado != E.MORTO and v.length() < 2.3 and v.length() > 0.01:
			q += v.normalized() * (2.3 - v.length()) * 1.2
	return q


func _sorteia_golpe(d: float) -> String:
	var soma := 0.0
	var pode: Array = (ficha.golpes as Array).filter(func(g: Array) -> bool: return g[0] != "investe" or d > 3.0)
	for g: Array in pode:
		soma += g[1]
	var k := randf() * soma
	for g: Array in pode:
		k -= g[1]
		if k <= 0.0:
			return g[0]
	return "garra_1"


func _perseguir() -> Vector3:
	var v := _ate_lio()
	var d := v.length()
	if lio.estados.atual == PlayerStateMachine.State.DEAD:
		_suspeita = 0.0
		_troca(E.RONDA)
		return Vector3.ZERO
	if not Diretor.pode_atacar(self):
		# outro está atacando: cerca de longe, mas ainda pode mandar um poder
		if d < 5.0:
			_descanso = randf_range(0.6, 1.2)
			_troca(E.ESPREITA)
			return Vector3.ZERO
	elif d < 2.0 * lerpf(1.0, ficha.braco, 0.7):
		_ataca(_sorteia_golpe(d))
		return Vector3.ZERO
	elif d > 4.0 and d < 9.5 and _t > 0.5 and (ficha.golpes as Array).any(func(g: Array) -> bool: return g[0] == "investe") and randf() < Diretor.entre(0.006, 0.022) and _caminho_livre():
		_ataca("investe")
		return Vector3.ZERO
	elif d < 4.6 and d > 3.2 and _t > 0.6 and randf() < Diretor.entre(0.008, 0.04):
		_ataca("esmaga")
		return Vector3.ZERO
	if _tenta_poder(d):
		return Vector3.ZERO
	if rad_to_deg(v.angle_to(_frente())) > 70.0:
		return _frente() * 0.6
	return _desvia(_solta_dos_outros(v.normalized()).normalized()) * (Diretor.entre(3.9, 5.0) if d > 3.0 else Diretor.entre(2.2, 3.0)) * ficha.corre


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


# ------------------------------------------------------------------ poderes

func _tenta_poder(d: float) -> bool:
	if _descanso_poder > 0.0 or lio.estados.atual == PlayerStateMachine.State.DEAD:
		return false
	var da: Array = (ficha.poderes as Array).filter(func(p: String) -> bool:
		return d > FichasMonstros.PODERES[p].de and d < FichasMonstros.PODERES[p].ate)
	if da.is_empty() or randf() > Diretor.entre(0.012, 0.05):
		return false
	var p: String = da.pick_random()
	if p != "passo" and not _caminho_livre():
		return false
	_poder = p
	_bateu = false
	_descanso_poder = FichasMonstros.PODERES[p].descanso * Diretor.entre(1.35, 0.7)
	_troca(E.PODER)
	_golpe = ""
	if FichasMonstros.PODERES[p].anim != "":
		_anim.stop(true)
		_toca(FichasMonstros.PODERES[p].anim, 0.14, _ritmo())
		Sons.tocar("criatura_arma", global_position + Vector3.UP * 1.7, 1.0, 0.7)
	if p == "passo":
		_planeja_passo()
	return true


func _caminho_livre() -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.4, lio.global_position + Vector3.UP * 1.2, 1)).is_empty()


## Animação mais rápida quando a luta está dura.
func _ritmo() -> float:
	return ficha.ritmo * Diretor.entre(0.88, 1.15)


func _conjurar() -> void:
	var p: Dictionary = FichasMonstros.PODERES[_poder]
	var r := _ritmo() if p.anim != "" else 1.0
	if _poder == "passo":
		_some = smoothstep(0.0, p.solta, _t) if not _bateu else 1.0 - smoothstep(p.solta, p.fim, _t)
	if not _bateu and _t * r >= p.solta:
		_bateu = true
		var dano := int(p.dano * ficha.dano * Diretor.entre(0.75, 1.3))
		match _poder:
			"seta":
				SetaSombra.lancar(get_parent(), global_position + _frente() * 0.8 + Vector3.UP * 1.35, self, lio, dano, ficha.cor)
			"espinhos":
				EspinhosSombra.criar(get_parent(), global_position + _frente() * 0.6, lio, dano, ficha.cor)
				Sons.tocar("chao_bate", global_position, 0.0, 0.8)
			"passo":
				_reaparece()
			_:
				_poder_proprio(_poder, dano)
	if _t * r >= p.fim:
		_some = 0.0
		if _poder == "passo" and Diretor.pode_atacar(self) and _ate_lio().length() < 3.0:
			_ataca("garra_1")
		else:
			_descanso = Diretor.entre(1.6, 0.6)
			_troca(E.ESPREITA)


## Os poderes que só um mestre tem (forjador.gd e os que vierem).
func _poder_proprio(_p: String, _dano: int) -> void:
	pass


## Passo de sombra: some numa nuvem e volta ao lado ou atrás do Lio.
func _planeja_passo() -> void:
	var atras := -Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	_vulto = global_position
	for a: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.2]:
		var p := lio.global_position + atras.rotated(Vector3.UP, a) * 2.0
		if limites.is_valid() and limites.call(p.x, p.z) > 0.0:
			continue
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.6, p + Vector3.DOWN * 1.6, 1))
		if h and h.position.y < p.y + 0.6:
			_vulto = h.position
			break
	Sons.tocar("sombra_passo", global_position + Vector3.UP, 0.0)
	_solta(fumaca(34, 0.5), global_position + Vector3.UP * 0.9, 3.5)
	EfeitosGolpe.selo(get_parent(), _vulto, 1.1, ficha.cor, 0.0, 0.9, 1.0)       # o chão avisa onde ele vai sair


func _reaparece() -> void:
	global_position = _vulto + Vector3.UP * 0.05
	reset_physics_interpolation()
	var v := _ate_lio()
	_rumo = atan2(v.x, v.z)
	_solta(fumaca(34, 0.5), global_position + Vector3.UP * 0.9, 3.5)
	EfeitosGolpe.clarao(get_parent(), global_position + Vector3.UP * 1.1, ficha.cor, 1.8, 3.0)


# ------------------------------------------------------------------ atacar

func _ataca(g: String) -> void:
	Diretor.ataca(self, true)
	_golpe = g
	_bateu = false
	_troca(E.GOLPE)
	_avisou = false
	_anim.stop(true)
	if g == "investe":
		_toca("ruge", 0.12, 1.5)
	else:
		_toca(g, 0.14, _ritmo())
	Sons.tocar("criatura_arma", global_position + Vector3.UP * 1.7, 0.0, 0.8 if g in ["esmaga", "investe"] else randf_range(0.95, 1.1))
	Sons.tocar("assobio_forte" if g == "esmaga" else "assobio_2", global_position + Vector3.UP * 1.4, -4.0, 0.8, GOLPES[g].acerto / _ritmo() - 0.16)


func _golpear(_dt: float) -> Vector3:
	var g: Dictionary = GOLPES[_golpe]
	var v := _ate_lio()
	var t := _t * _ritmo()
	if not _avisou and t >= g.trava - 0.14:
		_avisou = true                      # o brilho na garra: é agora
		_brilho(g.has("derruba"))
	if _golpe == "investe":
		return _investir(g, v, t)
	if not _bateu and t >= g.acerto:
		_bateu = true
		if _golpe == "esmaga":
			lio.camera.tremer(0.05 * smoothstep(8.0, 1.5, v.length()))
			Sons.tocar("criatura_bate", global_position + _frente(), 0.0, 0.8)
			var onde: Vector3 = global_position + _frente() * 1.3 * ficha.braco
			EfeitosGolpe.marca(get_parent(), onde, 1.1 * ficha.braco, ficha.cor, 1.0, 9.0)
			EfeitosGolpe.poeira(get_parent(), onde, 1.2 * ficha.braco, 14, 2.2)
			EfeitosGolpe.entulho(get_parent(), onde, int(5 * ficha.braco), 3.2, 0.08)
			EfeitosGolpe.faiscas(get_parent(), onde + Vector3.UP * 0.1, Vector3.UP, ficha.cor, 34, 5.0, 0.013, 70.0)
			Sopro.bater(onde, 2.6 * ficha.braco, 1.0)
		if v.length() < g.alcance * ficha.braco and rad_to_deg(v.angle_to(_frente())) < g.abre:
			if lio.get_node("CombatComponent").apanhar(int(g.dano * ficha.dano * Diretor.entre(0.7, 1.3)), global_position, {"derruba": g.has("derruba")}):
				Sons.tocar("criatura_bate", lio.global_position + Vector3.UP, -2.0, randf_range(0.95, 1.1))
	if t >= g.fim:
		if g.emenda != "" and v.length() < 3.0 and randf() < Diretor.entre(0.35, 1.0):
			_ataca(g.emenda)
		else:
			Diretor.ataca(self, false)
			_descanso = randf_range(0.8, 1.2) * Diretor.entre(2.0, 0.7)
			_lado = 1.0 if randf() < 0.5 else -1.0
			_troca(E.ESPREITA)
	# o avanço acontece junto com a garra e para antes de atropelar
	if t > g.trava and t < g.acerto + 0.08:
		return _frente() * minf(g.pulo * Diretor.entre(0.9, 1.2), maxf(0.0, (v.length() - 1.25) * 5.0))
	return Vector3.ZERO


## O corpo encolhe, a garra brilha e ele vem em linha reta. Se der com uma parede ou um tronco, fica tonto.
func _investir(g: Dictionary, v: Vector3, t: float) -> Vector3:
	if t < g.acerto:
		return Vector3.ZERO
	if _anim.current_animation != "correr" and not _bateu:
		_toca("correr", 0.10, 2.3)
	if not _bateu:
		if v.length() < g.alcance * lerpf(1.0, ficha.braco, 0.5) and rad_to_deg(v.angle_to(_frente())) < g.abre:
			_bateu = true
			if lio.get_node("CombatComponent").apanhar(int(g.dano * ficha.dano * Diretor.entre(0.7, 1.3)), global_position, {"derruba": true}):
				Sons.tocar("criatura_bate", lio.global_position + Vector3.UP, 0.0, 0.8)
				lio.camera.tremer(0.06)
		elif is_on_wall() and t > g.acerto + 0.12 and get_wall_normal().dot(_frente()) < -0.55:
			_bateu = true
			lio.camera.tremer(0.05)
			Sons.tocar("chao_bate", global_position + _frente(), 2.0, 0.7)
			EfeitosGolpe.entulho(get_parent(), global_position + _frente() * 0.8, 9, 3.4, 0.10)
			EfeitosGolpe.poeira(get_parent(), global_position + _frente() * 0.6, 1.2, 18, 2.0)
			_tranco = -_frente() * 0.5
			_larga()
			_casca = minf(_casca, ficha.casca * 0.4)
			_troca(E.ATORDOADO)
			return Vector3.ZERO
		elif t > g.acerto + 1.15 or v.length() > 2.0 and v.normalized().dot(_frente()) < -0.2 and t > g.acerto + 0.35:
			_bateu = true                  # passou direto: freia e fica de costas para o Lio
	if _bateu and not _bateu_ha > 0.0:
		_bateu_ha = t
		_toca("dano", 0.25, 0.7)
	if _bateu and t > _bateu_ha + 0.75:
		_bateu_ha = 0.0
		Diretor.ataca(self, false)
		_descanso = randf_range(0.8, 1.2) * Diretor.entre(2.0, 0.7)
		_troca(E.ESPREITA)
	if int(_t * 60) % 9 == 0 and not _bateu:
		EfeitosGolpe.poeira(get_parent(), global_position, 0.5, 5, 1.0)
	return _frente() * g.pulo * Diretor.entre(0.85, 1.1) * (0.0 if _bateu else 1.0)


var _bateu_ha := 0.0


## Um clarão nas garras um instante antes do golpe: roxo dá para aparar no reflexo, vermelho derruba.
func _brilho(forte: bool) -> void:
	for o: String in (["LeftMiddleDistal", "RightMiddleDistal"] if forte else ["RightMiddleDistal" if _golpe == "garra_1" else "LeftMiddleDistal"]):
		var p := (_esqueleto.global_transform * _esqueleto.get_bone_global_pose(_esqueleto.find_bone(o))).origin
		EfeitosGolpe.clarao(get_parent(), p, PERIGO if forte else ficha.cor, (1.5 if forte else 0.9) * ficha.tamanho, 1.1 if forte else 0.6, 0.26)
	if forte:
		Sons.tocar("rebate", global_position + Vector3.UP * 1.6, -9.0, 0.6)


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

## `como`: postura (vezes o dano), ergue e empurra (m/s), poder, tonteia, derruba.
func levar_golpe(golpe: String, de_onde: Vector3, dano: int, como := {}) -> void:
	if estado == E.MORTO or _some > 0.5:
		return
	var poder: String = como.get("poder", "")
	var d := global_position - de_onde
	d.y = 0.0
	d = d.normalized() if d.length() > 0.02 else -_frente()
	# quem repete sempre o mesmo golpe acaba lido: ele recua na hora e fica fora do alcance
	if estado in [E.PERSEGUE, E.ESPREITA] and Golpes.FICHAS.has(golpe) and como.get("ergue", 0.0) == 0.0 and randf() < Diretor.previsto(golpe) * Diretor.entre(0.1, 0.75):
		_recua(d)
		return
	var furtivo := estado in [E.RONDA, E.DESCONFIA]
	var com_cajado: bool = como.get("arma", "cajado") == "cajado"
	var magia: bool = como.get("feitico", false)
	var estava_aberto := aberto
	var fere := 1.0
	var pesa: float = como.get("postura", 1.0)
	var resvala := false                    # a arma errada: pedra que não cede, fumaça que não segura
	if furtivo:
		fere = 2.0
	elif estava_aberto:
		fere = (1.85 if com_cajado else 1.15) if estado != E.NO_AR else (1.4 if com_cajado else 1.1)
	if _casca > 0.0:
		resvala = com_cajado
		fere *= 0.55 if com_cajado and magia else 0.30 if com_cajado else 0.75
		_casca -= dano * pesa * (0.35 if com_cajado else 1.0)
		pesa *= 0.25
	elif ficha.fraco == "cajado":
		resvala = not com_cajado and not magia
		fere *= 1.25 if com_cajado else 0.8 if magia else 0.45
		pesa *= 1.0 if com_cajado else 0.45
	vida -= dano * fere
	_postura -= dano * pesa
	_tranco += d * clampf(dano * 0.026, 0.22, 0.85)
	if resvala:
		_resvalou(d, com_cajado)
	if estava_aberto and com_cajado and not resvala:
		_castigo(d)
	if _casca <= 0.0 and _placas and _placas.visible:
		_quebra_a_casca(d)
	_cura_postura = 0.0
	_clarao = 1.0
	_suspeita = 1.0
	_seguidos += 1
	Diretor.acertou(golpe)
	velocity += d * (2.0 + dano * 0.10 + como.get("empurra", 0.0)) / ficha.tamanho ** 2.0
	velocity = Vector3(velocity.x, 0, velocity.z).limit_length(9.5) + Vector3(0, velocity.y, 0)
	var p := Efeitos.particulas(Vector3.ZERO, 26, 0.7, Vector2(0.035, 0.035), Color(0.72, 0.42, 1.0), Color(0.35, 0.06, 0.9, 0.0), 2.6, 0.10, 4.0, Vector3(0, -4.5, 0))
	_solta(p, global_position + Vector3.UP * 1.25 - d * 0.25, 1.0)
	Sons.tocar("impacto", global_position + Vector3.UP, clampf(dano * 0.12 - 3.0, -3.0, 3.0), randf_range(0.92, 1.08) * (1.15 if dano < 15 else 0.9))
	if poder == "chama" and golpe != "rebatida":
		queimar(3.2 if golpe == "fogo" else 1.6)
	if vida <= 0.0:
		_morrer()
		return
	var parava: bool = golpe in ["golpe_forte", "finca", "ascende", "voz", "peso", "fogo", "rebatida", "travessia", "contra"]
	if resvala and not estava_aberto:
		if estado == E.ESPREITA or estado == E.PERSEGUE:
			velocity += d * 1.2
		return
	if como.get("prende", 0.0) > 0.0:
		prender(como.prende)
	if (como.get("ergue", 0.0) > 0.0 or como.get("derruba", false)) and (ficha.tamanho < 1.2 or estava_aberto) and not ficha.has("firme"):
		_larga()
		_troca(E.NO_AR)
		velocity.y = como.get("ergue", 1.5) / ficha.tamanho
		_anim.stop(true)
		_toca("dano", 0.06, 0.6)
		Sons.tocar("criatura_dano", global_position + Vector3.UP * 1.6, -1.0, randf_range(0.95, 1.1))
	elif estado == E.NO_AR:
		velocity.y = maxf(velocity.y, 2.4)          # no ar, cada golpe o segura mais um pouco
	elif (_postura <= 0.0 or como.get("tonteia", false)) and estado != E.ATORDOADO:
		_larga()
		_postura = maxf(_postura, 0.0)
		_troca(E.ATORDOADO)
		Sons.tocar("criatura_dano", global_position + Vector3.UP * 1.6, 0.0, 0.8)
	elif estado == E.ATORDOADO:
		_toca("atordoado", 0.1)
	elif estado in [E.GOLPE, E.PODER] and (_golpe in ["esmaga", "investe"] or _poder == "espinhos" or _t > 0.4) and not parava and not estava_aberto:
		pass                                 # no meio do ataque ele aguenta golpe leve
	elif _aguenta() and not estava_aberto:
		pass
	else:
		_larga()
		_troca(E.DANO)
		_anim.stop(true)
		_toca("dano", 0.06)
		Sons.tocar("criatura_dano", global_position + Vector3.UP * 1.6, -2.0, randf_range(0.95, 1.15))


## Os mestres quase não se dobram enquanto a postura não quebra.
func _aguenta() -> bool:
	return false


## O cajado bate na pedra e volta; o punho atravessa a fumaça. O jogador vê e ouve que esta não é a arma.
func _resvalou(d: Vector3, com_cajado: bool) -> void:
	var p: Vector3 = global_position + Vector3.UP * 1.25 * ficha.tamanho - d * 0.35
	if com_cajado:
		EfeitosGolpe.faiscas(get_parent(), p, -d + Vector3.UP * 0.3, Color(1.0, 0.86, 0.62), 22, 5.5, 0.010, 40.0)
		Sons.tocar("rebate", p, -3.0, randf_range(0.75, 0.9))
	else:
		_solta(fumaca(16, 0.30), p + d * 0.5, 2.2)
		Sons.tocar("sombra_passo", p, -10.0, 1.7)


## O cajado pega quem está sem defesa.
func _castigo(d: Vector3) -> void:
	var p: Vector3 = global_position + Vector3.UP * 1.25 * ficha.tamanho
	EfeitosGolpe.clarao(get_parent(), p - d * 0.2, ficha.cor, 1.8, 3.2, 0.24)
	EfeitosGolpe.faiscas(get_parent(), p, d + Vector3.UP * 0.4, ficha.cor, 40, 8.0, 0.014, 45.0)
	Sons.tocar("criatura_dano", p, 1.0, 0.75)


## As placas caem de uma vez: ele fica nu e tonto.
func _quebra_a_casca(d: Vector3) -> void:
	_casca = 0.0
	_placas.visible = false
	for o: String in ["UpperChest", "LeftUpperArm", "RightUpperArm", "LeftLowerArm", "RightLowerLeg", "Hips"]:
		var p := (_esqueleto.global_transform * _esqueleto.get_bone_global_pose(_esqueleto.find_bone(o))).origin
		EfeitosGolpe.entulho(get_parent(), p - Vector3.UP * 0.1, 3, 3.6, 0.075 * ficha.tamanho)
		EfeitosGolpe.poeira(get_parent(), p, 0.4, 4, 1.4)
	EfeitosGolpe.clarao(get_parent(), global_position + Vector3.UP * 1.3, ficha.cor, 2.6 * ficha.tamanho, 4.0, 0.4)
	EfeitosGolpe.ar(get_parent(), global_position + Vector3.UP * 1.2, 2.4, ficha.cor, 0.35)
	Sons.tocar("chao_bate", global_position + Vector3.UP, 2.0, 1.25)
	lio.camera.tremer(0.04)
	_tranco += d * 0.5
	_postura = 0.0
	perdeu_a_casca.emit()


## Presa ao chão por `s` segundos: vê e golpeia, mas não anda.
func prender(s: float) -> void:
	_preso = maxf(_preso, s)


var _preso := 0.0


## Saiu do atordoamento. Os mestres respondem.
func _voltou_a_si() -> void:
	pass


## Solta a vez de atacar e o poder que estava preparando.
func _larga() -> void:
	Diretor.ataca(self, false)
	_golpe = ""
	_poder = ""
	_some = 0.0
	_bateu_ha = 0.0


## Apanhou vários golpes seguidos: conforme a força da luta, revida ou escapa para trás.
func _depois_de_apanhar() -> void:
	if _seguidos >= 3 and randf() < Diretor.entre(0.15, 0.6):
		_seguidos = 0
		_recua(-_ate_lio().normalized())
	elif _seguidos >= 2 and randf() < Diretor.entre(0.1, 0.5) and _ate_lio().length() < 2.6 and Diretor.pode_atacar(self):
		_seguidos = 0
		_ataca("garra_2")
	else:
		_troca(E.PERSEGUE)


func _recua(d: Vector3) -> void:
	_larga()
	_troca(E.RECUA)
	var para := _desvia(d)
	velocity = Vector3(para.x, 0, para.z) * 7.5
	_toca("andar", 0.08, 2.0)
	_solta(fumaca(14, 0.35), global_position + Vector3.UP * 0.8, 2.6)
	Sons.tocar("sombra_passo", global_position + Vector3.UP, -8.0, 1.4)


func queimar(s: float) -> void:
	_queima = maxf(_queima, s)
	_fogo.emitting = true


## Preso no ar por `s` segundos, `alto` metros acima do chão (0 = só congela onde está).
func suspender(s: float, alto: float) -> void:
	if estado == E.MORTO:
		return
	_larga()
	_suspenso = s
	_altura_suspenso = alto
	_troca(E.NO_AR)
	_anim.stop(true)
	_toca("atordoado" if alto > 0.0 else "dano", 0.10, 0.7 if alto > 0.0 else 0.15)
	velocity = Vector3.ZERO


## No ar: ou o poder o segura, ou ele cai e se estatela.
func _pairar(dt: float) -> void:
	if _suspenso > 0.0:
		_suspenso -= dt
		velocity = Vector3(0, _altura_suspenso * 2.6 * smoothstep(0.0, 0.5, _suspenso), 0)
		_visual.rotation.z = sin(_t * 2.3) * 0.16 * signf(_altura_suspenso)
	else:
		velocity = Vector3(velocity.x * exp(-1.6 * dt), velocity.y - 15.0 * dt, velocity.z * exp(-1.6 * dt))
	move_and_slide()
	_girar_corpo()
	if _suspenso > 0.0:
		_visual.rotation.x = sin(_t * 1.7) * 0.22 * signf(_altura_suspenso)
	if _suspenso <= 0.0 and is_on_floor() and _t > 0.12 and velocity.y <= 0.0:
		EfeitosGolpe.poeira(get_parent(), global_position, 0.8, 9, 1.4)
		Sons.tocar("criatura_bate", global_position, -4.0, 0.7)
		if _postura <= 0.0:
			_troca(E.ATORDOADO)
		else:
			_troca(E.DANO)
			_toca("dano", 0.08)
	_arder(dt)
	_aparencia(dt)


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
	_larga()
	Diretor.matou()
	Progresso.ganhar(ficha.experiencia)
	for i: Array in ficha.deixa:
		if randf() < i[1]:
			Progresso.guardar(i[0])
	Almas.voar(get_parent(), global_position + Vector3.UP * 1.0, lio, ficha.cor)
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
	t.tween_method(func(k: float) -> void:
		_pele.set_shader_parameter("sumindo", k)
		if _pele_placas:
			_pele_placas.set_shader_parameter("sumindo", k), 0.0, 1.0, 2.2)
	t.tween_interval(2.0)
	t.tween_callback(queue_free)
	morreu.emit()


# ------------------------------------------------------------------ corpo

func _girar_corpo() -> void:
	var b := Basis(Vector3.UP, _rumo)
	if _tranco.length() > 0.01:
		b = Basis(Vector3.UP.cross(_tranco).normalized(), minf(_tranco.length(), 0.6) * 0.62) * b
	_visual.basis = b.scaled(Vector3.ONE * ficha.tamanho)


func _mover(quer: Vector3, olha: Vector3, giro: float, dt: float) -> void:
	_tranco *= exp(-7.0 * dt)
	if _preso > 0.0:
		_preso -= dt
		quer = Vector3.ZERO
	var p := Vector3(velocity.x, 0, velocity.z).move_toward(quer, ((40.0 if _golpe == "investe" else 22.0) if estado == E.GOLPE else 16.0 if estado in [E.DANO, E.ATORDOADO, E.MORTO] else 9.0) * dt)
	velocity = Vector3(p.x, -1.0 if is_on_floor() else velocity.y - 14.0 * dt, p.z)
	move_and_slide()
	if olha.length_squared() > 0.01:
		var falta := angle_difference(_rumo, atan2(olha.x, olha.z))
		_rumo = wrapf(_rumo + clampf(falta * 6.0, -giro, giro) * dt, -PI, PI)
	_girar_corpo()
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
		E.PODER: alvo = 4.6 if not _bateu else 1.4
		E.ATORDOADO: alvo = 0.35
		E.MORTO: alvo = 0.25
	_energia = lerpf(_energia, alvo, 1.0 - exp(-(7.0 if alvo > _energia else 4.0) * dt))
	_clarao = move_toward(_clarao, 0.0, dt * 5.0)
	_pele.set_shader_parameter("energia", _energia)
	_pele.set_shader_parameter("clarao", _clarao)
	_pele.set_shader_parameter("queima", clampf(_queima, 0.0, 1.0))
	if _placas and _placas.visible:
		_pele_placas.set_shader_parameter("quebra", 1.0 - _casca / ficha.casca)
		_pele_placas.set_shader_parameter("clarao", _clarao)
		_pele_placas.set_shader_parameter("energia", _energia)
		_pele_placas.set_shader_parameter("queima", clampf(_queima, 0.0, 1.0))
	if estado != E.MORTO:
		_pele.set_shader_parameter("sumindo", _some)
		if _placas and _placas.visible:
			_pele_placas.set_shader_parameter("sumindo", _some)
	_raios.forca = 0.0 if estado == E.MORTO else _energia
	_luz.light_energy = 0.16 * _energia * (1.0 + 0.2 * sin(Time.get_ticks_msec() * 0.013)) + 3.0 * clampf(_queima, 0.0, 1.0)
	_luz.light_color = (ficha.cor as Color).lerp(Color(1.0, 0.45, 0.14), clampf(_queima, 0.0, 1.0) * 0.8)
