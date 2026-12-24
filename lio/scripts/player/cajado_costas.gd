## Guarda o cajado nas costas e o puxa de volta. No meio do gesto a madeira escorrega pela mão, em vez de sumir de um lugar e aparecer no outro.
class_name CajadoCostas
extends Node

## Lugar nas costas, medido a partir do peito com o corpo em pé (o mesmo de blender/lio_historia.py, GUARDAR).
const LUGAR := Vector3(0.02, 0.02, -0.215)
## Trecho do gesto, de 0 a 1, em que o cajado passa da mão para as costas (ou volta). Os dois últimos são golpes: a troca no meio da luta.
const ENTREGA := {"guardar": Vector2(0.50, 0.72), "puxar": Vector2(0.28, 0.50), "embainha": Vector2(0.20, 0.42), "saque": Vector2(0.0, 0.15)}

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
var _passagem: Tween


func _ready() -> void:
	_peca = lio.get_node("Equipment/Staff/Cajado")
	_na_mao = _peca.transform
	_e = lio.visual.find_child("Skeleton3D", true, false)
	_peito = _e.find_bone("UpperChest")
	_osso = _e.find_bone("Cajado")
	var desc := _e.get_bone_global_rest(_peito)
	_presa = desc.affine_inverse() * Transform3D(Basis(Vector3.BACK, 0.50) * Basis(Vector3.RIGHT, 0.10), desc.origin + LUGAR)
	_e.skeleton_updated.connect(_acompanhar)


## `gesto` vazio = o gesto calmo, tocado daqui; num golpe de troca quem toca é o combate, e aqui só passa a madeira de um lugar para o outro.
func levar(para_as_costas: bool, gesto := "") -> void:
	if guardado == para_as_costas:
		return
	guardado = para_as_costas
	ocupado = true
	if gesto == "":
		gesto = "guardar" if para_as_costas else "puxar"
		lio.animador.tocar(gesto)
	var e: Vector2 = ENTREGA[gesto] * lio.animador.duracao(gesto)
	if _passagem:
		_passagem.kill()
	_passagem = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_passagem.tween_interval(maxf(0.001, e.x))
	_passagem.tween_property(self, "_nas_costas", 1.0 if para_as_costas else 0.0, e.y - e.x).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_passagem.parallel().tween_callback(func() -> void: lio.animador.maos_livres = 1.0 if para_as_costas else 0.0)
	_passagem.tween_callback(func() -> void: ocupado = false)


## Sem gesto: para as cenas e para quando a partida recomeça.
func ja(nas_costas: bool) -> void:
	if _passagem:
		_passagem.kill()
	guardado = nas_costas
	ocupado = false
	_nas_costas = 1.0 if nas_costas else 0.0
	lio.animador.maos_livres = _nas_costas


func _acompanhar() -> void:
	if _nas_costas <= 0.0:
		_peca.transform = _na_mao
		return
	var costas := _e.get_bone_global_pose(_osso).affine_inverse() * _e.get_bone_global_pose(_peito) * _presa
	_peca.transform = _na_mao.interpolate_with(costas, _nas_costas)
