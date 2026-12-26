## Um galho aceso na mão do Lio: ilumina em volta e, erguido contra elas, faz as sombras recuarem. `forca` vai de 0 a 1 e sobe quando ele afasta alguma.
class_name Ticao
extends Node3D

const PONTA := 0.46
var forca := 0.7
var _luz := OmniLight3D.new()
var _chamas: Array[MeshInstance3D] = []
var _t := randf() * 9.0


func _init() -> void:
	var pau := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.bottom_radius = 0.015
	c.top_radius = 0.024
	c.height = 0.66
	c.radial_segments = 9
	var casca := StandardMaterial3D.new()
	casca.albedo_texture = load("res://assets/environments/texturas/pine_bark_1k/cor.jpg")
	casca.albedo_color = Color(0.62, 0.52, 0.44)
	casca.uv1_scale = Vector3(1, 2, 1)
	casca.roughness = 1.0
	c.material = casca
	pau.mesh = c
	pau.position.y = PONTA - 0.33
	add_child(pau)
	var brasa := MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = 0.030
	b.height = 0.110
	b.radial_segments = 9
	b.rings = 5
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.03, 0.03)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.30, 0.06)
	m.emission_energy_multiplier = 2.2
	b.material = m
	brasa.mesh = b
	brasa.position.y = PONTA
	add_child(brasa)
	for i in 2:
		var f := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = [Vector2(0.20, 0.34), Vector2(0.13, 0.22)][i]
		q.center_offset.y = q.size.y * 0.42
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/chama.gdshader")
		s.set_shader_parameter("semente", 2.0 + i * 4.1)
		q.material = s
		f.mesh = q
		f.top_level = true
		f.extra_cull_margin = 0.3
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
		_chamas.append(f)
	_luz.light_color = Fogueira.COR
	_luz.omni_range = 8.0
	_luz.omni_attenuation = 1.1
	_luz.shadow_enabled = false
	_luz.top_level = true
	_luz.light_volumetric_fog_energy = 0.6
	add_child(_luz)


func ponta() -> Vector3:
	return global_transform * Vector3(0, PONTA, 0)


func _process(dt: float) -> void:
	_t += dt
	var p := ponta()
	for f in _chamas:
		f.global_transform = Transform3D(Basis().scaled(Vector3.ONE * lerpf(0.6, 1.35, forca)), p)
	_luz.global_position = p + Vector3(0, 0.12, 0)
	_luz.light_energy = lerpf(0.9, 3.4, forca) * (1.0 + 0.10 * sin(_t * 9.1) * sin(_t * 5.7) + 0.05 * sin(_t * 17.0))
