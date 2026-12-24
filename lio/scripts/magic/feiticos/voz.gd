## Voz: um grito que sai do peito em anéis de símbolos e empurra o ar, a poeira e quem estiver na frente.
extends Node3D

const ABRE := 40.0                      ## graus para cada lado
const DURA := 0.62
const DANO := 26.0

var m: MagicComponent
var nivel := 1
var LONGE := 10.0
var lio: PlayerController
var _d := Vector3.FORWARD
var _t := 0.0
var _aneis: Array[MeshInstance3D] = []
var _feridos: Array[Node3D] = []
var _luz := OmniLight3D.new()
var _cor: Color = Poderes.FICHAS.voz.cor
var _proxima_poeira := 0.0


static func soltar(m: MagicComponent, nivel: int) -> void:
	var n: Node3D = load("res://scripts/magic/feiticos/voz.gd").new()
	n.lio = m.lio
	n.m = m
	n.nivel = nivel
	n.LONGE = Feitico.por([10.0, 13.0, 16.0], nivel)
	var o := m.lio.global_position + Vector3.UP * 1.35
	n._d = Vector3(sin(m.lio.rumo), 0, cos(m.lio.rumo))
	n.position = o + n._d * 0.35
	m.lio.get_parent().add_child(n)


func _ready() -> void:
	basis = Basis.looking_at(-_d)
	for i in 9:
		var a := MeshInstance3D.new()
		a.mesh = AneisMagia._elipse(1.0, 1.0, 0.24 if i % 2 == 0 else 0.08)
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/anel.gdshader")
		s.set_shader_parameter("cor", _cor)
		s.set_shader_parameter("runas", AneisMagia.RUNAS)
		s.set_shader_parameter("simbolos", 1.0 if i % 2 == 0 else 0.0)
		s.set_shader_parameter("voltas", 3.0)
		s.set_shader_parameter("fase", i * 0.23)
		s.set_shader_parameter("gira", 0.2 if i % 4 else -0.2)
		a.material_override = s
		a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(a)
		_aneis.append(a)
	_luz.light_color = _cor
	_luz.omni_range = 9.0
	_luz.light_volumetric_fog_energy = 1.2
	add_child(_luz)
	var pai := lio.get_parent()
	EfeitosGolpe.clarao(pai, position, _cor, 2.6, 3.6, 0.4)
	EfeitosGolpe.faiscas(pai, position, _d, _cor, 70, 15.0, 0.012, 30.0)
	EfeitosGolpe.selo(pai, lio.global_position, 3.2, _cor, 0.8, 1.2, 0.45)
	var l: float = Feitico.por(Feitico.LARGURA, nivel)
	Feitico.jato(pai, position, position + _d * LONGE * 0.9, Vector2(0.25, LONGE * 0.26), 0.8, 0.9 * l, "voz", 0.70, Feitico.quantas(nivel))
	for i in 2 + nivel:
		Feitico.choque(pai, position + _d * LONGE * (0.10 + 0.24 * i), _d, Vector2(0.4 + 0.5 * i, 1.4 + 0.95 * i), 0.42 * l, "voz", 0.45, 3, {"espera": 0.09 * i})
	Sopro.bater(lio.global_position + _d * 2.0, LONGE, 1.7)
	if nivel == 3:
		EfeitosGolpe.onda(pai, lio.global_position, 4.0, _cor, 1.0)
		EfeitosGolpe.entulho(pai, lio.global_position + _d * 2.0, 10, 5.0)
	Sons.tocar("voz_grita", position, 5.0)
	lio.camera.tremer(0.07)
	lio.camera.empurrar(-0.16)
	for i in 3:
		get_tree().create_timer(0.06 + 0.13 * i, false).timeout.connect(func() -> void:
			EfeitosGolpe.ar(pai, position + _d * (1.2 + 2.6 * i), 3.5 + 2.6 * i, _cor, 0.5, 1.6))


func _physics_process(dt: float) -> void:
	_t += dt
	var frente := LONGE * smoothstep(0.0, 1.0, sqrt(_t / DURA))
	for i in _aneis.size():
		var u := clampf(_t / DURA - i * 0.075, 0.0, 1.45)
		var longe := LONGE * sqrt(u)
		_aneis[i].visible = u > 0.0
		_aneis[i].position = Vector3(0, 0, longe)
		_aneis[i].scale = Vector3.ONE * (0.25 + longe * 0.33 * (1.0 if i % 2 == 0 else 1.18))
		(_aneis[i].material_override as ShaderMaterial).set_shader_parameter("forca", 6.0 * pow(clampf(1.45 - u, 0.0, 1.0), 1.4) * smoothstep(0.0, 0.05, u))
	_luz.position.z = frente * 0.7
	_luz.light_energy = 8.0 * maxf(0.0, 1.0 - _t / DURA)
	_proxima_poeira -= dt
	if _proxima_poeira <= 0.0 and _t < DURA:
		_proxima_poeira = 0.09
		var chao := lio.global_position + _d * frente
		EfeitosGolpe.poeira(lio.get_parent(), chao, 0.6 + frente * 0.25, 8, 2.2)
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		var v := a.global_position - lio.global_position
		v.y = 0.0
		if not a in _feridos and v.length() < frente + 0.5 and (rad_to_deg(v.angle_to(_d)) < ABRE or v.length() < 1.6):
			_feridos.append(a)
			a.levar_golpe("voz", lio.global_position, roundi(DANO * Feitico.por(Feitico.DANO, nivel)), {"arma": "cajado", "feitico": true, "postura": 1.0, "empurra": 8.0 * (1.0 - 0.6 * v.length() / LONGE), "poder": "voz", "tonteia": true})
	if _t > DURA * 2.3:
		queue_free()
