## O que um golpe faz com o mato em volta: uma onda de ar que deita o capim e sacode os galhos, e o queimado que encolhe as folhas.
## Vai para todas as folhagens de uma vez, por parâmetros globais do shader (shaders/folhagem.gdshader).
class_name Sopro
extends RefCounted

static var _vez := 0
static var _fogo := 0
static var _t := {}


## Uma onda que sai de `p`, corre até `raio` metros e se apaga.
static func bater(p: Vector3, raio: float, forca: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_vez = _vez % 2 + 1
	var nome := "sopro_%d" % _vez
	_anima(nome, clampf(raio * 0.10, 0.25, 0.9), func(k: float) -> void:
		var vai := 1.0 - pow(1.0 - k, 2.0)
		RenderingServer.global_shader_parameter_set(nome, Vector4(p.x, p.z, raio * vai, forca * (1.0 - k) * (1.0 - k) * 1.6)))


## O capim em volta de `p` queima e fica preto por um tempo.
static func queimar(p: Vector3, raio: float, quanto := 1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	_fogo = _fogo % 3 + 1
	var nome := "queimado_%d" % _fogo
	_anima(nome, 24.0, func(k: float) -> void:
		RenderingServer.global_shader_parameter_set(nome, Vector4(p.x, p.z, raio * smoothstep(0.0, 0.03, k), quanto * smoothstep(1.0, 0.85, k))))


static func _anima(nome: String, s: float, faz: Callable) -> void:
	if _t.has(nome) and is_instance_valid(_t[nome]):
		(_t[nome] as Tween).kill()
	var t := (Engine.get_main_loop() as SceneTree).create_tween()
	t.tween_method(faz, 0.0, 1.0, s)
	_t[nome] = t
