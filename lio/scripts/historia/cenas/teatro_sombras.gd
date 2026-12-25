## A lenda do Dia e da Noite nas sombras da parede da casa do senhor. O desenho inteiro está em shaders/teatro_sombras.gdshader;
## aqui só se acende, se anda de uma fala para a outra e se apaga.
class_name TeatroSombras
extends MeshInstance3D

const LUGAR := Vector3(-1.42, 1.40, 1.78)   ## na sala do senhor, no reboco liso ao lado da porta, atrás do Lio (um palmo à frente dela, por causa da vara encostada ali)
const TAMANHO := Vector2(1.80, 0.95)

var _mat := ShaderMaterial.new()
var _anda: Tween


static func criar(sala: Node3D) -> TeatroSombras:
	var t := TeatroSombras.new()
	var q := QuadMesh.new()
	q.size = TAMANHO
	t.mesh = q
	t._mat.shader = load("res://shaders/teatro_sombras.gdshader")
	t._mat.render_priority = 4
	t._mat.set_shader_parameter("forca", 0.0)          # o Tween só anima o que já tem valor
	t.material_override = t._mat
	t.layers = Mundo.CAMADA_CASA
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sala.add_child(t)
	t.position = LUGAR
	t.rotation.y = PI
	t.create_tween().tween_property(t._mat, "shader_parameter/forca", 1.0, 1.2)
	return t


## A fala `n` dura `s` segundos: o desenho vai do fim da anterior ao fim dela.
func passo(n: float, s: float) -> void:
	if _anda:
		_anda.kill()
	_mat.set_shader_parameter("tempo", n)
	_anda = create_tween()
	_anda.tween_property(_mat, "shader_parameter/tempo", n + 1.0, maxf(s, 0.1))


func apagar(s: float) -> void:
	var t := create_tween()
	t.tween_property(_mat, "shader_parameter/forca", 0.0, s)
	t.tween_callback(queue_free)
