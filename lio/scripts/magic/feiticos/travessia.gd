## Travessia: o Lio vira um risco de luz, passa por dentro de quem estiver na frente e o corte chega atrasado.
extends Node

const LONGES := [7.0, 9.0, 9.0]
const DURA := 0.17
const DANO := 38.0

var m: MagicComponent
var nivel := 1
var LONGE := 7.0
var _volta := false
var _de: Vector3
var _para: Vector3
var _t := 0.0
var _feridos: Array[Node3D] = []
var _cor: Color = Poderes.FICHAS.travessia.cor


static func soltar(magia: MagicComponent, nivel: int, volta := Vector3.ZERO) -> void:
	var n: Node = load("res://scripts/magic/feiticos/travessia.gd").new()
	n.m = magia
	n.nivel = nivel
	n.LONGE = Feitico.por(LONGES, nivel)
	n.set_meta("volta", volta)
	magia.add_child(n)


func _ready() -> void:
	var lio := m.lio
	_de = lio.global_position
	var d := m.ponto - _de
	d.y = 0.0
	if is_instance_valid(m.mira):
		d = d.normalized() * clampf(d.length() + 2.2, 3.5, LONGE)       # para logo atrás do alvo
	else:
		d = lio.comando() if lio.comando().length() > 0.1 else d
		d = d.normalized() * LONGE
	var volta: Vector3 = get_meta("volta")
	if volta != Vector3.ZERO:
		_volta = true
		d = volta - _de
	_para = _livre(_de, d)
	m.combate.intocavel = true
	lio.visual.visible = false
	lio.get_node("Equipment/Staff").visible = false
	_risco()
	var pai: Node3D = lio.get_parent()
	var l: float = Feitico.por(Feitico.LARGURA, nivel)
	Feitico.jato(pai, _de + Vector3.UP * 1.05, _para + Vector3.UP * 1.05, Vector2(0.55, 0.35) * l, 1.6, 0.62 * l, "travessia", 0.62, 2 + 2 * nivel, {"janela": 1.1})
	Feitico.choque(pai, _de + Vector3.UP * 1.05, (_para - _de).normalized(), Vector2(0.4, 1.9 * l), 0.5 * l, "travessia", 0.45, 3)
	Sopro.bater(_de, 3.5, 1.2)
	EfeitosGolpe.ar(lio.get_parent(), _de + Vector3.UP, 3.4, _cor)
	EfeitosGolpe.clarao(lio.get_parent(), _de + Vector3.UP, _cor, 2.0, 5.0)
	lio.camera.empurrar(-0.25)


## Vai em passos curtos até a parede ou até o chão sumir.
func _livre(de: Vector3, d: Vector3) -> Vector3:
	var e := m.lio.get_world_3d().direct_space_state
	var p := de
	var passo := d.normalized() * 0.35
	for i in int(d.length() / 0.35):
		if e.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p + Vector3.UP * 0.9 + passo * 2.0, 1)):
			break
		var h := e.intersect_ray(PhysicsRayQueryParameters3D.create(p + passo + Vector3.UP * 1.0, p + passo + Vector3.DOWN * 1.2, 1))
		if not h:
			break
		p = h.position
	# não aparece dentro de ninguém
	for a: Node3D in get_tree().get_nodes_in_group("criatura"):
		var v := p - a.global_position
		v.y = 0.0
		if a.is_in_group("alvo") and v.length() < 0.85:
			p += (v.normalized() if v.length() > 0.05 else d.normalized()) * (0.9 - v.length())
	return p


func _physics_process(dt: float) -> void:
	var lio := m.lio
	var antes := lio.global_position
	_t += dt
	lio.global_position = _de.lerp(_para, smoothstep(0.0, 1.0, _t / DURA))
	lio.velocity = Vector3.ZERO
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		if not a in _feridos and Geometry3D.get_closest_point_to_segment(a.global_position, antes, lio.global_position).distance_to(a.global_position) < 1.5:
			_feridos.append(a)
			if a.has_method("suspender"):
				a.suspender(0.30, 0.0)
	if _t >= DURA:
		set_physics_process(false)
		_chega()


