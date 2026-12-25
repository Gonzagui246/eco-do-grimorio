## Fotos de uma região feita por regiao.py. Uso: godot --path lio -- --regiao=aldeia --fotos=<pasta>
## CAM="nome:x,y,h>x,y,h@fov;…" em coordenadas do mapa do Blender (x leste, y norte, h altura do chão até a câmera se vier com +, ex. +1.7).
## JOGO="nome:x,y>x,y;…" é a câmera do jogo com o Lio no primeiro ponto, olhando para o segundo. HORA troca a hora. MEDE=1 mede o FPS em cada foto.
extends Node

var pasta := "user://"
var mapa: RegiaoMapa
var dx := 0.0


func _ready() -> void:
	var qual := "aldeia"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			pasta = a.trim_prefix("--fotos=") + "/"
		elif a.begins_with("--regiao="):
			qual = a.trim_prefix("--regiao=")
	var mundo: Mundo = get_parent()
	var lio := mundo.lio
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var antes := Time.get_ticks_msec()
	mapa = mundo.ir_para(qual)
	print("montou %s em %d ms" % [qual, Time.get_ticks_msec() - antes])
	dx = float(OS.get_environment("DX")) if OS.has_environment("DX") else roundf(mapa.curva[0].x / 100.0) * 100.0
	mundo.atmosfera.mudar(OS.get_environment("HORA") if OS.has_environment("HORA") else "cinzas")
	if not OS.has_environment("SEM_CINZA") and qual == "aldeia":
		mapa.cinza()
	for b: String in mapa.braseiros:
		if OS.get_environment("ACESOS").contains(b):
			mapa.braseiros[b].acender(0.05)
	if OS.has_environment("ABRE"):
		for r: String in mapa.raizes:
			mapa.raizes[r].sumir()
		for n: String in ["portao", "portao_atalho", "contrapeso"]:
			if mapa.moveis.has(n):
				mapa.moveis[n].visible = false
	var cam := Camera3D.new()
	cam.near = 0.05
	add_child(cam)
	await _quadros(20)
	for f: String in OS.get_environment("CAM").split(";", false):
		var n := f.split(":")
		var q := n[1].split("@")
		var p := q[0].split(">")
		cam.fov = float(q[1]) if q.size() > 1 else 60.0
		cam.position = _ponto(p[0])
		cam.look_at(_ponto(p[1]))
		lio.global_position = cam.position + Vector3(0, -30, 0)
		lio.set_physics_process(false)
		mapa.lio = null
		cam.make_current()
		await _foto(n[0])
	mapa.lio = lio
	lio.set_physics_process(true)
	for f: String in OS.get_environment("JOGO").split(";", false):
		var n := f.split(":")
		var p := n[1].split(">")
		var de := _ponto(p[0] + ",+0.1")
		var ate := _ponto(p[1] + ",+0.1")
		var d := ate - de
		lio.teleportar(de, atan2(d.x, d.z))
		lio.camera.pitch = deg_to_rad(-6)
		await _quadros(10)
		lio.camera.cam.make_current()
		lio.camera.encaixar()
		await _foto(n[0])
		if OS.has_environment("CUSTO"):
			await _custo(n[0])
		if OS.has_environment("PESO"):
			await _peso(n[0])
	get_tree().quit()


func _ponto(t: String) -> Vector3:
	var c := t.split(",")
	var p := Vector3(float(c[0]) + dx, 0, -float(c[1]))
	if c[2].begins_with("+"):
		var h := mapa.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 60.0, p + Vector3.DOWN * 40.0, 1))
		# o chão mais baixo que ainda é chão: telhados não contam
		var tenta := 0
		var fora: Array[RID] = []
		while h and tenta < 4 and h.normal.y < 0.5:
			fora.append(h.rid)
			var r := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 60.0, p + Vector3.DOWN * 40.0, 1, fora)
			h = mapa.get_world_3d().direct_space_state.intersect_ray(r)
			tenta += 1
		p.y = (h.position.y if h else 0.0) + float(c[2])
	else:
		p.y = float(c[2])
	return p


