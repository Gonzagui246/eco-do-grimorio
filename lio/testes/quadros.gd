## Quantos quadros por segundo o jogo faz no Campo de prova, com a câmera de jogo e o Caminhante fora da cena.
## Uso: godot --path lio res://testes/Quadros.tscn      (placa de verdade, janela em tela cheia; PREVIA=res://…glb veste outro Lio; ENSAIO=1 só confere)
## "livre" é o jogo como ele se ajusta sozinho (Fluidez); os outros têm o tamanho da imagem preso.
extends Node

const LUGARES := {"parado, de frente para a casa": [Vector3(1.2, 0.02, -5.6), 0.0, false], "parado, de frente para a mata": [Vector3(0.9, 0.05, -5.6), PI, false],
	"correndo pela trilha": [Vector3(0.7, 0.05, -18.5), 0.0, true]}

var mundo: Mundo
var _v: RID


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.render_loop_enabled = false
	PreparaConjuracoes._feito = PecaConjurada.qualidade
	mundo = load("res://scenes/environments/Capitulo1.tscn").instantiate()
	add_child(mundo)
	await _espera(1.0)
	mundo.menu.escolheu.emit("campo")
	mundo.menu.hide()
	await _espera(2.0)
	if OS.has_environment("PREVIA"):
		load("res://testes/foto_noite.gd").new()._previa(mundo.lio)
	for c in mundo.find_children("*", "Caminhante", true, false):
		c.queue_free()
	mundo.capitulo.tela.escurecer(0.0, 0.0)
	mundo.capitulo.tela.hide()
	var r := get_tree().root
	_v = r.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_v, true)
	RenderingServer.render_loop_enabled = true
	var fluidez: Array[Node] = r.find_children("Fluidez", "", true, false)
	print("QUADROS janela %s, placa %s, Lio %s" % [r.size, RenderingServer.get_video_adapter_name(), OS.get_environment("PREVIA") if OS.has_environment("PREVIA") else "atual"])
	for modo: Array in [["livre", 0.0], ["62%", 0.62], ["inteira", 1.0]]:
		for f in fluidez:
			f.set_process(modo[1] == 0.0)
		if modo[1] > 0.0:
			r.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if modo[1] < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
			r.scaling_3d_scale = modo[1]
		for onde: String in LUGARES:
			var l: Array = LUGARES[onde]
			mundo.lio.teleportar(l[0], l[1])
			mundo.lio.camera.yaw = l[1] + PI if l[2] else mundo.lio.camera.yaw
			mundo.lio.camera.encaixar()
			if l[2]:
				Input.action_press("mover_frente")
			await _mede(0.4 if modo[1] > 0.0 else 4.0)           # livre: dá tempo de a Fluidez escolher o tamanho
			if l[2]:
				mundo.lio.teleportar(l[0], l[1])
			var m := await _mede(2.5)
			Input.action_release("mover_frente")
			print("QUADROS %-8s %-32s %5.1f por segundo (%.1f ms), placa %.1f ms, pior quadro %.0f ms, imagem a %d%%, bordas %d amostras, %d mil triângulos na tela e %d mil nas sombras" % [modo[0], onde, 1000.0 / m[0], m[0], m[1], m[2],
				roundi(r.scaling_3d_scale * 100.0), 1 << r.msaa_3d, _info(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE), _info(RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW)])
	get_tree().quit()


func _info(tipo: int) -> int:
	return RenderingServer.viewport_get_render_info(_v, tipo, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000


## Em `s` segundos de relógio: média do quadro, média da placa e o pior quadro, em milésimos.
func _mede(s: float) -> Array:
	var ini := Time.get_ticks_usec()
	var antes := ini
	var placa := 0.0
	var pior := 0.0
	var n := 0
	while n == 0 or (antes - ini < s * 1e6 and not OS.has_environment("ENSAIO")):
		await get_tree().process_frame
		var agora := Time.get_ticks_usec()
		pior = maxf(pior, (agora - antes) / 1000.0)
		antes = agora
		placa += RenderingServer.viewport_get_measured_render_time_gpu(_v)
		n += 1
	return [(antes - ini) / 1000.0 / n, placa / n, pior]


func _espera(s: float) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
