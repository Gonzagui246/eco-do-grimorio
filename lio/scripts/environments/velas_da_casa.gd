## Velas que acendem sozinhas, uma a uma, da porta para o fundo, e a luz que elas somam.
class_name VelasDaCasa
extends Node3D

const COR := Color(1.0, 0.62, 0.32)

var _velas: Array[Node3D] = []
var _luz := OmniLight3D.new()
var _forca := 0.0


func _init(pontos: Array, onde: Vector3, porta: Vector3) -> void:
	_luz.position = onde
	_luz.light_color = COR
	_luz.omni_range = 5.5
	_luz.omni_attenuation = 1.2
	_luz.shadow_enabled = not MateriaisCenario.leve
	_luz.shadow_caster_mask = 0xFFFFF & ~Mundo.CAMADA_CASA
	_luz.light_volumetric_fog_energy = 0.7
	add_child(_luz)
	var longe := 0.01
	for p: Vector3 in pontos:
		longe = maxf(longe, p.distance_to(porta))
	for p: Vector3 in pontos:
		var v := Regiao.chama(p, Vector2(0.032, 0.075), 4.5)
		v.set_meta("ordem", p.distance_to(porta) / longe)
		add_child(v)
		_velas.append(v)
	_poe(0.0)


func acender(sim: bool, s := 0.0) -> void:
	if s > 0.0:
		create_tween().tween_method(_poe, _forca, 1.0 if sim else 0.0, s).set_trans(Tween.TRANS_SINE)
	else:
		_poe(1.0 if sim else 0.0)


func _poe(k: float) -> void:
	_forca = k
	_luz.light_energy = 3.2 * k * k
	_luz.visible = k > 0.05
	for v in _velas:
		var meu := smoothstep(0.0, 0.12, k - v.get_meta("ordem") * 0.88)
		v.visible = meu > 0.01
		v.scale = Vector3.ONE * maxf(0.05, meu)
