## Fogueira ao ar livre: labaredas, brasas, fumaça, luz que treme e som. `forca` vai de 0 (só lenha) a 1.
class_name Fogueira
extends Node3D

const COR := Color(1.0, 0.56, 0.24)

var forca := 0.0
var _luz := OmniLight3D.new()
var _labaredas: Array[MeshInstance3D] = []
var _linguas: GPUParticles3D
var _brasas: GPUParticles3D
var _fumaca: GPUParticles3D
var _som: AudioStreamPlayer3D
var _t := randf() * 9.0


func _ready() -> void:
	_luz.light_color = COR
	_luz.omni_range = 11.0
	_luz.omni_attenuation = 1.2
	_luz.light_size = 0.08
	_luz.position.y = 0.55
	_luz.shadow_enabled = not MateriaisCenario.leve
	_luz.shadow_caster_mask = 0xFFFFF & ~Mundo.CAMADA_CASA
	_luz.light_volumetric_fog_energy = 0.8
	add_child(_luz)
	for i in 4:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = [Vector2(0.62, 0.80), Vector2(0.44, 0.58), Vector2(0.40, 0.52), Vector2(0.34, 0.40)][i]
		q.center_offset.y = q.size.y * 0.5
		var s := ShaderMaterial.new()
		s.shader = load("res://shaders/chama.gdshader")
		s.set_shader_parameter("semente", i * 3.7)
		q.material = s
		m.mesh = q
		m.position = [Vector3(0, 0.02, 0), Vector3(0.13, 0.02, 0.06), Vector3(-0.11, 0.02, 0.10), Vector3(0.02, 0.02, -0.14)][i]
		m.extra_cull_margin = 0.4
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_labaredas.append(m)
	_linguas = Efeitos.chamas(10 if MateriaisCenario.leve else 26, 0.7, Vector2(0.24, 0.32), 0.7, 0.16, 0.30)
	_linguas.position.y = 0.16
	add_child(_linguas)
	_brasas = Efeitos.particulas(Vector3(0, 0.3, 0), 26, 2.6, Vector2(0.013, 0.013), Color(1.0, 0.62, 0.24), Color(1.0, 0.25, 0.05, 0.0), 0.9, 0.16, 3.5, Vector3(0.06, 0.45, 0.02))
	add_child(_brasas)
	_fumaca = Efeitos.particulas(Vector3(0, 0.8, 0), 14, 4.5, Vector2(0.9, 0.9), Color(0.10, 0.11, 0.13, 0.20), Color(0.12, 0.14, 0.17, 0.0), 0.7, 0.12, 1.0, Vector3(0.05, 0.10, 0.02))
	((_fumaca.draw_pass_1 as QuadMesh).material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	add_child(_fumaca)
	_som = Sons.ambiente("fogo", self, Vector3(0, 0.3, 0), -80.0, 14.0)
	_aplicar()


func acender(s := 2.5) -> void:
	create_tween().tween_property(self, "forca", 1.0, s).set_trans(Tween.TRANS_SINE)


func apagar(s := 2.0) -> void:
	create_tween().tween_property(self, "forca", 0.0, s).set_trans(Tween.TRANS_SINE)


func _process(dt: float) -> void:
	_t += dt
	_aplicar()


func _aplicar() -> void:
	var viva := forca > 0.01
	_luz.visible = viva
	_luz.light_energy = 2.5 * forca * (0.86 + 0.09 * sin(_t * 9.1) + 0.06 * sin(_t * 17.3 + 1.0) + 0.05 * sin(_t * 31.0))
	_luz.position = Vector3(0.03 * sin(_t * 5.3), 0.42 + 0.2 * forca, 0.03 * sin(_t * 6.7))
	for i in _labaredas.size():
		_labaredas[i].visible = viva
		_labaredas[i].scale = Vector3.ONE * maxf(0.05, sqrt(forca))
		((_labaredas[i].mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("forca", [2.0, 1.6, 1.6, 1.5][i] * forca)
	for g: GPUParticles3D in [_linguas, _brasas, _fumaca]:
		g.emitting = forca > 0.15
	_som.volume_db = linear_to_db(maxf(0.0001, forca)) - 4.0
