## Grava a posição de cada osso do Lio andando, correndo, agachado e na esquiva, para medir e ver a saia sem abrir o jogo.
## Uso: SAIDA=<arquivo.json> godot --headless --fixed-fps 60 --path lio res://testes/PosesSaia.tscn     (4 segundos)
## Depois: python blender/roupa_jogo/fontes/mede_saia.py <arquivo.json> <Lio novo.glb>
extends Node3D

var _lio: PlayerController
var _e: Skeleton3D
var _quadros: Array = []
var _saida := {}


func _ready() -> void:
	var chao := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = WorldBoundaryShape3D.new()
	chao.add_child(forma)
	add_child(chao)
	_lio = load("res://scenes/player/Player.tscn").instantiate()
	add_child(_lio)
	_lio.teleportar(Vector3(0, 0.02, 0), 0.0)
	_lio.camera.set_process_unhandled_input(false)
	_e = _lio.find_children("*", "Skeleton3D", true, false)[0]
	if _e.find_children("*", "SaiaColide", false, false).is_empty():
		_e.add_child(SaiaColide.new())
	_saida.ossos = range(_e.get_bone_count()).map(func(i: int) -> String: return _e.get_bone_name(i))
	_saida.repouso = range(_e.get_bone_count()).map(func(i: int) -> Array: return _linhas(_e.get_bone_global_rest(i)))
	await _espera(1.0)
	await _grava("parado", 0.1)
	Input.action_press("mover_frente")
	await _espera(1.4)
	await _grava("corre", 0.8)
	Input.action_press("disparar")
	await _espera(1.0)
	await _grava("dispara", 0.7)
	Input.action_release("disparar")
	Input.action_release("mover_frente")
	await _espera(1.0)
	_lio.alternar_agachado()
	await _espera(0.8)
	await _grava("agachado", 0.1)
	Input.action_press("mover_frente")
	await _espera(0.8)
	await _grava("agachado_anda", 0.8)
	Input.action_release("mover_frente")
	await _espera(0.4)
	_lio.alternar_agachado()
	await _espera(0.8)
	Input.action_press("mover_frente")
	await _espera(0.5)
	var tecla := InputEventAction.new()
	tecla.action = "esquivar"
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await _grava("esquiva", 0.8)
	Input.action_release("mover_frente")
	var f := FileAccess.open(OS.get_environment("SAIDA"), FileAccess.WRITE)
	f.store_string(JSON.stringify(_saida))
	f.close()
	get_tree().quit()


func _grava(nome: String, s: float) -> void:
	_quadros = []
	_e.skeleton_updated.connect(_pega)
	await _espera(s)
	_e.skeleton_updated.disconnect(_pega)
	_saida[nome] = _quadros


## Só dentro do sinal do esqueleto a posição já tem a conta da saia; fora dele ela volta à da animação.
func _pega() -> void:
	if not Engine.is_in_physics_frame():
		_quadros.append(range(_e.get_bone_count()).map(func(i: int) -> Array: return _linhas(_e.get_bone_global_pose(i))))


static func _linhas(t: Transform3D) -> Array:
	var b := t.basis
	return [b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z]


func _espera(s: float) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
