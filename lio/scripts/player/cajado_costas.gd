## Guarda o cajado nas costas e o puxa de volta. No meio do gesto a madeira escorrega pela mão, em vez de sumir de um lugar e aparecer no outro.
class_name CajadoCostas
extends Node

## Lugar nas costas, medido a partir do peito com o corpo em pé (o mesmo de blender/lio_historia.py, GUARDAR).
const LUGAR := Vector3(0.02, 0.02, -0.215)
## Trecho do gesto, de 0 a 1, em que o cajado passa da mão para as costas.
const ENTREGA := {"guardar": Vector2(0.50, 0.72), "puxar": Vector2(0.28, 0.50)}

var lio: PlayerController
var guardado := false
var ocupado := false
var _nas_costas := 0.0                  ## 0 = na mão, 1 = nas costas
var _peca: Node3D
var _na_mao: Transform3D
var _e: Skeleton3D
var _peito := -1
var _osso := -1
var _presa: Transform3D


func _ready() -> void:
	_peca = lio.get_node("Equipment/Staff/Cajado")
	_na_mao = _peca.transform
	_e = lio.visual.find_child("Skeleton3D", true, false)
	_peito = _e.find_bone("UpperChest")
	_osso = _e.find_bone("Cajado")
	var desc := _e.get_bone_global_rest(_peito)
	_presa = desc.affine_inverse() * Transform3D(Basis(Vector3.BACK, 0.50) * Basis(Vector3.RIGHT, 0.10), desc.origin + LUGAR)
	_e.skeleton_updated.connect(_acompanhar)


func levar(para_as_costas: bool) -> void:
	if ocupado or guardado == para_as_costas:
		return
	ocupado = true
	var gesto := "guardar" if para_as_costas else "puxar"
	var dura := lio.animador.duracao(gesto)
	var e: Vector2 = ENTREGA[gesto] * dura
	lio.animador.tocar(gesto)
	var t := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	t.tween_interval(e.x)
	t.tween_property(self, "_nas_costas", 1.0 if para_as_costas else 0.0, e.y - e.x).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void: lio.animador.maos_livres = 1.0 if para_as_costas else 0.0)
	t.tween_interval(maxf(0.0, dura - e.y))
	t.tween_callback(func() -> void:
		guardado = para_as_costas
		ocupado = false)


func _acompanhar() -> void:
	if _nas_costas <= 0.0:
		_peca.transform = _na_mao
		return
	var costas := _e.get_bone_global_pose(_osso).affine_inverse() * _e.get_bone_global_pose(_peito) * _presa
	_peca.transform = _na_mao.interpolate_with(costas, _nas_costas)