## CUSTO=1: quanto a placa gasta com cada coisa neste ponto, desligando uma de cada vez com a imagem inteira.
## PESO=1: quantos triângulos e desenhos somem do quadro sem cada parte. Vale também sem placa de vídeo, no modo leve.
func _peso(nome: String) -> void:
	var tudo := get_parent().find_children("*", "GeometryInstance3D", true, false).filter(func(g: Node3D) -> bool: return g.is_visible_in_tree())
	var lio: Node = (get_parent() as Mundo).lio
	var partes := {
		"nada": [],
		"lio": tudo.filter(func(g: Node) -> bool: return lio.is_ancestor_of(g)),
		"arvores": tudo.filter(func(g: Node) -> bool: return g is MultiMeshInstance3D and (g as VisualInstance3D).layers == Mundo.CAMADA_MATA),
		"plantas": tudo.filter(func(g: Node) -> bool: return g is MultiMeshInstance3D and (g as VisualInstance3D).layers != Mundo.CAMADA_MATA),
		"particulas": tudo.filter(func(g: Node) -> bool: return g is GPUParticles3D),
		"malhas": tudo.filter(func(g: Node) -> bool: return g is MeshInstance3D and not lio.is_ancestor_of(g)),
	}
	var inteiro := [0, 0]
	for q: String in partes:
		for g: Node3D in partes[q]:
			g.visible = false
		await _quadros(3)
		await RenderingServer.frame_post_draw
		var t := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var d := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		if q == "nada":
			inteiro = [t, d]
		print("PESO %s  %-10s %4d mil triângulos, %3d desenhos" % [nome, q, (inteiro[0] - t) / 1000 if q != "nada" else t / 1000, inteiro[1] - d if q != "nada" else d])
		for g: Node3D in partes[q]:
			g.visible = true
	var luzes := get_parent().find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return l.is_visible_in_tree() and l.light_energy > 0.0)
	print("PESO %s  luzes %d, com sombra %d" % [nome, luzes.size(), luzes.filter(func(l: Light3D) -> bool: return l.shadow_enabled).size()])


