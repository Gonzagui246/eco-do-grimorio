## Quanto cada peça do Lio novo pesa na placa de vídeo, na imagem reduzida e na câmera de jogo: esconde uma de cada vez.
## Uso: godot --path lio res://testes/CustoLio.tscn      (placa de verdade, janela em tela cheia; PREVIA=1 veste previa.glb; ENSAIO=1 só confere)
extends Node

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
	mundo.lio.teleportar(CampoProva.COMECO, 0.0)
	mundo.lio.camera.encaixar()
	for f in get_tree().root.find_children("Fluidez", "", true, false):
		f.set_process(false)
	var r := get_tree().root
	r.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	r.scaling_3d_scale = 0.62
	r.msaa_3d = Viewport.MSAA_2X
	RoupaNova.ajustar(r)
	RostoNovo.ajustar(r)
	_v = r.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_v, true)
	RenderingServer.render_loop_enabled = true
	await _mede(60)
	print("CUSTO janela %s, placa %s, lugares desenhados: %s" % [r.size, RenderingServer.get_video_adapter_name(), _conta()])

	var pecas: Array[MeshInstance3D] = []
	for m: MeshInstance3D in mundo.lio.find_children("*", "MeshInstance3D", true, false):
		if m.is_visible_in_tree():
			pecas.append(m)
	var corpo: Node3D = pecas[0].get_parent()
	await _sem("o Lio inteiro", func(s: bool) -> void:
		for m in pecas:
			m.visible = s)
	await _sem("a sombra que ele faz", func(s: bool) -> void:
		for m in pecas:
			if s and m.has_meta("sombra"):
				m.cast_shadow = m.get_meta("sombra")
			elif not s:
				m.set_meta("sombra", m.cast_shadow)
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for m in pecas:
		await _sem("%s (%d mil triângulos, %d mil pontos)" % [m.name, m.mesh.get_faces().size() / 3000, m.mesh.surface_get_array_len(0) / 1000], func(s: bool) -> void: m.visible = s)
	await _sem("a conta dos ossos (parado na pose)", func(s: bool) -> void: corpo.process_mode = Node.PROCESS_MODE_INHERIT if s else Node.PROCESS_MODE_DISABLED)
	await _sem("malhas a um quarto do detalhe", func(s: bool) -> void:
		for m in pecas:
			if s and m.has_meta("detalhe"):
				m.lod_bias = m.get_meta("detalhe")
			elif not s:
				m.set_meta("detalhe", m.lod_bias)
				m.lod_bias = minf(m.lod_bias, 0.25) if m.lod_bias < 50.0 else m.lod_bias)
	get_tree().quit()


## Mede com, sem e com de novo, para o calor da placa não entrar na conta.
func _sem(nome: String, muda: Callable) -> void:
	var antes := await _mede(40)
	muda.call(false)
	await _mede(8)
	var sem := await _mede(40)
	var conta := _conta()
	muda.call(true)
	await _mede(8)
	var com := (antes + await _mede(40)) * 0.5
	print("CUSTO %5.2f ms  %s   (inteiro %.2f; sem ele: %s)" % [com - sem, nome, com, conta])


func _conta() -> String:
	return "%d mil triângulos na tela, %d mil nas sombras" % [RenderingServer.viewport_get_render_info(_v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000,
		RenderingServer.viewport_get_render_info(_v, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000]


func _mede(n: int) -> float:
	var soma := 0.0
	n = 1 if OS.has_environment("ENSAIO") else n
	for i in n:
		await get_tree().process_frame
		soma += RenderingServer.viewport_get_measured_render_time_gpu(_v)
	return soma / n


func _espera(s: float) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
