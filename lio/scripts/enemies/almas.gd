## O que sobra de uma sombra: luzes que sobem, hesitam e entram no peito do Lio.
class_name Almas
extends Node3D

const N := 9

var _lio: PlayerController
var _t := 0.0
var _luzes: Array[Dictionary] = []


static func voar(pai: Node, de: Vector3, lio: PlayerController, cor: Color) -> void:
	var a := Almas.new()
	a._lio = lio
	a.position = de
	pai.add_child(a)
	for i in N:
		var m := MeshInstance3D.new()
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/luz.gdshader")
		s.set_shader_parameter("ruido", Caminhante.ruido())
		s.set_shader_parameter("cor", cor.lerp(Color(1.0, 0.78, 0.42), 0.35 + 0.65 * float(i) / N))
		s.set_shader_parameter("forca", 0.55)
		var q := QuadMesh.new()
		q.size = Vector2.ONE * randf_range(0.18, 0.32)
		q.material = s
		m.mesh = q
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.top_level = true
		a.add_child(m)
		m.global_position = de
		a._luzes.append({"no": m, "sai": Vector3(randf_range(-1, 1), randf_range(0.4, 1.6), randf_range(-1, 1)), "parte": 1.2 + i * 0.11, "de": Vector3.ZERO})


func _process(dt: float) -> void:
	_t += dt
	var viva := false
	for l in _luzes:
		if not is_instance_valid(l.no):
			continue
		viva = true
		var solta: Vector3 = global_position + l.sai * (1.0 - exp(-_t * 1.8)) + Vector3(sin(_t * 2.1 + l.parte * 9.0), cos(_t * 1.7 + l.parte * 7.0), 0) * 0.10
		var u := clampf((_t - l.parte) / 0.55, 0.0, 1.0)
		var peito := _lio.global_position + Vector3.UP * 1.25
		var meio: Vector3 = (solta + peito) * 0.5 + Vector3.UP * 0.8
		var k := u * u
		l.no.global_position = solta.lerp(meio, k).lerp(meio.lerp(peito, k), k)
		if u >= 1.0:
			l.no.queue_free()
			EfeitosGolpe.clarao(_lio, Vector3.UP * 1.25, Color(1.0, 0.78, 0.42), 0.5, 1.0, 0.2)
			Sons.tocar("alma", peito, -8.0, 0.9 + 0.05 * _luzes.find(l))
	if not viva:
		queue_free()