func _custo(nome: String) -> void:
	var f: Fluidez = get_parent().get_node("Fluidez")
	f.set_process(false)
	var v := get_tree().root
	v.scaling_3d_scale = 1.0
	var env := v.world_3d.environment if v.world_3d.environment else (get_parent().find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	var luzes: Array = get_parent().find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool: return l.shadow_enabled and l.is_visible_in_tree())
	var omni: Array = luzes.filter(func(l: Light3D) -> bool: return not l is DirectionalLight3D)
	var varias: Array = mapa.find_children("*", "MultiMeshInstance3D", true, false)
	var part: Array = get_parent().find_children("*", "GPUParticles3D", true, false)
	print("CUSTO %s: %d luzes com sombra, %d grupos de cópias, %d partículas" % [nome, luzes.size(), varias.size(), part.size()])
	var testes := {
		"tudo": func(_l: bool) -> void: pass,
		"sem msaa": func(l: bool) -> void: v.msaa_3d = Viewport.MSAA_4X if l else Viewport.MSAA_DISABLED,
		"msaa 2x": func(l: bool) -> void: v.msaa_3d = Viewport.MSAA_4X if l else Viewport.MSAA_2X,
		"sem nevoa volumetrica": func(l: bool) -> void: env.volumetric_fog_enabled = l,
		"sem ssao": func(l: bool) -> void: env.ssao_enabled = l,
		"sem ssil": func(l: bool) -> void: env.ssil_enabled = l,
		"sem brilho": func(l: bool) -> void: env.glow_enabled = l,
		"sem sombra da lua": func(l: bool) -> void:
			for x: Light3D in luzes:
				if x is DirectionalLight3D:
					x.shadow_enabled = l,
		"sem sombra dos fogos": func(l: bool) -> void:
			for x: Light3D in omni:
				x.shadow_enabled = l,
		"sem cópias (mata e capim)": func(l: bool) -> void:
			for x: Node3D in varias:
				x.visible = l,
		"sem partículas": func(l: bool) -> void:
			for x: Node3D in part:
				x.visible = l,
		"lod 3": func(l: bool) -> void: v.mesh_lod_threshold = 1.0 if l else 3.0,
		"ssao pela metade": func(l: bool) -> void: _ssao(l),
		"filtro de sombra 1": func(l: bool) -> void: RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if l else RenderingServer.SHADOW_QUALITY_SOFT_LOW),
		"sombra 2048": func(l: bool) -> void: RenderingServer.directional_shadow_atlas_set_size(4096 if l else 2048, true),
		"sombra em 2 fatias": func(l: bool) -> void:
			for x: Light3D in luzes:
				if x is DirectionalLight3D:
					x.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if l else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		"msaa 2x e smaa": func(l: bool) -> void:
			v.msaa_3d = Viewport.MSAA_4X if l else Viewport.MSAA_2X
			v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if l else Viewport.SCREEN_SPACE_AA_SMAA,
		"so smaa": func(l: bool) -> void:
			v.msaa_3d = Viewport.MSAA_4X if l else Viewport.MSAA_DISABLED
			v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if l else Viewport.SCREEN_SPACE_AA_SMAA,
		"msaa 2x e fxaa": func(l: bool) -> void:
			v.msaa_3d = Viewport.MSAA_4X if l else Viewport.MSAA_2X
			v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if l else Viewport.SCREEN_SPACE_AA_FXAA,
		"msaa 2x sem ssao": func(l: bool) -> void:
			v.msaa_3d = Viewport.MSAA_4X if l else Viewport.MSAA_2X
			env.ssao_enabled = l,
		"msaa 2x sem ssao lod 2": func(l: bool) -> void:
			v.msaa_3d = Viewport.MSAA_4X if l else Viewport.MSAA_2X
			v.mesh_lod_threshold = 1.0 if l else 2.0
			env.ssao_enabled = l,
	}
	for t: String in testes:
		var antes := {"ssao": env.ssao_enabled, "ssil": env.ssil_enabled, "vol": env.volumetric_fog_enabled, "glow": env.glow_enabled}
		testes[t].call(false)
		await _quadros(20)
		var soma := 0.0
		for i in 40:
			await get_tree().process_frame
			soma += RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())
		print("   %-28s %5.1f ms" % [t, soma / 40.0])
		if OS.get_environment("CUSTO") == "foto":
			await RenderingServer.frame_post_draw
			v.get_texture().get_image().save_png(pasta + "custo_" + t.replace(" ", "_").validate_filename() + ".png")
		testes[t].call(true)
		env.ssao_enabled = antes.ssao
		env.ssil_enabled = antes.ssil
		env.volumetric_fog_enabled = antes.vol
		env.glow_enabled = antes.glow
	f.set_process(true)


func _ssao(inteiro: bool) -> void:
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM if inteiro else RenderingServer.ENV_SSAO_QUALITY_LOW, not inteiro, 0.5, 2, 50.0, 300.0)


func _foto(nome: String) -> void:
	await _quadros(110 if OS.has_environment("MEDE") else 16)          # medindo, dá tempo ao ajuste automático (fluidez.gd)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta + mapa.nome + "_" + nome + ".png")
	var fps := ""
	if OS.has_environment("MEDE"):
		var t := Time.get_ticks_usec()
		await _quadros(90)
		var f: Fluidez = get_parent().get_node_or_null("Fluidez")
		fps = "  %.0f fps, placa %.1f ms, imagem 3D em %d%%" % [90.0 / ((Time.get_ticks_usec() - t) / 1e6), f.tempo_da_placa if f else 0.0, roundi(get_viewport().scaling_3d_scale * 100.0)]
	print("foto %s  %.2f M triângulos, %d desenhos%s" % [nome, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), fps])


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame
