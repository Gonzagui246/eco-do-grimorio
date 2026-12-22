## Direção das cenas: câmera própria, faixas de cinema, falas e espera que o jogador pode pular.
class_name Cutscene
extends Node

var tela: Interface
var lio: PlayerController
var cam := Camera3D.new()
var pulou := false
var ativa := false
var _de := Transform3D()
var _para := Transform3D()
var _fov := Vector2(45, 45)
var _dura := 0.0
var _t := 0.0
var _alvo: Node3D                       ## quando existe, a câmera acompanha com o olhar
var _alvo_alto := Vector3.ZERO


func _ready() -> void:
	cam.near = 0.05
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _unhandled_input(e: InputEvent) -> void:
	if ativa and e.is_action_pressed("pular_cena"):
		pulou = true


func comeca() -> void:
	ativa = true
	pulou = false
	lio.controlavel = false
	lio.caminho.clear()
	tela.cinema(true)


func termina() -> void:
	ativa = false
	lio.controlavel = true
	lio.caminho.clear()
	lio.camera.encaixar()
	lio.camera.cam.make_current()
	tela.cinema(false)
	_alvo = null


## Plano com movimento contínuo de (posição, alvo) até (posição, alvo) em `s` segundos.
func plano(p0: Vector3, a0: Vector3, p1: Vector3, a1: Vector3, s: float, campo0 := 42.0, campo1 := 42.0) -> void:
	_alvo = null
	_de = Transform3D(Basis(), p0).looking_at(a0)
	_para = Transform3D(Basis(), p1).looking_at(a1)
	_fov = Vector2(campo0, campo1)
	_dura = s
	_t = 0.0
	cam.make_current()
	_move()


## Plano que vai de p0 a p1 sem tirar os olhos de um nó.
func acompanha(n: Node3D, alto: Vector3, p0: Vector3, p1: Vector3, s: float, campo0 := 42.0, campo1 := 42.0) -> void:
	plano(p0, n.global_position + alto, p1, n.global_position + alto, s, campo0, campo1)
	_alvo = n
	_alvo_alto = alto
	_move()


func _process(dt: float) -> void:
	if ativa and _dura > 0.0:
		_t += dt
		_move()


func _move() -> void:
	var k := clampf(_t / maxf(_dura, 0.01), 0.0, 1.0)
	k = lerpf(k, k * k * (3.0 - 2.0 * k), 0.6)          # quase constante, com partida e chegada macias
	cam.global_transform = _de.interpolate_with(_para, k)
	if _alvo:
		cam.global_position = _de.origin.lerp(_para.origin, k)
		cam.look_at(_alvo.get_global_transform_interpolated().origin + _alvo_alto)
	# respiração de câmera na mão, bem de leve
	var s := Time.get_ticks_msec() * 0.001
	cam.rotate_object_local(Vector3.RIGHT, sin(s * 0.9) * 0.0016 + sin(s * 2.1) * 0.0006)
	cam.rotate_object_local(Vector3.UP, sin(s * 0.7 + 1.0) * 0.0018)
	cam.fov = lerpf(_fov.x, _fov.y, k)


func espera(s: float) -> void:
	var t := 0.0
	while t < s and not pulou:
		await get_tree().process_frame
		t += get_process_delta_time()


func fala(texto: String, extra := 0.6, da_luz := false, do_senhor := false) -> void:
	if pulou:
		return
	var s := Interface.leitura(texto)
	tela.legenda(texto, s, da_luz, do_senhor)
	await espera(s + 0.85 + extra)
