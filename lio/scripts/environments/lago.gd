## Água do lago: um plano com o reflexo da mata e do céu no shader, e anéis que nascem onde algo toca a superfície.
class_name Lago
extends MeshInstance3D

const QUANTOS := 10         ## anéis ao mesmo tempo (o mesmo número do shader)
const VIDA := 4.5           ## segundos até um anel sumir

var sombra := 0.0           ## 1 = água negra, com as criaturas acordadas
var _mat := ShaderMaterial.new()
var _aneis: Array[Vector4] = []
var _proximo := 0


func montar(centro: Vector3, raio: Vector2) -> void:
	var p := PlaneMesh.new()
	p.size = raio * 2.6
	mesh = p
	position = centro
	_mat.shader = load("res://shaders/lago.gdshader")
	_mat.set_shader_parameter("ondas", Regiao.ondas(0.018, 4.0))
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = Mundo.CAMADA_FORA
	_aneis.resize(QUANTOS)


func altura() -> float:
	return global_position.y


## Quanto o ponto está debaixo da água, em metros (negativo = fora dela).
func funda(p: Vector3) -> float:
	var d := Vector2(p.x - global_position.x, p.z - global_position.z)
	var s: Vector2 = (mesh as PlaneMesh).size * 0.5
	return altura() - p.y if absf(d.x) < s.x and absf(d.y) < s.y else -1.0


func anel(onde: Vector3, forca := 1.0) -> void:
	_aneis[_proximo] = Vector4(onde.x, onde.z, 0.0, forca)
	_proximo = (_proximo + 1) % QUANTOS


func _process(dt: float) -> void:
	for i in QUANTOS:
		if _aneis[i].w > 0.0:
			_aneis[i].z += dt
			if _aneis[i].z > VIDA:
				_aneis[i].w = 0.0
	_mat.set_shader_parameter("aneis", _aneis)
	_mat.set_shader_parameter("sombra", sombra)
