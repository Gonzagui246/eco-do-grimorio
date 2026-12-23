## O rastro das armas: a fita que as pontas do cajado, os punhos e os pés deixam no ar, a ponta acesa e as brasas que ela solta.
## Sem magia, é só o ar cortado, quase invisível.
class_name RastroCajado
extends Node3D

const PONTAS := [[Vector3(0.02, 0.74, 0), Vector3(0, 0.18, 0), 1.0], [Vector3(0, -1.06, 0), Vector3(0, -0.45, 0), 0.6]]       ## [ponta, base da lâmina, força]
const DURA := [0.18, 0.30]              ## segundos que a fita dura, sem e com magia
const SOBRA := 1.55                     ## com magia, a fita passa da ponta do cajado
## Punhos e pés: osso, meia largura da fita sem e com magia.
const MEMBROS := {"Left": "LeftMiddleProximal", "Right": "RightMiddleProximal", "LeftFoot": "LeftFoot", "RightFoot": "RightFoot", "LeftUpper": "LeftUpperArm"}
const MEIOS := 6                        ## pontos entre duas posições guardadas, para a curva sair lisa
const SEM_MAGIA := Color(0.62, 0.70, 0.85)

var combate: CombatComponent
var cor := SEM_MAGIA
var magia := 0.0                        ## 0 = arma comum, 1 = com magia
var nome_da_cor := "chama"              ## em FitaLarga.CORES
var _aceso := 0.0
var _passado: Array[Array] = [[], [], [], []]        ## duas pontas do cajado e dois membros: [ponta, base, força, instante, ponta em relação ao Lio, meio]
var _das_maos := false
var _membros: Array[String] = []
var _esqueleto: Skeleton3D
var _agora := 0.0
var _onde := Vector3.ZERO
var _malha := ImmediateMesh.new()
var _lamina := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _luz := OmniLight3D.new()
var _brilho := MeshInstance3D.new()
var _mat_brilho := ShaderMaterial.new()
var _brasas: GPUParticles3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mat.shader = preload("res://shaders/rastro.gdshader")
	_mat.set_shader_parameter("ruido", Caminhante.ruido())
	_lamina.mesh = _malha
	_lamina.top_level = true
	_lamina.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamina.extra_cull_margin = 4.0
	add_child(_lamina)
	_mat_brilho.shader = preload("res://shaders/luz.gdshader")
	_mat_brilho.set_shader_parameter("ruido", Caminhante.ruido())
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 0.55)
	q.material = _mat_brilho
	_brilho.mesh = q
	_brilho.position = PONTAS[0][0]
	_brilho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_brilho)
	_luz.position = PONTAS[0][0]
	_luz.omni_range = 5.0
	_luz.light_volumetric_fog_energy = 0.6
	add_child(_luz)
	_brasas = Efeitos.particulas(PONTAS[0][0], 40 if not MateriaisCenario.leve else 14, 0.8, Vector2(0.010, 0.010), Color.WHITE, Color(1, 1, 1, 0), 0.5, 0.05, 6.0, Vector3(0, 0.6, 0))
	_brasas.local_coords = false
	_brasas.preprocess = 0.0
	_brasas.emitting = false
	add_child(_brasas)
	_esqueleto = combate.lio.get_node("VisualRoot/CharacterModel").find_child("Skeleton3D", true, false)
	Progresso.mudou.connect(_troca_de_poder)
	combate.trocou_de_arma.connect(func(_a: String) -> void: _troca_de_poder())
	combate.comecou_golpe.connect(_comecou)
	_troca_de_poder()


func _comecou(g: String, _s: String) -> void:
	_troca_de_poder()
	_membros.clear()
	if _das_maos:
		var p: String = Golpes.FICHAS[g].get("punho", "Right")
		_membros.append(p)
		if g == "m_chao":
			_membros.append("Left")


## Refaz a cor: a do poder no cajado ou, com ele gigante, a da luz.
func acender() -> void:
	_troca_de_poder()


