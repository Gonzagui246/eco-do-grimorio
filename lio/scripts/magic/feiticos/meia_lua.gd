## Chama, leve. Uma lâmina de fogo em pé que sai do cajado, corre rente ao chão e deixa o mato queimando.
extends Node3D

const VEL := 17.0
const COR := Color(1.0, 0.42, 0.10)

var m: MagicComponent
var nivel := 1
var d := Vector3.FORWARD
var _t := 0.0
var _andou := 0.0
var _longe := 10.0
var _ultima := 0.0
var _feridos: Array = []
var _fitas: Array[FitaLarga] = []
var _luz := OmniLight3D.new()


static func juntar(m: MagicComponent, nivel: int) -> void:
	Feitico.roda(m.lio, Transform3D(Basis(Vector3.BACK, 0.5), Vector3.UP * 1.2), Vector2(1.7, 1.2), 0.42 * Feitico.por(Feitico.LARGURA, nivel), "chama", 0.40, 2 + nivel, {"inclina": 18.0, "volta": 250.0})


static func soltar(m: MagicComponent, nivel: int) -> void:
	var f := m.para_o_alvo()
	var angulos: Array = [[0.0], [-4.0, 4.0], [0.0, 24.0, -24.0]][nivel - 1]
	for i in angulos.size():
		var n: Node3D = load("res://scripts/magic/feiticos/meia_lua.gd").new()
		n.m = m
		n.nivel = nivel
		n.d = f.rotated(Vector3.UP, deg_to_rad(angulos[i]))
		n.set_meta("tomba", [0.55, -0.60, 0.6][i] if nivel < 3 else [0.45, -0.75, 0.80][i])
		n.position = m.lio.global_position + n.d * 0.9
		m.lio.get_parent().add_child(n)
	EfeitosGolpe.clarao(m.lio.get_parent(), m.ponta(), COR, 2.4, 3.6, 0.3)
	Sons.tocar("fogo_lanca", m.lio.global_position, 3.0, 0.9)
	m.lio.camera.tremer(0.035 + 0.012 * nivel)
	m.lio.camera.empurrar(-0.08)


func _ready() -> void:
	_longe = Feitico.por([10.0, 12.0, 14.0], nivel)
	basis = Basis(Vector3.UP, atan2(d.x, d.z))
	var raio: float = Feitico.por([1.15, 1.35, 1.75], nivel)
	# uma lua deitada em diagonal, com o bojo para onde ela corre e a face virada para quem a lançou
	for i in 2 + nivel:
		var b := Basis(Vector3.BACK, float(get_meta("tomba", 0.0)) + randf_range(-0.08, 0.08)) * Basis(Vector3.RIGHT, -0.62)
		var c := FitaLarga.arco(Vector2.ONE * raio * (1.0 + 0.13 * i), -118 - 6 * i, 118 + 6 * i, 0.0, 0.0, b, 0.80, 40)
		var f := FitaLarga.no(self, Transform3D(Basis(), Vector3(0, 1.05 * Feitico.por([1.0, 1.05, 1.25], nivel), -raio * 0.55 - 0.14 * i)), c, Vector3(0.06, 1.05, 0.06) * Feitico.por([1.0, 1.15, 1.45], nivel) * (1.0 - 0.10 * i), "chama", {"solto": true, "corre": 2.4})
		f.mat.set_shader_parameter("cabeca", 1.4)
		f.mat.set_shader_parameter("cauda", -1.0)
		_fitas.append(f)
	_luz.light_color = COR
	_luz.omni_range = 7.0
	_luz.light_energy = 5.0
	_luz.position.y = 1.0
	add_child(_luz)
	var fogo := Efeitos.chamas(22 if not MateriaisCenario.leve else 9, 0.40, Vector2(0.34, 0.50), 0.7, 0.45, 0.35)
	fogo.position = Vector3(0, 0.5, -0.2)
	fogo.local_coords = false
	add_child(fogo)


func _physics_process(dt: float) -> void:
	_t += dt
	var passo := VEL * dt
	var alvo := Feitico.chao(self, global_position + d * passo)
	var bateu := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.9, global_position + Vector3.UP * 0.9 + d * (passo + 0.5), 1))
	global_position = alvo
	_andou += passo
	var k := _andou / _longe
	for f in _fitas:
		f.mat.set_shader_parameter("rasga", 0.75 * smoothstep(0.12, 0.0, _t) + smoothstep(0.65, 1.0, k))
		f.mat.set_shader_parameter("brilho", 2.3)
	Feitico.ferir(m, "meia_lua", global_position, 1.35 + 0.25 * nivel, 30.0 * Feitico.por(Feitico.DANO, nivel) / (1.0 + 0.55 * (nivel - 1)), {"postura": 0.9, "empurra": 2.5}, Vector3.ZERO, 180.0, _feridos)
	if _andou - _ultima > 1.7:
		_ultima = _andou
		EfeitosGolpe.marca(get_parent(), global_position, 0.75 + 0.15 * nivel, COR, 0.5, 15.0)
		FogoNoChao.criar(get_parent(), global_position, 0.7)
		EfeitosGolpe.faiscas(get_parent(), global_position + Vector3.UP * 0.4, Vector3.UP, COR, 16, 5.0, 0.012, 50.0)
	if int(_t * 60) % 7 == 0:
		Sopro.bater(global_position, 1.8, 0.8)
	if bateu or k >= 1.0:
		set_physics_process(false)
		var p := global_position
		if bateu:
			ImpactoFogo.criar(get_parent(), p + Vector3.UP * 0.9, bateu.normal)
		EfeitosGolpe.clarao(get_parent(), p + Vector3.UP * 0.8, COR, 2.4, 3.2, 0.3)
		Feitico.choque(get_parent(), p + Vector3.UP * 0.9, d, Vector2(0.4, 1.7), 0.5, "chama", 0.4, 3)
		Sopro.queimar(p - d * _andou * 0.4, _andou * 0.42)
		queue_free()
