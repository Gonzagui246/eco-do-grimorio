## O estouro: um clarão, os anéis de símbolos que se abrem e se apagam, línguas de fogo, brasas e fumaça.
class_name ImpactoFogo
extends Node3D

var _aneis := AneisMagia.new()
var _mat := ShaderMaterial.new()
var _clarao := MeshInstance3D.new()
var _luz := OmniLight3D.new()
var _t := 0.0
var tamanho := 1.0


static func criar(pai: Node, p: Vector3, normal: Vector3, tam := 1.0) -> void:
	var i := ImpactoFogo.new()
	i.tamanho = tam
	i.position = p + normal * 0.08
	pai.add_child(i)
	Sons.tocar("fogo_bate", p, 4.0 + (tam - 1.0) * 3.0, randf_range(0.94, 1.06) / sqrt(tam))
	var cam := pai.get_viewport().get_camera_3d()
	var lio: PlayerController = pai.get_tree().get_first_node_in_group("lio")
	if lio and cam:
		lio.camera.tremer(0.035 * tam * smoothstep(18.0, 3.0, cam.global_position.distance_to(p)))


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_aneis.montar(BolaFogo.COR, 0.55 * tamanho, 5, 6, 5)
	_aneis.ritmo = 2.0
	add_child(_aneis)
	_mat.shader = preload("res://shaders/luz.gdshader")
	_mat.set_shader_parameter("ruido", Caminhante.ruido())
	_mat.set_shader_parameter("cor", BolaFogo.COR)
	var q := QuadMesh.new()
	q.size = Vector2(2.4, 2.4) * tamanho
	q.material = _mat
	_clarao.mesh = q
	_clarao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_clarao)
	_luz.light_color = Color(1.0, 0.50, 0.18)
	_luz.omni_range = 14.0 * sqrt(tamanho)
	_luz.light_volumetric_fog_energy = 0.7
	add_child(_luz)
	for p: GPUParticles3D in [
			Efeitos.chamas(int(30 * tamanho), 0.75, Vector2(0.40, 0.75) * sqrt(tamanho), 2.4 * tamanho, 0.24 * tamanho, 0.45, Vector3(0, 2.2, 0)),
			Efeitos.particulas(Vector3.ZERO, int(110 * tamanho), 1.5, Vector2(0.022, 0.022), Color(1.0, 0.74, 0.34), Color(1.0, 0.20, 0.03, 0.0), 5.5 * sqrt(tamanho), 0.15, 7.0, Vector3(0, -4.0, 0)),
			Caminhante.fumaca(int(14 * tamanho), 0.3 * tamanho)]:
		var m: ParticleProcessMaterial = p.process_material
		m.spread = 180.0
		p.local_coords = false
		p.preprocess = 0.0
		p.one_shot = true
		p.explosiveness = 0.9
		add_child(p)
		p.emitting = true
	_process(0.0)


func _process(dt: float) -> void:
	_t += dt
	var k := exp(-_t * 5.0)
	_mat.set_shader_parameter("forca", k * 0.55)
	_aneis.abre = 0.5 + 2.6 * (1.0 - exp(-_t * 5.5))
	_aneis.forca = maxf(0.0, 1.0 - _t * 1.25) * 1.3
	_luz.light_energy = 7.0 * tamanho * k + 1.2 * maxf(0.0, 1.0 - _t) * (0.8 + 0.2 * sin(_t * 40.0))
	if _t > 4.0:
		queue_free()