func _troca_de_poder() -> void:
	_das_maos = combate.arma == "maos"
	var p: Dictionary = Poderes.GIGANTE.mago if combate.especial.ativo else Poderes.MAOS if _das_maos and Progresso.maos else {} if _das_maos else Poderes.FICHAS.get(Progresso.poder, {})
	cor = p.get("cor", SEM_MAGIA)
	magia = 1.0 if p else 0.0
	nome_da_cor = "luz" if combate.especial.ativo else "maos" if _das_maos else Progresso.poder if p else "chama"
	for n: String in ["quente", "meio", "fria", "fumo", "fio"]:
		_mat.set_shader_parameter(n, FitaLarga.CORES[nome_da_cor][n])
	_luz.omni_range = 5.0 * (2.4 if combate.especial.ativo else 1.0)
	_mat.set_shader_parameter("magia", magia)
	_mat_brilho.set_shader_parameter("cor", cor)
	_luz.light_color = cor.lerp(Color.WHITE, 0.15)
	((_brasas.draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_color = Color(cor.r * 4.0, cor.g * 4.0, cor.b * 4.0)


func _physics_process(dt: float) -> void:
	var s := combate.lio.estados.atual
	var bate := s in [PlayerStateMachine.State.ATTACK_LIGHT, PlayerStateMachine.State.ATTACK_HEAVY]
	_aceso = move_toward(_aceso, 1.0 if bate or s == PlayerStateMachine.State.CAST else 0.0, dt * (12.0 if bate else 3.5))
	# num salto (Travessia, teleporte) a lâmina não pode ligar um lugar ao outro
	var onde := combate.lio.global_position
	if onde.distance_to(_onde) > 0.25:
		_passado = [[], [], [], []]
	_onde = onde
	_agora += dt
	var dura: float = DURA[int(magia)] * (0.5 if _das_maos else 1.0)
	var corta := _cortando() if bate else 0.55
	for i in 4:
		var p := _passado[i]
		if _das_maos != (i >= 2) or i - 2 >= _membros.size():
			while p and _agora - p[-1][3] > dura:
				p.pop_back()
			continue
		var ponta: Vector3
		var base: Vector3
		var meio: Vector3
		if i < 2:
			base = global_transform * (PONTAS[i][1] as Vector3)
			meio = global_transform * (PONTAS[i][0] as Vector3)
			ponta = base + (meio - base) * (SOBRA if magia > 0.0 else 1.0)
		else:
			meio = _esqueleto.global_transform * _esqueleto.get_bone_global_pose(_esqueleto.find_bone(MEMBROS[_membros[i - 2]])).origin
			# a fita fica de pé em relação ao caminho do punho
			var ida: Vector3 = (meio - p[0][5]) if not p.is_empty() else Vector3.FORWARD
			var lado := Vector3.UP
			if ida.length() > 0.02:
				ida = ida.normalized()
				lado = Vector3.UP - ida * ida.y
				lado = lado.normalized() if lado.length() > 0.45 else Vector3(sin(combate.lio.rumo + PI * 0.5), 0, cos(combate.lio.rumo + PI * 0.5))
			var meia := 0.11 if magia > 0.0 else 0.05          # estreita: segue o punho sem esconder o corpo
			ponta = meio + lado * meia
			base = meio - lado * meia
		# com poucos quadros por segundo a pose fica parada entre duas contas de física: repetir o ponto faria quinas na curva
		if p.is_empty() or (ponta - onde).distance_to(p[0][4]) > 0.001:
			var v := 0.0
			if not p.is_empty():
				var passou := maxf(_agora - p[0][3], 0.001)
				v = (meio - combate.lio.velocity * passou).distance_to(p[0][5]) / passou / combate.lio.escala
			var f := smoothstep(3.5, 10.0, v) if i < 2 else smoothstep(3.0, 7.5, v)
			p.push_front([ponta, base, f * _aceso * (corta if bate or i == 0 else 0.0), _agora, ponta - onde, meio])
		while p and _agora - p[-1][3] > dura:
			p.pop_back()
	_brasas.emitting = magia > 0.0 and _aceso > 0.5 and not _das_maos
	_desenhar()


## A fita só existe na hora do corte: no preparo o cajado sobe sem riscar o ar.
func _cortando() -> float:
	var k := 0.0
	var t := combate.lio.estados.tempo
	for a: float in Golpes.FICHAS.get(combate._golpe, {"acertos": [t]}).acertos:
		k = maxf(k, smoothstep(a - 0.19, a - 0.11, t) * (1.0 - smoothstep(a + 0.12, a + 0.24, t)))
	return k


func _process(_dt: float) -> void:
	var pulsa := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.011)
	var k := magia * (0.22 + 0.9 * _aceso) * pulsa
	visible = _das_maos or combate.lio.get_node("Equipment/Staff/Cajado").visible
	if _das_maos:
		k = 0.0
	_brilho.visible = k > 0.01
	_mat_brilho.set_shader_parameter("forca", k * 0.55)
	_luz.light_energy = k * 1.6
	_luz.visible = k > 0.01


func _desenhar() -> void:
	_malha.clear_surfaces()
	_lamina.global_transform = Transform3D(Basis(), combate.lio.global_position)
	var dura: float = DURA[int(magia)] * (0.5 if _das_maos else 1.0)
	for i in 4:
		var h := _passado[i]
		if h.size() < 3 or not h.any(func(x: Array) -> bool: return x[2] > 0.02):
			continue
		var o := combate.lio.global_position
		var n := (h.size() - 1) * MEIOS
		_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _mat)
		for j in n + 1:
			var a := mini(j / MEIOS, h.size() - 2)
			var u := float(j) / MEIOS - a
			var antes: Array = h[maxi(a - 1, 0)]
			var fim: Array = h[mini(a + 2, h.size() - 1)]
			var ponta: Vector3 = (h[a][0] as Vector3).cubic_interpolate(h[a + 1][0], antes[0], fim[0], u) - o
			var base: Vector3 = (h[a][1] as Vector3).cubic_interpolate(h[a + 1][1], antes[1], fim[1], u) - o
			var f := lerpf(h[a][2], h[a + 1][2], u) * (float(PONTAS[i][2]) if i < 2 else 1.0)
			var idade := (_agora - lerpf(h[a][3], h[a + 1][3], u)) / dura
			if i >= 2:                      # a fita do punho nasce fina, abre e se fecha
				var fecha := 0.5 - 0.5 * sin(PI * clampf(idade * 1.15 + 0.12, 0.0, 1.0))
				var ao_meio := (ponta + base) * 0.5
				ponta = ponta.lerp(ao_meio, fecha)
				base = base.lerp(ao_meio, fecha)
			for k in 2:
				_malha.surface_set_color(Color(f, 0.0 if i < 2 else 1.0, 0))
				_malha.surface_set_uv(Vector2(idade, k))
				_malha.surface_add_vertex(ponta if k else base)
		_malha.surface_end()
