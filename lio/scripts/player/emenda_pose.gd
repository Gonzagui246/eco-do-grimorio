## Passa de um gesto ao outro sem tranco: guarda a diferença entre a pose que estava na tela e a que começa agora, e a desfaz aos poucos.
## O golpe novo já corre no seu tempo e o corpo chega nele vindo de onde estava; nunca se vê a média de duas animações.
class_name EmendaPose
extends SkeletonModifier3D

const ANDAM := ["Hips", "Cajado"]       ## ossos que também mudam de lugar

var _giro: Array[Quaternion] = []       ## o que falta desfazer em cada osso
var _lugar: Array[Vector3] = []
var _tela: Array[Quaternion] = []       ## a última pose que apareceu
var _tela_lugar: Array[Vector3] = []
var _andam: Array[int] = []
var _t := INF
var _dura := 0.2
var _pede := false


## A próxima pose é de outro gesto: chega nela em `dura` segundos.
func emendar(dura: float) -> void:
	_dura = dura
	_pede = true


func _process_modification_with_delta(dt: float) -> void:
	var e := get_skeleton()
	var n := e.get_bone_count()
	if _tela.size() != n:
		_tela.resize(n)
		_giro.resize(n)
		for o: String in ANDAM:
			_andam.append(e.find_bone(o))
		_lugar.resize(_andam.size())
		_tela_lugar.resize(_andam.size())
		_pede = false
	elif _pede:
		_pede = false
		_t = 0.0
		for i in n:
			_giro[i] = (_tela[i] * e.get_bone_pose_rotation(i).inverse()).normalized()
		for i in _andam.size():
			_lugar[i] = _tela_lugar[i] - e.get_bone_pose_position(_andam[i])
	else:
		_t += dt
	if _t < _dura:
		var x := _t / _dura
		var k := 1.0 - x * x * x * (x * (x * 6.0 - 15.0) + 10.0)
		for i in n:
			_tela[i] = Quaternion.IDENTITY.slerp(_giro[i], k) * e.get_bone_pose_rotation(i)
			e.set_bone_pose_rotation(i, _tela[i])
		for i in _andam.size():
			_tela_lugar[i] = e.get_bone_pose_position(_andam[i]) + _lugar[i] * k
			e.set_bone_pose_position(_andam[i], _tela_lugar[i])
		return
	for i in n:
		_tela[i] = e.get_bone_pose_rotation(i)
	for i in _andam.size():
		_tela_lugar[i] = e.get_bone_pose_position(_andam[i])
