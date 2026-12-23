class_name LuzDoLio
extends Node3D
## Luz de cinema que acompanha o Lio ao ar livre: um recorte frio por trás, para a silhueta sair do escuro, e um
## preenchimento quase invisível do lado da câmera. Só ilumina quem está vivo (CAMADA_VIVA); o cenário não muda.

const RECORTE := 2.3
const PREENCHE := 0.20

var lio: Node3D
var atmosfera: Atmosfera
var _atras := SpotLight3D.new()
var _frente := OmniLight3D.new()
var _forca := 0.0


static func criar(de: Node3D, ar: Atmosfera) -> LuzDoLio:
	var l := LuzDoLio.new()
	l.lio = de
	l.atmosfera = ar
	return l


func _ready() -> void:
	top_level = true
	for l: Light3D in [_atras, _frente]:
		l.light_cull_mask = Mundo.CAMADA_VIVA
		l.light_volumetric_fog_energy = 0.0
		l.light_bake_mode = Light3D.BAKE_DISABLED
		l.shadow_enabled = false
		add_child(l)
	_atras.light_color = Color(0.60, 0.74, 1.0)
	_atras.spot_range = 7.0
	_atras.spot_angle = 48.0
	_atras.spot_attenuation = 0.6
	_atras.light_specular = 0.55
	_frente.light_color = Color(0.74, 0.80, 0.92)
	_frente.omni_range = 6.5
	_frente.light_specular = 0.0


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam or not is_instance_valid(lio):
		return
	_forca = lerpf(_forca, 1.0 - atmosfera.dentro, 1.0 - exp(-4.0 * dt))
	visible = _forca > 0.02
	if not visible:
		return
	var centro := lio.global_position + Vector3.UP * 1.25
	var f := centro - cam.global_position
	f.y = 0.0
	f = f.normalized() if f.length() > 0.05 else -cam.global_basis.z
	var d := f.cross(Vector3.UP)
	_atras.global_position = centro + f * 2.3 + d * 1.5 + Vector3.UP * 1.7
	_atras.look_at(centro + Vector3.UP * 0.1)
	_atras.light_energy = RECORTE * _forca
	_frente.global_position = centro - f * 2.6 - d * 1.4 + Vector3.UP * 0.7
	_frente.light_energy = PREENCHE * _forca
