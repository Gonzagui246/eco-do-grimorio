## Botões na tela: o polegar esquerdo anda (longe do centro, corre), o direito gira a câmera e aperta os golpes.
class_name Toque
extends Control

const ACOES := {            ## nome -> [rótulo, distância do canto de baixo à direita em raios, raio]
	"golpe": ["Golpe", Vector2(1.45, 1.5), 1.0],
	"golpe_forte": ["Forte", Vector2(3.5, 1.15), 0.78],
	"esquivar": ["Esquiva", Vector2(1.2, 3.5), 0.78],
	"erva": ["Erva", Vector2(3.05, 3.05), 0.66],
}
const GIRO := 0.0062

var jogo: Node
var _anda := -1                 ## qual dedo
var _centro := Vector2.ZERO
var _dedo := Vector2.ZERO
var _olha := {}                 ## dedos que giram a câmera
var _aperta := {}               ## dedo -> ação
var _fps := 0.0
var _pior := 0.0
var _t := 0.0
var _q := 0
var _lento := 0.0
@onready var _letra := get_theme_default_font()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## O raio do botão grande: um polegar, na medida do menor lado da tela.
func _r() -> float:
	return clampf(minf(size.x, size.y) * 0.105, 34.0, 120.0)


func _lugar(a: String) -> Vector2:
	return size - ACOES[a][1] * _r() - Vector2(0, 0.35 * _r())


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			for a: String in ACOES:
				if e.position.distance_to(_lugar(a)) < ACOES[a][2] * _r() * 1.15:
					_aperta[e.index] = a
					_faz(a)
					return
			if e.position.x < size.x * 0.45 and _anda < 0:
				_anda = e.index
				_centro = e.position
				_dedo = e.position
			else:
				_olha[e.index] = true
		else:
			_aperta.erase(e.index)
			_olha.erase(e.index)
			if e.index == _anda:
				_anda = -1
				_andar(Vector2.ZERO)
	elif e is InputEventScreenDrag:
		if e.index == _anda:
			_dedo = e.position
			_andar((_dedo - _centro) / (_r() * 1.1))
		elif _olha.has(e.index):
			var k := GIRO * 390.0 / minf(size.x, size.y)       # o mesmo gesto gira o mesmo tanto em qualquer tela
			jogo.lio.camera.virar(-e.relative.x * k, -e.relative.y * k * 0.8)


func _faz(a: String) -> void:
	if not jogo.lio.controlavel:
		return
	if a == "erva":
		jogo.combate.usar_erva()
	else:
		jogo.combate.pedir(a)


func _andar(v: Vector2) -> void:
	var corre := v.length() > 1.35
	v = v.limit_length(1.0)
	for p: Array in [["mover_dir", v.x], ["mover_esq", -v.x], ["mover_tras", v.y], ["mover_frente", -v.y]]:
		if p[1] > 0.01:
			Input.action_press(p[0], p[1])
		else:
			Input.action_release(p[0])
	if corre:
		Input.action_press("disparar")
	else:
		Input.action_release("disparar")


func _process(dt: float) -> void:
	_t += dt / maxf(Engine.time_scale, 0.01)
	_q += 1
	_lento = maxf(_lento, dt / maxf(Engine.time_scale, 0.01))
	if _t >= 1.0:
		_fps = _q / _t
		_pior = _lento * 1000.0
		_t = 0.0
		_q = 0
		_lento = 0.0
	queue_redraw()


func _draw() -> void:
	var r := _r()
	for a: String in ACOES:
		var o := _lugar(a)
		var rr: float = ACOES[a][2] * r
		var cheio := a in _aperta.values()
		draw_circle(o, rr, Color(0.75, 0.68, 0.55, 0.34 if cheio else 0.14))
		draw_arc(o, rr, 0, TAU, 40, Color(0.90, 0.82, 0.66, 0.65), 2.0, true)
		var t: String = ACOES[a][0]
		if a == "erva":
			t += " %d" % Progresso.pertences.get("erva", 0)
		_texto(t, o + Vector2(0, r * 0.13), r * 0.36, true)
	if _anda >= 0:
		draw_arc(_centro, r * 1.1, 0, TAU, 40, Color(0.90, 0.82, 0.66, 0.5), 2.0, true)
		draw_circle(_centro + (_dedo - _centro).limit_length(r * 1.1), r * 0.5, Color(0.9, 0.82, 0.66, 0.4))
	else:
		_texto("Arraste aqui para andar", Vector2(r * 1.4, size.y - r * 0.9), r * 0.34)
	var largo := minf(size.x * 0.42, r * 6.0)
	var v: float = jogo.combate.vida / jogo.combate.VIDA
	draw_rect(Rect2(r * 1.4, r * 1.15, largo, r * 0.14), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(r * 1.4, r * 1.15, largo * v, r * 0.14), Color(0.70, 0.13, 0.08))
	_texto("%.0f quadros por segundo, pior pausa %.0f ms" % [_fps, _pior], Vector2(r * 1.4, r * 1.8), r * 0.32)


func _texto(t: String, p: Vector2, tam: float, meio := false) -> void:
	var n := maxi(11, int(tam))
	if meio:
		p.x -= _letra.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x * 0.5
	draw_string_outline(_letra, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, n, 4, Color(0, 0, 0, 0.7))
	draw_string(_letra, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, n, Color(0.95, 0.90, 0.80, 0.95))