func _chega() -> void:
	var lio := m.lio
	lio.visual.visible = true
	lio.get_node("Equipment/Staff").visible = true
	EfeitosGolpe.clarao(lio.get_parent(), _para + Vector3.UP, _cor, 2.4, 6.0)
	EfeitosGolpe.faiscas(lio.get_parent(), _para + Vector3.UP, (_para - _de).normalized(), _cor, 50, 9.0, 0.013, 30.0)
	EfeitosGolpe.poeira(lio.get_parent(), _para, 0.8, 9)
	await get_tree().create_timer(0.16, false).timeout
	m.combate.intocavel = false
	var d := (_para - _de).normalized()
	for a: Node3D in _feridos:
		if not is_instance_valid(a) or not a.is_in_group("alvo"):
			continue
		var p := a.global_position + Vector3.UP * 1.15
		_corte(p, d)
		EfeitosGolpe.faisca(lio.get_parent(), p, d, _cor, 1.6, 1.0)
		a.levar_golpe("travessia", _de, roundi(DANO * Feitico.por([1.0, 1.4, 1.2], nivel)), {"arma": "cajado", "feitico": true, "postura": 1.2, "poder": "travessia"})
		m.combate.acertou_feitico(1)
		Sons.tocar("corte_luz", p, 0.0, randf_range(0.95, 1.1))
	if _feridos:
		lio.camera.tremer(0.045)
	if nivel == 3 and not _volta:
		soltar(m, nivel, _de)
	queue_free()


## O caminho fica aceso no ar: um feixe de fitas retas que treme e se apaga.
func _risco() -> void:
	var malha := ImmediateMesh.new()
	var g := MeshInstance3D.new()
	var mats: Array[ShaderMaterial] = []
	var o := (_de + _para) * 0.5
	for i in 9:
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/fita.gdshader")
		s.set_shader_parameter("cor", _cor)
		s.set_shader_parameter("largura", [0.10, 0.018, 0.03, 0.012, 0.05, 0.015, 0.02, 0.012, 0.035][i])
		mats.append(s)
		var desvio := Vector3(randf_range(-0.35, 0.35), randf_range(0.25, 1.65) if i else 1.05, randf_range(-0.35, 0.35))
		malha.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, s)
		for j in 15:
			var u := j / 14.0
			var p := _de.lerp(_para, clampf(u * 1.05 - 0.02 * (i % 3), 0.0, 1.05)) - o + desvio + Vector3(0, 0.08 * sin(u * 9.0 + i), 0)
			for k in 2:
				malha.surface_set_normal((_para - _de).normalized())
				malha.surface_set_color(Color(0.3 + 0.7 * sin(PI * u), 0, 0, sin(PI * clampf(u, 0.02, 0.98))))
				malha.surface_set_uv(Vector2(k, u))
				malha.surface_add_vertex(p)
		malha.surface_end()
	g.mesh = malha
	g.position = o
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.lio.get_parent().add_child(g)
	var t := g.create_tween()
	t.tween_method(func(k: float) -> void:
		for s in mats:
			s.set_shader_parameter("forca", 1.9 * k * k), 1.0, 0.0, 0.85)
	t.tween_callback(g.queue_free)


## O talho que aparece no corpo do inimigo.
func _corte(p: Vector3, d: Vector3) -> void:
	for i in (1 if nivel == 1 else 2):
		var b := Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.BACK, [0.75, -0.65][i])
		FitaLarga.no(m.lio.get_parent(), Transform3D(b, p), FitaLarga.arco(Vector2.ONE * 1.7, -105, 105, 0, 0, Basis(), 0.9), Vector3(0.04, 0.6, 0.04), "travessia", {"dura": 0.36, "janela": 0.8, "forca": 1.3})
	for lado: float in [-0.7, 0.55]:
		var malha := ImmediateMesh.new()
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/fita.gdshader")
		s.set_shader_parameter("cor", _cor)
		s.set_shader_parameter("largura", 0.05)
		var x := (d.cross(Vector3.UP) + Vector3.UP * lado).normalized()
		malha.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, s)
		for j in 9:
			var u := j / 8.0
			for k in 2:
				malha.surface_set_normal(x)
				malha.surface_set_color(Color(sin(PI * clampf(u, 0.03, 0.97)), 0, 0, 1))
				malha.surface_set_uv(Vector2(k, u))
				malha.surface_add_vertex(x * (u - 0.5) * 2.3)
		malha.surface_end()
		var g := MeshInstance3D.new()
		g.mesh = malha
		g.position = p
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.lio.get_parent().add_child(g)
		var t := g.create_tween()
		t.tween_method(func(k: float) -> void: s.set_shader_parameter("forca", 3.2 * k), 1.0, 0.0, 0.32)
		t.tween_callback(g.queue_free)
