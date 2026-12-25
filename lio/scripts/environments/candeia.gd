## Candeia de ferro num poste, à beira da água. Quem acende é o Lio, com azeite e pederneira; a luz segura o que mora no lago.
class_name Candeia
extends Node3D

signal acendeu(nome: String)

const ALCANCE := 11.0               ## até onde a luz chega, e até onde os afogados não chegam

var nome := ""
var acesa := false
var _chama := Efeitos.chamas(6 if MateriaisCenario.leve else 18, 0.5, Vector2(0.10, 0.15), 0.7, 0.03, 0.34)
var _luz := OmniLight3D.new()
var _forca := 0.0


func _init(qual: String, p: Vector3) -> void:
	nome = qual
	position = p
	_chama.emitting = false
	add_child(_chama)
	_luz.light_color = Color(1.0, 0.66, 0.32)
	_luz.omni_range = ALCANCE
	_luz.omni_attenuation = 1.1
	_luz.light_energy = 0.0
	_luz.light_volumetric_fog_energy = 1.5
	_luz.shadow_enabled = not MateriaisCenario.leve
	_luz.distance_fade_enabled = true
	_luz.distance_fade_begin = 70.0
	_luz.distance_fade_length = 12.0
	_luz.visible = false
	add_child(_luz)


func acender(s := 1.6) -> void:
	if acesa:
		return
	acesa = true
	_chama.emitting = true
	_luz.visible = true
	if s > 0.0:
		Sons.tocar("fogo_junta", global_position, -4.0)
		create_tween().tween_property(self, "_forca", 1.0, s).set_trans(Tween.TRANS_SINE)
	else:
		_forca = 1.0
	acendeu.emit(nome)


## A mão dele fecha a portinhola e a luz acaba aos poucos.
func apagar(s := 1.2) -> void:
	acesa = false
	_chama.emitting = false
	if s > 0.0:
		Sons.tocar("fogo_junta", global_position, -10.0, 0.6)
		var t := create_tween()
		t.tween_property(self, "_forca", 0.0, s).set_trans(Tween.TRANS_SINE)
		t.tween_callback(func() -> void: _luz.visible = acesa)
	else:
		_forca = 0.0
		_luz.visible = false


## A lembrança de outra mão que a apagou: a luz quase morre e volta.
func lembrar(s := 3.0) -> void:
	if acesa:
		var t := create_tween()
		t.tween_property(self, "_forca", 0.10, 0.5).set_trans(Tween.TRANS_SINE)
		t.tween_interval(s)
		t.tween_property(self, "_forca", 1.0, 1.4).set_trans(Tween.TRANS_SINE)


func _process(_dt: float) -> void:
	if _luz.visible:
		var t := Time.get_ticks_msec() * 0.001 + position.x
		_luz.light_energy = 3.4 * _forca * (0.94 + 0.05 * sin(t * 7.3) + 0.04 * sin(t * 12.1))
