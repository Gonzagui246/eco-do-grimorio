## Travessia, pesado. Uma onda se levanta do nada, dobra para a frente, arrasta quem encontra e corta na saída.
extends Node3D

const VEL := 11.5
const COR := Color(0.16, 0.92, 0.84)

var m: MagicComponent
var nivel := 1
var d := Vector3.FORWARD
var _t := 0.0
var _andou := 0.0
var _longe := 9.0
var _larg := 3.0
var _alto := 1.4
var _presos: Array = []
var _fitas: Array[FitaLarga] = []
var _luz := OmniLight3D.new()
var _ultima := 0.0


static func juntar(m: MagicComponent, nivel: int) -> void:
	Feitico.roda(m.lio, Transform3D(Basis(), Vector3.UP * 0.35), Vector2(0.6, 2.2), 0.55 * Feitico.por(Feitico.LARGURA, nivel), "travessia", 0.60, 3 + nivel, {"inclina": 8.0, "deita": 0.7})


static func soltar(m: MagicComponent, nivel: int) -> void:
	var n: Node3D = load("res://scripts/magic/feiticos/cheia.gd").new()
	n.m = m
	n.nivel = nivel
	n.d = m.para_o_alvo()
	n.position = Feitico.chao(m.lio, m.lio.global_position + n.d * 1.2)
	m.lio.get_parent().add_child(n)
	Sons.tocar("travessia", n.position, 4.0, 0.7)
	m.lio.camera.tremer(0.05)
	m.lio.camera.empurrar(-0.14)


func _ready() -> void:
	basis = Basis(Vector3.UP, atan2(d.x, d.z))
	_longe = Feitico.por([9.0, 11.0, 13.0], nivel)
	_larg = Feitico.por([3.2, 5.0, 8.0], nivel)
	_alto = Feitico.por([1.3, 1.95, 3.0], nivel)
	# camadas de onda: cada fita atravessa de lado a lado, mais alta no meio e com a crista tombada para a frente
	var n := 4 + 2 * nivel
	for i in n:
		var u := float(i) / (n - 1)
		var pts := PackedVector3Array()
		var fora := PackedVector3Array()
		var q := FitaLarga._pontos(34)
		var volta := 1.0 if i % 2 == 0 else -1.0
		for j in q:
			var k := float(j) / (q - 1)
			var x := (k - 0.5) * _larg * volta
			var bojo := sin(PI * k)
			var h := _alto * u * (0.35 + 0.65 * bojo) + 0.12
			pts.append(Vector3(x, h, -1.0 + 1.25 * pow(u, 1.8) * bojo - 0.7 * (1.0 - bojo) + randf_range(-0.03, 0.03)))
			fora.append(Vector3(0, 0.25 + 0.9 * u, 1.0 - 0.6 * u).normalized())
		var f := FitaLarga.criar(self, Transform3D(), pts, fora, Vector3(0.25, 1.0, 0.25) * _alto * 0.78, "travessia", {"solto": true, "corre": 2.2 * volta, "sombra": 0.7})
		f.mat.set_shader_parameter("cabeca", 1.4)
		f.mat.set_shader_parameter("cauda", -1.0)
		_fitas.append(f)
	_luz.light_color = COR
	_luz.omni_range = 6.0 + _larg
	_luz.position.y = _alto
	add_child(_luz)
	var espuma := Efeitos.particulas(Vector3(0, _alto * 0.8, 0.3), (90 if nivel == 3 else 50) if not MateriaisCenario.leve else 18, 0.7, Vector2(0.035, 0.035), Color(0.8, 1.0, 0.97), Color(COR, 0.0), 2.2, _larg * 0.42, 2.4, Vector3(0, -5.0, 0))
	espuma.local_coords = false
	espuma.preprocess = 0.0
	add_child(espuma)


func _physics_process(dt: float) -> void:
	_t += dt
	var k := _andou / _longe
	var passo := VEL * dt * (0.55 + 0.45 * smoothstep(0.0, 0.2, _t))
	var bateu := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.9, global_position + Vector3.UP * 0.9 + d * (passo + 0.6), 1))
	global_position = Feitico.chao(self, global_position + d * passo)
	_andou += passo
	var some := smoothstep(0.78, 1.0, k)
	for i in _fitas.size():
		_fitas[i].scale = Vector3(1.0, smoothstep(0.0, 0.18, _t) * (1.0 - 0.55 * some), 1.0 + 0.5 * some)
		_fitas[i].mat.set_shader_parameter("rasga", 0.85 * smoothstep(0.10, 0.0, _t) + some)
		_fitas[i].mat.set_shader_parameter("brilho", 1.9)
	_luz.light_energy = 4.0 * (1.0 - some)
	if _andou - _ultima > 1.3:
		_ultima = _andou
		Sopro.bater(global_position, _larg * 0.8, 1.3)
		EfeitosGolpe.marca(get_parent(), global_position, _larg * 0.45, COR, 0.0, 9.0)
		EfeitosGolpe.poeira(get_parent(), global_position, _larg * 0.35, 8, 2.0)
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		var v := global_basis.inverse() * (a.global_position - global_position)
		if absf(v.x) < _larg * 0.5 + 0.3 and absf(v.z) < 1.3 and absf(v.y) < 2.6 and not a in _presos:
			_presos.append(a)
			if a.has_method("suspender"):
				a.suspender(maxf(0.1, (_longe - _andou) / VEL + 0.05), 0.7)
			a.levar_golpe("cheia", global_position - d, roundi(14.0 * Feitico.por(Feitico.DANO, nivel)), {"arma": "cajado", "feitico": true, "poder": "travessia", "postura": 1.2})
	# arrasta quem a onda pegou
	for a: Variant in _presos:
		if is_instance_valid(a) and a is CharacterBody3D and a.is_in_group("alvo"):
			a.move_and_collide(d * passo * 0.92)
	if bateu or k >= 1.0:
		set_physics_process(false)
		_corta()


func _corta() -> void:
	var pai: Node3D = get_parent()
	for a: Variant in _presos:
		if not is_instance_valid(a) or not a.is_in_group("alvo"):
			continue
		var p: Vector3 = a.global_position + Vector3.UP * 1.1
		for i in 2:
			var b := Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.BACK, [0.7, -0.6][i])
			FitaLarga.no(pai, Transform3D(b, p), FitaLarga.arco(Vector2.ONE * 1.5, -100, 100, 0, 0, Basis(), 0.9), Vector3(0.05, 0.55, 0.05), "travessia", {"dura": 0.34, "espera": 0.06 * i, "janela": 0.8, "forca": 1.3})
		EfeitosGolpe.faisca(pai, p, d, COR, 1.6, 1.0)
		a.levar_golpe("cheia", global_position - d, roundi(34.0 * Feitico.por(Feitico.DANO, nivel)), {"arma": "cajado", "feitico": true, "poder": "travessia", "postura": 1.4, "empurra": 4.0, "derruba": nivel >= 2})
		m.combate.acertou_feitico(1)
	Sons.tocar("corte_luz", global_position, 2.0)
	EfeitosGolpe.faiscas(pai, global_position + Vector3.UP * _alto * 0.5, d, COR, 90, 9.0, 0.014, 60.0)
	var t := create_tween()
	t.tween_interval(0.02)
	t.tween_callback(queue_free)


