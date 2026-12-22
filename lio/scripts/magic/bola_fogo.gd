## O fogo do Lio: um núcleo quente dentro de anéis de símbolos, com fitas e brasas. Serve na mão e em voo.
class_name BolaFogo
extends Node3D

const COR := Color(1.0, 0.42, 0.10)

var forca := 0.0
var abre := 1.0
var fitas := FitasLuz.new()
var aneis := AneisMagia.new()
var _nucleo := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _luz := OmniLight3D.new()
var _brasas: GPUParticles3D
var _linguas: GPUParticles3D
var _t := randf() * 10.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_mat.shader = preload("res://shaders/luz.gdshader")
	_mat.set_shader_parameter("ruido", Caminhante.ruido())
	_mat.set_shader_parameter("cor", COR)
	var q := QuadMesh.new()
	q.size = Vector2(0.46, 0.46)
	q.material = _mat
	_nucleo.mesh = q
	_nucleo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_nucleo)
	aneis.montar(COR, 0.21, 4, 5, 8)
	aneis.ritmo = 3.2
	add_child(aneis)
	fitas.montar(COR, 4, 0.010)
	fitas.comprimento = 0.7
	fitas.volta = 0.10
	fitas.saida = 0.12
	fitas.sopro = Vector3(0.1, 1.0, 0.1)
	add_child(fitas)
	_linguas = Efeitos.chamas(16, 0.45, Vector2(0.13, 0.24), 0.5, 0.04, 0.55)
	_brasas = Efeitos.particulas(Vector3.ZERO, 46, 1.1, Vector2(0.014, 0.014), Color(1.0, 0.72, 0.32), Color(1.0, 0.22, 0.04, 0.0), 0.9, 0.10, 7.0, Vector3(0, 0.5, 0))
	for p in [_linguas, _brasas]:
		p.local_coords = false
		p.preprocess = 0.0
		add_child(p)
	_luz.light_color = Color(1.0, 0.52, 0.20)
	_luz.omni_range = 9.0
	_luz.omni_attenuation = 1.3
	_luz.shadow_enabled = not MateriaisCenario.leve
	_luz.shadow_caster_mask = 0xFFFFF & ~Mundo.CAMADA_CASA
	_luz.light_volumetric_fog_energy = 0.8
	add_child(_luz)
	_process(0.0)


func _process(dt: float) -> void:
	_t += dt
	# magia sem mestre: treme e falha em vez de queimar firme
	var falha := 1.0 - 0.45 * maxf(0.0, sin(_t * 11.0) * sin(_t * 17.3))
	var k := forca * falha * (1.0 + 0.12 * sin(_t * 31.0))
	visible = forca > 0.004
	_nucleo.scale = Vector3.ONE * maxf(0.01, sqrt(maxf(k, 0.0)) * abre)
	_mat.set_shader_parameter("forca", k * 0.9)
	aneis.forca = k
	aneis.abre = abre
	fitas.forca = k
	_luz.light_energy = 3.4 * k
	_linguas.amount_ratio = clampf(forca, 0.0, 1.0)
	_brasas.amount_ratio = clampf(forca, 0.0, 1.0)
	_linguas.emitting = visible
	_brasas.emitting = visible
