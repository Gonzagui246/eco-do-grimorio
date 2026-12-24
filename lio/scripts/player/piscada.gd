class_name Piscada
extends Node
## O Lio novo pisca: fecha e abre as pálpebras e os cílios (formas piscar_meio e piscar, feitas no Blender).
## O RostoNovo a põe na malha LioCabeca.

const FECHA := 0.08                   ## segundos para fechar
const PARADO := 0.04
const ABRE := 0.17
const LONGE := 9.0                    ## a esta distância da câmera ninguém vê: não mexe na malha

var _malhas: Array[MeshInstance3D] = []
var _t := 0.0
var _espera := 1.5
var _quanto := 0.0


static func em(cabeca: MeshInstance3D) -> void:
	if cabeca.has_node("Piscada") or cabeca.find_blend_shape_by_name("piscar") < 0:
		return
	var p := Piscada.new()
	p.name = "Piscada"
	cabeca.add_child(p)


func _process(dt: float) -> void:
	_t += dt
	var x := _t - _espera
	var alvo := 0.0
	if x > FECHA + PARADO + ABRE:
		_t = 0.0
		_espera = 0.12 if randf() < 0.14 else randf_range(2.2, 6.0)      # de vez em quando, duas seguidas
	elif x > FECHA + PARADO:
		alvo = 1.0 - smoothstep(0.0, ABRE, x - FECHA - PARADO)
	elif x > 0.0:
		alvo = smoothstep(0.0, FECHA, x)
	if absf(alvo - _quanto) < 0.001:
		return
	var cam := get_viewport().get_camera_3d()
	if alvo > 0.0 and cam and cam.global_position.distance_to((get_parent() as Node3D).global_position) > LONGE:
		return
	mostrar(alvo)


## 0 = aberto, 1 = fechado. Duas formas, porque a pálpebra desce em curva por cima do olho.
func mostrar(q: float) -> void:
	if _malhas.is_empty():
		_malhas = [get_parent() as MeshInstance3D, get_parent().get_parent().get_node("LioCilios") as MeshInstance3D]
	_quanto = q
	for m in _malhas:
		m.set_blend_shape_value(m.find_blend_shape_by_name("piscar_meio"), 1.0 - absf(q * 2.0 - 1.0))
		m.set_blend_shape_value(m.find_blend_shape_by_name("piscar"), maxf(q * 2.0 - 1.0, 0.0))
