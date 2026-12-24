## Fotografa um cenário de vários pontos, à noite, com a luz do jogo.
## Uso: REGIAO=lago DX=1200 HORA=noite VISTAS="nome:x,y,h>x,y,h;..." godot --path lio res://testes/FotoRegiao.tscn -- --saida=<pasta>
## As coordenadas são as da receita no Blender (x para leste, y para norte). AGUA=1 ou 2 abaixa a água e acende as candeias; LIO=x,y,graus põe o Lio na foto.
extends Node

var mundo: Mundo


func _ready() -> void:
	var pasta := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="):
			pasta = a.trim_prefix("--saida=") + "/"
	var dx := float(OS.get_environment("DX"))
	RenderingServer.render_loop_enabled = false
	get_viewport().disable_3d = true
	PreparaConjuracoes._feito = PecaConjurada.qualidade
	mundo = load("res://scenes/environments/Capitulo1.tscn").instantiate()
	add_child(mundo)
	await _espera(1.0)
	mundo.menu.escolheu.emit("campo")
	mundo.menu.hide()
	await _espera(2.0)
	for c in mundo.find_children("*", "Caminhante", true, false):
		c.queue_free()
	var r := mundo.ir_para(OS.get_environment("REGIAO"))
	mundo.atmosfera.mudar(OS.get_environment("HORA") if OS.has_environment("HORA") else "noite")
	var onde: Vector3 = r.lugares.entrada
	if OS.has_environment("LIO"):
		var q := OS.get_environment("LIO").split_floats(",")
		onde = mundo.capitulo.no_chao(Vector3(q[0] + dx, 6.0, -q[1]))
		mundo.lio.teleportar(onde + Vector3(0, 0.1, 0), deg_to_rad(q[2]))
	else:
		mundo.lio.teleportar(onde + Vector3(0, 0.1, 0), PI)
	var agua := int(OS.get_environment("AGUA")) if OS.has_environment("AGUA") else 0
	if agua > 0 and r.lago:
		r.lago.position.y = r.agua_baixa[agua - 1]
		for n: String in (["praia", "pesca"] if agua == 1 else r.candeias.keys()):
			r.candeias[n].acender(0.0)
		if r.velas:
			r.velas.acender(true)
	await _espera(1.5)
	mundo.capitulo.tela.hide()
	var v := get_viewport()
	for f in mundo.find_children("Fluidez", "", true, false):
		f.set_process(false)
	v.scaling_3d_scale = 1.0
	v.msaa_3d = Viewport.MSAA_2X
	var cam := Camera3D.new()
	add_child(cam)
	cam.near = 0.05
	cam.fov = 58.0
	cam.make_current()
	for vista in OS.get_environment("VISTAS").split(";", false):
		var p := vista.get_slice(":", 1)
		var de := p.get_slice(">", 0).split_floats(",")
		var para := p.get_slice(">", 1).split_floats(",")
		cam.look_at_from_position(Vector3(de[0] + dx, de[2], -de[1]), Vector3(para[0] + dx, para[2], -para[1]))
		await _espera(0.2)
		v.disable_3d = false
		RenderingServer.render_loop_enabled = true
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_jpg(pasta + vista.get_slice(":", 0) + ".jpg", 0.9)
		print("foto ", vista.get_slice(":", 0))
		RenderingServer.render_loop_enabled = false
		v.disable_3d = true
	get_tree().quit()


func _espera(s: float) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
