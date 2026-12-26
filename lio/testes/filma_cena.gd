## Toca uma cena do Capítulo 1 sozinha, sem jogar o que vem antes dela.
## Uso: godot --path lio --fixed-fps 60 -- --cena=comida       (ou --cena=recebe, a chegada, e --cena=conversa)
## FOTOS=1.5,6,12.5 grava uma foto nesses segundos da cena em FOTO_PASTA e sai (sem desenhar o resto: corre mais rápido).
## Para filmar: --write-movie pasta/q.avi --fixed-fps 60 --resolution 1920x1080.
## CAMERAS="2.4: -2.6,1.2,0.6 > -2.3,0.8,0.5 @40; 12: ..." congela a cena nesses segundos e fotografa cada câmera (posição > alvo @ campo), para
## escolher o plano sem refazer a cena. Depois do campo cabem o foco de longe e o de perto: @40 far 0.9 1.2 near 0.4 0.2 (0 desliga).
## SONDA=cortar,mexer,comer: mede, sem desenhar (--headless), onde ficam as mãos e a cabeça do Lio em cada gesto, nos lugares da cena.
extends Node

var mundo: Mundo
var cap: Capitulo1
var lio: PlayerController
var _t := 0.0
var _fotos: Array[float] = []
var qual_e_a_sala := OS.get_environment("SALA")
var _olha := OS.get_environment("OLHA").split_floats(",", false)      ## OLHA=41,60 escreve onde estão as mãos dele nesse trecho


func _ready() -> void:
	mundo = get_parent()
	cap = mundo.capitulo
	lio = mundo.lio
	process_physics_priority = -20
	await get_tree().process_frame
	await get_tree().process_frame
	if OS.has_environment("SONDA"):
		await _sonda(OS.get_environment("SONDA").split(","))
		get_tree().quit()
		return
	var qual := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cena="):
			qual = a.trim_prefix("--cena=")
	for s in OS.get_environment("FOTOS").split(",", false):
		_fotos.append(s.to_float())
	if OS.has_environment("CAMERAS"):
		_experimenta(OS.get_environment("CAMERAS"))
	elif not _fotos.is_empty():
		_fotografa()
	match qual:
		"comida":
			_como_depois_do_fogo()
			await CenaComida.tocar(cap)
		"conversa":
			mundo.atmosfera.mudar("noite")
			mundo.arredores.acender_velho(true)
			lio.cajado_visivel(false)
			cap.tela.escurecer(1.0, 0.0)
			cap.cena.comeca()
			await CenaConversa.tocar(cap)
		"recebe":
			mundo.atmosfera.mudar("noite")
			mundo.arredores.acender_velho(true)
			lio.cajado_visivel(false)
			cap.cena.comeca()
			await CenaConversa.recebe(cap)
		_:
			push_error("cena desconhecida: '%s'" % qual)
	print("%6.1f s  a cena terminou" % _t)
	get_tree().quit()


func _physics_process(dt: float) -> void:
	if not get_tree().paused:
		_t += dt
	if _olha.size() == 2 and _t >= _olha[0] and _t <= _olha[1] and Engine.get_physics_frames() % 12 == 0:
		var e: Skeleton3D = lio.visual.find_child("Skeleton3D", true, false)
		var osso := func(n: String) -> Vector3: return mundo.arredores.velho.to_local((e.global_transform * e.get_bone_global_pose(e.find_bone(n))).origin).snapped(Vector3.ONE * 0.01)
		print("%6.2f  ritmo %.2f  comer %s  mao_d %s  mao_e %s  cabeca %s" % [_t, lio.animador.ritmo, lio.animador.get("parameters/comer/active"), osso.call("RightHand"), osso.call("LeftHand"), osso.call("Head")])


## Como o fim da cena 2 deixa a casa: fogo alto, velas acesas, três achas na lareira e a tela escura.
func _como_depois_do_fogo() -> void:
	mundo.arredores.limite_z = -10.5
	mundo.arredores.acender_lampiao(true)
	mundo.atmosfera.mudar("crepusculo")
	mundo.casa.forca_fogo = 1.0
	mundo.casa.forca_velas = 1.0
	lio.cajado_visivel(false)
	cap.inverno._lenha_no_fogo()
	cap.tela.escurecer(1.0, 0.0)


## Só desenha os quadros fotografados.
func _fotografa() -> void:
	var pasta := OS.get_environment("FOTO_PASTA")
	for alvo in _fotos:
		RenderingServer.render_loop_enabled = false
		while _t < alvo:
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for i in 2:
			await RenderingServer.frame_post_draw
		_salva("%s/c_%05.1f.jpg" % [pasta, alvo])
		print("%6.1f s  foto" % alvo)
	get_tree().quit()


func _salva(arquivo: String) -> void:
	var im := get_viewport().get_texture().get_image()
	if im.get_width() > 1280:                # para conferir basta a metade
		im.resize(im.get_width() / 2, im.get_height() / 2, Image.INTERPOLATE_LANCZOS)
	im.save_jpg(arquivo, 0.85)


## Congela a cena e passa por todas as câmeras pedidas para aquele segundo.
func _experimenta(pedido: String) -> void:
	var pasta := OS.get_environment("FOTO_PASTA")
	var cam := cap.cena.cam
	var v3 := func(t: String) -> Vector3:
		var n := t.split_floats(",")
		return Vector3(n[0], n[1], n[2])
	process_mode = Node.PROCESS_MODE_ALWAYS
	var i := 0
	for linha in pedido.split(";", false):
		var quando := linha.get_slice(":", 0).to_float()
		var resto := linha.get_slice(":", 1)
		RenderingServer.render_loop_enabled = false
		get_tree().paused = false
		while _t < quando:
			await get_tree().process_frame
		get_tree().paused = true
		RenderingServer.render_loop_enabled = true
		var ajustes := resto.get_slice("@", 1).split(" ", false)
		var onde: Vector3 = v3.call(resto.get_slice(">", 0))
		var mira: Vector3 = v3.call(resto.get_slice(">", 1).get_slice("@", 0))
		if qual_e_a_sala == "velho":         # medidas da sala do senhor
			onde = mundo.arredores.velho.to_global(onde)
			mira = mundo.arredores.velho.to_global(mira)
		cam.global_transform = Transform3D(Basis(), onde).looking_at(mira)
		cam.fov = ajustes[0].to_float()
		var foco := CameraAttributesPractical.new()
		foco.dof_blur_amount = 0.06
		for k in range(1, ajustes.size() - 2, 3):
			var d := ajustes[k + 1].to_float()
			foco.set("dof_blur_%s_enabled" % ajustes[k], d > 0.0)
			foco.set("dof_blur_%s_distance" % ajustes[k], maxf(d, 0.01))
			foco.set("dof_blur_%s_transition" % ajustes[k], ajustes[k + 2].to_float())
		cam.attributes = foco
		for k in 6:
			await RenderingServer.frame_post_draw
		_salva("%s/k_%02d.jpg" % [pasta, i])
		print("%6.1f s  câmera %d  %s" % [_t, i, resto.strip_edges()])
		i += 1
	get_tree().quit()


## Mãos e cabeça do Lio ao longo de cada gesto, em coordenadas do mundo.
func _sonda(gestos: PackedStringArray) -> void:
	var esq: Skeleton3D = lio.visual.find_child("Skeleton3D", true, false)
	var mao: Node3D = lio.get_node("Equipment/Staff")
	var osso := func(n: String) -> Vector3:
		var i := esq.find_bone(n)
		return (esq.global_transform * esq.get_bone_global_pose(i)).origin if i >= 0 else Vector3.INF
	lio.set_physics_process(false)
	lio.cajado_visivel(false)
	for g in gestos:
		var sentado := not g.begins_with("mexer")
		var onde: Vector3 = CenaComida.BANCO if sentado else CenaComida.DIANTE_DO_CALDEIRAO
		lio.teleportar(onde, -PI / 2)
		lio.sentar(sentado)
		if not sentado:
			lio.animador.machado = 0.0
		for i in 40:
			await get_tree().physics_frame
		lio.animador.tocar(g)
		var dura := lio.animador.duracao(g)
		var feito := 0.0
		print("== %s (%.2f s), Lio em %s" % [g, dura, onde])
		for k in 21:
			var quando := dura * k / 20.0
			while feito < quando:
				await get_tree().physics_frame
				feito += get_physics_process_delta_time()
			var b := mao.global_transform.basis
			print("%5.2f  mao_d %s  +Y %s  +Z %s  mao_e %s  cabeca %s" % [quando, mao.global_position.snapped(Vector3.ONE * 0.005),
				(mao.global_position + b.y.normalized() * 0.2).snapped(Vector3.ONE * 0.005), (mao.global_position + b.z.normalized() * 0.14).snapped(Vector3.ONE * 0.005),
				osso.call("LeftHand").snapped(Vector3.ONE * 0.005), osso.call("Head").snapped(Vector3.ONE * 0.005)])
		for i in 30:
			await get_tree().physics_frame
