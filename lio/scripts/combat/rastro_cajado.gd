## Lâmina de luz atrás das duas pontas do cajado, a ponta acesa e as brasas que ela solta nos golpes.
## Sem poder no cajado, é só o ar cortado, quase invisível.
class_name RastroCajado
extends Node3D

const PONTAS := [[Vector3(0.02, 0.74, 0), Vector3(0, 0.18, 0), 1.0], [Vector3(0, -1.06, 0), Vector3(0, -0.45, 0), 0.6]]       ## [ponta, base da lâmina, força]
const DURA := 0.22                      ## segundos que a lâmina dura
const MEIOS := 6                        ## pontos entre duas posições guardadas, para a curva sair lisa
const SEM_MAGIA := Color(0.62, 0.70, 0.85)

var combate: CombatComponent
var cor := SEM_MAGIA
var magia := 0.0                        ## 0 = cajado comum, 1 = com um poder aceso
var _aceso := 0.0
var _passado: Array[Array] = [[], []]   ## por ponta: [posição da ponta, posição da base, força, instante, ponta em relação ao Lio]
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
	Progresso.mudou.connect(_troca_de_poder)
	_troca_de_poder()


## Refaz a cor: a do poder no cajado ou, com ele gigante, a da luz.
func acender() -> void:
	_troca_de_poder()


func _troca_de_poder() -> void:
	var p: Dictionary = Poderes.GIGANTE.mago if combate.especial.ativo else Poderes.FICHAS.get(Progresso.poder, {})
	cor = p.get("cor", SEM_MAGIA)
	magia = 1.0 if p else 0.0
	_luz.omni_range = 5.0 * (2.4 if combate.especial.ativo else 1.0)
	_mat.set_shader_parameter("cor", cor)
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
		_passado = [[], []]
	_onde = onde
	_agora += dt
	for i in 2:
		var p := _passado[i]
		var ponta: Vector3 = global_transform * PONTAS[i][0]
		# com poucos quadros por segundo a pose fica parada entre duas contas de física: repetir o ponto faria quinas na curva
		if p.is_empty() or (ponta - onde).distance_to(p[0][4]) > 0.001:
			var v := 0.0
			if not p.is_empty():
				var passou := maxf(_agora - p[0][3], 0.001)
				v = (ponta - combate.lio.velocity * passou).distance_to(p[0][0]) / passou / combate.lio.escala
			p.push_front([ponta, global_transform * (PONTAS[i][1] as Vector3), smoothstep(3.5, 10.0, v) * _aceso * (1.0 if bate else 0.4), _agora, ponta - onde])
		while p and _agora - p[-1][3] > DURA:
			p.pop_back()
	_brasas.emitting = magia > 0.0 and _aceso > 0.5
	_desenhar()


func _process(_dt: float) -> void:
	var pulsa := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.011)
	var k := magia * (0.22 + 0.9 * _aceso) * pulsa
	visible = combate.lio.get_node("Equipment/Staff/Cajado").visible
	_brilho.visible = k > 0.01
	_mat_brilho.set_shader_parameter("forca", k * 0.55)
	_luz.light_energy = k * 1.6
	_luz.visible = k > 0.01


func _desenhar() -> void:
	_malha.clear_surfaces()
	_lamina.global_transform = Transform3D(Basis(), combate.lio.global_position)
	for i in 2:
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
			var f := lerpf(h[a][2], h[a + 1][2], u) * float(PONTAS[i][2]) * lerpf(0.10, 1.0, magia)
			var idade := (_agora - lerpf(h[a][3], h[a + 1][3], u)) / DURA
			for k in 2:
				_malha.surface_set_color(Color(f, 0, 0))
				_malha.surface_set_uv(Vector2(idade, k))
				_malha.surface_add_vertex(ponta if k else base)
		_malha.surface_end()
