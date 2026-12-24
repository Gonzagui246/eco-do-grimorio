## As pilhas de pedra da subida do templo: uma runa em cada uma, que acende quando a luz passa por perto.
class_name RunasDoCaminho
extends Node3D

const PERTO := 4.0

var luz: LuzGuia
var _runas: Array[MeshInstance3D] = []


func _init(pontos: Array) -> void:
	for i in pontos.size():
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.62, 0.62)
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/runa.gdshader")
		s.set_shader_parameter("runas", AneisMagia.RUNAS)
		s.set_shader_parameter("qual", float((i * 7 + 3) % 24))
		q.material = s
		m.mesh = q
		m.position = pontos[i] + Vector3(0, 0.34, 0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		var l := OmniLight3D.new()
		l.light_color = LuzGuia.COR
		l.omni_range = 3.0
		l.light_energy = 0.0
		l.light_volumetric_fog_energy = 0.8
		m.add_child(l)
		_runas.append(m)


func acender(m: MeshInstance3D, s := 1.2) -> void:
	m.visible = true
	var mat: ShaderMaterial = (m.mesh as QuadMesh).material
	var l: OmniLight3D = m.get_child(0)
	var brilha := func(k: float) -> void:
		mat.set_shader_parameter("forca", k)
		l.light_energy = 0.8 * k
	if s <= 0.0:
		brilha.call(1.0)
		return
	create_tween().tween_method(brilha, 0.0, 1.0, s).set_trans(Tween.TRANS_BACK)
	Sons.tocar("luz_surge", m.global_position, -16.0, 1.5)


## Quem retoma mais acima acha acesas as que já ficaram para trás.
func acender_ate(z: float) -> void:
	for m in _runas:
		if not m.visible and m.position.z > z:
			acender(m, 0.0)


func _process(_dt: float) -> void:
	if is_instance_valid(luz) and luz.forca > 0.5:
		for m in _runas:
			if not m.visible and m.position.distance_to(luz.position) < PERTO:
				acender(m)
