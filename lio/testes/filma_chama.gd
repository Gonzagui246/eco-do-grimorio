## Filma a Chama feita no Blender, na trilha à noite. Um plano por vez:
## PLANO=perto|voo|jogo BAIXA=1 godot --path lio --fixed-fps 30 --write-movie pasta/q.png -- --chama
## FOTOS=0.9,1.4 PASTA=/tmp/x fotografa só esses instantes, sem gravar filme.
extends Node

const LIO := Vector3(0.3, 0.05, -9.2)
const LONGE := 7.6                      ## do Lio até a criatura

var mundo: Mundo
var lio: PlayerController
var _campo: CampoProva
var _cam := Camera3D.new()
var _bicho: Caminhante
var _plano := "perto"
var _t := -1.0


func _ready() -> void:
	mundo = get_parent()
	lio = mundo.lio
	if OS.has_environment("BAIXA"):
		PecaConjurada.qualidade = PecaConjurada.Qualidade.BAIXA
	_plano = OS.get_environment("PLANO") if OS.has_environment("PLANO") else "perto"
	_campo = CampoProva.new()
	_campo.capitulo = mundo.capitulo
	mundo.add_child.call_deferred(_campo)
	for i in 4:
		await get_tree().physics_frame
	_campo.set_process(false)
	mundo.capitulo.tela.escurecer(0.0, 0.0)
	for c: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).hide()
	Progresso.poder = "chama"
	Progresso.mudou.emit()
	lio.controlavel = _plano == "jogo"
	var frente := Vector3(0.0, 0, -1)
	lio.teleportar(LIO, PI)
	_bicho = Caminhante.new()
	_bicho.lio = lio
	_bicho.limites = mundo.arredores.fora
	_bicho.position = LIO + frente * LONGE + Vector3(0.1, 0.1, 0)
	mundo.add_child(_bicho)
	add_child(_cam)
	if _plano != "jogo":
		_cam.make_current()
	for i in 40:
		await get_tree().physics_frame
		_bicho._descanso = 9.0
		_bicho._descanso_poder = 9.0
	print("COMECO ", Engine.get_frames_drawn())
	_t = 0.0
	if _plano == "jogo":
		lio.camera.yaw = 0.30
		lio.camera.pitch = deg_to_rad(-6)
		await get_tree().create_timer(0.5, false).timeout
		lio.get_node("CombatComponent").magia.pedir("pesado")
	else:
		lio.animador.tocar("chama")
		var visual: Node3D = lio.get_node("VisualRoot")
		var c := ChamaConjurada.acender(mundo, visual, visual.find_child("Skeleton3D", true, false))
		c.soltou.connect(func(de: Vector3, _r: Vector3) -> void: ChamaVoo.lancar(mundo, de, _bicho.global_position + Vector3.UP * 1.1, lio, _bicho))
	if OS.has_environment("FOTOS"):
		await _fotos()
	else:
		await get_tree().create_timer({"perto": 3.9, "voo": 6.2, "jogo": 5.4}[_plano], false).timeout
	get_tree().quit()


func _fotos() -> void:
	for x in OS.get_environment("FOTOS").split(","):
		get_viewport().scaling_3d_scale = 0.12
		while _t < float(x):
			await get_tree().process_frame
		get_viewport().scaling_3d_scale = 1.0
		Engine.time_scale = 0.02
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [OS.get_environment("PASTA"), _plano, x])
		Engine.time_scale = 1.0


func _process(dt: float) -> void:
	if is_instance_valid(_bicho) and _bicho.estado != Caminhante.E.MORTO:
		_bicho._descanso = 9.0
		_bicho._descanso_poder = 9.0
	if _t < 0.0 or _plano == "jogo":
		_t += dt if _t >= 0.0 else 0.0
		return
	_t += dt
	# x = para a esquerda do Lio, z = para a frente dele
	var p: Vector3
	var a: Vector3
	if _plano == "perto":
		var k := smoothstep(0.0, 2.0, _t)
		var g := smoothstep(1.55, 2.3, _t)
		p = Vector3(1.10, 1.42, 1.95).lerp(Vector3(0.72, 1.50, 1.55), k).lerp(Vector3(1.85, 1.45, 1.35), g)
		a = Vector3(0.10, 1.22, 0.10).lerp(Vector3(0.12, 1.42, 0.22), k).lerp(Vector3(0.08, 1.30, 0.60), g)
		_cam.fov = lerpf(42.0, 46.0, g)
	else:
		var g := smoothstep(1.7, 2.7, _t)
		p = Vector3(-1.75, 1.75, -2.0).lerp(Vector3(-2.35, 1.45, 1.1), g)
		a = Vector3(0.2, 1.35, 1.5).lerp(Vector3(0.1, 1.15, LONGE), g)
		_cam.fov = lerpf(48.0, 44.0, g)
	var b := Basis(Vector3.UP, PI)
	var treme := Vector3(sin(_t * 1.7), sin(_t * 1.3 + 1.0), 0) * 0.008
	_cam.look_at_from_position(LIO + b * p + treme, LIO + b * a)
